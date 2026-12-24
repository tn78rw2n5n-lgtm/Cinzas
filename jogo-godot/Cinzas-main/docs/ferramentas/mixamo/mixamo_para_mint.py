#!/usr/bin/env python3
"""Converte animacao Mixamo (FBX binario ou ASCII, sem skin) para o
formato de quadros-chave de scripts/personagem.gd (rig Mint, 35 ossos).

Saida JSON (compativel com _definir_anims/_interpolar_quadros):
  {"nome": str, "dur": float, "loop": bool, "segura": bool,
   "quadros": [[fase 0..1, {osso: [x,y,z] euler rad}, [raiz x,y,z]], ...],
   "meta": {...}}
A integracao (loader em personagem.gd) e proposta em docs/mixamo.md;
este script nao toca em nenhum script do jogo.

Metodo de retarget (sem Blender, so numpy):
  1. Le o FBX (hierarquia Model, PreRotation/Lcl Rotation/Lcl
     Translation, curvas de animacao) e calcula rotacao/posicao
     MUNDIAL de cada osso Mixamo no repouso (T-pose) e em cada frame.
  2. Delta mundial do osso = W(t) * W(repouso)^-1.
  3. Converte o delta do espaco Mixamo p/ o espaco Mint com a matriz C
     (frente -> +Z, cima -> +Y, esquerda -> -X; C e espelho porque a
     convencao do personagem e frente=+Z com esquerdo=-X).
  4. Alinha o repouso: Mint tem bracos AO LADO do corpo (A-pose
     assada), Mixamo tem T-pose. A_osso = arco mais curto da direcao
     de repouso Mint p/ a direcao de repouso Mixamo convertida.
     Rotacao mundial Mint = C*Delta*C^-1 * A_osso. No idle (bracos
     descem da T p/ ao lado) isso da ~zero, como a pose base espera.
  5. Ossos colapsados (Mint nao tem clavicula/pescoco/3 espinhas/
     dedo do pe): tronco = delta mundial de Spine2 (soma as 3
     espinhas), cabeca = Head (inclui Neck), ombro = Arm (inclui
     Shoulder/clavicula), tornozelo = Foot. Local = pai_mundial^-1 *
     mundial, na hierarquia Mint (PAIS de corpo_mint.gd).
  6. Euler YXZ (ordem padrao do Quaternion.from_euler do Godot 4),
     com continuidade entre frames (sem salto de 2pi).
  7. Raiz = deslocamento do Hips escalado pela altura da bacia Mint
     (0,99 m) / altura do Hips no FBX; opcoes p/ achatar Y (escada/
     locomocao, quem sobe e o no do player) e tirar drift de loop.
  8. Reducao de quadros com erro limitado (RDP multivariado): mantem
     frame se o desvio da interpolacao linear passar de --eps rad
     (padrao 0,012) ou --eps-raiz m (padrao 0,003). O personagem
     interpola com Catmull-Rom limitado; o erro real fica da mesma
     ordem. --eps 0 desliga a reducao (30 fps cheio).

Uso:
  python3 mixamo_para_mint.py entrada.fbx --nome caminhar_mixamo \
      --loop --saida caminhar.json
  python3 mixamo_para_mint.py sentar.fbx --nome sentar_sofa_mixamo \
      --segura --saida sentar.json
Flags de calibracao p/ o 1o arquivo real (ver docs/mixamo.md):
  --sem-espelho   nao espelha X (se esquerda/direita sair trocado)
  --frente -z     forca a frente do FBX (padrao: detecta pelo dedo do pe)
"""
import argparse
import json
import math
import re
import struct
import sys
import zlib

import numpy as np

# ---------------------------------------------------------------- rig Mint
# Mesmos nomes/pais de scripts/corpo_mint.gd (NOMES_OSSO + dedos).
NOMES_OSSO = [
    "bacia", "tronco", "cabeca",
    "ombro_e", "cotovelo_e", "pulso_e", "ombro_d", "cotovelo_d", "pulso_d",
    "quadril_e", "joelho_e", "tornozelo_e",
    "quadril_d", "joelho_d", "tornozelo_d",
]
PAIS = [-1, 0, 1, 1, 3, 4, 1, 6, 7, 0, 9, 10, 0, 12, 13]
DEDOS = ["polegar", "indicador", "medio", "anelar", "mindinho"]
for _suf in ("e", "d"):
    for _dedo in DEDOS:
        NOMES_OSSO.append(f"{_dedo}_{_suf}")
        NOMES_OSSO.append(f"{_dedo}_{_suf}_meio")
        _pulso = 5 if _suf == "e" else 8
        PAIS.append(_pulso)
        PAIS.append(len(PAIS) - 1)
INDICE = {n: i for i, n in enumerate(NOMES_OSSO)}
PAI_DE = {NOMES_OSSO[i]: (NOMES_OSSO[PAIS[i]] if PAIS[i] >= 0 else None)
          for i in range(len(NOMES_OSSO))}

# Juntas de repouso (assets/corpo_mint_m.json, modelo.juntas; masculino,
# altura_base 1,90). Feminino tem proporcoes proximas; a direcao de
# repouso e o que importa p/ o alinhamento A, nao o comprimento exato.
JUNTAS_MINT = {
    "bacia": (0.0, 0.99, 0.0), "tronco": (0.0, 1.24, 0.0),
    "cabeca": (0.0, 1.54, 0.01),
    "ombro_e": (-0.205, 1.465, 0.0), "cotovelo_e": (-0.2429, 1.1572, 0.005),
    "pulso_e": (-0.2903, 0.8882, 0.01),
    "ombro_d": (0.205, 1.465, 0.0), "cotovelo_d": (0.2429, 1.1572, 0.005),
    "pulso_d": (0.2903, 0.8882, 0.01),
    "quadril_e": (-0.1, 0.96, 0.0), "joelho_e": (-0.11, 0.5, 0.01),
    "tornozelo_e": (-0.12, 0.09, 0.0),
    "quadril_d": (0.1, 0.96, 0.0), "joelho_d": (0.11, 0.5, 0.01),
    "tornozelo_d": (0.12, 0.09, 0.0),
}
for _suf, _sinal in (("e", -1), ("d", 1)):
    for _i, _dedo in enumerate(DEDOS):
        _x = _sinal * (0.2855 + 0.0072 * _i)
        _z = 0.031 - 0.011 * _i
        JUNTAS_MINT[f"{_dedo}_{_suf}"] = (_x, 0.834, _z)
        JUNTAS_MINT[f"{_dedo}_{_suf}_meio"] = (
            _x + _sinal * 0.0104, 0.7749, _z + 0.0011)

# Direcao de repouso Mint de cada osso (p/ onde o osso "aponta").
# cabeca/tornozelo nao tem junta-filha: cabeca aponta p/ cima,
# tornozelo aponta p/ frente (dedos do pe).
FILHO_MINT = {
    "bacia": "tronco", "tronco": "cabeca",
    "ombro_e": "cotovelo_e", "cotovelo_e": "pulso_e",
    "pulso_e": "medio_e",
    "ombro_d": "cotovelo_d", "cotovelo_d": "pulso_d",
    "pulso_d": "medio_d",
    "quadril_e": "joelho_e", "joelho_e": "tornozelo_e",
    "quadril_d": "joelho_d", "joelho_d": "tornozelo_d",
}
for _suf in ("e", "d"):
    for _dedo in DEDOS:
        FILHO_MINT[f"{_dedo}_{_suf}"] = f"{_dedo}_{_suf}_meio"


def direcao_repouso_mint(osso):
    if osso == "cabeca":
        return np.array([0.0, 1.0, 0.0])
    if osso.startswith("tornozelo"):
        # Tornozelo (y 0,09) -> ponta do pe (y ~0,03, z ~+0,17):
        # direcao inclinada p/ baixo, como o Foot->ToeBase do Mixamo.
        # Com +Z puro, todo clipe ganhava pitch constante de ~0,35 rad.
        d = np.array([0.0, -0.06, 0.17])
        return d / np.linalg.norm(d)
    if osso.endswith("_meio"):
        base = osso[:-5]
        d = (np.array(JUNTAS_MINT[osso]) - np.array(JUNTAS_MINT[base]))
        return d / np.linalg.norm(d)
    d = (np.array(JUNTAS_MINT[FILHO_MINT[osso]])
         - np.array(JUNTAS_MINT[osso]))
    return d / np.linalg.norm(d)


# ------------------------------------------------------- mapa Mixamo->Mint
# Fonte = osso Mixamo cujo DELTA MUNDIAL vira o osso Mint (colapso
# documentado em docs/mixamo.md). Filho = p/ direcao de repouso.
MAPA = {
    "bacia": ("Hips", "Spine"),
    "tronco": ("Spine2", "Neck"),
    "cabeca": ("Head", "HeadTop_End"),
    "ombro_e": ("LeftArm", "LeftForeArm"),
    "cotovelo_e": ("LeftForeArm", "LeftHand"),
    "pulso_e": ("LeftHand", "LeftHandMiddle1"),
    "ombro_d": ("RightArm", "RightForeArm"),
    "cotovelo_d": ("RightForeArm", "RightHand"),
    "pulso_d": ("RightHand", "RightHandMiddle1"),
    "quadril_e": ("LeftUpLeg", "LeftLeg"),
    "joelho_e": ("LeftLeg", "LeftFoot"),
    "tornozelo_e": ("LeftFoot", "LeftToeBase"),
    "quadril_d": ("RightUpLeg", "RightLeg"),
    "joelho_d": ("RightLeg", "RightFoot"),
    "tornozelo_d": ("RightFoot", "RightToeBase"),
}
_DEDO_MIXAMO = {"polegar": "Thumb", "indicador": "Index", "medio": "Middle",
                "anelar": "Ring", "mindinho": "Pinky"}
for _suf, _lado in (("e", "Left"), ("d", "Right")):
    for _dedo, _mix in _DEDO_MIXAMO.items():
        MAPA[f"{_dedo}_{_suf}"] = (f"{_lado}Hand{_mix}1",
                                   f"{_lado}Hand{_mix}2")
        # meio = delta mundial do segmento 2 (inclui o 1); o segmento
        # 3 (ponta) nao tem osso Mint e e descartado (ver docs).
        MAPA[f"{_dedo}_{_suf}_meio"] = (f"{_lado}Hand{_mix}2",
                                        f"{_lado}Hand{_mix}3")


def normalizar_nome_mixamo(nome):
    """'mixamorig:LeftArm' / 'mixamorigLeftArm' / 'LeftArm' -> 'LeftArm'."""
    nome = nome.split("\x00")[0]
    nome = re.sub(r"^.*[:|]", "", nome)
    nome = re.sub(r"^mixamorig_?", "", nome, flags=re.IGNORECASE)
    return nome.strip()


# ------------------------------------------------------------------ matrizes
def rot_x(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], float)


def rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], float)


def rot_z(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], float)


_ROT = {"X": rot_x, "Y": rot_y, "Z": rot_z}


def euler_para_matriz(euler_rad, ordem="XYZ"):
    """R = R[ordem[2]] * R[ordem[1]] * R[ordem[0]] (extrinseco reverso,
    convencao usual de ordem de rotacao FBX/XYZ)."""
    m = np.eye(3)
    for eixo in ordem:
        m = _ROT[eixo](euler_rad["XYZ".index(eixo)]) @ m
    return m


def matriz_para_euler_yxz(m):
    """Inverso de R = Ry * Rx * Rz (Godot Quaternion.from_euler)."""
    sx = max(-1.0, min(1.0, -m[1, 2]))
    x = math.asin(sx)
    if abs(math.cos(x)) > 1e-6:
        y = math.atan2(m[0, 2], m[2, 2])
        z = math.atan2(m[1, 0], m[1, 1])
    else:  # gimbal: z = 0
        y = math.atan2(-m[2, 0], m[0, 0])
        z = 0.0
    return np.array([x, y, z])


def arco_mais_curto(de, para):
    """Rotacao que leva o vetor unitario `de` ao vetor unitario `para`."""
    de = de / np.linalg.norm(de)
    para = para / np.linalg.norm(para)
    v = np.cross(de, para)
    c = float(np.dot(de, para))
    if np.linalg.norm(v) < 1e-9:
        if c > 0:
            return np.eye(3)
        eixo = np.array([1.0, 0, 0]) if abs(de[0]) < 0.9 \
            else np.array([0.0, 1.0, 0])
        eixo = eixo - de * np.dot(eixo, de)
        eixo /= np.linalg.norm(eixo)
        return 2 * np.outer(eixo, eixo) - np.eye(3) \
            + 2 * np.outer(np.cross(eixo, de), de) * 0  # 180 graus
    vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + vx + vx @ vx * (1.0 / (1.0 + c))


def euler_continuo(euler, anterior):
    """Escolhe a representacao equivalente (YXZ) mais perto da anterior
    p/ nao saltar 2pi nem trocar de ramo entre frames. No 1o frame
    escolhe o ramo de menor norma (perto do repouso): o ramo
    alternativo (ex.: joelho sentado 1,2/2,97/3,13) e a mesma
    rotacao, mas o crossfade do personagem interpola euler e a
    perna girava ~3 rad na entrada do clipe (calibracao 2026-12-23
    com Sitting_Laughing real)."""
    x, y, z = euler
    candidatos = [np.array([x, y, z]),
                  np.array([math.pi - x, y + math.pi, z + math.pi])]
    if anterior is None:
        normalizados = [
            (cand + math.pi) % (2 * math.pi) - math.pi
            for cand in candidatos]
        return min(normalizados, key=lambda c: float(np.linalg.norm(c)))
    # Continuidade pura, mesmo que perto do gimbal do YXZ
    # (x ~ +-pi/2: quadril sentado, cotovelo flexionado) y/z
    # enrolem em sentidos opostos ate varios rad: a rotacao esta
    # certa e o caminho entre quadros e suave. Quem interpreta
    # esses clipes e o slerp de quaternion do personagem (flag
    # "slerp" no JSON); interpolar esse euler em linha reta
    # torceria o membro (medido: joelho desvia 0,11 m no snap).
    melhor = None
    for cand in candidatos:
        ajustado = cand + 2 * math.pi * np.round((anterior - cand)
                                                  / (2 * math.pi))
        dist = float(np.linalg.norm(ajustado - anterior))
        if melhor is None or dist < melhor[0]:
            melhor = (dist, ajustado)
    return melhor[1]


# ------------------------------------------------------------------ FBX
class NoFBX:
    __slots__ = ("nome", "props", "filhos")

    def __init__(self, nome, props):
        self.nome = nome
        self.props = props
        self.filhos = []

    def buscar(self, nome):
        return [f for f in self.filhos if f.nome == nome]


def _ler_props_binario(dados, pos, fim):
    props = []
    while pos < fim:
        tipo = chr(dados[pos])
        pos += 1
        if tipo == "Y":
            props.append(struct.unpack_from("<h", dados, pos)[0]); pos += 2
        elif tipo == "C":
            props.append(bool(dados[pos])); pos += 1
        elif tipo == "I":
            props.append(struct.unpack_from("<i", dados, pos)[0]); pos += 4
        elif tipo == "F":
            props.append(struct.unpack_from("<f", dados, pos)[0]); pos += 4
        elif tipo == "D":
            props.append(struct.unpack_from("<d", dados, pos)[0]); pos += 8
        elif tipo == "L":
            props.append(struct.unpack_from("<q", dados, pos)[0]); pos += 8
        elif tipo in ("R", "S"):
            n = struct.unpack_from("<I", dados, pos)[0]; pos += 4
            bruto = dados[pos:pos + n]; pos += n
            props.append(bruto.decode("utf-8", "replace")
                         if tipo == "S" else bruto)
        elif tipo in "fdlib":
            n, cod, comp = struct.unpack_from("<III", dados, pos); pos += 12
            bruto = dados[pos:pos + comp]; pos += comp
            if cod == 1:
                bruto = zlib.decompress(bruto)
            fmt = {"f": "f", "d": "d", "l": "q", "i": "i", "b": "b"}[tipo]
            tam = struct.calcsize(fmt)
            props.append(list(struct.unpack(f"<{n}{fmt}",
                                            bruto[:n * tam])))
        else:
            raise ValueError(f"tipo de propriedade FBX desconhecido: {tipo!r}")
    return props


def _ler_no_binario(dados, pos, versao):
    if versao >= 7500:
        fim, nprops, tam_props = struct.unpack_from("<QQQ", dados, pos)
        cab = 25
    else:
        fim, nprops, tam_props = struct.unpack_from("<III", dados, pos)
        cab = 13
    if fim == 0:
        return None, pos + cab
    if fim > len(dados):
        raise ValueError(
            f"FBX truncado: no em {pos} termina em {fim}, arquivo tem "
            f"{len(dados)} bytes (download incompleto? ver "
            f"reparar_truncado.py)")
    tam_nome = dados[pos + cab - 1]
    nome = dados[pos + cab:pos + cab + tam_nome].decode("utf-8", "replace")
    inicio_props = pos + cab + tam_nome
    if inicio_props + tam_props > fim:
        raise ValueError(f"FBX truncado/corrompido: propriedades do no "
                         f"{nome!r} passam do fim do no")
    # Geometria/skin nao entra no retarget: pular os arrays grandes
    # (vertices/normais/UV/indices/pesos) corta parse e memoria nos
    # FBX "With Skin" do Mixamo sem mudar hierarquia nem curvas.
    if nome in ("Vertices", "Normals", "UV", "PolygonVertexIndex",
                "Edges", "Weights", "Indexes", "NormalsW",
                "Binormals", "Tangents", "VertexColor"):
        props = []
    else:
        props = _ler_props_binario(dados, inicio_props,
                                   inicio_props + tam_props)
    no = NoFBX(nome, props)
    p = inicio_props + tam_props
    sentinela = 25 if versao >= 7500 else 13
    while p < fim - sentinela:
        filho, p2 = _ler_no_binario(dados, p, versao)
        if filho is None:
            p = p2
            break
        no.filhos.append(filho)
        p = p2
    return no, fim


def ler_fbx_binario(dados):
    versao = struct.unpack_from("<I", dados, 23)[0]
    raiz = NoFBX("", [])
    pos = 27
    while pos < len(dados) - 13:
        no, pos2 = _ler_no_binario(dados, pos, versao)
        if no is None:
            break
        raiz.filhos.append(no)
        pos = pos2
    return raiz


_TOKEN_ASCII = re.compile(
    r'"([^"]*)"|([{}:,])|([^\s{}:,"]+)')


def ler_fbx_ascii(texto):
    tokens = []
    for m in _TOKEN_ASCII.finditer(texto):
        if m.group(1) is not None:
            tokens.append(("str", m.group(1)))
        elif m.group(2):
            tokens.append((m.group(2), m.group(2)))
        else:
            tokens.append(("pal", m.group(3)))
    pos = [0]

    def espiar():
        return tokens[pos[0]] if pos[0] < len(tokens) else (None, None)

    def numero(s):
        try:
            return int(s)
        except ValueError:
            try:
                return float(s)
            except ValueError:
                return s

    def ler_no():
        tipo, nome = tokens[pos[0]]
        pos[0] += 1
        if espiar()[0] != ":":
            return None
        pos[0] += 1
        props = []
        while espiar()[0] not in ("{", "}", None):
            t, v = tokens[pos[0]]
            pos[0] += 1
            if t == ",":
                continue
            if t == "pal" and espiar()[0] == ":":
                pos[0] -= 1  # proximo no sem chaves do pai
                break
            props.append(v if t == "str" else numero(v))
        no = NoFBX(nome, props)
        if espiar()[0] == "{":
            pos[0] += 1
            while espiar()[0] not in ("}", None):
                filho = ler_no()
                if filho is not None:
                    no.filhos.append(filho)
                else:
                    pos[0] += 1
            pos[0] += 1
        return no

    raiz = NoFBX("", [])
    while pos[0] < len(tokens):
        if espiar()[0] == "pal" and pos[0] + 1 < len(tokens) \
                and tokens[pos[0] + 1][0] == ":":
            no = ler_no()
            if no is not None:
                raiz.filhos.append(no)
        else:
            pos[0] += 1
    # Arrays ASCII vem como filhos "a:" com os valores nas props.
    def achatar(no):
        for f in no.filhos:
            achatar(f)
            if f.nome == "a":
                no.props = [float(v) if isinstance(v, (int, float))
                            else v for v in f.props]
        no.filhos = [f for f in no.filhos if f.nome != "a"]
    achatar(raiz)
    return raiz


def ler_fbx(caminho):
    with open(caminho, "rb") as fh:
        dados = fh.read()
    if dados.startswith(b"Kaydara FBX Binary"):
        return ler_fbx_binario(dados)
    return ler_fbx_ascii(dados.decode("utf-8", "replace"))


TEMPO_FBX = 46186158000  # ticks por segundo
ORDENS_EULER = ["XYZ", "XZY", "YZX", "YXZ", "ZXY", "ZYX"]


class EsqueletoMixamo:
    """Hierarquia + curvas; avalia rotacao/posicao mundial por tempo."""

    def __init__(self, raiz_fbx):
        self.modelos = {}       # nome normalizado -> dict
        self.por_id = {}
        # Cache FK por (modelo, tempo): converter pede os 35 ossos
        # por frame e cada mundial() refazia a cadeia inteira ate a
        # raiz (clipe de conversa de ~30s levava minutos). Com o
        # cache, cada elo e avaliado 1x por frame amostrado.
        self._cache_local = {}
        self._cache_mundial = {}
        objetos = raiz_fbx.buscar("Objects")
        if not objetos:
            raise ValueError("FBX sem secao Objects")
        curvas = {}             # id -> (tempos, valores)
        nos_curva = {}          # id -> {eixo: (tempos, valores)}
        for obj in objetos[0].filhos:
            if obj.nome == "Model" and len(obj.props) >= 2:
                nome = normalizar_nome_mixamo(str(obj.props[1]))
                modelo = {"nome": nome, "id": obj.props[0], "pai": None,
                          "translacao": np.zeros(3), "rotacao": np.zeros(3),
                          "pre_rotacao": np.zeros(3),
                          "pos_rotacao": np.zeros(3), "ordem": "XYZ",
                          "curvas": {}}
                for filho in obj.filhos:
                    if filho.nome == "Properties70":
                        for p in filho.filhos:
                            if p.nome != "P" or len(p.props) < 4:
                                continue
                            chave = str(p.props[0])
                            valores = [float(v) for v in p.props[4:7]
                                       if isinstance(v, (int, float))]
                            if chave == "Lcl Translation" and len(valores) == 3:
                                modelo["translacao"] = np.array(valores)
                            elif chave == "Lcl Rotation" and len(valores) == 3:
                                modelo["rotacao"] = np.radians(valores)
                            elif chave == "PreRotation" and len(valores) == 3:
                                modelo["pre_rotacao"] = np.radians(valores)
                            elif chave == "PostRotation" and len(valores) == 3:
                                modelo["pos_rotacao"] = np.radians(valores)
                            elif chave == "RotationOrder" and valores:
                                idx = int(valores[0])
                                if 0 <= idx < len(ORDENS_EULER):
                                    modelo["ordem"] = ORDENS_EULER[idx]
                # Nome repetido (ex.: armature + osso): fica o que tem
                # pai/curva depois; por ora guarda todos por id.
                self.por_id[obj.props[0]] = modelo
                if nome not in self.modelos:
                    self.modelos[nome] = modelo
            elif obj.nome == "AnimationCurve" and obj.props:
                tempos, valores = [], []
                for filho in obj.filhos:
                    if filho.nome in ("KeyTime", "KeyValueFloat") \
                            and filho.props:
                        bruto = filho.props[0] \
                            if isinstance(filho.props[0], list) \
                            else filho.props
                        if filho.nome == "KeyTime":
                            tempos = [float(t) / TEMPO_FBX for t in bruto]
                        else:
                            valores = [float(v) for v in bruto]
                # Arrays numpy: _valor_curva usa searchsorted, que
                # reconvertia a lista inteira a cada chamada (clipe
                # de conversa com 1.300 chaves levava ~2 min).
                curvas[obj.props[0]] = (np.array(tempos),
                                        np.array(valores))
            elif obj.nome == "AnimationCurveNode" and obj.props:
                nos_curva[obj.props[0]] = {}
        conexoes = raiz_fbx.buscar("Connections")
        if conexoes:
            for c in conexoes[0].filhos:
                if c.nome != "C" or len(c.props) < 3:
                    continue
                tipo = str(c.props[0])
                filho_id, pai_id = c.props[1], c.props[2]
                if tipo == "OO" and filho_id in self.por_id \
                        and pai_id in self.por_id:
                    self.por_id[filho_id]["pai"] = self.por_id[pai_id]
                elif tipo == "OP" and len(c.props) >= 4:
                    prop = str(c.props[3])
                    if filho_id in curvas and pai_id in nos_curva:
                        eixo = prop.split("|")[-1]
                        nos_curva[pai_id][eixo] = curvas[filho_id]
                    elif filho_id in nos_curva and pai_id in self.por_id:
                        self.por_id[pai_id]["curvas"][prop] = \
                            nos_curva[filho_id]
        # Se um nome ficou com o modelo errado (sem pai e sem curvas,
        # ex. no da armature), troca pelo homonimo com hierarquia.
        for modelo in self.por_id.values():
            atual = self.modelos.get(modelo["nome"])
            if atual is not modelo and atual is not None \
                    and atual["pai"] is None and not atual["curvas"] \
                    and (modelo["pai"] is not None or modelo["curvas"]):
                self.modelos[modelo["nome"]] = modelo
        extremos = [(float(eixo[0].min()), float(eixo[0].max()))
                    for m in self.modelos.values()
                    for prop in m["curvas"].values()
                    for eixo in prop.values() if len(eixo[0])]
        if not extremos:
            raise ValueError("FBX sem curvas de animacao (baixou sem "
                             "animacao? confira o download no Mixamo)")
        self.t0 = min(e[0] for e in extremos)
        self.t1 = max(e[1] for e in extremos)

    def _valor_curva(self, curva, t, padrao):
        tempos, valores = curva
        if len(tempos) == 0:
            return padrao
        if t <= tempos[0]:
            return valores[0]
        if t >= tempos[-1]:
            return valores[-1]
        i = int(np.searchsorted(tempos, t)) - 1
        span = tempos[i + 1] - tempos[i]
        k = 0.0 if span <= 0 else (t - tempos[i]) / span
        return valores[i] * (1 - k) + valores[i + 1] * k

    def _local(self, modelo, t):
        """(rotacao local 3x3, translacao local) no tempo t (None=repouso)."""
        chave = (id(modelo), t)
        if chave in self._cache_local:
            return self._cache_local[chave]
        resultado = self._local_sem_cache(modelo, t)
        self._cache_local[chave] = resultado
        return resultado

    def _local_sem_cache(self, modelo, t):
        translacao = modelo["translacao"].astype(float).copy()
        rotacao = modelo["rotacao"].astype(float).copy()
        if t is not None:
            for prop, destino, escala in (
                    ("Lcl Translation", translacao, 1.0),
                    ("Lcl Rotation", rotacao, math.pi / 180.0)):
                eixos = modelo["curvas"].get(prop, {})
                for i, eixo in enumerate("XYZ"):
                    if eixo in eixos:
                        destino[i] = self._valor_curva(
                            eixos[eixo], t, destino[i] / escala) * escala
        r = euler_para_matriz(modelo["pre_rotacao"], modelo["ordem"]) \
            @ euler_para_matriz(rotacao, modelo["ordem"])
        if np.any(modelo["pos_rotacao"]):
            r = r @ euler_para_matriz(modelo["pos_rotacao"],
                                      modelo["ordem"]).T
        return r, translacao

    def mundial(self, nome, t):
        """(rotacao mundial, posicao mundial) do osso Mixamo `nome`."""
        modelo = self.modelos.get(nome)
        if modelo is None:
            raise KeyError(f"osso Mixamo ausente no FBX: {nome}")
        return self._mundial_modelo(modelo, t)

    def _mundial_modelo(self, modelo, t):
        chave = (id(modelo), t)
        if chave in self._cache_mundial:
            return self._cache_mundial[chave]
        r_local, t_local = self._local(modelo, t)
        pai = modelo["pai"]
        if pai is None:
            resultado = (r_local, t_local.copy())
        else:
            rot_pai, pos_pai = self._mundial_modelo(pai, t)
            resultado = (rot_pai @ r_local,
                         pos_pai + rot_pai @ t_local)
        self._cache_mundial[chave] = resultado
        return resultado


# ------------------------------------------------------------------ retarget
def matriz_conversao(esq, frente_forcada=None, espelhar=True):
    """C: espaco Mixamo -> espaco Mint (frente +Z, cima +Y, esq -X)."""
    cima = np.array([0.0, 1.0, 0.0])
    if frente_forcada == "-z":
        frente = np.array([0.0, 0.0, -1.0])
    elif frente_forcada == "+z":
        frente = np.array([0.0, 0.0, 1.0])
    else:
        # Dedo do pe aponta p/ frente no repouso.
        _, pos_pe = esq.mundial("LeftFoot", None)
        _, pos_dedo = esq.mundial("LeftToeBase", None)
        frente = pos_dedo - pos_pe
        frente[1] = 0.0
        if np.linalg.norm(frente) < 1e-6:
            frente = np.array([0.0, 0.0, 1.0])
        frente = frente / np.linalg.norm(frente)
    esquerda = np.cross(cima, frente)  # triade anatomica (esq, cima, frente)
    fonte = np.column_stack([esquerda, cima, frente])
    alvo_esq = np.array([-1.0, 0, 0]) if espelhar else np.array([1.0, 0, 0])
    alvo = np.column_stack([alvo_esq, cima, np.array([0.0, 0, 1.0])])
    return alvo @ np.linalg.inv(fonte)


def converter(esq, nome, loop=False, segura=False, fps=30.0,
              eps=0.012, eps_raiz=0.003, achatar_raiz_y=False,
              sem_yaw_bacia=False, frente_forcada=None, espelhar=True,
              altura_assento=None, inverter=False, somente_ossos=None,
              sem_deslocamento_raiz=False, recortar=None,
              escala_raiz_y=1.0):
    """Retorna o dict JSON no formato de personagem.gd + relatorio."""
    faltando = [fonte for fonte, _ in MAPA.values()
                if fonte not in esq.modelos]
    nucleo = [f for o, (f, _) in MAPA.items() if INDICE[o] < 15]
    faltando_nucleo = [f for f in nucleo if f not in esq.modelos]
    if faltando_nucleo:
        raise ValueError(f"ossos essenciais ausentes no FBX: "
                         f"{sorted(set(faltando_nucleo))}")
    c = matriz_conversao(esq, frente_forcada, espelhar)
    c_inv = np.linalg.inv(c)

    # Repouso: rotacao/posicao mundial de cada fonte + alinhamento A.
    repouso = {}
    alinhamento = {}
    for osso, (fonte, filho) in MAPA.items():
        if fonte not in esq.modelos:
            continue
        rot_rep, pos_rep = esq.mundial(fonte, None)
        repouso[osso] = (rot_rep, pos_rep)
        if filho in esq.modelos:
            _, pos_filho = esq.mundial(filho, None)
            dir_mix = c @ (pos_filho - pos_rep)
        else:
            dir_mix = c @ (rot_rep @ np.array([0.0, 1.0, 0.0]))
        if np.linalg.norm(dir_mix) < 1e-9:
            alinhamento[osso] = np.eye(3)
        else:
            alinhamento[osso] = arco_mais_curto(
                direcao_repouso_mint(osso), dir_mix / np.linalg.norm(dir_mix))

    _, pos_hips_rep = esq.mundial("Hips", None)
    altura_hips = abs(pos_hips_rep[1])
    if altura_hips < 1e-6:
        raise ValueError("Hips do FBX com altura de repouso ~0")
    escala_raiz = JUNTAS_MINT["bacia"][1] / altura_hips

    dur_total = max(esq.t1 - esq.t0, 1.0 / fps)
    # Recorte (fracoes 0..1): clipe longo com acao no comeco e
    # idle segurando no fim (Picking_Up: 9,55s, acao ate ~5,7s)
    # entra so com o trecho util p/ micro-cutscene.
    ini, fim = recortar if recortar else (0.0, 1.0)
    if not (0.0 <= ini < fim <= 1.0):
        raise ValueError(f"recortar invalido: {recortar}")
    dur = dur_total * (fim - ini)
    n_frames = max(2, int(round(dur * fps)) + 1)
    tempos = [esq.t0 + dur_total * (ini + (fim - ini) * i
                                    / (n_frames - 1))
              for i in range(n_frames)]

    quadros_brutos = []
    anterior = {}
    for t in tempos:
        mundial_mint = {}
        for osso in NOMES_OSSO:
            if osso not in repouso:
                continue
            fonte = MAPA[osso][0]
            rot_t, _ = esq.mundial(fonte, t)
            delta = rot_t @ repouso[osso][0].T
            mundial_mint[osso] = c @ delta @ c_inv @ alinhamento[osso]
        pose = {}
        for osso in NOMES_OSSO:
            if osso not in mundial_mint:
                continue
            pai = PAI_DE[osso]
            if pai is not None and pai in mundial_mint:
                local = mundial_mint[pai].T @ mundial_mint[osso]
            else:
                local = mundial_mint[osso]
            if osso == "bacia" and sem_yaw_bacia:
                # Tira o yaw (giro em Y) da bacia: quem gira e o no.
                euler = matriz_para_euler_yxz(local)
                euler[1] = 0.0
                local = rot_x(euler[0]) @ rot_z(euler[2])
            euler = euler_continuo(matriz_para_euler_yxz(local),
                                   anterior.get(osso))
            anterior[osso] = euler
            pose[osso] = euler
        _, pos_hips = esq.mundial("Hips", t)
        raiz = c @ (pos_hips - pos_hips_rep) * escala_raiz
        quadros_brutos.append((pose, raiz))

    # Ajustes de raiz.
    raizes = np.array([q[1] for q in quadros_brutos])
    if achatar_raiz_y:
        raizes[:, 1] -= raizes[:, 1].mean()
    if escala_raiz_y != 1.0:
        # Amortece a queda da raiz (ex.: agachar sem as pernas
        # do clipe, sobre pose agachada procedural: queda cheia
        # afundava o pe; ver juntar_objetos em montar_assets.py).
        raizes[:, 1] *= escala_raiz_y
    # Deslocamento horizontal bruto (antes de tirar drift): e a
    # velocidade que o diretor precisa casar movendo o no.
    desloc_xz = float(np.linalg.norm(raizes[-1, [0, 2]]
                                     - raizes[0, [0, 2]]))
    perfil_z = [round(float(raizes[min(len(raizes) - 1,
                                        int(round(f * (len(raizes) - 1)))) ,
                                    2] - raizes[0, 2]), 3)
                for f in (0.0, 0.25, 0.5, 0.75, 1.0)]
    if loop or sem_deslocamento_raiz:
        # Remove drift linear horizontal p/ o loop nao andar sozinho
        # (mantem o balanco lateral/frente-tras dentro do ciclo).
        # sem_deslocamento_raiz faz o mesmo sem virar loop: transicao
        # tipo comecar a andar, quem desloca e o no do diretor.
        for eixo in (0, 2):
            drift = raizes[-1, eixo] - raizes[0, eixo]
            raizes[:, eixo] -= drift * np.linspace(0, 1, len(raizes))
    if altura_assento is not None:
        # Reancora o fim (pose segurada) p/ a bacia cair na altura do
        # assento: raiz_y_final = altura_assento - bacia_y_repouso.
        alvo = altura_assento - JUNTAS_MINT["bacia"][1]
        raizes[:, 1] += alvo - raizes[-1, 1]
    for i, (pose, _) in enumerate(quadros_brutos):
        quadros_brutos[i] = (pose, raizes[i])

    if inverter:
        # Sentar -> levantar, deitar -> levantar: mesmo clipe ao
        # contrario (a raiz acompanha; altura_assento ancora o inicio).
        quadros_brutos = quadros_brutos[::-1]
    if somente_ossos:
        # Mascara de ossos (ex.: conversa so tronco/braco/cabeca; as
        # pernas continuam procedurais). personagem.gd ja mistura
        # pose parcial com a pose base.
        permitidos = set(somente_ossos)
        quadros_brutos = [({o: e for o, e in pose.items()
                            if o in permitidos}, raiz)
                          for pose, raiz in quadros_brutos]
    indices = _reduzir(quadros_brutos, eps, eps_raiz)
    quadros = []
    for i in indices:
        pose, raiz = quadros_brutos[i]
        fase = i / (n_frames - 1)
        quadros.append([round(fase, 6),
                        {osso: [round(float(v), 5) for v in pose[osso]]
                         for osso in NOMES_OSSO if osso in pose},
                        [round(float(v), 5) for v in raiz]])
    if loop:
        # personagem.gd espera o ultimo quadro = primeiro (fase 1.0).
        quadros[-1] = [1.0, dict(quadros[0][1]), list(quadros[0][2])]
    relatorio = {
        "frames_amostrados": n_frames,
        "quadros_saida": len(quadros),
        "ossos_ausentes": sorted(set(faltando)),
        "escala_raiz": round(float(escala_raiz), 5),
        "altura_hips_fbx": round(float(altura_hips), 3),
        "raiz_y_min": round(float(raizes[:, 1].min()), 3),
        "raiz_y_max": round(float(raizes[:, 1].max()), 3),
        "deslocamento_raiz_xz_m": round(desloc_xz, 3),
        "velocidade_media_m_s": round(desloc_xz / dur, 3),
        "perfil_deslocamento_z_m": perfil_z,
    }
    return {"nome": nome, "dur": round(dur, 4), "loop": bool(loop),
            "segura": bool(segura), "quadros": quadros,
            "meta": {"fonte": "Mixamo (FBX)",
                     "rig_destino": "Mint 35 ossos",
                     "relatorio": relatorio}}


def _euler_yxz_para_quat(euler):
    """Euler YXZ (rad, [...,3]) -> quaternion (w,x,y,z), q=qy*qx*qz."""
    cx, sx = np.cos(euler[..., 0] / 2), np.sin(euler[..., 0] / 2)
    cy, sy = np.cos(euler[..., 1] / 2), np.sin(euler[..., 1] / 2)
    cz, sz = np.cos(euler[..., 2] / 2), np.sin(euler[..., 2] / 2)
    return np.stack([
        cy * cx * cz + sy * sx * sz,
        cy * sx * cz + sy * cx * sz,
        sy * cx * cz - cy * sx * sz,
        cy * cx * sz - sy * sx * cz], axis=-1)


def _reduzir(quadros, eps, eps_raiz):
    """RDP com erro de ROTACAO: mantem indices cuja remocao desviaria
    a interpolacao (slerp, como o personagem toca clipe Mixamo) alem
    de eps rad em algum osso, ou eps_raiz m na raiz. Medir em euler
    inflava a contagem perto do gimbal (y/z enrolados contam como
    desvio mesmo com a rotacao parada)."""
    n = len(quadros)
    if eps <= 0 or n <= 2:
        return list(range(n))
    ossos = list(quadros[0][0].keys())
    euler = np.array([[quadros[i][0][o] for o in ossos]
                      for i in range(n)], float)          # n,ossos,3
    quats = _euler_yxz_para_quat(euler)                    # n,ossos,4
    raizes = np.array([q[1] for q in quadros], float)
    manter = {0, n - 1}
    pilha = [(0, n - 1)]
    while pilha:
        a, b = pilha.pop()
        if b - a < 2:
            continue
        ks = np.linspace(0, 1, b - a + 1)[1:-1]            # m
        qa, qb = quats[a], quats[b]                        # ossos,4
        dot_ab = np.clip(np.abs(np.sum(qa * qb, axis=1)), 0, 1)
        theta = np.arccos(dot_ab)                          # ossos
        sinal = np.where(np.sum(qa * qb, axis=1) < 0, -1.0, 1.0)
        qb = qb * sinal[:, None]
        sin_theta = np.sin(theta)
        # slerp p/ cada k: interp[m,osso,4]
        with np.errstate(divide="ignore", invalid="ignore"):
            wa = np.where(sin_theta > 1e-6,
                          np.sin((1 - ks)[:, None] * theta)
                          / np.maximum(sin_theta, 1e-9),
                          1 - ks[:, None])
            wb = np.where(sin_theta > 1e-6,
                          np.sin(ks[:, None] * theta)
                          / np.maximum(sin_theta, 1e-9),
                          ks[:, None])
        interp = wa[:, :, None] * qa + wb[:, :, None] * qb
        interp /= np.linalg.norm(interp, axis=2, keepdims=True)
        dot = np.clip(np.abs(np.sum(interp * quats[a + 1:b], axis=2)),
                      0, 1)
        erro_rot = 2 * np.arccos(dot) / eps                # m,ossos
        raiz_interp = raizes[a] * (1 - ks)[:, None] \
            + raizes[b] * ks[:, None]
        erro_raiz = np.abs(raizes[a + 1:b] - raiz_interp) / eps_raiz
        desvio = np.maximum(erro_rot.max(axis=1),
                            erro_raiz.max(axis=1))
        pior = int(np.argmax(desvio))
        if desvio[pior] > 1.0:
            meio = a + 1 + pior
            manter.add(meio)
            pilha.append((a, meio))
            pilha.append((meio, b))
    return sorted(manter)

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("fbx")
    ap.add_argument("--nome", required=True,
                    help="nome da animacao (ex.: caminhar_mixamo)")
    ap.add_argument("--saida", required=True)
    ap.add_argument("--loop", action="store_true")
    ap.add_argument("--segura", action="store_true",
                    help="segura a pose final (sentar/deitar)")
    ap.add_argument("--fps", type=float, default=30.0)
    ap.add_argument("--eps", type=float, default=0.012)
    ap.add_argument("--eps-raiz", type=float, default=0.003)
    ap.add_argument("--achatar-raiz-y", action="store_true",
                    help="locomocao/escada: raiz Y vira so o balanco")
    ap.add_argument("--sem-yaw-bacia", action="store_true",
                    help="turn: tira o giro da bacia (o no gira)")
    ap.add_argument("--sem-espelho", action="store_true")
    ap.add_argument("--frente", choices=["+z", "-z"], default=None)
    ap.add_argument("--altura-assento", type=float, default=None,
                    help="reancora raiz Y final p/ assento nesta altura (m)")
    ap.add_argument("--inverter", action="store_true",
                    help="toca ao contrario (sentar vira levantar)")
    ap.add_argument("--recortar", nargs=2, type=float, default=None,
                    metavar=("INI", "FIM"),
                    help="trecho util do clipe em fracoes 0..1")
    ap.add_argument("--sem-deslocamento-raiz", action="store_true",
                    help="tira o deslocamento horizontal da raiz sem "
                         "virar loop (transicao: o no do diretor move)")
    ap.add_argument("--escala-raiz-y", type=float, default=1.0,
                    help="amortece a queda da raiz Y (fator 0..1)")
    ap.add_argument("--somente-ossos", default=None,
                    help="lista separada por virgula de ossos Mint a manter")
    args = ap.parse_args(argv)
    esq = EsqueletoMixamo(ler_fbx(args.fbx))
    resultado = converter(
        esq, args.nome, loop=args.loop, segura=args.segura, fps=args.fps,
        eps=args.eps, eps_raiz=args.eps_raiz,
        achatar_raiz_y=args.achatar_raiz_y,
        sem_yaw_bacia=args.sem_yaw_bacia, frente_forcada=args.frente,
        espelhar=not args.sem_espelho, altura_assento=args.altura_assento,
        inverter=args.inverter,
        somente_ossos=(args.somente_ossos.split(",")
                       if args.somente_ossos else None),
        sem_deslocamento_raiz=args.sem_deslocamento_raiz,
        recortar=tuple(args.recortar) if args.recortar else None,
        escala_raiz_y=args.escala_raiz_y)
    with open(args.saida, "w", encoding="utf-8") as fh:
        json.dump(resultado, fh, ensure_ascii=False, separators=(",", ":"))
    print(json.dumps(resultado["meta"]["relatorio"], ensure_ascii=False))
    print(f"{args.nome}: dur={resultado['dur']}s "
          f"quadros={len(resultado['quadros'])} -> {args.saida}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
