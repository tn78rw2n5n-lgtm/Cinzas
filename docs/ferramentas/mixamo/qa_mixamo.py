#!/usr/bin/env python3
"""QA numerico do conversor Mixamo->Mint (sem arquivo real: o download
exige login Adobe do usuario; ver docs/mixamo.md).

Testa com esqueleto sintetico em T-pose (frente +Z, esquerda +X,
unidades cm, como o FBX do Mixamo) e poses conhecidas:
  idle bracos ao lado -> pose Mint ~zero; T-pose -> ombro aberto;
  cotovelo flexionado 90 graus p/ frente; quadril/joelho sentado;
  tronco inclinado; cabeca virando p/ esquerda; raiz sentando;
  loop de caminhada com drift removido; decimacao com erro limitado;
  FBX ASCII e FBX binario (7400 e 7500) ponta a ponta.
Sai com codigo != 0 se algo falhar. Rodar: python3 qa_mixamo.py
"""
import json
import math
import struct
import sys
import zlib

import numpy as np

import mixamo_para_mint as mx

FALHAS = []


def checar(nome, condicao, detalhe=""):
    print(f"{'OK  ' if condicao else 'FALHA'} {nome} {detalhe}")
    if not condicao:
        FALHAS.append(nome)


# ------------------------------------------------- esqueleto sintetico
# Posicoes mundiais de repouso (T-pose, cm). So as fontes do MAPA +
# filhos usados p/ direcao.
REPUSO = {
    "Hips": (0, 100, 0), "Spine": (0, 112, 0), "Spine1": (0, 124, 0),
    "Spine2": (0, 136, 0), "Neck": (0, 148, 0), "Head": (0, 156, 0),
    "HeadTop_End": (0, 182, 0),
    "LeftShoulder": (6, 146, 0), "LeftArm": (20, 146, 0),
    "LeftForeArm": (48, 146, 0), "LeftHand": (74, 146, 0),
    "RightShoulder": (-6, 146, 0), "RightArm": (-20, 146, 0),
    "RightForeArm": (-48, 146, 0), "RightHand": (-74, 146, 0),
    "LeftUpLeg": (10, 96, 0), "LeftLeg": (10, 52, 0),
    "LeftFoot": (10, 9, 0), "LeftToeBase": (10, 4, 14),
    "RightUpLeg": (-10, 96, 0), "RightLeg": (-10, 52, 0),
    "RightFoot": (-10, 9, 0), "RightToeBase": (-10, 4, 14),
}
for _lado, _sinal in (("Left", 1), ("Right", -1)):
    for _dedo in ("Thumb", "Index", "Middle", "Ring", "Pinky"):
        for _seg, _dx in ((1, 82), (2, 87), (3, 91)):
            REPUSO[f"{_lado}Hand{_dedo}{_seg}"] = (_sinal * _dx, 146, 0)


class EsqueletoSintetico:
    """Mesma interface de EsqueletoMixamo: modelos, mundial(), t0/t1.
    `quadros` = lista de (deltas_mundiais {osso: matriz}, pos_hips)."""

    def __init__(self, quadros, dur=1.0):
        self.modelos = {n: {} for n in REPUSO}
        self.quadros = quadros
        self.t0, self.t1 = 0.0, dur

    def mundial(self, nome, t):
        if t is None:
            return np.eye(3), np.array(REPUSO[nome], float)
        k = min(len(self.quadros) - 1,
                max(0, round(t / (self.t1 - self.t0)
                             * (len(self.quadros) - 1))))
        deltas, pos_hips = self.quadros[k]
        rot = deltas.get(nome, np.eye(3))
        pos = np.array(REPUSO[nome], float)
        if nome == "Hips":
            pos = np.array(pos_hips, float)
        return rot, pos


def deltas_idle():
    """Bracos descem da T-pose p/ ao lado do corpo."""
    d = {}
    for osso in ("LeftArm", "LeftForeArm", "LeftHand"):
        d[osso] = mx.rot_z(math.radians(-90))
    for osso in ("RightArm", "RightForeArm", "RightHand"):
        d[osso] = mx.rot_z(math.radians(90))
    for nome in REPUSO:
        if "Hand" in nome and nome[-1].isdigit():
            d[nome] = mx.rot_z(math.radians(
                -90 if nome.startswith("Left") else 90))
    return d


def converter_sintetico(quadros, **kw):
    kw.setdefault("eps", 0)
    return mx.converter(EsqueletoSintetico(quadros), "teste", **kw)


def fk_mint(pose):
    """Posicoes mundiais das juntas Mint aplicando os eulers YXZ."""
    mundial = {}
    pos = {}
    for osso in mx.NOMES_OSSO:
        euler = np.array(pose.get(osso, [0, 0, 0]), float)
        local = mx.rot_y(euler[1]) @ mx.rot_x(euler[0]) @ mx.rot_z(euler[2])
        pai = mx.PAI_DE[osso]
        junta = np.array(mx.JUNTAS_MINT[osso], float)
        if pai is None:
            mundial[osso] = local
            pos[osso] = junta
        else:
            mundial[osso] = mundial[pai] @ local
            pos[osso] = pos[pai] + mundial[pai] @ (
                junta - np.array(mx.JUNTAS_MINT[pai], float))
    return pos, mundial


# 1) Idle: bracos ao lado -> pose ~zero (convencao da pose base).
r = converter_sintetico([(deltas_idle(), (0, 100, 0))] * 2)
pose = r["quadros"][0][1]
maior = max(abs(v) for e in pose.values() for v in e)
checar("idle vira pose ~zero", maior < 0.16, f"(maior euler {maior:.3f} rad)")
checar("idle raiz zero", np.allclose(r["quadros"][0][2], 0, atol=1e-4),
       f"({r['quadros'][0][2]})")

# 2) T-pose crua -> bracos horizontais (ombro_e z ~ -pi/2, ombro_d +).
r = converter_sintetico([({}, (0, 100, 0))] * 2)
pose = r["quadros"][0][1]
checar("T-pose ombro_e aberto", abs(pose["ombro_e"][2] + math.pi / 2) < 0.16,
       f"(z={pose['ombro_e'][2]:.3f})")
checar("T-pose ombro_d aberto", abs(pose["ombro_d"][2] - math.pi / 2) < 0.16,
       f"(z={pose['ombro_d'][2]:.3f})")
pos, _ = fk_mint(pose)
dir_braco = pos["cotovelo_e"] - pos["ombro_e"]
checar("FK T-pose braco p/ -X (esquerdo)",
       dir_braco[0] < -0.25 and abs(dir_braco[1]) < 0.06,
       f"({np.round(dir_braco, 3)})")

# 3) Cotovelo esquerdo flexionado 90 graus (antebraco p/ frente).
d = deltas_idle()
flex = mx.rot_x(math.radians(-90)) @ mx.rot_z(math.radians(-90))
d["LeftForeArm"] = flex
d["LeftHand"] = flex
r = converter_sintetico([(d, (0, 100, 0))] * 2)
pose = r["quadros"][0][1]
# Tolerancias folgadas de proposito: as juntas Mint de repouso tem
# inclinacao propria (braco 7 graus p/ fora, cabeca 0,01 m a frente),
# entao o euler local difere do angulo mundial pelo repouso; quem
# manda e o FK (direcao mundial), checado logo abaixo de cada um.
checar("cotovelo_e x ~ -pi/2", abs(pose["cotovelo_e"][0] + math.pi / 2) < 0.12,
       f"(x={pose['cotovelo_e'][0]:.3f})")
pos, _ = fk_mint(pose)
dir_ante = pos["pulso_e"] - pos["cotovelo_e"]
checar("FK antebraco p/ frente +Z",
       dir_ante[2] > 0.22 and abs(dir_ante[1]) < 0.06,
       f"({np.round(dir_ante, 3)})")

# 4) Sentado: quadril -90, joelho +90, bacia desce 45 cm.
d = deltas_idle()
d["LeftUpLeg"] = mx.rot_x(math.radians(-90))
d["RightUpLeg"] = mx.rot_x(math.radians(-90))
d["LeftLeg"] = np.eye(3)
d["RightLeg"] = np.eye(3)
r = converter_sintetico([(d, (0, 55, -8))] * 2, segura=True)
pose, raiz = r["quadros"][0][1], r["quadros"][0][2]
checar("sentado quadril_e x ~ -pi/2",
       abs(pose["quadril_e"][0] + math.pi / 2) < 0.05,
       f"(x={pose['quadril_e'][0]:.3f})")
checar("sentado joelho_e x ~ +pi/2",
       abs(pose["joelho_e"][0] - math.pi / 2) < 0.07,
       f"(x={pose['joelho_e'][0]:.3f})")
checar("sentado raiz y = -0,4455 (escala cm->m)",
       abs(raiz[1] + 0.4455) < 0.002, f"(raiz={raiz})")
pos, _ = fk_mint(pose)
dir_coxa = pos["joelho_e"] - pos["quadril_e"]
dir_canela = pos["tornozelo_e"] - pos["joelho_e"]
checar("FK coxa p/ frente, canela p/ baixo",
       dir_coxa[2] > 0.4 and dir_canela[1] < -0.35,
       f"(coxa {np.round(dir_coxa, 2)}, canela {np.round(dir_canela, 2)})")

# 5) Tronco inclinado 30 graus (3 espinhas somadas) + cabeca compensa.
d = deltas_idle()
d["Spine"] = mx.rot_x(math.radians(10))
d["Spine1"] = mx.rot_x(math.radians(20))
d["Spine2"] = mx.rot_x(math.radians(30))
d["Neck"] = mx.rot_x(math.radians(22))
d["Head"] = mx.rot_x(math.radians(14))
r = converter_sintetico([(d, (0, 100, 0))] * 2)
pose = r["quadros"][0][1]
checar("tronco x ~ +30 graus", abs(pose["tronco"][0] - math.radians(30)) < 0.05,
       f"(x={math.degrees(pose['tronco'][0]):.1f} graus)")
checar("cabeca local compensa ~ -16 graus",
       abs(pose["cabeca"][0] - math.radians(-16)) < 0.05,
       f"(x={math.degrees(pose['cabeca'][0]):.1f} graus)")

# 6) Cabeca vira p/ a esquerda dele: Mixamo yaw +40 (rosto p/ +X,
#    lado esquerdo no Mixamo) -> Mint rosto p/ -X (esquerdo Mint).
d = deltas_idle()
d["Head"] = mx.rot_y(math.radians(40))
r = converter_sintetico([(d, (0, 100, 0))] * 2)
pose = r["quadros"][0][1]
_, mundial = fk_mint(pose)
rosto = mundial["cabeca"] @ np.array([0.0, 0, 1])
checar("cabeca vira p/ esquerdo (-X)", rosto[0] < -0.5 and rosto[2] > 0.7,
       f"(rosto {np.round(rosto, 2)}, cabeca y={pose['cabeca'][1]:.3f})")

# 7) Loop de caminhada sintetico: drift da raiz removido, ultimo
#    quadro = primeiro, decimacao dentro do erro.
quadros = []
for i in range(31):
    fase = i / 30
    balanco = math.sin(fase * 2 * math.pi) * math.radians(28)
    d = deltas_idle()
    d["LeftUpLeg"] = mx.rot_x(balanco)
    d["RightUpLeg"] = mx.rot_x(-balanco)
    d["LeftLeg"] = mx.rot_x(balanco + max(0.0, -balanco) * 1.4)
    d["RightLeg"] = mx.rot_x(-balanco + max(0.0, balanco) * 1.4)
    d["LeftArm"] = mx.rot_x(-balanco * 0.7) @ mx.rot_z(math.radians(-90))
    d["RightArm"] = mx.rot_x(balanco * 0.7) @ mx.rot_z(math.radians(90))
    quadros.append((d, (2 * math.sin(fase * 4 * math.pi),
                        100 - 3 * abs(math.sin(fase * 2 * math.pi)),
                        140 * fase)))  # anda 1,4 m no ciclo
r = converter_sintetico(quadros, loop=True, eps=0.012)
checar("loop ultimo quadro = primeiro",
       r["quadros"][-1][0] == 1.0
       and r["quadros"][-1][1] == r["quadros"][0][1]
       and r["quadros"][-1][2] == r["quadros"][0][2])
checar("loop sem drift de raiz z",
       abs(r["quadros"][-1][2][2] - r["quadros"][0][2][2]) < 1e-6)
checar("decimacao reduz quadros", 4 <= len(r["quadros"]) < 31,
       f"({len(r['quadros'])} de 31)")
fases = [q[0] for q in r["quadros"]]
checar("fases monotonicas 0..1",
       fases[0] == 0 and fases[-1] == 1
       and all(b > a for a, b in zip(fases, fases[1:])))
ossos_saida = set(r["quadros"][0][1].keys())
checar("saida so ossos Mint (35)", ossos_saida <= set(mx.NOMES_OSSO)
       and len(ossos_saida) == 35, f"({len(ossos_saida)} ossos)")

# 8) altura_assento reancora a raiz final.
r = converter_sintetico([(deltas_idle(), (0, 100, 0)),
                         (deltas_idle(), (0, 60, 0))],
                        segura=True, altura_assento=0.46)
checar("altura_assento: bacia final a 0,46 m",
       abs((0.99 + r["quadros"][-1][2][1]) - 0.46) < 0.002,
       f"(raiz_y final {r['quadros'][-1][2][1]})")

# 8b) Inverter (sentar -> levantar) e mascara de ossos (conversa).
r = converter_sintetico([(deltas_idle(), (0, 100, 0)),
                         (deltas_idle(), (0, 55, 0))], inverter=True)
checar("inverter: comeca sentado, termina em pe",
       r["quadros"][0][2][1] < -0.4 and abs(r["quadros"][-1][2][1]) < 1e-4,
       f"(raiz_y {r['quadros'][0][2][1]} -> {r['quadros'][-1][2][1]})")
r = converter_sintetico([(deltas_idle(), (0, 100, 0))] * 2,
                        somente_ossos=["tronco", "cabeca", "ombro_e"])
checar("somente_ossos mascara a pose",
       set(r["quadros"][0][1].keys()) == {"tronco", "cabeca", "ombro_e"})
r = converter_sintetico([(deltas_idle(), (0, 100, 0)),
                         (deltas_idle(), (0, 40, 0))],
                        escala_raiz_y=0.5)
checar("escala_raiz_y amortece a queda da raiz",
       abs(r["quadros"][-1][2][1] + 0.297) < 0.01,
       f"(raiz_y final {r['quadros'][-1][2][1]})")

# ---------------------------------------------------------- FBX ASCII
MODELOS_FBX = [
    # nome, pai, translacao local (cm, T-pose)
    ("Hips", None, (0, 100, 0)), ("Spine", "Hips", (0, 12, 0)),
    ("Spine1", "Spine", (0, 12, 0)), ("Spine2", "Spine1", (0, 12, 0)),
    ("Neck", "Spine2", (0, 12, 0)), ("Head", "Neck", (0, 8, 0)),
    ("HeadTop_End", "Head", (0, 26, 0)),
    ("LeftShoulder", "Spine2", (6, 10, 0)),
    ("LeftArm", "LeftShoulder", (14, 0, 0)),
    ("LeftForeArm", "LeftArm", (28, 0, 0)),
    ("LeftHand", "LeftForeArm", (26, 0, 0)),
    ("RightShoulder", "Spine2", (-6, 10, 0)),
    ("RightArm", "RightShoulder", (-14, 0, 0)),
    ("RightForeArm", "RightArm", (-28, 0, 0)),
    ("RightHand", "RightForeArm", (-26, 0, 0)),
    ("LeftUpLeg", "Hips", (10, -4, 0)), ("LeftLeg", "LeftUpLeg", (0, -44, 0)),
    ("LeftFoot", "LeftLeg", (0, -43, 0)),
    ("LeftToeBase", "LeftFoot", (0, -5, 14)),
    ("RightUpLeg", "Hips", (-10, -4, 0)),
    ("RightLeg", "RightUpLeg", (0, -44, 0)),
    ("RightFoot", "RightLeg", (0, -43, 0)),
    ("RightToeBase", "RightFoot", (0, -5, 14)),
]
IDS = {nome: 1000 + i for i, (nome, _, _) in enumerate(MODELOS_FBX)}


def fbx_ascii():
    linhas = ["; FBX 7.4.0 project file", "Objects:  {"]
    for nome, _, t in MODELOS_FBX:
        linhas.append(
            f'\tModel: {IDS[nome]}, "Model::mixamorig:{nome}", "LimbNode" {{'
            f'\n\t\tProperties70:  {{'
            f'\n\t\t\tP: "Lcl Translation", "Lcl Translation", "", "A",'
            f' {t[0]},{t[1]},{t[2]}'
            f'\n\t\t\tP: "Lcl Rotation", "Lcl Rotation", "", "A", 0,0,0'
            f'\n\t\t}}\n\t}}')
    # Curvas: braco esquerdo desce (Z 0 -> -90) e bacia desce 10 cm.
    linhas.append('\tAnimationCurveNode: 2001, "AnimCurveNode::", "" { }')
    linhas.append('\tAnimationCurve: 2002, "AnimCurve::", "" {'
                  '\n\t\tKeyTime: *2 { a: 0,46186158000 }'
                  '\n\t\tKeyValueFloat: *2 { a: 0,-90 }\n\t}')
    linhas.append('\tAnimationCurveNode: 2003, "AnimCurveNode::", "" { }')
    linhas.append('\tAnimationCurve: 2004, "AnimCurve::", "" {'
                  '\n\t\tKeyTime: *2 { a: 0,46186158000 }'
                  '\n\t\tKeyValueFloat: *2 { a: 100,90 }\n\t}')
    linhas.append("}")
    linhas.append("Connections:  {")
    for nome, pai, _ in MODELOS_FBX:
        if pai:
            linhas.append(f'\tC: "OO",{IDS[nome]},{IDS[pai]}')
    linhas.append('\tC: "OP",2002,2001, "d|Z"')
    linhas.append(f'\tC: "OP",2001,{IDS["LeftArm"]}, "Lcl Rotation"')
    linhas.append('\tC: "OP",2004,2003, "d|Y"')
    linhas.append(f'\tC: "OP",2003,{IDS["Hips"]}, "Lcl Translation"')
    linhas.append("}")
    return "\n".join(linhas)


def checar_fbx(raiz_fbx, rotulo):
    esq = mx.EsqueletoMixamo(raiz_fbx)
    r = mx.converter(esq, "fbx_teste", eps=0)
    pose_fim = r["quadros"][-1][1]
    raiz_fim = r["quadros"][-1][2]
    checar(f"{rotulo}: duracao 1 s", abs(r["dur"] - 1.0) < 0.01,
           f"(dur={r['dur']})")
    checar(f"{rotulo}: braco desceu (ombro_e ~0)",
           abs(pose_fim["ombro_e"][2]) < 0.16,
           f"(z={pose_fim['ombro_e'][2]:.3f})")
    checar(f"{rotulo}: raiz y -0,099", abs(raiz_fim[1] + 0.099) < 0.002,
           f"(raiz={raiz_fim})")
    checar(f"{rotulo}: dedos ausentes reportados",
           len(r["meta"]["relatorio"]["ossos_ausentes"]) == 20,
           f"({len(r['meta']['relatorio']['ossos_ausentes'])})")


checar_fbx(mx.ler_fbx_ascii(fbx_ascii()), "FBX ASCII")


# --------------------------------------------------------- FBX binario
def _prop_binario(valor):
    if isinstance(valor, bool):
        return b"C" + struct.pack("<B", valor)
    if isinstance(valor, int):
        return b"L" + struct.pack("<q", valor)
    if isinstance(valor, float):
        return b"D" + struct.pack("<d", valor)
    if isinstance(valor, str):
        bruto = valor.encode()
        return b"S" + struct.pack("<I", len(bruto)) + bruto
    if isinstance(valor, list):
        if valor and isinstance(valor[0], int):
            bruto = struct.pack(f"<{len(valor)}q", *valor)
            return b"l" + struct.pack("<III", len(valor), 1,
                                       len(zlib.compress(bruto))) \
                + zlib.compress(bruto)
        bruto = struct.pack(f"<{len(valor)}f", *valor)
        return b"f" + struct.pack("<III", len(valor), 0, len(bruto)) + bruto
    raise TypeError(valor)


def _no_binario(nome, props, filhos, versao, inicio):
    """Serializa um no; `inicio` = offset absoluto p/ o EndOffset."""
    props_bin = b"".join(_prop_binario(p) for p in props)
    cab = 25 if versao >= 7500 else 13
    corpo_inicio = inicio + cab + len(nome) + len(props_bin)
    filhos_bin = b""
    pos = corpo_inicio
    for filho in filhos:
        bruto = _no_binario(filho[0], filho[1], filho[2], versao, pos)
        filhos_bin += bruto
        pos += len(bruto)
    if filhos:
        filhos_bin += b"\x00" * cab
        pos += cab
    fmt = "<QQQ" if versao >= 7500 else "<III"
    cabecalho = struct.pack(fmt, pos, len(props), len(props_bin)) \
        + bytes([len(nome)]) + nome.encode()
    return cabecalho + props_bin + filhos_bin


def fbx_binario(versao):
    objetos = []
    for nome, _, t in MODELOS_FBX:
        objetos.append(("Model",
                        [IDS[nome], f"mixamorig:{nome}\x00\x01Model",
                         "LimbNode"],
                        [("Properties70", [], [
                            ("P", ["Lcl Translation", "Lcl Translation",
                                   "", "A", float(t[0]), float(t[1]),
                                   float(t[2])], []),
                            ("P", ["Lcl Rotation", "Lcl Rotation", "", "A",
                                   0.0, 0.0, 0.0], []),
                        ])]))
    objetos.append(("AnimationCurveNode", [2001, "\x00\x01AnimCurveNode", ""],
                    []))
    objetos.append(("AnimationCurve", [2002, "\x00\x01AnimCurve", ""], [
        ("KeyTime", [[0, 46186158000]], []),
        ("KeyValueFloat", [[0.0, -90.0]], []),
    ]))
    objetos.append(("AnimationCurveNode", [2003, "\x00\x01AnimCurveNode", ""],
                    []))
    objetos.append(("AnimationCurve", [2004, "\x00\x01AnimCurve", ""], [
        ("KeyTime", [[0, 46186158000]], []),
        ("KeyValueFloat", [[100.0, 90.0]], []),
    ]))
    conexoes = [("C", ["OO", IDS[nome], IDS[pai]], [])
                for nome, pai, _ in MODELOS_FBX if pai]
    conexoes += [("C", ["OP", 2002, 2001, "d|Z"], []),
                 ("C", ["OP", 2001, IDS["LeftArm"], "Lcl Rotation"], []),
                 ("C", ["OP", 2004, 2003, "d|Y"], []),
                 ("C", ["OP", 2003, IDS["Hips"], "Lcl Translation"], [])]
    topo = [("Objects", [], objetos), ("Connections", [], conexoes)]
    dados = b"Kaydara FBX Binary  \x00\x1a\x00" \
        + struct.pack("<I", versao)
    pos = len(dados)
    for no in topo:
        bruto = _no_binario(no[0], no[1], no[2], versao, pos)
        dados += bruto
        pos += len(bruto)
    return dados


for _versao in (7400, 7500):
    checar_fbx(mx.ler_fbx_binario(fbx_binario(_versao)),
               f"FBX binario {_versao}")

# JSON de saida e serializavel e tem o formato esperado.
r = converter_sintetico([(deltas_idle(), (0, 100, 0))] * 2)
texto = json.dumps(r)
checar("JSON serializavel", len(texto) > 100, f"({len(texto)} bytes)")

print()
if FALHAS:
    print(f"{len(FALHAS)} FALHA(S): {FALHAS}")
    sys.exit(1)
print("QA Mixamo: todas as verificacoes passaram.")
