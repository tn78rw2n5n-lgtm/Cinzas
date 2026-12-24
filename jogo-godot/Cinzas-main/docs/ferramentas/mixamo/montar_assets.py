#!/usr/bin/env python3
"""Monta assets/animacoes_mixamo.json a partir dos FBX baixados pelo
usuario (fora do repo; licenca Mixamo em docs/mixamo.md secao 1).

Cada clipe declara aqui a adaptacao p/ a situacao do jogo (flags do
conversor + campos que o loader de personagem.gd entende: "boca",
"dedos", "slerp"). Rodar de novo quando chegarem FBX novos:
  python3 montar_assets.py [--pasta ~/workspace/user/files]
Saida: assets/animacoes_mixamo.json (relativo a raiz do projeto).
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mixamo_para_mint as M
import reparar_truncado as R

# nome no jogo -> (arquivo, kwargs do conversor, campos extras, reparo)
# reparo: arquivo de referencia integro p/ enxerto (FBX truncado).
CLIPES = {
    # Janta/conversa sentado: loop de 8,33s ja fechado no Mixamo
    # (raiz primeiro==ultimo). Duas ancoras de assento seguindo a
    # convencao existente sentar_mesa (raiz -0,46) / sentar_sofa
    # (-0,52); pes no chao na variante mesa (tornozelo y 0,09-0,11).
    "sentar_rindo_mesa_mixamo": (
        "Sitting_Laughing.fbx",
        {"loop": True, "altura_assento": 0.53, "eps": 0.02},
        {"boca": "rindo", "dedos": True, "slerp": True}, None),
    "sentar_rindo_sofa_mixamo": (
        "Sitting_Laughing.fbx",
        {"loop": True, "altura_assento": 0.47, "eps": 0.02},
        {"boca": "rindo", "dedos": True, "slerp": True}, None),
    # Corrida de diretor/NPC: ciclo 0,70s, passada 3,16 m (4,51 m/s
    # na duracao original; diretor estica a duracao p/ casar com a
    # velocidade do no). Raiz Y sem achatar: contato do pe no chao
    # medido (tornozelo min y 0,089). Locomoção do player continua
    # procedural (docs/mixamo.md secao 4).
    "correr_mixamo": (
        "Running.fbx", {"loop": True, "eps": 0.02},
        {"dedos": True, "slerp": True}, None),
    # Transicao parado -> andando (2,93s, desloca 1,89 m acelerando;
    # perfil em meta.relatorio.perfil_deslocamento_z_m p/ o diretor
    # mover o no junto). Arquivo chegou truncado: enxerto a partir
    # do Running.fbx integro (ver reparar_truncado.py); rebaixar e
    # reconverter quando der.
    "comecar_andar_mixamo": (
        "Start_Walking.fbx", {"sem_deslocamento_raiz": True, "eps": 0.02},
        {"dedos": True, "slerp": True}, "Running.fbx"),
    # Capitulo futuro: andar com rifle (ciclo 3,37s, 1,22 m/s, tronco
    # e bracos travados na arma, mao esquerda a frente no guarda-mao).
    # Prop/porte e encenacao do diretor (definir_arma_porte).
    "andar_rifle_mixamo": (
        "Walk_With_Rifle.fbx", {"loop": True, "eps": 0.02},
        {"dedos": True, "slerp": True}, None),
    # Micro-cutscene pegar/examinar (10 objetos da casa): mao
    # direita alcanca objeto em prateleira/mesa alta (contato
    # fase 0,30, mao em (0,08, 1,30, 0,60) no espaco do corpo),
    # dedos abrem antes e fecham no contato, traz p/ frente do
    # peito examinando. Arquivo chegou truncado (635/642 objetos,
    # curvas todas presentes): enxerto do Running.fbx.
    "pegar_objeto_mixamo": (
        "Picking_Up_Object.fbx", {"eps": 0.02},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.30, "mao": "pulso_d",
                     "pos": [0.08, 1.30, 0.60]}},
        "Running.fbx"),
    # Pegar objeto baixo (mesa baixa/chao): dobra o tronco, mao
    # direita desce a (0,10, 0,40, 0,37), levanta segurando.
    # Clipe original 9,55s com idle segurando no fim: recorte
    # 0,08-0,58 (4,78s) mantem a acao; contato na fase 0,30 do
    # recorte. Truncado tambem (582/642; as 4 curvas faltantes
    # sao orfas, sem osso — enxerto nao perde movimento).
    "pegar_chao_mixamo": (
        "Picking_Up.fbx",
        {"eps": 0.02, "recortar": (0.08, 0.58)},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.30, "mao": "pulso_d",
                     "pos": [0.10, 0.40, 0.37]}},
        "Running.fbx"),
    # --- segunda leva (2026-12-23, 03:04) ---
    # Beber (cafe na janela): loop fechado de 8,87s — xicara na
    # mao ESQUERDA na altura do peito, gole com cabeca p/ tras na
    # fase ~0,47 (mao_e em (-0,15, 1,68, 0,06)), baixa e espera.
    # Prop da xicara preso ao pulso_e e encenacao do diretor.
    # Truncado so nas Connections (642/642 objetos): enxerto do
    # Opening.fbx integro, sem perda de movimento.
    "beber_cafe_mixamo": (
        "Drinking.fbx", {"loop": True, "eps": 0.02},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.47, "mao": "pulso_e",
                     "pos": [-0.15, 1.68, 0.06]}},
        "Opening.fbx"),
    # Levantar peso/objeto do chao: dobra com giro de tronco, mao
    # direita pega em (0,19, 0,23, 0,42) na fase 0,20, sobe ate o
    # peito (y 1,27 na fase ~0,44), segura e devolve/solta ate
    # ~0,80. Objeto preso a mao direita entre contato e soltura
    # e encenacao do diretor. Truncado so nas Connections.
    "levantar_peso_mixamo": (
        "Lifting.fbx", {"eps": 0.02},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.20, "mao": "pulso_d",
                     "pos": [0.19, 0.23, 0.42]}},
        "Opening.fbx"),
    # Abrir porta/gaveta: unico integro da leva. Mao direita
    # alcanca a macaneta em (-0,04, 1,03, 0,45) e segura na fase
    # ~0,18, mantem a pegada ate ~0,72 (janela p/ o diretor girar
    # a porta/puxar a gaveta sincronizado) e solta. Pes parados:
    # quem se afasta da folha da porta e o no do diretor.
    "abrir_porta_mixamo": (
        "Opening.fbx", {"eps": 0.02},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.18, "mao": "pulso_d",
                     "pos": [-0.04, 1.03, 0.45]}},
        None),
    # Standing NAO e idle: e LEVANTAR de assento baixo (bacia
    # comeca em y 0,39, cabeca 0,83 -> 1,54 em 2,77s). Rende o
    # par levantar/sentar (invertido, segura a pose sentada);
    # idle em pe nao veio nesta leva (cauda de 0,83s e so
    # assentamento, nao ciclo de respiracao). Assento implicito
    # ~0,39m: cadeira baixa/sofa afundado, o diretor posiciona.
    # Truncado com 562/642 objetos, mas as curvas faltantes sao
    # orfas na referencia: sem perda de movimento.
    "levantar_assento_mixamo": (
        "Standing.fbx", {"eps": 0.02},
        {"dedos": True, "slerp": True}, "Opening.fbx"),
    "sentar_assento_mixamo": (
        "Standing.fbx", {"eps": 0.02, "inverter": True,
                         "segura": True},
        {"dedos": True, "slerp": True}, "Opening.fbx"),
    # Virar 180 andando: clipe real de 1,0s (o truncamento
    # enxertava curvas do Opening que esticavam p/ 5,23s; agora
    # neutralizadas, ver reparar_truncado.py). Perda declarada:
    # LeftLeg Y/Z + LeftFoot/LeftToeBase XYZ parados no repouso
    # (tornozelo esquerdo rigido; rebaixar integro corrige).
    # Sem yaw da bacia: quem gira e o no do diretor, seguindo o
    # perfil "giro" (fase -> graus acumulados) exposto em
    # info_animacao; pose final local == inicial, entao caminhar
    # na direcao nova entra sem costura.
    "virar_180_mixamo": (
        "Walking_Turn_180.fbx",
        {"eps": 0.02, "sem_yaw_bacia": True,
         "sem_deslocamento_raiz": True},
        {"dedos": True, "slerp": True, "_giro_do_fbx": True},
        "Opening.fbx"),
    # --- terceira leva (2026-12-23) ---
    # Virar p/ esquerda andando (1,18s, curva de ~36 graus,
    # desloca 1,59m): truncado grave (379/642 objetos) — as
    # curvas das DUAS pernas e de 3 dedos da mao esquerda nao
    # vieram. Clipe inteiro deslizaria com perna rigida, entao
    # entra como overlay tronco/bracos (somente_ossos sem pernas):
    # as pernas continuam na locomocao procedural por baixo e o
    # diretor gira o no pelo perfil "giro" (negativo = esquerda)
    # movendo o no junto (perfil de deslocamento no meta).
    # Provisorio: rebaixar integro devolve as pernas do mocap.
    "virar_esquerda_andando_mixamo": (
        "Walking_Left_Turn.fbx",
        {"eps": 0.02, "sem_yaw_bacia": True,
         "sem_deslocamento_raiz": True,
         "somente_ossos": [
             "bacia", "tronco", "cabeca",
             "ombro_e", "cotovelo_e", "pulso_e",
             "ombro_d", "cotovelo_d", "pulso_d"] + [
             f"{dedo}_{lado}{meio}"
             for lado in ("e", "d")
             for dedo in ("polegar", "indicador", "medio",
                          "anelar", "mindinho")
             for meio in ("", "_meio")]},
        {"dedos": True, "slerp": True, "_giro_do_fbx": True},
        "Opening.fbx"),
    # Sentar em cadeira (2,23s): truncado so nas Connections
    # (642/642 objetos, sem perda). Gira o quadril p/ sentar,
    # recua 0,46m e assenta; assento ancorado em 0,51m (pe no
    # chao medido). Par invertido = levantar da cadeira.
    # Diretor posiciona a cadeira atras (z -0,46 do inicio).
    "sentar_cadeira_mixamo": (
        "Stand_To_Sit.fbx",
        {"eps": 0.02, "segura": True, "altura_assento": 0.51},
        {"dedos": True, "slerp": True}, "Opening.fbx"),
    "levantar_cadeira_mixamo": (
        "Stand_To_Sit.fbx",
        {"eps": 0.02, "inverter": True, "altura_assento": 0.51},
        {"dedos": True, "slerp": True}, "Opening.fbx"),
    # Sentado com arma (capitulo futuro; 4,8s, loop fechado):
    # truncado so nas Connections, sem perda. Tronco inclinado
    # p/ frente, mao direita fixa na arma, mao esquerda mexe
    # nela (contato fase ~0,45). Assento alto ancorado em
    # 0,64m (banco/caixa; pe no chao medido). Prop e porte sao
    # encenacao do diretor, como andar_rifle.
    "sentado_arma_mixamo": (
        "Sitting_Gun_Motion.fbx",
        {"eps": 0.02, "loop": True, "altura_assento": 0.64},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.45, "mao": "pulso_e",
                     "pos": [-0.25, 0.67, 0.23]}},
        "Opening.fbx"),
    # Parar de andar (3,0s): unico integro da leva. Entra em
    # passo, desacelera deslocando 1,15m e termina em pe parado
    # (perfil no meta p/ o diretor mover o no desacelerando).
    "parar_andar_mixamo": (
        "Stop_Walking.fbx",
        {"eps": 0.02, "sem_deslocamento_raiz": True},
        {"dedos": True, "slerp": True}, None),
    # Juntar objetos do chao (5,97s): truncado grave (324/642)
    # — pernas, braco esquerdo inteiro e 3 dedos da mao direita
    # nao vieram. Clipe inteiro afundaria o pe 0,52m (raiz desce
    # 0,61m agachando sem perna p/ dobrar). Entra como overlay
    # bacia/tronco/braco direito sobre a pose agachada procedural
    # (diretor liga "agachado" junto; perna esquerda e braco
    # esquerdo vem da pose base). Queda da raiz amortecida
    # (escala_raiz_y 0,74): com a queda cheia o tornozelo
    # afundava 0,15m mesmo sobre o agachado procedural (QA).
    # Mao direita pega baixo na fase ~0,22, guarda atras do
    # corpo e levanta. Provisorio:
    # rebaixar integro devolve pernas/braco esquerdo do mocap.
    "juntar_objetos_mixamo": (
        "Gathering_Objects.fbx",
        {"eps": 0.02, "escala_raiz_y": 0.74,
         "somente_ossos": [
             "bacia", "tronco", "cabeca",
             "ombro_d", "cotovelo_d", "pulso_d"] + [
             f"{dedo}_d{meio}"
             for dedo in ("polegar", "indicador", "medio",
                          "anelar", "mindinho")
             for meio in ("", "_meio")]},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.22, "mao": "pulso_d",
                     "pos": [0.10, 0.36, 0.32]}},
        "Opening.fbx"),
    # --- quarta leva (2026-12-23) ---
    # Sentado conversando (janta/conversa longa): arquivo INTEGRO,
    # loop fechado de 44,05s (costura maior dif 0,002 rad) — gesto
    # de mao continuo sem repetir a cada poucos segundos. eps
    # maior (0,035 rad = 2 graus) porque o clipe e longo: 297
    # quadros/~418KB contra 416/~586KB no eps padrao. Mesma
    # ancora de assento do sentar_rindo_mesa (0,53m); boca
    # "falando" nova em personagem.gd.
    "sentado_conversando_mesa_mixamo": (
        "Sitting_Talking_2.fbx",
        {"loop": True, "altura_assento": 0.53, "eps": 0.035},
        {"boca": "falando", "dedos": True, "slerp": True}, None),
    # Variante sofa sem duplicar os 297 quadros no JSON: o loader
    # clona o clipe base deslocando a raiz Y (-0,06 = ancora
    # 0,47m, mesma do sentar_rindo_sofa).
    "sentado_conversando_sofa_mixamo": (
        None, {},
        {"_variante_de": "sentado_conversando_mesa_mixamo",
         "_desloc_raiz_y": -0.06}, None),
    # Falando no celular em pe (WhatsApp/ligacao): truncado so
    # nas Connections (642/642 objetos, enxerto sem perda), loop
    # fechado de 38,83s (costura 0,000 rad). Mao direita sobe ao
    # ouvido no comeco (contato fase 0,15, mao em (0,15, 1,48,
    # 0,11) — prop do celular preso ao pulso_d), esquerda
    # gesticula, pes remexem no lugar sem deslocar. eps 0,035
    # como o conversando (307 quadros/~429KB).
    "falando_celular_mixamo": (
        "Talking_On_Phone.fbx",
        {"loop": True, "eps": 0.035},
        {"boca": "falando", "dedos": True, "slerp": True,
         "contato": {"fase": 0.15, "mao": "pulso_d",
                     "pos": [0.15, 1.48, 0.11]}},
        "Opening.fbx"),
    # Levantar objeto com as DUAS maos (caixa/mochila): truncado
    # com 638/642 objetos, curvas todas presentes (enxerto sem
    # perda). 11,5s: dobra e pega baixo com as duas maos (contato
    # fase 0,13, mao_e em (-0,03, 0,28, 0,33); prop entre as
    # maos e encenacao do diretor), carrega, pousa de novo
    # (~fase 0,69) e volta a ficar em pe. Diferente do
    # levantar_peso (uma mao so, 2a leva).
    "levantar_objeto_mixamo": (
        "Lifting_Object.fbx", {"eps": 0.02},
        {"dedos": True, "slerp": True,
         "contato": {"fase": 0.13, "mao": "pulso_e",
                     "pos": [-0.03, 0.28, 0.33]}},
        "Opening.fbx"),
}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--pasta", default=os.path.expanduser(
        "~/workspace/user/files"))
    ap.add_argument("--saida", default=None,
                    help="padrao: assets/animacoes_mixamo.json do projeto")
    args = ap.parse_args(argv)
    if args.saida is None:
        raiz_proj = os.path.abspath(os.path.join(
            os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
        args.saida = os.path.join(raiz_proj, "assets",
                                  "animacoes_mixamo.json")
    clipes = {}
    for nome, (arquivo, kwargs, extras, reparo) in CLIPES.items():
        if arquivo is None:
            # Variante de outro clipe (so desloca a raiz Y): nao
            # duplica quadros no JSON; o loader de personagem.gd
            # resolve clonando a base ja convertida.
            clipes[nome] = {
                "nome": nome,
                "variante_de": extras["_variante_de"],
                "desloc_raiz_y": extras.get("_desloc_raiz_y", 0.0),
                "meta": {"fonte": "Mixamo (FBX), variante de "
                                  + extras["_variante_de"]}}
            print(f"{nome}: variante de {extras['_variante_de']} "
                  f"desloc_raiz_y={clipes[nome]['desloc_raiz_y']}")
            continue
        caminho = os.path.join(args.pasta, arquivo)
        if reparo:
            raiz, relatorio = R.enxertar(
                R.ler_fbx_tolerante(caminho),
                M.ler_fbx(os.path.join(args.pasta, reparo)))
            esq = M.EsqueletoMixamo(raiz)
        else:
            esq = M.EsqueletoMixamo(M.ler_fbx(caminho))
            relatorio = None
        resultado = M.converter(esq, nome, **kwargs)
        if relatorio:
            resultado["meta"]["reparo"] = relatorio
        extras = dict(extras)
        if extras.pop("_giro_do_fbx", False):
            # Perfil de yaw da bacia do clipe cru (antes de tirar
            # o yaw): o diretor gira o no por estes graus na fase.
            import math
            cru = M.converter(esq, nome, eps=0.002)
            giro = []
            for fase in (0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7,
                         0.8, 0.9, 1.0):
                quadro = min(cru["quadros"],
                             key=lambda q: abs(q[0] - fase))
                giro.append([fase, round(math.degrees(
                    quadro[1]["bacia"][1]), 1)])
            extras["giro"] = giro
        resultado.update(extras)
        clipes[nome] = resultado
        rel = resultado["meta"]["relatorio"]
        print(f"{nome}: dur={resultado['dur']}s "
              f"quadros={len(resultado['quadros'])} "
              f"vel_media={rel['velocidade_media_m_s']} m/s "
              f"raiz_y=[{rel['raiz_y_min']},{rel['raiz_y_max']}]")
    pacote = {
        "versao": 1,
        "fonte": "Mixamo (Adobe), convertido p/ rig Mint; "
                 "ver docs/mixamo.md (licenca: uso no jogo, "
                 "sem redistribuir dados crus)",
        "clipes": clipes,
    }
    with open(args.saida, "w", encoding="utf-8") as fh:
        json.dump(pacote, fh, ensure_ascii=False, separators=(",", ":"))
    print(f"{len(clipes)} clipes -> {args.saida} "
          f"({os.path.getsize(args.saida)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
