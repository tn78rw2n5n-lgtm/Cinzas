#!/usr/bin/env python3
"""Converte um FBX Mixamo TRUNCADO (download incompleto) enxertando
a estrutura que falta a partir de um FBX Mixamo integro do mesmo
exportador.

Caso real (2026-12-23): Start_Walking.fbx chegou com 2.154.468
bytes, cortado dentro da secao Objects — faltam 37 AnimationCurveNode,
2 AnimationLayer e toda a secao Connections. As 315 AnimationCurve e
os 67 Model (repouso identico) sobreviveram; sem Connections nao da
pra saber qual curva anima qual osso.

Por que o enxerto e seguro aqui: nos 3 FBX integros baixados junto
(Running/Sitting_Laughing/Walk_With_Rifle, mesmo personagem e mesmo
exportador), a sequencia de objetos (tipo+nome, 642 objetos) e as
666 Connections sao IDENTICAS entre arquivos — so os ids mudam. O
truncado e um prefixo exato dessa sequencia (603/642). Entao:
  1. parse tolerante do truncado (descarta o no parcial final);
  2. confere que os objetos sobreviventes sao prefixo exato da
     sequencia da referencia e que o repouso dos Model e igual;
  3. completa os objetos que faltam com copias da referencia e
     remapeia as Connections da referencia por ordinal;
  4. converte com mixamo_para_mint.converter (mesmas flags).
Se qualquer conferencia falhar, aborta sem gerar JSON. O FBX
reparado NAO e gravado (licenca Mixamo: nada de redistribuir cru);
so o JSON do jogo sai. Mesmo assim, quando o usuario puder, vale
rebaixar o arquivo integro e reconverter — o clipe reparado deve
ser tratado como provisoriamente identico, nao como fonte.

Segunda leva (2026-12-23): Drinking/Lifting chegaram com os 642
objetos (so faltam Connections; enxerto sem perda), Standing com
562 (as 24 curvas faltantes sao orfas tambem na referencia; sem
perda) e Walking_Turn_180 com 422 — faltam curvas CONECTADAS
(LeftLeg Y/Z, LeftFoot XYZ, LeftToeBase XYZ). Curva enxertada
carrega o movimento do clipe de referencia, entao enxertar cru
animaria a perna esquerda com o Opening e ainda esticava a
duracao do clipe p/ a da referencia (5,23s em vez de 1,0s).
Por isso toda AnimationCurve enxertada e NEUTRALIZADA: um unico
keyframe no repouso do canal (ou no 1o valor, se orfa). O canal
fica parado no repouso — perda localizada e declarada no
relatorio (curvas_enxertadas_conectadas), nunca movimento alheio.

Uso:
  python3 reparar_truncado.py Start_Walking.fbx Running.fbx \
      --nome comecar_andar_mixamo --sem-deslocamento-raiz \
      --saida comecar_andar_mixamo.json
"""
import argparse
import copy
import json
import struct
import sys

import mixamo_para_mint as M


def _ler_no_tolerante(dados, pos, versao):
    """Como M._ler_no_binario, mas no que passa do EOF vira prefixo:
    filhos completos sao mantidos, o parcial final e descartado."""
    if versao >= 7500:
        fim, _nprops, tam_props = struct.unpack_from("<QQQ", dados, pos)
        cab = 25
    else:
        fim, _nprops, tam_props = struct.unpack_from("<III", dados, pos)
        cab = 13
    if fim == 0:
        return None, pos + cab
    tam_nome = dados[pos + cab - 1]
    nome = dados[pos + cab:pos + cab + tam_nome].decode("utf-8", "replace")
    inicio_props = pos + cab + tam_nome
    if inicio_props + tam_props > len(dados):
        raise ValueError(f"no parcial no EOF: {nome!r}")
    props = M._ler_props_binario(dados, inicio_props,
                                 inicio_props + tam_props)
    no = M.NoFBX(nome, props)
    p = inicio_props + tam_props
    limite = min(fim, len(dados))
    sentinela = 25 if versao >= 7500 else 13
    while p < limite - sentinela:
        try:
            filho, p2 = _ler_no_tolerante(dados, p, versao)
        except Exception:
            break  # filho parcial no EOF: descarta e para
        if filho is None:
            break
        no.filhos.append(filho)
        p = p2
        if p >= len(dados):
            break
    return no, min(fim, len(dados))


def ler_fbx_tolerante(caminho):
    with open(caminho, "rb") as fh:
        dados = fh.read()
    if not dados.startswith(b"Kaydara FBX Binary"):
        raise ValueError("reparo so p/ FBX binario truncado")
    versao = struct.unpack_from("<I", dados, 23)[0]
    raiz = M.NoFBX("", [])
    pos = 27
    while pos < len(dados) - 13:
        no, pos2 = _ler_no_tolerante(dados, pos, versao)
        if no is None:
            break
        raiz.filhos.append(no)
        pos = pos2
        if pos >= len(dados):
            break
    return raiz


def _chave(obj):
    return (obj.nome, str(obj.props[1]) if len(obj.props) > 1 else "")


def _repouso_modelos(objetos):
    repouso = {}
    for obj in objetos:
        if obj.nome != "Model" or len(obj.props) < 2:
            continue
        props = {}
        for filho in obj.filhos:
            if filho.nome == "Properties70":
                for p in filho.filhos:
                    if p.nome == "P" and p.props:
                        props[str(p.props[0])] = tuple(
                            v for v in p.props[4:]
                            if isinstance(v, (int, float)))
        repouso[M.normalizar_nome_mixamo(str(obj.props[1]))] = props
    return repouso


def _canais_conectados(objs_r, conns_r):
    """Ordinal da AnimationCurve -> (osso, propriedade, eixo) p/
    curvas que animam um Model na referencia (curva -> CurveNode
    d|X -> Model Lcl Rotation). Curva orfa nao entra: a maioria
    das 315 curvas do exportador nao anima osso nenhum."""
    id2idx = {o.props[0]: i for i, o in enumerate(objs_r) if o.props}
    pais = {}
    for c in conns_r:
        if c.nome == "C" and len(c.props) >= 3:
            pais.setdefault(c.props[1], []).append(
                (c.props[2], str(c.props[3]) if len(c.props) > 3 else ""))
    canais = {}
    for i, obj in enumerate(objs_r):
        if obj.nome != "AnimationCurve" or not obj.props:
            continue
        for pai_id, prop in pais.get(obj.props[0], []):
            if pai_id not in id2idx:
                continue
            for avo_id, prop_avo in pais.get(pai_id, []):
                if avo_id not in id2idx:
                    continue
                avo = objs_r[id2idx[avo_id]]
                if avo.nome == "Model" and len(avo.props) > 1:
                    canais[i] = (
                        M.normalizar_nome_mixamo(str(avo.props[1])),
                        prop_avo, prop.split("|")[-1])
    return canais


def _neutralizar_curva(copia, valor_repouso):
    """AnimationCurve enxertada vira constante: 1 keyframe em t=0
    no repouso do canal. Sem isto ela animaria com o movimento
    do clipe de referencia e esticaria a duracao do reparado."""
    for filho in copia.filhos:
        if filho.nome == "KeyTime" and filho.props:
            filho.props[0] = [0]
        elif filho.nome == "KeyValueFloat" and filho.props:
            atual = filho.props[0]
            primeiro = atual[0] if isinstance(atual, list) and atual \
                else 0.0
            filho.props[0] = [float(valor_repouso)
                              if valor_repouso is not None
                              else float(primeiro)]


def enxertar(truncado, referencia):
    """Retorna (raiz_reparada, relatorio) ou levanta ValueError."""
    objs_t = truncado.buscar("Objects")
    objs_r = referencia.buscar("Objects")
    conns_r = referencia.buscar("Connections")
    if not objs_t or not objs_r or not conns_r:
        raise ValueError("faltam Objects/Connections p/ enxertar")
    objs_t, objs_r = objs_t[0].filhos, objs_r[0].filhos
    if [_chave(o) for o in objs_t] != [_chave(o) for o in objs_r[:len(objs_t)]]:
        raise ValueError(
            "objetos do truncado nao sao prefixo exato da referencia; "
            "enxerto recusado (rebaixar o arquivo integro)")
    if _repouso_modelos(objs_t) != _repouso_modelos(objs_r):
        raise ValueError(
            "repouso dos Model difere da referencia; enxerto recusado")
    faltam = objs_r[len(objs_t):]
    canais = _canais_conectados(objs_r, conns_r[0].filhos)
    repouso = _repouso_modelos(objs_r)
    curvas_conectadas = []
    # Ids novos p/ os objetos enxertados, sem colidir com os que ja tem.
    ids_usados = {o.props[0] for o in objs_t if o.props}
    proximo = max([i for i in ids_usados if isinstance(i, int)],
                  default=0) + 1
    # Mapa id da referencia -> id no reparado, por ordinal.
    id_map = {}
    objetos = list(objs_t)
    for i, obj_r in enumerate(objs_r):
        if i < len(objs_t):
            if obj_r.props and objs_t[i].props:
                id_map[obj_r.props[0]] = objs_t[i].props[0]
        else:
            copia = copy.deepcopy(obj_r)
            if copia.nome == "AnimationCurve":
                valor = None
                if i in canais:
                    osso, propriedade, eixo = canais[i]
                    curvas_conectadas.append(
                        f"{osso} {propriedade} {eixo}")
                    canal = repouso.get(osso, {}).get(propriedade, ())
                    idx = "XYZ".find(eixo)
                    if 0 <= idx < len(canal):
                        valor = canal[idx]
                _neutralizar_curva(copia, valor)
            while proximo in ids_usados:
                proximo += 1
            if copia.props:
                id_map[obj_r.props[0]] = proximo
                copia.props[0] = proximo
                ids_usados.add(proximo)
                proximo += 1
            objetos.append(copia)
    conexoes = M.NoFBX("Connections", [])
    for c in conns_r[0].filhos:
        if c.nome != "C" or len(c.props) < 3:
            continue
        filho, pai = c.props[1], c.props[2]
        if filho not in id_map or pai not in id_map:
            continue  # conexao p/ fora de Objects (ex.: raiz da cena)
        nova = M.NoFBX("C", [c.props[0], id_map[filho], id_map[pai]]
                       + list(c.props[3:]))
        conexoes.filhos.append(nova)
    raiz = M.NoFBX("", [])
    secao = M.NoFBX("Objects", [])
    secao.filhos = objetos
    raiz.filhos = [secao, conexoes]
    relatorio = {
        "objetos_sobreviventes": len(objs_t),
        "objetos_enxertados": len(faltam),
        "tipos_enxertados": sorted({o.nome for o in faltam}),
        "conexoes_enxertadas": len(conexoes.filhos),
        # Curvas enxertadas foram neutralizadas p/ constante no
        # repouso; as conectadas sao a perda real de movimento
        # (canal parado), as demais eram orfas na referencia.
        "curvas_enxertadas_neutralizadas": sum(
            1 for o in faltam if o.nome == "AnimationCurve"),
        "curvas_enxertadas_conectadas": sorted(curvas_conectadas),
    }
    return raiz, relatorio


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("truncado")
    ap.add_argument("referencia", help="FBX Mixamo integro do mesmo "
                                       "personagem/exportador")
    ap.add_argument("--nome", required=True)
    ap.add_argument("--saida", required=True)
    ap.add_argument("--loop", action="store_true")
    ap.add_argument("--segura", action="store_true")
    ap.add_argument("--fps", type=float, default=30.0)
    ap.add_argument("--eps", type=float, default=0.012)
    ap.add_argument("--eps-raiz", type=float, default=0.003)
    ap.add_argument("--achatar-raiz-y", action="store_true")
    ap.add_argument("--sem-yaw-bacia", action="store_true")
    ap.add_argument("--sem-espelho", action="store_true")
    ap.add_argument("--frente", choices=["+z", "-z"], default=None)
    ap.add_argument("--altura-assento", type=float, default=None)
    ap.add_argument("--inverter", action="store_true")
    ap.add_argument("--sem-deslocamento-raiz", action="store_true")
    ap.add_argument("--recortar", nargs=2, type=float, default=None,
                    metavar=("INI", "FIM"))
    ap.add_argument("--somente-ossos", default=None)
    args = ap.parse_args(argv)
    raiz, relatorio = enxertar(ler_fbx_tolerante(args.truncado),
                               M.ler_fbx(args.referencia))
    esq = M.EsqueletoMixamo(raiz)
    resultado = M.converter(
        esq, args.nome, loop=args.loop, segura=args.segura, fps=args.fps,
        eps=args.eps, eps_raiz=args.eps_raiz,
        achatar_raiz_y=args.achatar_raiz_y,
        sem_yaw_bacia=args.sem_yaw_bacia, frente_forcada=args.frente,
        espelhar=not args.sem_espelho, altura_assento=args.altura_assento,
        inverter=args.inverter,
        somente_ossos=(args.somente_ossos.split(",")
                       if args.somente_ossos else None),
        sem_deslocamento_raiz=args.sem_deslocamento_raiz,
        recortar=tuple(args.recortar) if args.recortar else None)
    resultado["meta"]["reparo"] = relatorio
    with open(args.saida, "w", encoding="utf-8") as fh:
        json.dump(resultado, fh, ensure_ascii=False, separators=(",", ":"))
    print(json.dumps(relatorio, ensure_ascii=False))
    print(json.dumps(resultado["meta"]["relatorio"], ensure_ascii=False))
    print(f"{args.nome}: dur={resultado['dur']}s "
          f"quadros={len(resultado['quadros'])} -> {args.saida}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
