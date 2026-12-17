extends Node3D
## Personagem com corpo humano REAL (MakeHuman/MPFB2 CC0, malha única
## com skinning — ver scripts/corpo_humano.gd) + animação procedural
## nos ossos. Frente = +Z, esquerdo = -X.
##
## API mantida: montar(opcoes), velocidade_visual, mancando, carregando,
## curvado, agachado, sentado, falando, rindo, gesticulando,
## gestos_idle, olhar_desvio. Novas: gesto_pedido (String, gesto do
## diretor do prólogo), definir_escalada(tipo, t01) (poses de subir
## obstáculo pequeno/medio/grande, chamada pelo player), definir_lod
## ("perto"|"medio"|"longe"), triangulos (Dictionary medido),
## anexar_mochila() (mochila presa ao tronco, reage ao corpo).
##
## LOD: perto = subdivisão >100 mil tris (close/cutscene), medio =
## malha completa ~37 mil, longe = ~4,4 mil pintado. Quem escolhe é o
## gameplay pela qualidade/distância — 100k em todo mundo ao mesmo
## tempo mata o iPhone 13; perto é pra quem está perto da câmera.
## Sombra não dobra mais o custo: perto/medio projetam por proxy
## SHADOWS_ONLY de ~4-5 mil tris (ver corpo_humano.gd), e a troca de
## LOD reusa malhas cacheadas por identidade depois da 1ª montagem.
##
## Roupa/cabelo: camada deslocada da superfície real com shader de
## tecido (scripts/tecido.gd): trama, costura, sujeira e movimento de
## barra/manga/pontas com vento, inércia e gravidade.
##
## Era/sujeira: opção "era" "antes"|"depois" (ou "sujeira" 0..1 direta).
## Antes = pele/roupa LIMPA (sujeira 0,05); depois = poeira de cinza
## (0,42). Sem era nem sujeira, o padrão é limpo — o jantar em família
## não pode ter cara de pós-bomba. Contaminado passa sujeira alta.
##
## Animações do diretor: tocar_animacao(nome) / parar_animacao() /
## animacoes_disponiveis() / signal animacao_terminou(nome). 30 ações
## com antecipação/absorção e blend suave (sem corte seco): caminhar,
## correr, mancar, sentar_sofa, levantar_sofa, sentar_mesa,
## levantar_mesa, comer, beber, desligar_tv, deitar_cama,
## levantar_cama, mexer_celular, digitar, abrir_porta, abracar,
## tapinha_ombro, rastejar, tossir, empurrar, puxar, subir_corda,
## passar_apertado, mirar_arma, abaixar_arma, procurar_caixa,
## guardar_mochila, segurar_lanterna, chamar, sentar_chao_exausto.
## Frente F soma (sem quebrar as 30): pegar_objeto, examinar_objeto,
## recarregar, trocar_equipamento, impacto, tropecar, proteger_rosto,
## morte, levantar_chao. Locomoção direcional (lateral/trás), inércia,
## inclinação em curva/terreno, cansaço/dor, impacto por mola, facial
## (definir_expressao/olhar_para) e estado de contaminado da IA
## (definir_estado_contaminado) — ver docs/animacao.md.
## Cíclicas (caminhar/comer/...) rodam até parar_animacao(); de
## transição (sentar/levantar/deitar) seguram a pose final até parar
## ou tocar outra. sentar_mesa/levantar_mesa ligam/desligam "sentado"
## sozinhos no fim/início; as outras seguram pela própria animação.

const CorpoHumano := preload("res://scripts/corpo_humano.gd")
const Tecido := preload("res://scripts/tecido.gd")
const C := preload("res://scripts/construtor.gd")

var velocidade_visual: float = 0.0
var mancando: bool = false
var carregando: bool = false
var curvado: bool = false
var agachado: bool = false
var sentado: bool = false
var falando: bool = false
var rindo: bool = false
var gesticulando: bool = false
var gestos_idle: bool = true
var olhar_desvio: Vector2 = Vector2.ZERO
## Locomoção direcional no espaço do corpo: x = lateral (+ direita),
## y = frente (+ pra frente, - recuando). ZERO = usa velocidade_visual
## como frente (compatível com quem só alimenta o escalar).
var velocidade_local: Vector2 = Vector2.ZERO
var taxa_curva: float = 0.0  # rad/s do yaw (+ anti-horário de cima)
## x = subida do terreno (rad, + subindo), y = inclinação lateral.
var inclinacao_terreno: Vector2 = Vector2.ZERO
var cansaco: float = 0.0  # 0..1 visual (sem efeito de gameplay)
var dor: float = 0.0  # 0..1: mancar é "mancando"; dor é rosto/guarda
var perfil: String = ""  # marley|familia|kaick|vizinha|contaminado|sobrevivente
var expressao_atual: String = "neutro"
var estado_contaminado: String = ""
var morto: bool = false  # somente leitura (tocar_animacao("morte"))
var triangulos: Dictionary = {}
var triangulos_sombra: int = 0
var lod_atual: String = "medio"

signal animacao_terminou(nome: String)

var animacao_atual: String = ""

var gesto_pedido: String = "":
	set(valor):
		gesto_pedido = valor
		if valor != "":
			_gesto_dir_tipo = valor
			_gesto_dir_t = 0.0
			_gesto_dir_dur = 1.7

var _opcoes: Dictionary = {}
var _raiz: Node3D
var _esqueleto: Skeleton3D
var _ossos: Dictionary = {}
var _boca: Node3D
var _olhos: Array = []
var _juntas: Dictionary = {}
var _altura: float = 1.9
var _postura: float = 0.0
var _mat_roupa: ShaderMaterial
var _mat_cabelo: ShaderMaterial
var _mat_pele: ShaderMaterial
var _mochila: Node3D
var _pos_anterior: Vector3 = Vector3.ZERO
var _vel_mundo: Vector3 = Vector3.ZERO
var _primeiro_frame: bool = true

var _fase: float = 0.0
var _tempo: float = 0.0
var _vel_suave: float = 0.0
var _p_sentado: float = 0.0
var _p_agachado: float = 0.0
var _p_curvado: float = 0.0
var _p_carregando: float = 0.0
var _p_mancando: float = 0.0
var _p_falando: float = 0.0
var _p_rindo: float = 0.0
var _p_gesticulando: float = 0.0
var _gesto: int = 0
var _gesto_t: float = 0.0
var _gesto_dur: float = 2.4
var _proximo_gesto: float = 3.5
var _gesto_dir_tipo: String = ""
var _gesto_dir_t: float = 99.0
var _gesto_dir_dur: float = 1.7
var _olhar_alvo: Vector2 = Vector2.ZERO
var _olhar_atual: Vector2 = Vector2.ZERO
var _olhar_t: float = 2.0
var _piscar_t: float = 3.0
var _piscar_k: float = 0.0
var _escalada_tipo: String = ""
var _escalada_t: float = 1.0
var _sujeira: float = 0.05
var _anim_nome: String = ""
var _anim_t: float = 0.0
var _anim_dur: float = 1.0
var _anim_loop: bool = false
var _anim_segura: bool = false
var _anim_saindo: bool = false
var _anim_peso: float = 0.0
var _anim_boca: String = ""
var _anims: Dictionary = {}
var _rng := RandomNumberGenerator.new()
# --- Frente F: inércia/blend/facial/contaminado ---
var _vel_local: Vector2 = Vector2.ZERO
var _vel_local_ant: Vector2 = Vector2.ZERO
var _acel_local: Vector2 = Vector2.ZERO
var _curva_suave: float = 0.0
var _resp_fase: float = 0.0
var _p_cansaco: float = 0.0
var _p_dor: float = 0.0
var _dor_pulso: float = 0.0
var _dor_t: float = 5.0
var _suspiro_t: float = 7.0
var _suspiro: float = 0.0
var _impacto_pos: Vector2 = Vector2.ZERO  # pitch/roll do tronco
var _impacto_vel: Vector2 = Vector2.ZERO
var _expr_alvo: String = "neutro"
var _expr_intensidade: float = 1.0
var _expr_t: float = 0.0  # >0: volta a neutro ao zerar
var _expr_pesos: Dictionary = {}
var _sobrancelhas: Array = []
var _sobr_base: Array = []  # [pos, rot] por lado
var _rosto_falhou: bool = false  # recaptura já tentada nesta raiz
var _boca_base: Vector3 = Vector3.ZERO
var _olhar_mundo: Vector3 = Vector3.ZERO
var _olhar_ativo: bool = false
var _olhar_dur: float = 0.0
var _sacada: Vector2 = Vector2.ZERO
var _sacada_t: float = 0.8
var _cont_alerta: float = 0.0
var _cont_peso: float = 0.0
var _ataque_t: float = 99.0
var _caido: float = 0.0
var _cross_pose: Dictionary = {}
var _cross_raiz: Vector3 = Vector3.ZERO
var _cross_t: float = 1.0
var _ultima_pose_anim: Dictionary = {}
var _ultima_raiz_anim: Vector3 = Vector3.ZERO
var _anim_avisou: bool = false


# ------------------------------------------------- API Frente F
## Blend próprio (sem AnimationTree: não há clipes assados, a pose é
## procedural por osso; árvore exigiria AnimationPlayer com clipes e
## perderia a mistura contínua locomoção+ação+facial). Camadas, da
## base ao topo: locomoção direcional -> posturas (sentado/agachado/
## curvado/carregando/mancando, pesos com amortecimento exponencial)
## -> idle vivo/gestos -> conversa/risada -> contaminado/cansaço/dor
## -> impacto (mola) -> escalada -> animação do diretor -> facial.
## Toda entrada é contínua: nenhum peso salta num frame.

func definir_movimento(local: Vector2, curva: float = 0.0,
		terreno: Vector2 = Vector2.ZERO) -> void:
	velocidade_local = local
	velocidade_visual = local.length()
	taxa_curva = curva
	inclinacao_terreno = terreno


func definir_perfil(nome: String) -> void:
	perfil = nome
	if nome == "contaminado" and estado_contaminado == "":
		estado_contaminado = "repouso"


func expressoes_disponiveis() -> Array:
	return ["neutro", "medo", "tristeza", "raiva", "surpresa",
		"sofrimento", "alegria", "contaminado"]


## duracao > 0: expressão temporária, volta a neutro sozinha.
func definir_expressao(nome: String, intensidade: float = 1.0,
		duracao: float = 0.0) -> bool:
	if nome not in expressoes_disponiveis():
		return false
	_expr_alvo = nome
	expressao_atual = nome
	_expr_intensidade = clampf(intensidade, 0.0, 1.0)
	_expr_t = duracao
	return true


## Olhos lideram, cabeça segue com atraso. duracao 0 = até limpar.
func olhar_para(pos_mundo: Vector3, duracao: float = 0.0) -> void:
	_olhar_mundo = pos_mundo
	_olhar_ativo = true
	_olhar_dur = duracao


func limpar_olhar() -> void:
	_olhar_ativo = false
	_olhar_dur = 0.0


## Empurrão/golpe/queda: direção no espaço do corpo (x lateral,
## y frente), força ~0,5 (esbarrão) a 2,5 (golpe forte).
func aplicar_impacto(dir_local: Vector2, forca: float) -> void:
	var d: Vector2 = dir_local.normalized() if dir_local.length() > 0.01 \
		else Vector2(0.0, 1.0)
	_impacto_vel += Vector2(d.y, -d.x) * clampf(forca, 0.0, 3.0) * 2.6
	if forca > 0.8:
		definir_expressao("sofrimento", clampf(forca * 0.45, 0.0, 1.0), 1.4)


## Estados da IA (docs/ia-e-sistemas.md): repouso, patrulha, suspeita,
## investigar, perseguir, atacar, buscar, perder_alvo, recuar_ferido,
## fugindo, neutralizado. alerta 0..1 modula foco/tremor.
func definir_estado_contaminado(estado: String, alerta: float = 0.0) -> void:
	if estado != estado_contaminado and estado == "atacar":
		_ataque_t = 0.0
	estado_contaminado = estado
	_cont_alerta = clampf(alerta, 0.0, 1.0)
	if estado != "":
		perfil = "contaminado"
	if estado == "neutralizado":
		morto = true
	elif estado != "":
		morto = false


func _nivel_qualidade() -> int:
	if is_inside_tree():
		var cfg: Node = get_tree().root.get_node_or_null("Config")
		if cfg != null and cfg.has_method("nivel_atual"):
			return int(cfg.call("nivel_atual"))
	return 1


func _ready() -> void:
	# Animação nunca pode nascer desligada (setor/pausa herdada):
	# personagem vivo é requisito, não enfeite.
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)


func montar(opcoes: Dictionary) -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)
	_opcoes = opcoes.duplicate()
	_altura = float(opcoes.get("altura", 1.9))
	_postura = clampf(float(opcoes.get("postura", 0.0)), 0.0, 1.0)
	lod_atual = str(opcoes.get("lod", "medio"))
	var nivel: int = _nivel_qualidade()
	var semente: float = _rng.randf_range(0.0, 20.0)
	# Era: antes limpo, depois poeira. Sujeira direta vence a era,
	# mas "antes" trava o teto (ninguém janta coberto de cinza).
	var era: String = str(opcoes.get("era", ""))
	_sujeira = float(opcoes.get("sujeira", -1.0))
	if _sujeira < 0.0:
		_sujeira = 0.42 if era == "depois" else 0.05
	if era == "antes":
		_sujeira = minf(_sujeira, 0.08)
	_sujeira = clampf(_sujeira, 0.0, 1.0)
	_mat_roupa = Tecido.material_roupa({
		"nivel": nivel, "semente": semente,
		"sujeira": _sujeira, "gap": 0.014, "rugosidade": 0.94,
		"escala_trama": 680.0, "altura": _altura})
	_mat_pele = Tecido.material_pele({
		"nivel": nivel, "semente": semente + 7.3,
		"sujeira": _sujeira * 0.75, "rugosidade": 0.62,
		"altura": _altura})
	# Cabelo sem capacete: o padrão do tecido (rugosidade 0,42, brilho
	# 0,6, fio grosso) lia como calota de plástico no close. Fio mais
	# fino, rugosidade maior e sheen contido por estilo.
	var estilo_cab: String = str(opcoes.get("estilo_cabelo", "social"))
	# Cabelo fosco de verdade: rugosidade alta, sheen mínimo, fio fino.
	# O brilho anterior lia capacete de plástico / grisalho prateado.
	var fio_escala: float = 560.0
	# Social (Marley): fosco demais lia silhueta preta no close lateral
	# (capturas polimento-0030); sheen contido separa mecha sem plástico.
	var cab_rugosidade: float = 0.76
	var cab_brilho: float = 0.20
	match estilo_cab:
		"cacheado":
			fio_escala = 460.0
			cab_rugosidade = 0.86
		"comprido":
			fio_escala = 620.0
			cab_rugosidade = 0.70
			cab_brilho = 0.24
		"curto", "coque":
			fio_escala = 520.0
			cab_rugosidade = 0.82
			cab_brilho = 0.14
		"grisalho":
			fio_escala = 560.0
			cab_rugosidade = 0.95
			cab_brilho = 0.03
	_mat_cabelo = Tecido.material_cabelo({
		"nivel": nivel, "semente": semente + 3.1,
		"rugosidade": cab_rugosidade, "brilho": cab_brilho,
		"escala_fio": fio_escala, "sujeira": _sujeira * 0.35,
		"amplitude": 0.03, "fio_no_u": true})
	if bool(opcoes.get("contaminado", false)):
		definir_perfil("contaminado")
	elif opcoes.has("perfil"):
		definir_perfil(str(opcoes["perfil"]))
	_reconstruir()


## Troca a era depois de montado (Marley janta limpo no prólogo e
## acorda coberto de cinza pós-bomba): recalcula sujeira/materiais e
## reconstrói a malha mantendo estado (sentado/agachado/mochila).
## Chamado sob tela preta — a reconstrução não aparece pro jogador.
func definir_era(era: String) -> void:
	if _opcoes.is_empty() or str(_opcoes.get("era", "")) == era:
		return
	_opcoes["era"] = era
	_opcoes.erase("sujeira")
	_sujeira = 0.42 if era == "depois" else 0.05
	if era == "antes":
		_sujeira = minf(_sujeira, 0.08)
	var nivel: int = _nivel_qualidade()
	var semente: float = _rng.randf_range(0.0, 20.0)
	_mat_roupa = Tecido.material_roupa({
		"nivel": nivel, "semente": semente,
		"sujeira": _sujeira, "gap": 0.014, "rugosidade": 0.94,
		"escala_trama": 680.0, "altura": _altura})
	_mat_pele = Tecido.material_pele({
		"nivel": nivel, "semente": semente + 7.3,
		"sujeira": _sujeira * 0.75, "rugosidade": 0.62,
		"altura": _altura})
	_mat_cabelo = Tecido.material_cabelo({
		"nivel": nivel, "semente": semente + 3.1,
		"rugosidade": 0.76, "brilho": 0.20,
		"escala_fio": 560.0, "sujeira": _sujeira * 0.35,
		"amplitude": 0.03, "fio_no_u": true})
	_reconstruir()


func definir_lod(lod: String) -> void:
	if lod == lod_atual or _opcoes.is_empty():
		return
	lod_atual = lod
	_reconstruir()


func _reconstruir() -> void:
	var tinha_mochila: bool = is_instance_valid(_mochila)
	# Limpa as referências cacheadas ANTES de liberar a raiz: nenhum
	# caminho (reentrância, free externo, troca de LOD/era) pode
	# enxergar nó liberado em _sobrancelhas/_olhos/_boca/_esqueleto.
	_sobrancelhas.clear()
	_sobr_base.clear()
	_rosto_falhou = false
	_olhos = []
	_boca = null
	_esqueleto = null
	_ossos = {}
	_mochila = null
	if is_instance_valid(_raiz):
		remove_child(_raiz)
		_raiz.free()
	_raiz = null
	var op: Dictionary = _opcoes.duplicate()
	op["lod"] = lod_atual
	# Mesma sujeira do tecido na pele (mãos/antebraço/rosto): pós-bomba
	# quem chama passa "sujeira" alta e ganha poeira + arranhão leve.
	op["sujeira_pele"] = _sujeira
	# Identidade do Marley (referência fotográfica do usuário, forma —
	# nunca textura): cavanhaque + social + jovem só ele tem no elenco.
	# corpo_humano usa p/ pele morena clara, olhos castanho-esverdeados,
	# sobrancelha grossa, lábios cheios, franja ondulada e físico enxuto.
	if bool(op.get("cavanhaque", false)) \
			and str(op.get("estilo_cabelo", "")) == "social" \
			and float(op.get("idade", 0.15)) <= 0.2:
		op["identidade"] = "marley"
		if not op.has("ombros"):
			op["ombros"] = 1.06
	op["material_roupa"] = _mat_roupa
	op["material_cabelo"] = _mat_cabelo
	op["material_pele"] = _mat_pele
	if not op.has("idade"):
		op["idade"] = 0.85 if str(op.get("estilo_cabelo", "")) == "grisalho" \
			else 0.18
	var r: Dictionary = CorpoHumano.montar(op)
	_raiz = r["raiz"]
	_esqueleto = r["esqueleto"]
	_ossos = r["ossos"]
	_boca = r["boca"]
	_olhos = r["olhos"]
	_juntas = r["juntas"]
	triangulos = r["triangulos"]
	triangulos_sombra = int(r.get("triangulos_sombra", 0))
	add_child(_raiz)
	_recapturar_rosto()
	if tinha_mochila:
		anexar_mochila()


## (Re)captura sobrancelhas/boca/olhos da raiz atual. Também é a
## auto-cura do _process se algum nó do rosto foi liberado por fora
## (cena/cache): referência velha nunca é usada, é recapturada ou
## descartada — "previously freed instance" não volta.
func _recapturar_rosto() -> void:
	_sobrancelhas.clear()
	_sobr_base.clear()
	if not is_instance_valid(_raiz):
		_boca = null
		_olhos = []
		return
	for nome_sob: String in ["SobrancelhaE", "SobrancelhaD"]:
		var sob: Node = _raiz.find_child(nome_sob, true, false)
		_sobrancelhas.append(sob)
		if sob is Node3D:
			_sobr_base.append([(sob as Node3D).position,
				(sob as Node3D).rotation])
		else:
			_sobr_base.append([Vector3.ZERO, Vector3.ZERO])
	if not is_instance_valid(_boca):
		_boca = _raiz.find_child("Boca", true, false) as Node3D
	_boca_base = _boca.position if is_instance_valid(_boca) else Vector3.ZERO
	var olhos_ok: bool = _olhos.size() == 2
	if olhos_ok:
		for olho: Variant in _olhos:
			if not is_instance_valid(olho):
				olhos_ok = false
	if not olhos_ok:
		_olhos = []
		for nome_olho: String in ["OlhoE", "OlhoD"]:
			var olho_no: Node = _raiz.find_child(nome_olho, true, false)
			if olho_no != null:
				_olhos.append(olho_no)


## Mochila presa ao osso do tronco (acompanha respiração, corrida e
## escalada; alças sobre os ombros, bolso e tampa).
func anexar_mochila() -> void:
	if not is_instance_valid(_esqueleto) or is_instance_valid(_mochila):
		return
	var anexo := BoneAttachment3D.new()
	anexo.name = "AnexoMochila"
	anexo.bone_name = "tronco"
	_esqueleto.add_child(anexo)
	_mochila = Node3D.new()
	_mochila.name = "Mochila"
	var bacia_y: float = (_juntas.get("bacia", Vector3(0, 0.95, 0)) as Vector3).y
	_mochila.position = Vector3(0, _altura * 0.66 - bacia_y, -0.21)
	anexo.add_child(_mochila)
	var verde := Color(0.2, 0.3, 0.22)
	var verde_esc := Color(0.15, 0.23, 0.17)
	C.caixa(_mochila, "CorpoMochila", Vector3.ZERO,
		Vector3(0.34, 0.46, 0.18), verde, false, Vector3(4, 0, 0), 0.98)
	C.caixa(_mochila, "BolsoMochila", Vector3(0, -0.1, -0.12),
		Vector3(0.25, 0.22, 0.07), verde_esc, false, Vector3(4, 0, 0), 0.98)
	C.caixa(_mochila, "TampaMochila", Vector3(0, 0.24, -0.02),
		Vector3(0.3, 0.09, 0.16), verde_esc, false, Vector3(10, 0, 0), 0.98)
	for lado: float in [-1.0, 1.0]:
		C.caixa(_mochila, "Alca", Vector3(lado * 0.14, 0.12, 0.16),
			Vector3(0.07, 0.34, 0.04), Color(0.13, 0.19, 0.14), false,
			Vector3(24, 0, lado * 4.0), 0.98)


## Pose de escalada: player chama a cada frame da subida com t 0..1.
func definir_escalada(tipo: String, t: float) -> void:
	_escalada_tipo = tipo
	_escalada_t = clampf(t, 0.0, 1.0)


func _peso(atual: float, ligado: bool, delta: float, taxa: float = 6.0) -> float:
	# Amortecimento exponencial: arranca rápido e assenta suave
	# (o linear antigo chegava com velocidade cheia e parava seco).
	var alvo: float = 1.0 if ligado else 0.0
	return lerpf(atual, alvo, 1.0 - exp(-delta * taxa * 2.1))


# ---------------------------------------------------------------- animação
## Pose procedural completa calculada em euler por osso e aplicada no
## Skeleton3D. Convenções (rest identidade): x- membro p/ frente,
## joelho x+ dobra p/ trás, tronco/cabeça x+ inclina p/ frente,
## z afasta do corpo (esquerdo -, direito +).
func _process(delta_bruto: float) -> void:
	if not is_instance_valid(_esqueleto):
		return
	var delta: float = clampf(delta_bruto, 0.0, 0.10)
	_tempo += delta
	# Velocidade no mundo p/ inércia do tecido.
	if _primeiro_frame:
		_pos_anterior = global_position
		_primeiro_frame = false
	elif delta > 0.0001:
		var v_inst: Vector3 = (global_position - _pos_anterior) / delta
		_vel_mundo = _vel_mundo.lerp(v_inst, 1.0 - exp(-delta * 6.0))
		_pos_anterior = global_position
	var vento: float = 0.4 + 0.25 * sin(_tempo * 0.37) \
		+ 0.15 * sin(_tempo * 1.13 + 2.0)
	if _mat_roupa != null:
		Tecido.atualizar(_mat_roupa, _vel_mundo, vento, delta)
	if _mat_cabelo != null:
		Tecido.atualizar(_mat_cabelo, _vel_mundo, vento, delta)

	_p_sentado = _peso(_p_sentado, sentado, delta, 4.5)
	_p_agachado = _peso(_p_agachado, agachado, delta, 4.5)
	_p_curvado = _peso(_p_curvado, curvado, delta, 4.0)
	_p_carregando = _peso(_p_carregando, carregando, delta, 6.0)
	_p_mancando = _peso(_p_mancando, mancando, delta, 5.0)
	_p_falando = _peso(_p_falando, falando, delta, 7.0)
	_p_rindo = _peso(_p_rindo, rindo, delta, 7.0)
	_p_gesticulando = _peso(_p_gesticulando, gesticulando, delta, 6.0)
	var peso_ag: float = _p_agachado * (1.0 - _p_sentado)
	var escalando: bool = _escalada_tipo != "" and _escalada_t < 1.0
	# Condição/contaminado/morte: pesos contínuos como os demais.
	_p_cansaco = lerpf(_p_cansaco, clampf(cansaco, 0.0, 1.0),
		1.0 - exp(-delta * 1.6))
	_p_dor = lerpf(_p_dor, clampf(dor, 0.0, 1.0), 1.0 - exp(-delta * 3.0))
	var cont_alvo: float = 1.0 if (perfil == "contaminado"
		or estado_contaminado != "") else 0.0
	_cont_peso = lerpf(_cont_peso, cont_alvo, 1.0 - exp(-delta * 2.5))
	_caido = lerpf(_caido, 1.0 if morto else 0.0,
		1.0 - exp(-delta * (2.2 if morto else 3.5)))
	_ataque_t += delta
	# Dor pulsa (careta/guarda) em intervalos irregulares.
	_dor_pulso = maxf(_dor_pulso - delta * 1.4, 0.0)
	if _p_dor > 0.22 and not morto:
		_dor_t -= delta
		if _dor_t <= 0.0:
			_dor_pulso = clampf(_p_dor, 0.0, 1.0)
			_dor_t = _rng.randf_range(3.5, 8.0) / maxf(_p_dor, 0.25)
	# Suspiro de cansaço/tristeza: respiração funda + ombros caem.
	_suspiro = maxf(_suspiro - delta * 0.55, 0.0)
	if (_p_cansaco > 0.35 or _expr_alvo == "tristeza") and not morto:
		_suspiro_t -= delta
		if _suspiro_t <= 0.0:
			_suspiro = 1.0
			_suspiro_t = _rng.randf_range(6.0, 11.0)
	# Impacto: mola amortecida (tronco/cabeça reagem e assentam).
	var imp_acel: Vector2 = -_impacto_pos * 95.0 - _impacto_vel * 13.0
	_impacto_vel += imp_acel * delta
	_impacto_pos += _impacto_vel * delta
	# Expressão temporária expira pra neutro; pesos sempre suaves.
	if _expr_t > 0.0:
		_expr_t -= delta
		if _expr_t <= 0.0:
			_expr_alvo = "neutro"
			expressao_atual = "neutro"
	for nome_expr: String in expressoes_disponiveis():
		var alvo_expr: float = _expr_intensidade \
			if nome_expr == _expr_alvo else 0.0
		if nome_expr == "sofrimento":
			alvo_expr = maxf(alvo_expr, _dor_pulso * 0.85)
		if nome_expr == "contaminado":
			alvo_expr = maxf(alvo_expr, _cont_peso * 0.8)
		_expr_pesos[nome_expr] = lerpf(
			float(_expr_pesos.get(nome_expr, 0.0)), alvo_expr,
			1.0 - exp(-delta * 6.5))

	# Locomoção direcional: vetor local suavizado (inércia visual);
	# a derivada vira aceleração p/ inclinar tronco/cabeça/braços.
	var local_alvo: Vector2 = velocidade_local \
		if velocidade_local.length() > 0.001 \
		else Vector2(0.0, maxf(velocidade_visual, 0.0))
	local_alvo *= (1.0 - _p_sentado) * (1.0 - 0.85 * peso_ag) \
		* (1.0 - _caido)
	if escalando:
		local_alvo = Vector2.ZERO
	_vel_local_ant = _vel_local
	_vel_local = _vel_local.lerp(local_alvo, 1.0 - exp(-delta * 7.0))
	if delta > 0.0001:
		var acel_inst: Vector2 = (_vel_local - _vel_local_ant) / delta
		acel_inst = acel_inst.limit_length(9.0)
		_acel_local = _acel_local.lerp(acel_inst, 1.0 - exp(-delta * 9.0))
	_curva_suave = lerpf(_curva_suave, taxa_curva, 1.0 - exp(-delta * 7.0))
	var vel_alvo: float = local_alvo.length()
	_vel_suave = lerpf(_vel_suave, vel_alvo, 1.0 - exp(-delta * 8.0))
	var v: float = _vel_suave
	# Razões de direção: frente(+1)/trás(-1), lateral(+1 direita).
	var dir_frente: float = clampf(_vel_local.y / maxf(v, 0.05), -1.0, 1.0) \
		if v > 0.05 else 1.0
	var dir_lateral: float = clampf(_vel_local.x / maxf(v, 0.05), -1.0, 1.0) \
		if v > 0.05 else 0.0
	var movimento: float = clampf(v / 1.45, 0.0, 1.0)
	var corrida: float = clampf((v - 1.9) / 1.7, 0.0, 1.0)
	var ritmo: float = clampf(v / 0.9, 0.0, 1.0)
	if v > 0.08:
		var passada: float = lerpf(0.72, 1.18, corrida) \
			* (1.0 - 0.28 * absf(dir_lateral)) \
			* (1.0 - 0.18 * _p_cansaco)
		_fase += delta * v / passada * PI
		if _gesto > 0:
			_gesto = 0
			_proximo_gesto = _rng.randf_range(4.5, 9.0)
	elif gestos_idle and not (carregando or falando or rindo \
			or gesticulando or escalando):
		_proximo_gesto -= delta
		if _gesto == 0 and _proximo_gesto <= 0.0:
			_gesto = _rng.randi_range(1, 3) if _p_sentado > 0.5 \
				else _rng.randi_range(1, 5)
			_gesto_t = 0.0
			_gesto_dur = [0.0, 2.6, 2.2, 3.0, 4.5, 3.6][_gesto]
	elif _gesto > 0 and (carregando or falando or rindo or gesticulando):
		_gesto = 0
		_proximo_gesto = _rng.randf_range(4.5, 9.0)

	var balanco: float = sin(_fase)
	var idle_k: float = (1.0 - movimento) * (1.0 - 0.45 * _p_sentado) * (1.0 - peso_ag)
	# Respiração com fase integrada: frequência muda sem salto.
	# Corrida/cansaço/dor/contaminado aceleram e aprofundam; morto para.
	var cont_ativo: bool = estado_contaminado in ["perseguir", "atacar",
		"fugindo", "recuar_ferido"]
	var resp_freq: float = 1.55 * (1.0 + 0.85 * corrida + 0.75 * _p_cansaco
		+ 0.45 * _p_dor + _cont_peso * (0.55 if cont_ativo else 0.25))
	_resp_fase += delta * resp_freq * (1.0 - _caido)
	var resp_prof: float = (1.0 - 0.35 * movimento) \
		* (1.0 + 0.9 * _p_cansaco + 0.5 * corrida + 0.8 * _suspiro
			+ 0.45 * _cont_peso) * (1.0 - _caido)
	var respirar: float = sin(_resp_fase) * resp_prof
	var pose: Dictionary = {}

	# ---- Pernas: oposição, joelho na passagem, pé rolando, peso.
	var amp_perna: float = (0.28 + 0.3 * movimento + 0.28 * corrida) * ritmo \
		* (0.35 + 0.65 * absf(dir_frente)) * (1.0 - 0.22 * _p_cansaco)
	var peso_perna: float = 0.5 + 0.5 * sin(_tempo * 0.21)
	var quad: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var joelho: Array[float] = [0.0, 0.0]
	var tornozelo: Array[float] = [0.0, 0.0]
	for i: int in 2:
		var phi: float = _fase + PI * float(i)
		var assimetria: float = 1.0 - 0.3 * _p_mancando if i == 1 else 1.0
		# Recuando, o balanço inverte (calcanhar lidera); lateral,
		# a perna abre/fecha em z em vez de balançar pra frente.
		var qx: float = -sin(phi) * amp_perna * assimetria * dir_frente
		var jx: float = 0.05 + 0.1 * corrida \
			+ pow(maxf(0.0, cos(phi - 0.35)), 1.4) \
			* (0.75 * movimento + 0.65 * corrida) * ritmo
		if i == 1:
			jx *= 1.0 - 0.45 * _p_mancando
		var carga: float = peso_perna if i == 0 else 1.0 - peso_perna
		jx += idle_k * carga * 0.14
		qx -= idle_k * carga * 0.05
		qx -= _p_curvado * 0.18
		jx += _p_curvado * 0.28
		var pitch_pe: float = movimento * (-0.1
			+ 0.45 * pow(maxf(0.0, -cos(phi - 1.1)), 1.5)
			- 0.14 * pow(maxf(0.0, cos(phi - 1.57)), 2.0)
			- 0.08 * maxf(0.0, cos(phi)))
		var tx: float = clampf(pitch_pe - (qx + jx) * 0.7 * movimento,
			-0.65, 0.85)
		var lado: float = -1.0 if i == 0 else 1.0
		var qz: float = lado * 0.02 + sin(phi) * 0.34 * dir_lateral * ritmo \
			+ dir_lateral * 0.05 * movimento
		# Terreno/escada: pé acompanha a inclinação, joelho absorve.
		tx += inclinacao_terreno.x * movimento * 0.8
		jx += maxf(inclinacao_terreno.x, 0.0) * 0.55 * movimento
		quad[i] = Vector3(qx, lado * 0.03 + dir_lateral * 0.10 * ritmo, qz)
		joelho[i] = jx
		tornozelo[i] = tx
	var quad_sent: Array[Vector3] = [Vector3(-1.5, -0.09, -0.04),
		Vector3(-1.44, 0.09, 0.04)]
	var joelho_sent: Array[float] = [1.46, 1.52]
	var tornozelo_sent: Array[float] = [0.02,
		0.05 + 0.08 * sin(_tempo * 2.6) * (1.0 - _p_falando)]
	var quad_ag: Array[Vector3] = [Vector3(-1.72, -0.12, -0.06),
		Vector3(-1.62, 0.12, 0.06)]
	var joelho_ag: Array[float] = [2.08, 1.98]
	var tornozelo_ag: Array[float] = [0.5, 0.42]
	for i: int in 2:
		quad[i] = quad[i].lerp(quad_sent[i], _p_sentado).lerp(quad_ag[i], peso_ag)
		joelho[i] = lerpf(lerpf(joelho[i], joelho_sent[i], _p_sentado),
			joelho_ag[i], peso_ag)
		tornozelo[i] = lerpf(lerpf(tornozelo[i], tornozelo_sent[i], _p_sentado),
			tornozelo_ag[i], peso_ag)
	pose["quadril_e"] = quad[0]
	pose["quadril_d"] = quad[1]
	pose["joelho_e"] = Vector3(joelho[0], 0, 0)
	pose["joelho_d"] = Vector3(joelho[1], 0, 0)
	pose["tornozelo_e"] = Vector3(tornozelo[0], 0, 0)
	pose["tornozelo_d"] = Vector3(tornozelo[1], 0, 0)

	# ---- Tronco/bacia: contra-rotação ombros×quadril, peso, respiração.
	# Inércia: acelera = inclina pra frente; freia = corpo segura atrás;
	# curva = inclina pra dentro; terreno compensa metade no tronco.
	var inclinacao: float = (0.03 * movimento + 0.16 * corrida) * dir_frente \
		+ clampf(_acel_local.y * 0.028, -0.14, 0.16) \
		+ inclinacao_terreno.x * 0.45 * movimento \
		+ 0.10 * _p_cansaco * (0.4 + 0.6 * movimento)
	var tronco_pitch: float = inclinacao \
		+ _postura * 0.2 * (1.0 - 0.45 * _p_sentado) \
		+ _p_curvado * 0.34 + peso_ag * 0.38 + _p_sentado * 0.07 \
		+ _p_carregando * 0.07 + _p_mancando * 0.1 * movimento \
		+ _p_falando * 0.032 * sin(_tempo * 2.1) \
		+ 0.014 * respirar * (1.0 - 0.5 * movimento) \
		+ _p_rindo * (-0.05 + 0.055 * sin(_tempo * 7.5))
	var tronco_yaw: float = balanco * 0.1 * movimento * dir_frente \
		+ _p_gesticulando * 0.05 * sin(_tempo * 1.7) \
		+ clampf(_curva_suave * 0.05, -0.16, 0.16) * movimento \
		+ dir_lateral * 0.14 * movimento
	var tronco_roll: float = -balanco * 0.035 * movimento \
		+ _p_mancando * balanco * 0.07 * movimento \
		+ idle_k * 0.032 * sin(_tempo * 0.45) \
		+ _p_sentado * 0.022 * sin(_tempo * 0.38 + 1.3) \
		+ _p_rindo * 0.03 * sin(_tempo * 6.3) \
		+ clampf(-_curva_suave * v * 0.038, -0.20, 0.20) \
		+ clampf(-_acel_local.x * 0.022, -0.12, 0.12) \
		+ inclinacao_terreno.y * 0.5 * movimento \
		+ _impacto_pos.y * 0.55
	tronco_pitch += _impacto_pos.x * 0.55 + _dor_pulso * 0.10 \
		+ _suspiro * 0.05
	pose["tronco"] = Vector3(tronco_pitch, tronco_yaw, tronco_roll)
	pose["bacia"] = Vector3(
		_postura * 0.05 + _p_curvado * 0.12 - _p_sentado * 0.05,
		-balanco * 0.06 * movimento,
		balanco * 0.045 * movimento + idle_k * 0.025 * sin(_tempo * 0.21))
	var escala_alt: float = _altura / 1.9
	var bob: float = (0.5 * cos(2.0 * _fase)) \
		* (0.028 * movimento + 0.05 * corrida) \
		+ _p_mancando * maxf(0.0, balanco) * 0.025 * movimento
	var bacia_y: float = (_juntas.get("bacia", Vector3(0, 0.95, 0)) as Vector3).y
	var raiz_pos := Vector3(
		balanco * 0.022 * movimento + idle_k * 0.018 * sin(_tempo * 0.21)
			+ dir_lateral * 0.03 * movimento
			+ clampf(-_acel_local.x * 0.008, -0.04, 0.04),
		bob + 0.010 * respirar
			- _p_sentado * maxf(bacia_y - 0.46, 0.2)
			- peso_ag * 0.5 * escala_alt - _p_curvado * 0.05 * escala_alt
			- absf(_impacto_pos.x) * 0.05 - _dor_pulso * 0.02,
		0.0)

	# ---- Cabeça/facial: olhar (olhos lideram), piscar, expressão, boca.
	# Parâmetros por expressão: [sobrancelha_y, ângulo interno,
	# pálpebra, boca_x, boca_y, boca_dy, cabeça_pitch, cabeça_roll,
	# multiplicador de piscar]. Misturados pelos pesos suaves.
	var expr_tab: Dictionary = {
		"medo": [0.006, -0.35, 1.16, 0.82, 1.30, -0.001, -0.05, 0.0, 2.2],
		"tristeza": [0.004, -0.42, 0.82, 0.90, 0.72, -0.0025, 0.14, 0.03, 0.8],
		"raiva": [-0.005, 0.48, 0.78, 1.06, 0.55, -0.001, 0.06, 0.0, 0.45],
		"surpresa": [0.009, -0.10, 1.28, 0.72, 1.85, -0.002, -0.09, 0.0, 0.25],
		"sofrimento": [-0.002, -0.30, 0.58, 1.12, 0.82, -0.0015, 0.17, 0.07, 1.9],
		"alegria": [0.002, 0.06, 0.86, 1.34, 1.08, 0.001, -0.03, 0.02, 1.1],
		"contaminado": [-0.002, 0.22, 0.90, 0.96, 1.14, -0.001, 0.08, 0.10, 0.6],
	}
	var ex: Array = [0.0, 0.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0]
	for nome_ex: String in expr_tab.keys():
		var w_ex: float = float(_expr_pesos.get(nome_ex, 0.0))
		if w_ex <= 0.001:
			continue
		var tab: Array = expr_tab[nome_ex] as Array
		for j: int in 9:
			ex[j] = lerpf(float(ex[j]), float(tab[j]), clampf(w_ex, 0.0, 1.0))
	# Alvo de olhar: mundo (olhar_para) vence; senão vagueia por estado.
	if _olhar_dur > 0.0:
		_olhar_dur -= delta
		if _olhar_dur <= 0.0:
			_olhar_ativo = false
	var olhar_fixo: bool = _cont_peso > 0.5 and estado_contaminado in \
		["suspeita", "perseguir", "atacar"]
	_olhar_t -= delta
	if _olhar_ativo and is_inside_tree():
		var local_olho: Vector3 = global_transform.affine_inverse() \
			* _olhar_mundo
		var dist_xz: float = Vector2(local_olho.x, local_olho.z).length()
		_olhar_alvo = Vector2(
			clampf(atan2(local_olho.x, local_olho.z), -0.95, 0.95),
			clampf(-atan2(local_olho.y - _altura * 0.93,
				maxf(dist_xz, 0.2)), -0.55, 0.65))
	elif _olhar_t <= 0.0:
		if olhar_fixo:
			_olhar_alvo = Vector2(_rng.randf_range(-0.05, 0.05),
				_rng.randf_range(-0.02, 0.05))
			_olhar_t = _rng.randf_range(0.7, 1.4)
		elif _cont_peso > 0.5:
			# Desorientação: olhar deriva devagar, para em pontos vazios.
			_olhar_alvo = Vector2(_rng.randf_range(-0.65, 0.65),
				_rng.randf_range(-0.08, 0.30))
			_olhar_t = _rng.randf_range(1.8, 4.2)
		elif falando or gesticulando:
			_olhar_alvo = Vector2(_rng.randf_range(-0.18, 0.18),
				_rng.randf_range(-0.06, 0.08))
			_olhar_t = _rng.randf_range(1.2, 2.5)
		elif movimento > 0.5:
			_olhar_alvo = Vector2(_rng.randf_range(-0.12, 0.12),
				_rng.randf_range(-0.04, 0.1))
			_olhar_t = _rng.randf_range(2.0, 4.0)
		else:
			_olhar_alvo = Vector2(_rng.randf_range(-0.5, 0.5),
				_rng.randf_range(-0.05, 0.18))
			_olhar_t = _rng.randf_range(2.5, 5.5)
	# Sacadas: micro-saltos dos olhos (cabeça não acompanha).
	_sacada_t -= delta
	if _sacada_t <= 0.0:
		_sacada = Vector2(_rng.randf_range(-0.07, 0.07),
			_rng.randf_range(-0.03, 0.03)) * (0.4 if olhar_fixo else 1.0)
		_sacada_t = _rng.randf_range(0.35, 1.3) \
			* (2.2 if _cont_peso > 0.5 and not olhar_fixo else 1.0)
	var olhar_antes: Vector2 = _olhar_atual
	_olhar_atual = _olhar_atual.lerp(_olhar_alvo,
		1.0 - exp(-delta * (3.2 if _cont_peso > 0.5 else 5.0)))
	# Piscar: ritmo pela expressão/cansaço; morto fecha de vez.
	_piscar_t -= delta * float(ex[8]) * (1.0 + 0.5 * _p_cansaco)
	var piscar_y: float = 1.0
	var dur_piscar: float = 0.22 * (1.0 + 0.9 * _p_cansaco)
	if _piscar_t <= 0.0 and not morto:
		_piscar_k += delta / dur_piscar
		if _piscar_k >= 1.0:
			_piscar_k = 0.0
			_piscar_t = _rng.randf_range(2.2, 5.0) \
				* (1.7 if _cont_peso > 0.5 else 1.0)
		else:
			piscar_y = 1.0 - 0.88 * sin(_piscar_k * PI)
	var olho_y: float = piscar_y * float(ex[2]) * (1.0 - 0.35 * _p_rindo) \
		* (1.0 - 0.94 * _caido)
	# Olhos giram antes da cabeça: resíduo alvo-atual + sacada.
	# Ref liberada por fora: recaptura da raiz em vez de usar velha.
	var rosto_ok: bool = is_instance_valid(_boca) \
		and _sobrancelhas.size() == 2
	if rosto_ok:
		for sob_v: Variant in _sobrancelhas:
			if not is_instance_valid(sob_v):
				rosto_ok = false
	if not rosto_ok and not _rosto_falhou:
		_recapturar_rosto()
		# Nó do rosto sumiu de vez nesta raiz: não procura todo frame.
		_rosto_falhou = not is_instance_valid(_boca) \
			or _sobrancelhas.size() != 2 \
			or not is_instance_valid(_sobrancelhas[0])
	var residuo: Vector2 = (_olhar_alvo - olhar_antes) + _sacada
	for olho: Variant in _olhos:
		if is_instance_valid(olho) and olho is Node3D:
			var o3 := olho as Node3D
			o3.scale = Vector3(1.0, maxf(olho_y, 0.03), 1.0)
			o3.rotation = Vector3(
				clampf(residuo.y * 0.55, -0.3, 0.3),
				clampf(residuo.x * 0.55, -0.45, 0.45), 0.0)
	# Sobrancelhas: sobem/descem e o canto interno inclina.
	for lado_sob: int in mini(_sobrancelhas.size(), 2):
		var sob_no: Variant = _sobrancelhas[lado_sob]
		if is_instance_valid(sob_no) and sob_no is Node3D \
				and _sobr_base.size() > lado_sob:
			var base_sob: Array = _sobr_base[lado_sob] as Array
			var sinal_sob: float = -1.0 if lado_sob == 0 else 1.0
			var assimetria_sob: float = _cont_peso * 0.0018 \
				* (1.0 if lado_sob == 0 else -0.4)
			(sob_no as Node3D).position = (base_sob[0] as Vector3) \
				+ Vector3(0.0, float(ex[0]) + assimetria_sob, 0.0)
			var rot_sob: Vector3 = base_sob[1] as Vector3
			rot_sob.z += sinal_sob * float(ex[1]) * 0.55
			(sob_no as Node3D).rotation = rot_sob
	if is_instance_valid(_boca):
		# Fala com envelope de sílaba + pausas (não é seno contínuo).
		var silaba: float = clampf(0.55 + 0.45 * sin(_tempo * 11.3)
			+ 0.30 * sin(_tempo * 23.7 + 1.7), 0.0, 1.15)
		var pausa_fala: float = 1.0 if sin(_tempo * 1.9 + 0.6) > -0.72 \
			else 0.25
		_boca.scale = Vector3(
			float(ex[3]) * (1.0 + 0.30 * _p_rindo),
			float(ex[4]) + _p_falando * 1.25 * silaba * pausa_fala
				+ _p_rindo * 1.8 * (0.7 + 0.3 * sin(_tempo * 7.5)),
			1.0)
		_boca.position = _boca_base + Vector3(0.0, float(ex[5]), 0.0)
		_boca.rotation.z = _dor_pulso * 0.10 + _cont_peso * 0.03 \
			* sin(_tempo * 0.9)
	var cabeca_pitch: float = _postura * 0.16 + _p_curvado * 0.26 \
		- inclinacao * 0.55 + _olhar_atual.y * (1.0 - movimento * 0.6) \
		+ olhar_desvio.y + float(ex[6]) \
		+ 0.13 * _p_cansaco + _dor_pulso * 0.14 + _suspiro * 0.08 \
		+ _impacto_pos.x * 0.8 \
		+ _p_falando * (0.055 * sin(_tempo * 2.6) + 0.03 * sin(_tempo * 4.7)) \
		+ 0.012 * respirar \
		+ _p_rindo * (-0.16 + 0.04 * sin(_tempo * 7.5))
	var cabeca_yaw: float = _olhar_atual.x * (1.0 - movimento * 0.65) \
		- tronco_yaw * 0.55 + olhar_desvio.x \
		+ clampf(-_curva_suave * 0.10, -0.25, 0.25) * movimento \
		+ _p_gesticulando * 0.08 * sin(_tempo * 1.3)
	var cabeca_roll: float = -tronco_roll * 0.5 + float(ex[7]) \
		+ _impacto_pos.y * 0.8 \
		+ _p_falando * 0.03 * sin(_tempo * 1.9)

	# ---- Braços: balanço com atraso, cotovelo variável, misturas.
	var balanco_braco: float = sin(_fase - 0.38)
	var amp_braco: float = (0.18 + 0.3 * movimento + 0.22 * corrida) * ritmo \
		* (0.35 + 0.65 * absf(dir_frente)) * (1.0 - 0.35 * _p_cansaco)
	var cot_base: float = -0.18 * (1.0 - movimento) \
		- (0.32 + 0.55 * corrida) * movimento
	# Braço atrasa em relação à perna e reage à aceleração (inércia);
	# recuando, abre em guarda; lateral, o lado da direção lidera.
	var atraso_braco: float = clampf(-_acel_local.y * 0.05, -0.22, 0.22)
	var guarda_recuo: float = clampf(-dir_frente, 0.0, 1.0) * movimento
	var omb_e := Vector3(balanco_braco * amp_braco * dir_frente
		+ idle_k * 0.03 * respirar + atraso_braco
		- 0.45 * guarda_recuo + 0.12 * _p_cansaco,
		0.0, -0.09 - 0.03 * movimento - 0.22 * guarda_recuo
			- dir_lateral * 0.10 * movimento)
	var omb_d := Vector3(-balanco_braco * amp_braco * dir_frente
			* (1.0 - 0.3 * _p_mancando)
		- idle_k * 0.03 * respirar + atraso_braco
		- 0.45 * guarda_recuo + 0.12 * _p_cansaco,
		0.0, 0.09 + 0.03 * movimento + 0.22 * guarda_recuo
			- dir_lateral * 0.10 * movimento)
	var cot_e := Vector3(cot_base - 0.28 * maxf(0.0, -balanco_braco) * movimento,
		0.0, 0.0)
	var cot_d := Vector3(cot_base - 0.28 * maxf(0.0, balanco_braco) * movimento,
		0.0, 0.0)
	var pulso_e_x: float = -0.12 - 0.1 * sin(_fase - 0.8) * movimento
	var pulso_d_x: float = -0.12 + 0.1 * sin(_fase - 0.8) * movimento
	omb_e.x -= 0.35 * _p_curvado
	omb_d.x -= 0.35 * _p_curvado
	omb_e.z -= 0.12 * _p_curvado
	omb_d.z += 0.12 * _p_curvado
	omb_e = omb_e.lerp(Vector3(-0.3, 0.0, -0.3), _p_sentado)
	omb_d = omb_d.lerp(Vector3(-0.28, 0.0, 0.3), _p_sentado)
	cot_e = cot_e.lerp(Vector3(-1.3, 0.6, 0.0), _p_sentado)
	cot_d = cot_d.lerp(Vector3(-1.15, -0.55, 0.0), _p_sentado)
	omb_e = omb_e.lerp(Vector3(-0.55, 0.0, -0.22), peso_ag)
	omb_d = omb_d.lerp(Vector3(-0.55, 0.0, 0.22), peso_ag)
	cot_e = cot_e.lerp(Vector3(-0.35, 0.0, 0.0), peso_ag)
	cot_d = cot_d.lerp(Vector3(-0.35, 0.0, 0.0), peso_ag)

	# Idle vivo: gestos por FORA do tronco.
	if _gesto > 0:
		_gesto_t += delta
		var k: float = clampf(_gesto_t / _gesto_dur, 0.0, 1.0)
		var peso_gesto: float = sin(k * PI)
		if _gesto == 4:
			peso_gesto = clampf(minf(k / 0.25, (1.0 - k) / 0.25), 0.0, 1.0)
			peso_gesto = peso_gesto * peso_gesto * (3.0 - 2.0 * peso_gesto)
		var g_omb_e := omb_e
		var g_omb_d := omb_d
		var g_cot_e := cot_e
		var g_cot_d := cot_d
		match _gesto:
			1:  # Coçar o cabelo: sobe por fora, cotovelo pra fora.
				g_omb_d = Vector3(-0.3, 0.0, 2.7)
				g_cot_d = Vector3(-2.3 + 0.25 * sin(_gesto_t * 9.0), 0.0, 1.1)
				g_omb_e = Vector3(0.05, 0.0, -0.1)
				g_cot_e = Vector3(-0.3, 0.0, 0.0)
				cabeca_roll -= 0.12 * peso_gesto
			2:  # Limpar o ombro: mão cruza por frente do tronco.
				g_omb_e = Vector3(-0.2, 0.0, 1.05)
				g_cot_e = Vector3(-2.35 + 0.25 * sin(_gesto_t * 7.0), 0.0, 0.0)
				g_omb_d = Vector3(0.05, 0.0, 0.1)
				g_cot_d = Vector3(-0.3, 0.0, 0.0)
				cabeca_pitch += 0.14 * peso_gesto
			3:  # Mão na nuca.
				g_omb_d = Vector3(-0.55, 0.0, 2.85)
				g_cot_d = Vector3(-2.65, 0.0, 1.2)
				g_omb_e = Vector3(0.1, 0.0, -0.35)
				g_cot_e = Vector3(-0.9, 0.0, 0.0)
				cabeca_pitch -= 0.08 * peso_gesto
				cabeca_roll -= 0.08 * peso_gesto
			4:  # Cruzar os braços.
				g_omb_e = Vector3(-0.45, 0.0, 0.5)
				g_omb_d = Vector3(-0.5, 0.0, -0.5)
				g_cot_e = Vector3(-1.3, 1.3, 0.0)
				g_cot_d = Vector3(-1.3, -1.35, 0.0)
				cabeca_yaw += 0.25 * peso_gesto
			5:  # Mão na cintura.
				g_omb_d = Vector3(0.55, 0.0, 0.3)
				g_cot_d = Vector3(-1.75, 0.0, 0.0)
				g_omb_e = Vector3(0.05, 0.0, -0.12)
				g_cot_e = Vector3(-0.35, 0.0, 0.0)
				cabeca_yaw += 0.35 * peso_gesto
				cabeca_pitch -= 0.05 * peso_gesto
		omb_e = omb_e.lerp(g_omb_e, peso_gesto)
		omb_d = omb_d.lerp(g_omb_d, peso_gesto)
		cot_e = cot_e.lerp(g_cot_e, peso_gesto)
		cot_d = cot_d.lerp(g_cot_d, peso_gesto)
		if k >= 1.0:
			_gesto = 0
			_proximo_gesto = _rng.randf_range(4.5, 9.0)

	# Gesto do diretor (prólogo): risada/enfase/suspiro/olhar/servir/
	# beijo/beber/celular — braços e cabeça assumem a animação fina.
	_gesto_dir_t += delta
	if _gesto_dir_t < _gesto_dir_dur:
		var kd: float = clampf(_gesto_dir_t / _gesto_dir_dur, 0.0, 1.0)
		var env: float = sin(kd * PI)
		match _gesto_dir_tipo:
			"risada":
				omb_e = omb_e.lerp(Vector3(-0.3, 0, -0.45), env)
				omb_d = omb_d.lerp(Vector3(-0.3, 0, 0.45), env)
				cot_e = cot_e.lerp(Vector3(-0.8, 0, 0), env)
				cot_d = cot_d.lerp(Vector3(-0.8, 0, 0), env)
				cabeca_pitch -= 0.14 * env
			"enfase":
				omb_d = omb_d.lerp(Vector3(-0.85
					- 0.2 * sin(_gesto_dir_t * 9.0), 0.1, 0.25), env)
				cot_d = cot_d.lerp(Vector3(-0.5, 0, 0), env)
				cabeca_pitch += 0.06 * env
			"suspiro":
				omb_e = omb_e.lerp(Vector3(0.15, 0, -0.05), env)
				omb_d = omb_d.lerp(Vector3(0.15, 0, 0.05), env)
				cabeca_pitch += 0.16 * env
				raiz_pos.y -= 0.02 * env
			"olhar":
				cabeca_yaw += 0.45 * sin(kd * TAU)
			"servir":
				omb_d = omb_d.lerp(Vector3(-0.95, 0, 0.15), env)
				cot_d = cot_d.lerp(Vector3(-0.25, 0, 0), env)
				pose["tronco"] = (pose["tronco"] as Vector3) \
					+ Vector3(0.14 * env, 0, 0)
			"beijo":
				pose["tronco"] = (pose["tronco"] as Vector3) \
					+ Vector3(0.2 * env, 0, 0)
				cabeca_pitch += 0.1 * env
			"beber":
				omb_d = omb_d.lerp(Vector3(-0.5, 0, 0.35), env)
				cot_d = cot_d.lerp(Vector3(-2.2, 0, 0), env)
				cabeca_pitch -= 0.12 * env
			"celular":
				var segurar: float = clampf(
					minf(kd / 0.18, (1.0 - kd) / 0.18), 0.0, 1.0)
				omb_e = omb_e.lerp(Vector3(-0.55, -0.2, -0.15), segurar)
				omb_d = omb_d.lerp(Vector3(-0.55, 0.2, 0.15), segurar)
				cot_e = cot_e.lerp(Vector3(-1.15, 0.3, 0), segurar)
				cot_d = cot_d.lerp(Vector3(-1.15, -0.3, 0), segurar)
				cabeca_pitch += 0.22 * segurar

	# Conversa e risada.
	var amp_conversa: float = maxf(_p_gesticulando, _p_falando * 0.68) \
		* (1.0 - _p_carregando) * (1.0 - 0.35 * movimento)
	if amp_conversa > 0.001:
		var g_e: float = sin(_tempo * 2.7 + 2.1)
		var g_d: float = sin(_tempo * 2.7)
		omb_e = omb_e.lerp(Vector3(-0.58 - 0.28 * g_e, -0.15,
			-0.3 - 0.1 * cos(_tempo * 2.2)), amp_conversa)
		omb_d = omb_d.lerp(Vector3(-0.58 - 0.32 * g_d, 0.15,
			0.3 + 0.1 * sin(_tempo * 2.4)), amp_conversa)
		cot_e = cot_e.lerp(Vector3(-0.85 - 0.35 * sin(_tempo * 3.4 + 1.0),
			0.0, 0.0), amp_conversa)
		cot_d = cot_d.lerp(Vector3(-0.85 - 0.4 * sin(_tempo * 3.4),
			0.0, 0.0), amp_conversa)
		pulso_e_x = lerpf(pulso_e_x, -0.35 + 0.2 * sin(_tempo * 3.1),
			amp_conversa)
		pulso_d_x = lerpf(pulso_d_x, -0.35 - 0.2 * sin(_tempo * 3.1),
			amp_conversa)
	var peso_riso: float = _p_rindo * (1.0 - _p_carregando)
	if peso_riso > 0.001:
		var treme: float = 0.06 * sin(_tempo * 7.5)
		omb_e = omb_e.lerp(Vector3(-0.28 + treme, 0.0, -0.42), peso_riso)
		var omb_d_riso := Vector3(-0.28 - treme, 0.0, 0.42).lerp(
			Vector3(0.05, 0.0, 0.32), _p_sentado)
		omb_d = omb_d.lerp(omb_d_riso, peso_riso)
		cot_e = cot_e.lerp(Vector3(-0.75, 0.0, 0.0), peso_riso)
		cot_d = cot_d.lerp(Vector3(-0.75, 0.0, 0.0).lerp(
			Vector3(-1.8, -0.8, 0.0), _p_sentado), peso_riso)
	if _p_carregando > 0.001:
		omb_e = omb_e.lerp(Vector3(-0.72, -0.1, -0.2), _p_carregando)
		omb_d = omb_d.lerp(Vector3(-0.72, 0.1, 0.2), _p_carregando)
		cot_e = cot_e.lerp(Vector3(-0.75, 0.0, 0.0), _p_carregando)
		cot_d = cot_d.lerp(Vector3(-0.75, 0.0, 0.0), _p_carregando)
		pulso_e_x = lerpf(pulso_e_x, -0.15, _p_carregando)
		pulso_d_x = lerpf(pulso_d_x, -0.15, _p_carregando)

	pose["cabeca"] = Vector3(cabeca_pitch, cabeca_yaw, cabeca_roll)
	pose["ombro_e"] = omb_e
	pose["ombro_d"] = omb_d
	pose["cotovelo_e"] = cot_e
	pose["cotovelo_d"] = cot_d
	pose["pulso_e"] = Vector3(pulso_e_x, 0, 0)
	pose["pulso_d"] = Vector3(pulso_d_x, 0, 0)

	# ---- Camada contaminado/cansaço/dor/morte sobre a pose montada.
	if _cont_peso > 0.001 or _p_dor > 0.001 or _caido > 0.001:
		var est: String = estado_contaminado
		var tremor_amp: float = _cont_peso * (0.020
			+ 0.016 * _cont_alerta
			+ (0.018 if est in ["perseguir", "atacar", "fugindo"] else 0.0))
		var tremor: float = sin(_tempo * 23.0) + 0.6 * sin(_tempo * 31.7 + 1.3)
		var tremor2: float = sin(_tempo * 19.3 + 2.1) \
			+ 0.6 * sin(_tempo * 27.9)
		var curv_cont: float = _cont_peso * (0.16
			+ (0.10 if est in ["repouso", "patrulha", "buscar"] else 0.0)
			+ (0.06 if est == "perseguir" else 0.0))
		var cab: Vector3 = pose["cabeca"] as Vector3
		cab.x += curv_cont * 0.55 + tremor * tremor_amp * 0.7
		cab.z += _cont_peso * 0.11 + tremor2 * tremor_amp * 0.6
		if est in ["repouso", "investigar", "buscar", "perder_alvo"]:
			cab.y += _cont_peso * 0.16 * sin(_tempo * 0.43 + 1.0)
		pose["cabeca"] = cab
		var tro: Vector3 = pose["tronco"] as Vector3
		tro.x += curv_cont + tremor2 * tremor_amp * 0.45
		tro.z += _cont_peso * 0.045 + tremor * tremor_amp * 0.4
		pose["tronco"] = tro
		# Braço pendurado assimétrico + dedos em garra (fechar abaixo).
		var oe: Vector3 = pose["ombro_e"] as Vector3
		var od: Vector3 = pose["ombro_d"] as Vector3
		oe.x += _cont_peso * 0.22 + tremor * tremor_amp * 1.4
		od.x += _cont_peso * 0.05 + tremor2 * tremor_amp * 1.4
		oe.z -= _cont_peso * 0.10
		od.z += _cont_peso * 0.16
		if est == "suspeita":
			# Congela e foca: tronco sobe, braços param meio caminho.
			tro.x -= _cont_peso * 0.10
			pose["tronco"] = tro
			oe = oe.lerp(Vector3(-0.25, 0, -0.28), _cont_peso * 0.7)
			od = od.lerp(Vector3(-0.25, 0, 0.28), _cont_peso * 0.7)
		elif est == "atacar":
			# Telegraph 0,45s (IA): encolhe e levanta o braço, depois golpe.
			var tele: float = clampf(_ataque_t / 0.45, 0.0, 1.0)
			var golpe: float = clampf((_ataque_t - 0.45) / 0.22, 0.0, 1.0)
			var encolhe: float = sin(tele * PI * 0.5) * (1.0 - golpe)
			tro.x += _cont_peso * (0.22 * encolhe + 0.30 * golpe)
			pose["tronco"] = tro
			od = od.lerp(Vector3(-2.35, 0, 0.45), _cont_peso * encolhe)
			od = od.lerp(Vector3(-0.75, 0.25, 0.10), _cont_peso * golpe)
			oe = oe.lerp(Vector3(0.35, 0, -0.40),
				_cont_peso * maxf(encolhe, golpe))
			raiz_pos.y -= _cont_peso * 0.07 * encolhe
		elif est in ["recuar_ferido", "fugindo"]:
			# Guarda o lado ferido, recua de frente pra ameaça.
			oe = oe.lerp(Vector3(-0.85, 0.35, -0.10), _cont_peso * 0.8)
			od = od.lerp(Vector3(-0.55, -0.2, 0.35), _cont_peso * 0.6)
		pose["ombro_e"] = oe
		pose["ombro_d"] = od
		if _p_dor > 0.001:
			# Mão protege o tronco no pulso de dor.
			var guarda: float = clampf(_p_dor * 0.45 + _dor_pulso * 0.6,
				0.0, 1.0) * (1.0 - _p_carregando)
			pose["ombro_d"] = (pose["ombro_d"] as Vector3).lerp(
				Vector3(-0.62, -0.42, 0.06), guarda)
			pose["cotovelo_d"] = (pose["cotovelo_d"] as Vector3).lerp(
				Vector3(-1.55, -0.5, 0), guarda)
		if _caido > 0.001:
			# Morte/neutralizado: corpo cede e assenta (sem respawn seco).
			var pose_caido: Dictionary = {
				"bacia": Vector3(-1.40, 0.06, 0.05),
				"tronco": Vector3(-0.06, 0.10, 0.08),
				"cabeca": Vector3(0.30, 0.42, 0.10),
				"ombro_e": Vector3(0.30, 0, -0.55),
				"ombro_d": Vector3(-0.20, 0, 0.62),
				"cotovelo_e": Vector3(-0.35, 0, 0),
				"cotovelo_d": Vector3(-0.55, -0.3, 0),
				"quadril_e": Vector3(-0.12, -0.05, -0.10),
				"quadril_d": Vector3(-0.38, 0.12, 0.14),
				"joelho_e": Vector3(0.16, 0, 0),
				"joelho_d": Vector3(0.58, 0, 0),
				"tornozelo_e": Vector3(0.40, 0, 0),
				"tornozelo_d": Vector3(0.34, 0, 0)}
			for nome_c: String in pose_caido.keys():
				if pose.has(nome_c):
					pose[nome_c] = (pose[nome_c] as Vector3).lerp(
						pose_caido[nome_c] as Vector3, _caido)
			raiz_pos = raiz_pos.lerp(Vector3(0.06, -0.60, -0.10), _caido)

	# Escalada sobrescreve a pose (mistura nas pontas p/ não estalar).
	if escalando:
		var esc: Dictionary = _pose_escalada(_escalada_tipo, _escalada_t)
		var peso_esc: float = clampf(minf(_escalada_t / 0.1,
			(1.0 - _escalada_t) / 0.1), 0.0, 1.0)
		peso_esc = peso_esc * peso_esc * (3.0 - 2.0 * peso_esc)
		for nome: String in esc.keys():
			if nome == "_raiz_y":
				raiz_pos.y = lerpf(raiz_pos.y, float(esc[nome]), peso_esc)
			elif pose.has(nome):
				pose[nome] = (pose[nome] as Vector3).lerp(
					esc[nome] as Vector3, peso_esc)
			else:
				pose[nome] = (esc[nome] as Vector3) * peso_esc

	# Animação do diretor (tocar_animacao) mistura por cima da pose
	# base com peso suave — entrada/saída sem corte seco.
	var anim: Dictionary = _amostrar_animacao(delta)
	if not anim.is_empty():
		var peso_anim: float = float(anim["peso"])
		var pose_anim: Dictionary = anim["pose"] as Dictionary
		for nome_a: String in pose_anim.keys():
			if pose.has(nome_a):
				pose[nome_a] = (pose[nome_a] as Vector3).lerp(
					pose_anim[nome_a] as Vector3, peso_anim)
			else:
				pose[nome_a] = (pose_anim[nome_a] as Vector3) * peso_anim
		var raiz_anim: Vector3 = anim["raiz"] as Vector3
		raiz_pos = raiz_pos.lerp(raiz_anim, peso_anim)
		# Anim sem queda de assento (mexer_celular, comer...) nao pode
		# apagar o drop do sentado: perna sentada + bacia em pe =
		# empoleirado no sofa. So sentar_* codifica a queda na raiz.
		if raiz_anim.y > -0.2 and _p_sentado > 0.01:
			raiz_pos.y -= _p_sentado * maxf(bacia_y - 0.46, 0.2) * peso_anim
		if _boca != null and _anim_boca != "":
			var boca_y: float = _boca.scale.y
			match _anim_boca:
				"mastigar":
					boca_y = 1.0 + 0.55 * absf(sin(_anim_t * 7.0))
				"tossir":
					boca_y = 1.0 + 1.5 * pow(absf(sin(_anim_t * 5.2)), 3.0)
				"chamar":
					boca_y = 1.0 + 1.1 * (0.5 + 0.5 * sin(_anim_t * 3.4))
				"aberta":
					boca_y = 1.7
			_boca.scale.y = lerpf(_boca.scale.y, boca_y, peso_anim)

	# Aplica nos ossos.
	for nome: String in pose.keys():
		if _ossos.has(nome):
			_esqueleto.set_bone_pose_rotation(int(_ossos[nome]),
				Quaternion.from_euler(pose[nome] as Vector3))
	# Respiração no tronco + ombros sobem de leve.
	if _ossos.has("tronco"):
		var esc_resp: float = 1.0 + 0.02 * respirar \
			+ _p_falando * 0.006 * sin(_tempo * 2.2)
		_esqueleto.set_bone_pose_scale(int(_ossos["tronco"]),
			Vector3(esc_resp, 1.0, esc_resp))
	# Dedos: relaxados, fecham carregando/escalando/celular.
	var fechar: float = 0.18 + 0.1 * sin(_tempo * 0.9)
	fechar = maxf(fechar, _p_carregando * 0.85)
	if escalando:
		fechar = maxf(fechar, 0.9)
	if _gesto_dir_tipo == "celular" and _gesto_dir_t < _gesto_dir_dur:
		fechar = maxf(fechar, 0.65)
	if _anim_nome in ["mexer_celular", "digitar"]:
		fechar = maxf(fechar, 0.65 * _anim_peso)
	if _anim_nome in ["recarregar", "trocar_equipamento", "pegar_objeto",
			"examinar_objeto"]:
		fechar = maxf(fechar, 0.75 * _anim_peso)
	fechar = maxf(fechar, _cont_peso * 0.55)
	fechar *= 1.0 - 0.85 * _caido
	_fechar_dedos(fechar)
	if is_instance_valid(_raiz):
		_raiz.position = raiz_pos


func _fechar_dedos(k: float) -> void:
	var nomes: Array[String] = ["polegar", "indicador", "medio",
		"anelar", "mindinho"]
	for lado: int in 2:
		var sufixo: String = "_e" if lado == 0 else "_d"
		var sinal: float = 1.0 if lado == 0 else -1.0
		for fi: int in 5:
			var base: String = nomes[fi] + sufixo
			var forca: float = k * (0.55 if fi == 0 else 1.0)
			if _ossos.has(base):
				_esqueleto.set_bone_pose_rotation(int(_ossos[base]),
					Quaternion.from_euler(Vector3(0, 0, sinal * forca * 0.9)))
			if _ossos.has(base + "_meio"):
				_esqueleto.set_bone_pose_rotation(int(_ossos[base + "_meio"]),
					Quaternion.from_euler(Vector3(0, 0, sinal * forca * 0.8)))


# ------------------------------------------------------------- escalada
## Três animações distintas por altura do obstáculo, em quadros-chave
## [t, pose, raiz_y]: antecipação, apoio de mãos/pés, transferência de
## peso e absorção na aterrissagem. O player move a raiz (root motion);
## aqui mora só o corpo. Roupa/mochila reagem pelo tecido/osso.
func _pose_escalada(tipo: String, t: float) -> Dictionary:
	var quadros: Array = []
	match tipo:
		"pequeno":  # vault: mão apoia, pernas passam por cima
			quadros = [
				[0.0, {"tronco": Vector3(0.12, 0, 0),
					"ombro_e": Vector3(0.3, 0, -0.15),
					"ombro_d": Vector3(0.3, 0, 0.15),
					"cotovelo_e": Vector3(-0.4, 0, 0),
					"cotovelo_d": Vector3(-0.4, 0, 0),
					"quadril_e": Vector3(-0.25, 0, -0.05),
					"quadril_d": Vector3(0.15, 0, 0.05),
					"joelho_e": Vector3(0.5, 0, 0),
					"joelho_d": Vector3(0.35, 0, 0),
					"cabeca": Vector3(0.15, 0, 0)}, -0.08],
				[0.3, {"tronco": Vector3(0.38, -0.15, 0.08),
					"ombro_d": Vector3(-0.75, 0, 0.3),
					"cotovelo_d": Vector3(-0.25, 0, 0),
					"ombro_e": Vector3(0.45, 0, -0.35),
					"cotovelo_e": Vector3(-0.6, 0, 0),
					"quadril_e": Vector3(-1.15, -0.2, -0.25),
					"joelho_e": Vector3(1.5, 0, 0),
					"quadril_d": Vector3(0.35, 0, 0.1),
					"joelho_d": Vector3(0.25, 0, 0),
					"cabeca": Vector3(-0.05, 0.1, 0)}, 0.02],
				[0.6, {"tronco": Vector3(0.42, 0.12, -0.06),
					"ombro_d": Vector3(-0.55, 0, 0.45),
					"cotovelo_d": Vector3(-0.5, 0, 0),
					"ombro_e": Vector3(-0.3, 0, -0.5),
					"cotovelo_e": Vector3(-0.7, 0, 0),
					"quadril_e": Vector3(-0.85, 0, -0.15),
					"joelho_e": Vector3(0.7, 0, 0),
					"quadril_d": Vector3(-0.95, 0, 0.3),
					"joelho_d": Vector3(1.35, 0, 0),
					"cabeca": Vector3(0.05, -0.1, 0)}, 0.05],
				[0.85, {"tronco": Vector3(0.3, 0, 0),
					"ombro_e": Vector3(-0.35, 0, -0.4),
					"ombro_d": Vector3(-0.35, 0, 0.4),
					"cotovelo_e": Vector3(-0.6, 0, 0),
					"cotovelo_d": Vector3(-0.6, 0, 0),
					"quadril_e": Vector3(-0.55, 0, -0.08),
					"quadril_d": Vector3(-0.4, 0, 0.08),
					"joelho_e": Vector3(0.95, 0, 0),
					"joelho_d": Vector3(0.8, 0, 0),
					"tornozelo_e": Vector3(0.35, 0, 0),
					"tornozelo_d": Vector3(0.3, 0, 0),
					"cabeca": Vector3(0.12, 0, 0)}, -0.16],
				[1.0, {"tronco": Vector3(0.05, 0, 0),
					"ombro_e": Vector3(-0.1, 0, -0.12),
					"ombro_d": Vector3(-0.1, 0, 0.12),
					"cotovelo_e": Vector3(-0.3, 0, 0),
					"cotovelo_d": Vector3(-0.3, 0, 0),
					"quadril_e": Vector3(-0.08, 0, -0.03),
					"quadril_d": Vector3(0.05, 0, 0.03),
					"joelho_e": Vector3(0.18, 0, 0),
					"joelho_d": Vector3(0.14, 0, 0),
					"cabeca": Vector3(0.02, 0, 0)}, 0.0],
			]
		"medio":  # mãos no topo, joelho sobe, tronco passa por cima
			quadros = [
				[0.0, {"tronco": Vector3(0.1, 0, 0),
					"ombro_e": Vector3(-1.5, 0, -0.25),
					"ombro_d": Vector3(-1.5, 0, 0.25),
					"cotovelo_e": Vector3(-0.35, 0, 0),
					"cotovelo_d": Vector3(-0.35, 0, 0),
					"quadril_e": Vector3(-0.15, 0, -0.05),
					"quadril_d": Vector3(0.1, 0, 0.05),
					"joelho_e": Vector3(0.3, 0, 0),
					"joelho_d": Vector3(0.25, 0, 0),
					"cabeca": Vector3(-0.12, 0, 0)}, -0.05],
				[0.35, {"tronco": Vector3(0.3, 0.08, 0),
					"ombro_e": Vector3(-1.15, 0, -0.35),
					"ombro_d": Vector3(-1.05, 0, 0.35),
					"cotovelo_e": Vector3(-0.85, 0, 0),
					"cotovelo_d": Vector3(-0.95, 0, 0),
					"quadril_d": Vector3(-1.65, 0, 0.3),
					"joelho_d": Vector3(2.0, 0, 0),
					"quadril_e": Vector3(0.25, 0, -0.08),
					"joelho_e": Vector3(0.2, 0, 0),
					"tornozelo_d": Vector3(0.5, 0, 0),
					"cabeca": Vector3(-0.02, 0, 0)}, 0.04],
				[0.65, {"tronco": Vector3(0.55, -0.1, 0.05),
					"ombro_e": Vector3(-0.8, 0, -0.45),
					"ombro_d": Vector3(-0.7, 0, 0.4),
					"cotovelo_e": Vector3(-0.55, 0, 0),
					"cotovelo_d": Vector3(-0.65, 0, 0),
					"quadril_d": Vector3(-1.35, 0, 0.22),
					"joelho_d": Vector3(1.55, 0, 0),
					"quadril_e": Vector3(-0.75, 0, -0.2),
					"joelho_e": Vector3(1.25, 0, 0),
					"cabeca": Vector3(0.1, 0.08, 0)}, 0.03],
				[0.85, {"tronco": Vector3(0.35, 0, 0),
					"ombro_e": Vector3(-0.45, 0, -0.4),
					"ombro_d": Vector3(-0.45, 0, 0.4),
					"cotovelo_e": Vector3(-0.6, 0, 0),
					"cotovelo_d": Vector3(-0.6, 0, 0),
					"quadril_e": Vector3(-0.85, 0, -0.1),
					"quadril_d": Vector3(-0.65, 0, 0.1),
					"joelho_e": Vector3(1.35, 0, 0),
					"joelho_d": Vector3(1.1, 0, 0),
					"tornozelo_e": Vector3(0.4, 0, 0),
					"tornozelo_d": Vector3(0.35, 0, 0),
					"cabeca": Vector3(0.14, 0, 0)}, -0.2],
				[1.0, {"tronco": Vector3(0.05, 0, 0),
					"ombro_e": Vector3(-0.1, 0, -0.12),
					"ombro_d": Vector3(-0.1, 0, 0.12),
					"cotovelo_e": Vector3(-0.3, 0, 0),
					"cotovelo_d": Vector3(-0.3, 0, 0),
					"quadril_e": Vector3(-0.08, 0, -0.03),
					"quadril_d": Vector3(0.05, 0, 0.03),
					"joelho_e": Vector3(0.18, 0, 0),
					"joelho_d": Vector3(0.14, 0, 0),
					"cabeca": Vector3(0.02, 0, 0)}, 0.0],
			]
		_:  # grande: alcança alto, puxa, cotovelo por cima, rola
			quadros = [
				[0.0, {"tronco": Vector3(-0.05, 0, 0),
					"ombro_e": Vector3(-2.75, 0, -0.2),
					"ombro_d": Vector3(-2.75, 0, 0.2),
					"cotovelo_e": Vector3(-0.2, 0, 0),
					"cotovelo_d": Vector3(-0.2, 0, 0),
					"quadril_e": Vector3(-0.1, 0, -0.05),
					"quadril_d": Vector3(0.08, 0, 0.05),
					"joelho_e": Vector3(0.25, 0, 0),
					"joelho_d": Vector3(0.2, 0, 0),
					"tornozelo_e": Vector3(-0.35, 0, 0),
					"tornozelo_d": Vector3(-0.35, 0, 0),
					"cabeca": Vector3(-0.3, 0, 0)}, 0.03],
				[0.3, {"tronco": Vector3(0.12, 0.06, 0),
					"ombro_e": Vector3(-2.35, 0, -0.35),
					"ombro_d": Vector3(-2.25, 0, 0.35),
					"cotovelo_e": Vector3(-1.15, 0, 0),
					"cotovelo_d": Vector3(-1.3, 0, 0),
					"quadril_d": Vector3(-1.5, 0, 0.28),
					"joelho_d": Vector3(1.95, 0, 0),
					"quadril_e": Vector3(0.2, 0, -0.08),
					"joelho_e": Vector3(0.35, 0, 0),
					"tornozelo_d": Vector3(0.55, 0, 0),
					"cabeca": Vector3(-0.15, 0, 0)}, 0.05],
				[0.55, {"tronco": Vector3(0.42, -0.08, 0.06),
					"ombro_e": Vector3(-1.55, 0, -0.55),
					"ombro_d": Vector3(-1.3, 0, 0.45),
					"cotovelo_e": Vector3(-1.5, 0, 0.4),
					"cotovelo_d": Vector3(-1.1, 0, 0),
					"quadril_d": Vector3(-1.45, 0, 0.24),
					"joelho_d": Vector3(1.7, 0, 0),
					"quadril_e": Vector3(-0.55, 0, -0.18),
					"joelho_e": Vector3(1.1, 0, 0),
					"cabeca": Vector3(0.02, 0.06, 0)}, 0.02],
				[0.78, {"tronco": Vector3(0.62, 0.1, -0.05),
					"ombro_e": Vector3(-0.85, 0, -0.5),
					"ombro_d": Vector3(-0.75, 0, 0.45),
					"cotovelo_e": Vector3(-0.7, 0, 0),
					"cotovelo_d": Vector3(-0.8, 0, 0),
					"quadril_e": Vector3(-1.15, 0, -0.18),
					"joelho_e": Vector3(1.6, 0, 0),
					"quadril_d": Vector3(-0.9, 0, 0.16),
					"joelho_d": Vector3(1.25, 0, 0),
					"cabeca": Vector3(0.16, -0.06, 0)}, -0.04],
				[0.92, {"tronco": Vector3(0.38, 0, 0),
					"ombro_e": Vector3(-0.45, 0, -0.42),
					"ombro_d": Vector3(-0.45, 0, 0.42),
					"cotovelo_e": Vector3(-0.65, 0, 0),
					"cotovelo_d": Vector3(-0.65, 0, 0),
					"quadril_e": Vector3(-0.8, 0, -0.1),
					"quadril_d": Vector3(-0.6, 0, 0.1),
					"joelho_e": Vector3(1.3, 0, 0),
					"joelho_d": Vector3(1.05, 0, 0),
					"tornozelo_e": Vector3(0.4, 0, 0),
					"tornozelo_d": Vector3(0.35, 0, 0),
					"cabeca": Vector3(0.14, 0, 0)}, -0.22],
				[1.0, {"tronco": Vector3(0.05, 0, 0),
					"ombro_e": Vector3(-0.1, 0, -0.12),
					"ombro_d": Vector3(-0.1, 0, 0.12),
					"cotovelo_e": Vector3(-0.3, 0, 0),
					"cotovelo_d": Vector3(-0.3, 0, 0),
					"quadril_e": Vector3(-0.08, 0, -0.03),
					"quadril_d": Vector3(0.05, 0, 0.03),
					"joelho_e": Vector3(0.18, 0, 0),
					"joelho_d": Vector3(0.14, 0, 0),
					"cabeca": Vector3(0.02, 0, 0)}, 0.0],
			]
	# Interpola entre quadros (suavização smoothstep no trecho).
	var a: Array = quadros[0]
	var b: Array = quadros[quadros.size() - 1]
	for i: int in quadros.size() - 1:
		if t >= float(quadros[i][0]) and t <= float(quadros[i + 1][0]):
			a = quadros[i]
			b = quadros[i + 1]
			break
	var span: float = maxf(float(b[0]) - float(a[0]), 0.0001)
	var k: float = clampf((t - float(a[0])) / span, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var out: Dictionary = {}
	var pa: Dictionary = a[1]
	var pb: Dictionary = b[1]
	for nome: String in pa.keys():
		out[nome] = (pa[nome] as Vector3).lerp(
			pb.get(nome, pa[nome]) as Vector3, k)
	for nome: String in pb.keys():
		if not out.has(nome):
			out[nome] = (pb[nome] as Vector3) * k
	out["_raiz_y"] = lerpf(float(a[2]), float(b[2]), k)
	return out


# ------------------------------------------------- animações do diretor
## tocar_animacao(nome): 30 ações com antecipação/absorção e blend
## suave. Cíclicas rodam até parar_animacao(); transições seguram a
## pose final. Retorna false se o nome não existe (diretor não quebra).
func animacoes_disponiveis() -> Array:
	if _anims.is_empty():
		_anims = _definir_anims()
	var nomes: Array = _anims.keys()
	nomes.sort()
	return nomes


func tocar_animacao(nome: String, duracao: float = -1.0) -> bool:
	if _anims.is_empty():
		_anims = _definir_anims()
	if not _anims.has(nome):
		return false
	var def: Dictionary = _anims[nome] as Dictionary
	# Crossfade de verdade: guarda a pose amostrada da animação
	# anterior e mistura pra nova em 0,28s (trocar de ação não corta).
	if _anim_nome != "" and _anim_nome != nome and _anim_peso > 0.01 \
			and not _ultima_pose_anim.is_empty():
		_cross_pose = _ultima_pose_anim.duplicate()
		_cross_raiz = _ultima_raiz_anim
		_cross_t = 0.0
	_anim_nome = nome
	animacao_atual = nome
	_anim_t = 0.0
	_anim_dur = duracao if duracao > 0.05 else float(def["dur"])
	_anim_loop = bool(def.get("loop", false))
	_anim_segura = bool(def.get("segura", false))
	_anim_boca = str(def.get("boca", ""))
	_anim_saindo = false
	_anim_avisou = false
	if nome in ["levantar_mesa", "levantar_sofa", "levantar_cama",
			"levantar_chao"]:
		sentado = false
		morto = false
	elif nome == "morte":
		morto = true
		definir_expressao("sofrimento", 0.9, 2.2)
	elif morto and nome != "morte":
		morto = false
	set_process(true)
	return true


func parar_animacao() -> void:
	if _anim_nome != "":
		_anim_saindo = true


func _amostrar_animacao(delta: float) -> Dictionary:
	if _anim_nome == "" and _anim_peso <= 0.001:
		return {}
	if _anim_nome != "":
		_anim_t += delta
		if _anim_segura and not _anim_avisou and _anim_t >= _anim_dur:
			_anim_avisou = true
			animacao_terminou.emit(_anim_nome)
		var fim: bool = not _anim_loop and not _anim_segura \
			and _anim_t >= _anim_dur
		if fim and not _anim_saindo:
			_anim_saindo = true
			if _anim_nome == "sentar_mesa":
				sentado = true
			animacao_terminou.emit(_anim_nome)
	var alvo: float = 0.0 if _anim_saindo else 1.0
	_anim_peso = move_toward(_anim_peso, alvo, delta * 3.2)
	if _anim_peso <= 0.001 and _anim_saindo:
		_anim_nome = ""
		animacao_atual = ""
		_anim_boca = ""
		return {}
	var def: Dictionary = _anims[_anim_nome] as Dictionary
	var quadros: Array = def["quadros"] as Array
	var fase: float = _anim_t / maxf(_anim_dur, 0.01)
	fase = fmod(fase, 1.0) if _anim_loop else clampf(fase, 0.0, 1.0)
	var a: Array = quadros[0]
	var b: Array = quadros[quadros.size() - 1]
	for i: int in quadros.size() - 1:
		if fase >= float(quadros[i][0]) and fase <= float(quadros[i + 1][0]):
			a = quadros[i]
			b = quadros[i + 1]
			break
	var span: float = maxf(float(b[0]) - float(a[0]), 0.0001)
	var k: float = clampf((fase - float(a[0])) / span, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var pa: Dictionary = a[1] as Dictionary
	var pb: Dictionary = b[1] as Dictionary
	var pose: Dictionary = {}
	for nome: String in pa.keys():
		pose[nome] = (pa[nome] as Vector3).lerp(
			pb.get(nome, pa[nome]) as Vector3, k)
	for nome2: String in pb.keys():
		if not pose.has(nome2):
			pose[nome2] = (pb[nome2] as Vector3) * k
	var raiz: Vector3 = (a[2] as Vector3).lerp(b[2] as Vector3, k)
	if _cross_t < 1.0 and not _cross_pose.is_empty():
		_cross_t = minf(_cross_t + delta / 0.28, 1.0)
		var kc: float = _cross_t * _cross_t * (3.0 - 2.0 * _cross_t)
		for nome_x: String in _cross_pose.keys():
			if pose.has(nome_x):
				pose[nome_x] = (_cross_pose[nome_x] as Vector3).lerp(
					pose[nome_x] as Vector3, kc)
			else:
				pose[nome_x] = (_cross_pose[nome_x] as Vector3) * (1.0 - kc)
		raiz = _cross_raiz.lerp(raiz, kc)
	_ultima_pose_anim = pose.duplicate()
	_ultima_raiz_anim = raiz
	var peso: float = _anim_peso * _anim_peso * (3.0 - 2.0 * _anim_peso)
	return {"pose": pose, "raiz": raiz, "peso": peso}


## Quadros-chave [fase, pose, raiz]. Convenções de eixo iguais às da
## pose base. Raiz = deslocamento a partir de em pé (y negativo senta/
## deita). Toda transição tem antecipação (prepara) e absorção (passa
## um tico e volta) — nada de corte seco nem robô linear.
func _definir_anims() -> Dictionary:
	var pe: Dictionary = {
		"tronco": Vector3(0.03, 0, 0), "cabeca": Vector3(0, 0, 0),
		"ombro_e": Vector3(0, 0, -0.10), "ombro_d": Vector3(0, 0, 0.10),
		"cotovelo_e": Vector3(-0.22, 0, 0), "cotovelo_d": Vector3(-0.22, 0, 0),
		"pulso_e": Vector3(-0.1, 0, 0), "pulso_d": Vector3(-0.1, 0, 0),
		"quadril_e": Vector3(-0.04, 0, -0.03), "quadril_d": Vector3(0.03, 0, 0.03),
		"joelho_e": Vector3(0.08, 0, 0), "joelho_d": Vector3(0.06, 0, 0),
		"tornozelo_e": Vector3(0, 0, 0), "tornozelo_d": Vector3(0, 0, 0),
		"bacia": Vector3(0, 0, 0)}
	var sent_mesa: Dictionary = {
		"tronco": Vector3(0.10, 0, 0), "cabeca": Vector3(-0.04, 0, 0),
		"ombro_e": Vector3(-0.32, 0, -0.30), "ombro_d": Vector3(-0.30, 0, 0.30),
		"cotovelo_e": Vector3(-1.28, 0.55, 0), "cotovelo_d": Vector3(-1.14, -0.5, 0),
		"quadril_e": Vector3(-1.5, -0.09, -0.04), "quadril_d": Vector3(-1.44, 0.09, 0.04),
		"joelho_e": Vector3(1.46, 0, 0), "joelho_d": Vector3(1.52, 0, 0),
		"tornozelo_e": Vector3(0.02, 0, 0), "tornozelo_d": Vector3(0.05, 0, 0),
		"bacia": Vector3(-0.05, 0, 0)}
	var sent_sofa: Dictionary = sent_mesa.duplicate()
	sent_sofa["tronco"] = Vector3(0.02, 0, 0.03)
	sent_sofa["quadril_e"] = Vector3(-1.32, -0.14, -0.10)
	sent_sofa["quadril_d"] = Vector3(-1.26, 0.14, 0.10)
	sent_sofa["joelho_e"] = Vector3(1.30, 0, 0)
	sent_sofa["joelho_d"] = Vector3(1.36, 0, 0)
	sent_sofa["ombro_e"] = Vector3(-0.12, 0, -0.48)
	sent_sofa["ombro_d"] = Vector3(-0.12, 0, 0.48)
	sent_sofa["cotovelo_e"] = Vector3(-0.55, 0.3, 0)
	sent_sofa["cotovelo_d"] = Vector3(-0.55, -0.3, 0)
	var deitado: Dictionary = {
		"bacia": Vector3(-1.42, 0, 0), "tronco": Vector3(-0.10, 0, 0),
		"cabeca": Vector3(0.28, 0.12, 0),
		"ombro_e": Vector3(0.08, 0, -0.22), "ombro_d": Vector3(-0.35, 0, 0.35),
		"cotovelo_e": Vector3(-0.25, 0, 0), "cotovelo_d": Vector3(-1.15, -0.4, 0),
		"quadril_e": Vector3(-0.10, 0, -0.06), "quadril_d": Vector3(-0.28, 0.10, 0.08),
		"joelho_e": Vector3(0.14, 0, 0), "joelho_d": Vector3(0.42, 0, 0),
		"tornozelo_e": Vector3(0.35, 0, 0), "tornozelo_d": Vector3(0.3, 0, 0)}
	var z: Vector3 = Vector3.ZERO
	var d: Dictionary = {}
	# --- locomoção cíclica (quem move o nó é o diretor/player)
	d["caminhar"] = {"dur": 1.05, "loop": true, "quadros": [
		[0.0, {"quadril_e": Vector3(-0.52, 0, -0.03), "quadril_d": Vector3(0.42, 0, 0.03),
			"joelho_e": Vector3(0.18, 0, 0), "joelho_d": Vector3(0.72, 0, 0),
			"ombro_e": Vector3(0.42, 0, -0.11), "ombro_d": Vector3(-0.46, 0, 0.11),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.62, 0, 0),
			"tronco": Vector3(0.07, 0.09, -0.03), "bacia": Vector3(0, -0.07, 0.035),
			"cabeca": Vector3(-0.03, -0.05, 0),
			"tornozelo_e": Vector3(-0.18, 0, 0), "tornozelo_d": Vector3(0.42, 0, 0)},
			Vector3(0.015, -0.012, 0)],
		[0.25, {"quadril_e": Vector3(-0.08, 0, -0.03), "quadril_d": Vector3(-0.05, 0, 0.03),
			"joelho_e": Vector3(0.22, 0, 0), "joelho_d": Vector3(0.95, 0, 0),
			"ombro_e": Vector3(0.05, 0, -0.11), "ombro_d": Vector3(-0.06, 0, 0.11),
			"cotovelo_e": Vector3(-0.48, 0, 0), "cotovelo_d": Vector3(-0.48, 0, 0),
			"tronco": Vector3(0.07, 0, 0), "bacia": Vector3(0, 0, 0),
			"cabeca": Vector3(-0.03, 0, 0),
			"tornozelo_e": Vector3(0.05, 0, 0), "tornozelo_d": Vector3(0.1, 0, 0)},
			Vector3(0, 0.018, 0)],
		[0.5, {"quadril_e": Vector3(0.42, 0, -0.03), "quadril_d": Vector3(-0.52, 0, 0.03),
			"joelho_e": Vector3(0.72, 0, 0), "joelho_d": Vector3(0.18, 0, 0),
			"ombro_e": Vector3(-0.46, 0, -0.11), "ombro_d": Vector3(0.42, 0, 0.11),
			"cotovelo_e": Vector3(-0.62, 0, 0), "cotovelo_d": Vector3(-0.35, 0, 0),
			"tronco": Vector3(0.07, -0.09, 0.03), "bacia": Vector3(0, 0.07, -0.035),
			"cabeca": Vector3(-0.03, 0.05, 0),
			"tornozelo_e": Vector3(0.42, 0, 0), "tornozelo_d": Vector3(-0.18, 0, 0)},
			Vector3(-0.015, -0.012, 0)],
		[0.75, {"quadril_e": Vector3(-0.05, 0, -0.03), "quadril_d": Vector3(-0.08, 0, 0.03),
			"joelho_e": Vector3(0.95, 0, 0), "joelho_d": Vector3(0.22, 0, 0),
			"ombro_e": Vector3(-0.06, 0, -0.11), "ombro_d": Vector3(0.05, 0, 0.11),
			"cotovelo_e": Vector3(-0.48, 0, 0), "cotovelo_d": Vector3(-0.48, 0, 0),
			"tronco": Vector3(0.07, 0, 0), "bacia": Vector3(0, 0, 0),
			"cabeca": Vector3(-0.03, 0, 0),
			"tornozelo_e": Vector3(0.1, 0, 0), "tornozelo_d": Vector3(0.05, 0, 0)},
			Vector3(0, 0.018, 0)],
		[1.0, {}, z]]}
	(d["caminhar"]["quadros"] as Array)[4][1] = (d["caminhar"]["quadros"] as Array)[0][1]
	(d["caminhar"]["quadros"] as Array)[4][2] = (d["caminhar"]["quadros"] as Array)[0][2]
	d["correr"] = {"dur": 0.68, "loop": true, "quadros": [
		[0.0, {"quadril_e": Vector3(-0.95, 0, -0.03), "quadril_d": Vector3(0.62, 0, 0.03),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(1.65, 0, 0),
			"ombro_e": Vector3(0.72, 0, -0.14), "ombro_d": Vector3(-0.85, 0, 0.14),
			"cotovelo_e": Vector3(-1.05, 0, 0), "cotovelo_d": Vector3(-1.45, 0, 0),
			"tronco": Vector3(0.22, 0.13, -0.05), "bacia": Vector3(0.04, -0.10, 0.05),
			"cabeca": Vector3(-0.10, -0.07, 0),
			"tornozelo_e": Vector3(-0.25, 0, 0), "tornozelo_d": Vector3(0.55, 0, 0)},
			Vector3(0.02, 0.035, 0)],
		[0.3, {"quadril_e": Vector3(-0.25, 0, -0.03), "quadril_d": Vector3(-0.35, 0, 0.03),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(1.85, 0, 0),
			"ombro_e": Vector3(0.1, 0, -0.14), "ombro_d": Vector3(-0.15, 0, 0.14),
			"cotovelo_e": Vector3(-1.3, 0, 0), "cotovelo_d": Vector3(-1.3, 0, 0),
			"tronco": Vector3(0.22, 0, 0), "bacia": Vector3(0.04, 0, 0),
			"cabeca": Vector3(-0.10, 0, 0),
			"tornozelo_e": Vector3(0.35, 0, 0), "tornozelo_d": Vector3(0.2, 0, 0)},
			Vector3(0, -0.03, 0)],
		[0.55, {"quadril_e": Vector3(0.62, 0, -0.03), "quadril_d": Vector3(-0.95, 0, 0.03),
			"joelho_e": Vector3(1.65, 0, 0), "joelho_d": Vector3(0.55, 0, 0),
			"ombro_e": Vector3(-0.85, 0, -0.14), "ombro_d": Vector3(0.72, 0, 0.14),
			"cotovelo_e": Vector3(-1.45, 0, 0), "cotovelo_d": Vector3(-1.05, 0, 0),
			"tronco": Vector3(0.22, -0.13, 0.05), "bacia": Vector3(0.04, 0.10, -0.05),
			"cabeca": Vector3(-0.10, 0.07, 0),
			"tornozelo_e": Vector3(0.55, 0, 0), "tornozelo_d": Vector3(-0.25, 0, 0)},
			Vector3(-0.02, 0.035, 0)],
		[0.8, {"quadril_e": Vector3(-0.35, 0, -0.03), "quadril_d": Vector3(-0.25, 0, 0.03),
			"joelho_e": Vector3(1.85, 0, 0), "joelho_d": Vector3(0.85, 0, 0),
			"ombro_e": Vector3(-0.15, 0, -0.14), "ombro_d": Vector3(0.1, 0, 0.14),
			"cotovelo_e": Vector3(-1.3, 0, 0), "cotovelo_d": Vector3(-1.3, 0, 0),
			"tronco": Vector3(0.22, 0, 0), "bacia": Vector3(0.04, 0, 0),
			"cabeca": Vector3(-0.10, 0, 0),
			"tornozelo_e": Vector3(0.2, 0, 0), "tornozelo_d": Vector3(0.35, 0, 0)},
			Vector3(0, -0.03, 0)],
		[1.0, {}, z]]}
	(d["correr"]["quadros"] as Array)[4][1] = (d["correr"]["quadros"] as Array)[0][1]
	(d["correr"]["quadros"] as Array)[4][2] = (d["correr"]["quadros"] as Array)[0][2]
	d["mancar"] = {"dur": 1.35, "loop": true, "quadros": [
		[0.0, {"quadril_e": Vector3(-0.48, 0, -0.04), "quadril_d": Vector3(0.18, 0, 0.04),
			"joelho_e": Vector3(0.16, 0, 0), "joelho_d": Vector3(0.30, 0, 0),
			"ombro_e": Vector3(0.30, 0, -0.22), "ombro_d": Vector3(-0.28, 0, 0.20),
			"cotovelo_e": Vector3(-0.4, 0, 0), "cotovelo_d": Vector3(-0.55, 0, 0),
			"tronco": Vector3(0.14, 0.08, -0.10), "bacia": Vector3(0.03, -0.06, 0.08),
			"cabeca": Vector3(0.06, -0.05, 0.04)}, Vector3(0.03, -0.045, 0)],
		[0.35, {"quadril_e": Vector3(-0.10, 0, -0.04), "quadril_d": Vector3(-0.28, 0, 0.04),
			"joelho_e": Vector3(0.28, 0, 0), "joelho_d": Vector3(0.38, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.20), "ombro_d": Vector3(-0.05, 0, 0.18),
			"cotovelo_e": Vector3(-0.5, 0, 0), "cotovelo_d": Vector3(-0.5, 0, 0),
			"tronco": Vector3(0.16, 0, -0.05), "bacia": Vector3(0.03, 0, 0.03),
			"cabeca": Vector3(0.08, 0, 0.02)}, Vector3(0.01, 0.005, 0)],
		[0.62, {"quadril_e": Vector3(0.30, 0, -0.04), "quadril_d": Vector3(-0.42, 0, 0.04),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(0.14, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.16), "ombro_d": Vector3(0.26, 0, 0.16),
			"cotovelo_e": Vector3(-0.65, 0, 0), "cotovelo_d": Vector3(-0.38, 0, 0),
			"tronco": Vector3(0.13, -0.07, 0.06), "bacia": Vector3(0.03, 0.05, -0.05),
			"cabeca": Vector3(0.05, 0.04, -0.03)}, Vector3(-0.02, -0.02, 0)],
		[0.85, {"quadril_e": Vector3(-0.05, 0, -0.04), "quadril_d": Vector3(-0.12, 0, 0.04),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.24, 0, 0),
			"ombro_e": Vector3(-0.08, 0, -0.18), "ombro_d": Vector3(0.05, 0, 0.18),
			"cotovelo_e": Vector3(-0.52, 0, 0), "cotovelo_d": Vector3(-0.46, 0, 0),
			"tronco": Vector3(0.15, 0, -0.02), "bacia": Vector3(0.03, 0, 0.01),
			"cabeca": Vector3(0.07, 0, 0.01)}, Vector3(0, 0.0, 0)],
		[1.0, {}, z]]}
	(d["mancar"]["quadros"] as Array)[4][1] = (d["mancar"]["quadros"] as Array)[0][1]
	(d["mancar"]["quadros"] as Array)[4][2] = (d["mancar"]["quadros"] as Array)[0][2]
	# --- sentar / levantar (antecipação + absorção)
	d["sentar_mesa"] = {"dur": 1.5, "segura": false, "quadros": [
		[0.0, pe, z],
		[0.22, {"tronco": Vector3(0.30, 0, 0), "cabeca": Vector3(-0.10, 0, 0),
			"ombro_e": Vector3(0.35, 0, -0.28), "ombro_d": Vector3(0.35, 0, 0.28),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.55, -0.05, -0.04), "quadril_d": Vector3(-0.50, 0.05, 0.04),
			"joelho_e": Vector3(0.75, 0, 0), "joelho_d": Vector3(0.80, 0, 0),
			"bacia": Vector3(0.16, 0, 0)}, Vector3(0, -0.16, -0.05)],
		[0.62, sent_mesa, Vector3(0, -0.46, -0.10)],
		[0.80, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.02, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.32), "ombro_d": Vector3(-0.36, 0, 0.32),
			"cotovelo_e": Vector3(-1.32, 0.55, 0), "cotovelo_d": Vector3(-1.18, -0.5, 0),
			"quadril_e": Vector3(-1.52, -0.09, -0.04), "quadril_d": Vector3(-1.46, 0.09, 0.04),
			"joelho_e": Vector3(1.48, 0, 0), "joelho_d": Vector3(1.54, 0, 0),
			"bacia": Vector3(-0.07, 0, 0)}, Vector3(0, -0.475, -0.10)],
		[1.0, sent_mesa, Vector3(0, -0.46, -0.10)]]}
	d["levantar_mesa"] = {"dur": 1.45, "quadros": [
		[0.0, sent_mesa, Vector3(0, -0.46, -0.10)],
		[0.25, {"tronco": Vector3(0.34, 0, 0), "cabeca": Vector3(-0.14, 0, 0),
			"ombro_e": Vector3(-0.55, 0, -0.30), "ombro_d": Vector3(-0.55, 0, 0.30),
			"cotovelo_e": Vector3(-0.55, 0.2, 0), "cotovelo_d": Vector3(-0.55, -0.2, 0),
			"quadril_e": Vector3(-1.35, -0.07, -0.04), "quadril_d": Vector3(-1.30, 0.07, 0.04),
			"joelho_e": Vector3(1.55, 0, 0), "joelho_d": Vector3(1.60, 0, 0),
			"bacia": Vector3(0.10, 0, 0)}, Vector3(0, -0.44, -0.04)],
		[0.68, {"tronco": Vector3(0.20, 0, 0), "cabeca": Vector3(-0.06, 0, 0),
			"ombro_e": Vector3(0.28, 0, -0.24), "ombro_d": Vector3(0.28, 0, 0.24),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.42, -0.04, -0.03), "quadril_d": Vector3(-0.38, 0.04, 0.03),
			"joelho_e": Vector3(0.58, 0, 0), "joelho_d": Vector3(0.62, 0, 0),
			"bacia": Vector3(0.08, 0, 0)}, Vector3(0, -0.13, 0.02)],
		[0.86, {"tronco": Vector3(-0.02, 0, 0), "cabeca": Vector3(0.03, 0, 0),
			"ombro_e": Vector3(-0.06, 0, -0.13), "ombro_d": Vector3(-0.06, 0, 0.13),
			"cotovelo_e": Vector3(-0.26, 0, 0), "cotovelo_d": Vector3(-0.26, 0, 0),
			"quadril_e": Vector3(-0.02, 0, -0.03), "quadril_d": Vector3(0.01, 0, 0.03),
			"joelho_e": Vector3(0.05, 0, 0), "joelho_d": Vector3(0.04, 0, 0),
			"bacia": Vector3(-0.02, 0, 0)}, Vector3(0, 0.012, 0.03)],
		[1.0, pe, Vector3(0, 0, 0.03)]]}
	d["sentar_sofa"] = {"dur": 1.7, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.25, {"tronco": Vector3(0.26, 0, 0.02), "cabeca": Vector3(-0.08, 0, 0),
			"ombro_e": Vector3(0.42, 0, -0.42), "ombro_d": Vector3(0.42, 0, 0.42),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.62, -0.08, -0.06), "quadril_d": Vector3(-0.56, 0.08, 0.06),
			"joelho_e": Vector3(0.88, 0, 0), "joelho_d": Vector3(0.92, 0, 0),
			"bacia": Vector3(0.14, 0, 0)}, Vector3(0, -0.20, -0.06)],
		[0.66, sent_sofa, Vector3(0, -0.52, -0.12)],
		[0.84, {"tronco": Vector3(-0.03, 0, 0.05), "cabeca": Vector3(0.05, 0.10, 0.03),
			"ombro_e": Vector3(-0.08, 0, -0.52), "ombro_d": Vector3(-0.08, 0, 0.52),
			"cotovelo_e": Vector3(-0.48, 0.3, 0), "cotovelo_d": Vector3(-0.48, -0.3, 0),
			"quadril_e": Vector3(-1.34, -0.15, -0.11), "quadril_d": Vector3(-1.28, 0.15, 0.11),
			"joelho_e": Vector3(1.32, 0, 0), "joelho_d": Vector3(1.38, 0, 0),
			"bacia": Vector3(-0.08, 0, 0)}, Vector3(0, -0.545, -0.12)],
		[1.0, sent_sofa, Vector3(0, -0.52, -0.12)]]}
	d["levantar_sofa"] = {"dur": 1.6, "quadros": [
		[0.0, sent_sofa, Vector3(0, -0.52, -0.12)],
		[0.28, {"tronco": Vector3(0.40, 0, 0), "cabeca": Vector3(-0.16, 0, 0),
			"ombro_e": Vector3(-0.62, 0, -0.40), "ombro_d": Vector3(-0.62, 0, 0.40),
			"cotovelo_e": Vector3(-0.45, 0.2, 0), "cotovelo_d": Vector3(-0.45, -0.2, 0),
			"quadril_e": Vector3(-1.22, -0.10, -0.07), "quadril_d": Vector3(-1.18, 0.10, 0.07),
			"joelho_e": Vector3(1.58, 0, 0), "joelho_d": Vector3(1.62, 0, 0),
			"bacia": Vector3(0.12, 0, 0)}, Vector3(0, -0.50, -0.05)],
		[0.70, {"tronco": Vector3(0.22, 0, 0), "cabeca": Vector3(-0.07, 0, 0),
			"ombro_e": Vector3(0.34, 0, -0.30), "ombro_d": Vector3(0.34, 0, 0.30),
			"cotovelo_e": Vector3(-0.28, 0, 0), "cotovelo_d": Vector3(-0.28, 0, 0),
			"quadril_e": Vector3(-0.48, -0.05, -0.04), "quadril_d": Vector3(-0.44, 0.05, 0.04),
			"joelho_e": Vector3(0.66, 0, 0), "joelho_d": Vector3(0.70, 0, 0),
			"bacia": Vector3(0.09, 0, 0)}, Vector3(0, -0.16, 0.03)],
		[0.88, pe, Vector3(0, 0.014, 0.05)],
		[1.0, pe, Vector3(0, 0, 0.05)]]}
	d["sentar_chao_exausto"] = {"dur": 2.2, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.34, 0, 0.04), "cabeca": Vector3(0.30, 0, 0),
			"ombro_e": Vector3(0.30, 0, -0.34), "ombro_d": Vector3(0.30, 0, 0.34),
			"cotovelo_e": Vector3(-0.28, 0, 0), "cotovelo_d": Vector3(-0.28, 0, 0),
			"quadril_e": Vector3(-0.95, -0.10, -0.08), "quadril_d": Vector3(-0.88, 0.10, 0.08),
			"joelho_e": Vector3(1.55, 0, 0), "joelho_d": Vector3(1.62, 0, 0),
			"bacia": Vector3(0.18, 0, 0)}, Vector3(0, -0.42, -0.04)],
		[0.62, {"tronco": Vector3(0.30, 0.06, 0.03), "cabeca": Vector3(0.38, 0, 0),
			"ombro_e": Vector3(0.42, 0, -0.38), "ombro_d": Vector3(-0.42, 0.2, 0.28),
			"cotovelo_e": Vector3(-0.18, 0, 0), "cotovelo_d": Vector3(-0.85, 0, 0),
			"quadril_e": Vector3(-1.42, -0.16, -0.14), "quadril_d": Vector3(-1.38, 0.20, 0.16),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.95, 0, 0),
			"bacia": Vector3(-0.10, 0, 0)}, Vector3(0, -0.80, -0.10)],
		[0.82, {"tronco": Vector3(0.36, 0.06, 0.04), "cabeca": Vector3(0.46, 0, 0.03),
			"ombro_e": Vector3(0.48, 0, -0.40), "ombro_d": Vector3(-0.50, 0.2, 0.30),
			"cotovelo_e": Vector3(-0.14, 0, 0), "cotovelo_d": Vector3(-0.95, 0, 0),
			"quadril_e": Vector3(-1.45, -0.17, -0.15), "quadril_d": Vector3(-1.40, 0.22, 0.17),
			"joelho_e": Vector3(0.36, 0, 0), "joelho_d": Vector3(1.02, 0, 0),
			"bacia": Vector3(-0.12, 0, 0)}, Vector3(0, -0.845, -0.10)],
		[1.0, {"tronco": Vector3(0.32, 0.06, 0.03), "cabeca": Vector3(0.42, 0, 0.02),
			"ombro_e": Vector3(0.44, 0, -0.38), "ombro_d": Vector3(-0.46, 0.2, 0.29),
			"cotovelo_e": Vector3(-0.16, 0, 0), "cotovelo_d": Vector3(-0.90, 0, 0),
			"quadril_e": Vector3(-1.44, -0.16, -0.14), "quadril_d": Vector3(-1.39, 0.21, 0.16),
			"joelho_e": Vector3(0.38, 0, 0), "joelho_d": Vector3(0.98, 0, 0),
			"bacia": Vector3(-0.11, 0, 0)}, Vector3(0, -0.83, -0.10)]]}
	# --- cama
	d["deitar_cama"] = {"dur": 2.4, "segura": true, "quadros": [
		[0.0, sent_mesa, Vector3(0, -0.42, 0)],
		[0.35, {"tronco": Vector3(-0.35, 0.18, 0.10), "cabeca": Vector3(0.05, 0.15, 0),
			"ombro_e": Vector3(0.55, 0, -0.45), "ombro_d": Vector3(-0.45, 0, 0.40),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.85, -0.3, 0),
			"quadril_e": Vector3(-1.05, -0.10, -0.08), "quadril_d": Vector3(-0.95, 0.12, 0.08),
			"joelho_e": Vector3(0.95, 0, 0), "joelho_d": Vector3(1.05, 0, 0),
			"bacia": Vector3(-0.55, 0.10, 0.05)}, Vector3(0.06, -0.50, -0.08)],
		[0.72, deitado, Vector3(0.10, -0.58, -0.14)],
		[0.88, {"bacia": Vector3(-1.44, 0, 0), "tronco": Vector3(-0.06, 0, 0),
			"cabeca": Vector3(0.34, 0.18, 0.04),
			"ombro_e": Vector3(0.12, 0, -0.26), "ombro_d": Vector3(-0.42, 0, 0.40),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-1.28, -0.45, 0),
			"quadril_e": Vector3(-0.08, 0, -0.06), "quadril_d": Vector3(-0.34, 0.12, 0.09),
			"joelho_e": Vector3(0.12, 0, 0), "joelho_d": Vector3(0.52, 0, 0),
			"tornozelo_e": Vector3(0.38, 0, 0), "tornozelo_d": Vector3(0.32, 0, 0)},
			Vector3(0.10, -0.595, -0.14)],
		[1.0, deitado, Vector3(0.10, -0.58, -0.14)]]}
	d["levantar_cama"] = {"dur": 2.3, "quadros": [
		[0.0, deitado, Vector3(0.10, -0.58, -0.14)],
		[0.32, {"bacia": Vector3(-0.62, -0.08, 0), "tronco": Vector3(0.30, -0.12, 0),
			"cabeca": Vector3(0.22, 0, 0),
			"ombro_e": Vector3(0.62, 0, -0.42), "ombro_d": Vector3(-0.35, 0, 0.35),
			"cotovelo_e": Vector3(-0.22, 0, 0), "cotovelo_d": Vector3(-0.70, -0.2, 0),
			"quadril_e": Vector3(-0.85, -0.08, -0.06), "quadril_d": Vector3(-0.75, 0.10, 0.06),
			"joelho_e": Vector3(0.80, 0, 0), "joelho_d": Vector3(0.92, 0, 0)},
			Vector3(0.04, -0.52, -0.06)],
		[0.58, sent_mesa, Vector3(0, -0.44, 0)],
		[0.82, {"tronco": Vector3(0.30, 0, 0), "cabeca": Vector3(-0.10, 0, 0),
			"ombro_e": Vector3(0.30, 0, -0.26), "ombro_d": Vector3(0.30, 0, 0.26),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.52, -0.04, -0.03), "quadril_d": Vector3(-0.48, 0.04, 0.03),
			"joelho_e": Vector3(0.72, 0, 0), "joelho_d": Vector3(0.76, 0, 0),
			"bacia": Vector3(0.12, 0, 0)}, Vector3(0, -0.18, 0.04)],
		[1.0, pe, Vector3(0, 0, 0.06)]]}
	# --- mesa / objetos
	d["comer"] = {"dur": 2.6, "loop": true, "boca": "mastigar", "quadros": [
		[0.0, {"tronco": Vector3(0.14, 0, 0), "cabeca": Vector3(0.16, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.55, 0.1, 0.24),
			"cotovelo_e": Vector3(-1.25, 0.5, 0), "cotovelo_d": Vector3(-0.75, -0.25, 0),
			"pulso_d": Vector3(-0.35, 0, 0)}, z],
		[0.30, {"tronco": Vector3(0.18, 0, 0), "cabeca": Vector3(0.24, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.42, 0.05, 0.20),
			"cotovelo_e": Vector3(-1.25, 0.5, 0), "cotovelo_d": Vector3(-1.05, -0.3, 0),
			"pulso_d": Vector3(-0.55, 0, 0)}, Vector3(0, -0.008, 0)],
		[0.48, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.20, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.38, 0, 0.16),
			"cotovelo_e": Vector3(-1.25, 0.5, 0), "cotovelo_d": Vector3(-2.35, -0.35, 0),
			"pulso_d": Vector3(-0.25, 0, 0)}, Vector3(0, -0.004, 0)],
		[0.72, {"tronco": Vector3(0.12, 0, 0), "cabeca": Vector3(0.10, 0.06, 0),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.45, 0.05, 0.22),
			"cotovelo_e": Vector3(-1.25, 0.5, 0), "cotovelo_d": Vector3(-1.55, -0.3, 0),
			"pulso_d": Vector3(-0.40, 0, 0)}, z],
		[1.0, {}, z]]}
	(d["comer"]["quadros"] as Array)[4][1] = (d["comer"]["quadros"] as Array)[0][1]
	d["beber"] = {"dur": 2.8, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.08, 0, 0), "cabeca": Vector3(0.05, 0, 0),
			"ombro_d": Vector3(-0.42, 0, 0.24), "cotovelo_d": Vector3(-1.05, -0.2, 0),
			"pulso_d": Vector3(-0.2, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)}, z],
		[0.35, {"tronco": Vector3(0.05, 0, 0), "cabeca": Vector3(-0.22, 0, 0.04),
			"ombro_d": Vector3(-0.52, 0, 0.28), "cotovelo_d": Vector3(-2.30, -0.25, 0),
			"pulso_d": Vector3(0.35, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)},
			Vector3(0, 0.006, 0)],
		[0.58, {"tronco": Vector3(0.03, 0, 0), "cabeca": Vector3(-0.34, 0, 0.05),
			"ombro_d": Vector3(-0.56, 0, 0.30), "cotovelo_d": Vector3(-2.42, -0.25, 0),
			"pulso_d": Vector3(0.55, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)},
			Vector3(0, 0.008, 0)],
		[0.85, {"tronco": Vector3(0.09, 0, 0), "cabeca": Vector3(0.10, 0, 0),
			"ombro_d": Vector3(-0.44, 0, 0.25), "cotovelo_d": Vector3(-1.35, -0.2, 0),
			"pulso_d": Vector3(-0.1, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)}, z],
		[1.0, {}, z]]}
	(d["beber"]["quadros"] as Array)[4][1] = (d["beber"]["quadros"] as Array)[0][1]
	d["desligar_tv"] = {"dur": 1.6, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.05, -0.08, 0), "cabeca": Vector3(-0.05, -0.05, 0),
			"ombro_d": Vector3(-0.95, 0.08, 0.18), "cotovelo_d": Vector3(-0.28, 0, 0),
			"pulso_d": Vector3(-0.30, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, 0.004, 0.01)],
		[0.45, {"tronco": Vector3(0.06, -0.08, 0), "cabeca": Vector3(-0.04, -0.05, 0),
			"ombro_d": Vector3(-0.98, 0.08, 0.18), "cotovelo_d": Vector3(-0.24, 0, 0),
			"pulso_d": Vector3(-0.62, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, 0.002, 0.015)],
		[0.72, {"tronco": Vector3(0.04, 0.10, 0), "cabeca": Vector3(0.06, 0.22, 0),
			"ombro_d": Vector3(-0.45, 0, 0.22), "cotovelo_d": Vector3(-0.85, 0, 0),
			"pulso_d": Vector3(-0.2, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.30, 0, 0)}, z],
		[1.0, pe, z]]}
	d["mexer_celular"] = {"dur": 3.2, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.14, 0, 0), "cabeca": Vector3(0.42, 0.05, 0),
			"ombro_e": Vector3(-0.52, -0.18, -0.16), "ombro_d": Vector3(-0.52, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.22, 0.28, 0), "cotovelo_d": Vector3(-1.22, -0.28, 0),
			"pulso_e": Vector3(-0.30, 0, 0), "pulso_d": Vector3(-0.42, 0, 0)}, z],
		[0.3, {"tronco": Vector3(0.15, 0.02, 0), "cabeca": Vector3(0.44, -0.04, 0.02),
			"ombro_e": Vector3(-0.53, -0.18, -0.16), "ombro_d": Vector3(-0.51, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.24, 0.28, 0), "cotovelo_d": Vector3(-1.20, -0.28, 0),
			"pulso_e": Vector3(-0.48, 0, 0), "pulso_d": Vector3(-0.28, 0, 0)},
			Vector3(0.006, -0.004, 0)],
		[0.55, {"tronco": Vector3(0.13, -0.02, 0), "cabeca": Vector3(0.40, 0.10, -0.02),
			"ombro_e": Vector3(-0.51, -0.18, -0.16), "ombro_d": Vector3(-0.53, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.20, 0.28, 0), "cotovelo_d": Vector3(-1.24, -0.28, 0),
			"pulso_e": Vector3(-0.32, 0, 0), "pulso_d": Vector3(-0.50, 0, 0)},
			Vector3(-0.006, -0.002, 0)],
		[0.8, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.36, 0.02, 0),
			"ombro_e": Vector3(-0.54, -0.20, -0.18), "ombro_d": Vector3(-0.50, 0.16, 0.15),
			"cotovelo_e": Vector3(-1.28, 0.30, 0), "cotovelo_d": Vector3(-1.16, -0.26, 0),
			"pulso_e": Vector3(-0.40, 0, 0), "pulso_d": Vector3(-0.36, 0, 0)}, z],
		[1.0, {}, z]]}
	(d["mexer_celular"]["quadros"] as Array)[4][1] = (d["mexer_celular"]["quadros"] as Array)[0][1]
	d["digitar"] = {"dur": 1.4, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.28, 0, 0),
			"ombro_e": Vector3(-0.58, -0.12, -0.24), "ombro_d": Vector3(-0.58, 0.12, 0.24),
			"cotovelo_e": Vector3(-1.05, 0.18, 0), "cotovelo_d": Vector3(-1.05, -0.18, 0),
			"pulso_e": Vector3(-0.55, 0, 0), "pulso_d": Vector3(-0.30, 0, 0)}, z],
		[0.25, {"tronco": Vector3(0.17, 0.01, 0), "cabeca": Vector3(0.30, 0.04, 0),
			"ombro_e": Vector3(-0.59, -0.12, -0.24), "ombro_d": Vector3(-0.57, 0.12, 0.24),
			"cotovelo_e": Vector3(-1.03, 0.18, 0), "cotovelo_d": Vector3(-1.07, -0.18, 0),
			"pulso_e": Vector3(-0.28, 0, 0), "pulso_d": Vector3(-0.58, 0, 0)},
			Vector3(0, -0.003, 0)],
		[0.5, {"tronco": Vector3(0.16, -0.01, 0), "cabeca": Vector3(0.27, -0.03, 0),
			"ombro_e": Vector3(-0.57, -0.12, -0.24), "ombro_d": Vector3(-0.59, 0.12, 0.24),
			"cotovelo_e": Vector3(-1.07, 0.18, 0), "cotovelo_d": Vector3(-1.03, -0.18, 0),
			"pulso_e": Vector3(-0.58, 0, 0), "pulso_d": Vector3(-0.32, 0, 0)}, z],
		[0.75, {"tronco": Vector3(0.18, 0, 0), "cabeca": Vector3(0.24, 0, 0),
			"ombro_e": Vector3(-0.60, -0.14, -0.26), "ombro_d": Vector3(-0.56, 0.10, 0.22),
			"cotovelo_e": Vector3(-1.10, 0.20, 0), "cotovelo_d": Vector3(-1.00, -0.16, 0),
			"pulso_e": Vector3(-0.36, 0, 0), "pulso_d": Vector3(-0.52, 0, 0)},
			Vector3(0, -0.004, 0)],
		[1.0, {}, z]]}
	(d["digitar"]["quadros"] as Array)[4][1] = (d["digitar"]["quadros"] as Array)[0][1]
	d["abrir_porta"] = {"dur": 2.0, "quadros": [
		[0.0, pe, z],
		[0.28, {"tronco": Vector3(0.08, -0.10, 0), "cabeca": Vector3(0.10, -0.08, 0),
			"ombro_d": Vector3(-0.92, 0.10, 0.16), "cotovelo_d": Vector3(-0.22, 0, 0),
			"pulso_d": Vector3(-0.15, 0, 0),
			"ombro_e": Vector3(0.05, 0, -0.13), "cotovelo_e": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.18, 0, -0.03), "joelho_e": Vector3(0.22, 0, 0)},
			Vector3(0, -0.01, 0.03)],
		[0.48, {"tronco": Vector3(0.10, -0.16, 0), "cabeca": Vector3(0.08, -0.10, 0),
			"ombro_d": Vector3(-0.95, 0.12, 0.18), "cotovelo_d": Vector3(-0.30, 0, 0),
			"pulso_d": Vector3(-0.15, -0.85, 0),
			"ombro_e": Vector3(0.08, 0, -0.14), "cotovelo_e": Vector3(-0.34, 0, 0),
			"quadril_e": Vector3(-0.22, 0, -0.03), "joelho_e": Vector3(0.28, 0, 0)},
			Vector3(0, -0.014, 0.04)],
		[0.78, {"tronco": Vector3(0.14, 0.14, 0), "cabeca": Vector3(0.02, 0.10, 0),
			"ombro_d": Vector3(-0.70, -0.25, 0.42), "cotovelo_d": Vector3(-0.55, 0, 0),
			"pulso_d": Vector3(-0.15, -0.3, 0),
			"ombro_e": Vector3(-0.18, 0, -0.16), "cotovelo_e": Vector3(-0.42, 0, 0),
			"quadril_e": Vector3(-0.55, 0, -0.03), "quadril_d": Vector3(0.22, 0, 0.03),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0.02, -0.01, 0.14)],
		[1.0, pe, Vector3(0.02, 0, 0.20)]]}
	# --- interação com gente
	d["abracar"] = {"dur": 2.6, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.28, {"tronco": Vector3(0.06, 0, 0), "cabeca": Vector3(-0.04, 0.10, 0.06),
			"ombro_e": Vector3(-0.85, -0.30, -0.55), "ombro_d": Vector3(-0.85, 0.30, 0.55),
			"cotovelo_e": Vector3(-0.35, 0.35, 0), "cotovelo_d": Vector3(-0.35, -0.35, 0)},
			Vector3(0, 0.008, 0.04)],
		[0.55, {"tronco": Vector3(0.16, 0.05, 0.04), "cabeca": Vector3(0.10, 0.32, 0.14),
			"ombro_e": Vector3(-0.72, -0.55, -0.30), "ombro_d": Vector3(-0.62, 0.55, 0.42),
			"cotovelo_e": Vector3(-1.05, 0.85, 0), "cotovelo_d": Vector3(-0.85, -0.95, 0)},
			Vector3(0, -0.006, 0.10)],
		[0.75, {"tronco": Vector3(0.18, 0.05, 0.05), "cabeca": Vector3(0.12, 0.35, 0.16),
			"ombro_e": Vector3(-0.70, -0.58, -0.28), "ombro_d": Vector3(-0.60, 0.58, 0.44),
			"cotovelo_e": Vector3(-1.12, 0.90, 0), "cotovelo_d": Vector3(-0.80, -1.02, 0)},
			Vector3(0, -0.010, 0.11)],
		[1.0, {"tronco": Vector3(0.16, 0.05, 0.04), "cabeca": Vector3(0.10, 0.32, 0.14),
			"ombro_e": Vector3(-0.72, -0.55, -0.30), "ombro_d": Vector3(-0.62, 0.55, 0.42),
			"cotovelo_e": Vector3(-1.05, 0.85, 0), "cotovelo_d": Vector3(-0.85, -0.95, 0)},
			Vector3(0, -0.006, 0.10)]]}
	d["tapinha_ombro"] = {"dur": 1.8, "quadros": [
		[0.0, pe, z],
		[0.25, {"tronco": Vector3(0.05, 0.16, 0), "cabeca": Vector3(0.02, 0.28, 0),
			"ombro_d": Vector3(-0.95, 0.35, 0.35), "cotovelo_d": Vector3(-0.55, -0.3, 0),
			"pulso_d": Vector3(-0.2, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, 0.006, 0.02)],
		[0.42, {"tronco": Vector3(0.07, 0.18, 0), "cabeca": Vector3(0.04, 0.30, 0),
			"ombro_d": Vector3(-1.02, 0.38, 0.38), "cotovelo_d": Vector3(-0.38, -0.3, 0),
			"pulso_d": Vector3(-0.45, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, -0.002, 0.03)],
		[0.58, {"tronco": Vector3(0.05, 0.16, 0), "cabeca": Vector3(0.02, 0.28, 0),
			"ombro_d": Vector3(-0.92, 0.35, 0.34), "cotovelo_d": Vector3(-0.62, -0.3, 0),
			"pulso_d": Vector3(-0.15, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, 0.004, 0.02)],
		[0.74, {"tronco": Vector3(0.07, 0.18, 0), "cabeca": Vector3(0.05, 0.30, 0.03),
			"ombro_d": Vector3(-1.00, 0.38, 0.37), "cotovelo_d": Vector3(-0.40, -0.3, 0),
			"pulso_d": Vector3(-0.42, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, -0.002, 0.03)],
		[1.0, pe, z]]}
	d["chamar"] = {"dur": 2.4, "loop": true, "boca": "chamar", "quadros": [
		[0.0, {"tronco": Vector3(-0.04, -0.25, 0), "cabeca": Vector3(-0.10, -0.42, 0),
			"ombro_e": Vector3(-0.85, -0.35, -0.30), "ombro_d": Vector3(-0.85, 0.35, 0.30),
			"cotovelo_e": Vector3(-2.15, 0.55, 0), "cotovelo_d": Vector3(-2.15, -0.55, 0)},
			Vector3(0, 0.01, 0)],
		[0.35, {"tronco": Vector3(-0.02, 0.05, 0), "cabeca": Vector3(-0.08, 0.08, 0),
			"ombro_e": Vector3(-0.88, -0.36, -0.32), "ombro_d": Vector3(-0.88, 0.36, 0.32),
			"cotovelo_e": Vector3(-2.22, 0.58, 0), "cotovelo_d": Vector3(-2.22, -0.58, 0)},
			Vector3(0, 0.016, 0)],
		[0.65, {"tronco": Vector3(-0.04, 0.28, 0), "cabeca": Vector3(-0.10, 0.45, 0),
			"ombro_e": Vector3(-0.85, -0.35, -0.30), "ombro_d": Vector3(-0.85, 0.35, 0.30),
			"cotovelo_e": Vector3(-2.15, 0.55, 0), "cotovelo_d": Vector3(-2.15, -0.55, 0)},
			Vector3(0, 0.01, 0)],
		[0.85, {"tronco": Vector3(0.02, 0.10, 0), "cabeca": Vector3(0.02, 0.15, 0),
			"ombro_e": Vector3(-0.55, -0.2, -0.35), "ombro_d": Vector3(-0.55, 0.2, 0.35),
			"cotovelo_e": Vector3(-1.55, 0.4, 0), "cotovelo_d": Vector3(-1.55, -0.4, 0)},
			Vector3(0, -0.004, 0)],
		[1.0, {}, z]]}
	(d["chamar"]["quadros"] as Array)[4][1] = (d["chamar"]["quadros"] as Array)[0][1]
	(d["chamar"]["quadros"] as Array)[4][2] = (d["chamar"]["quadros"] as Array)[0][2]
	# --- sobrevivência / esforço
	d["rastejar"] = {"dur": 1.9, "loop": true, "quadros": [
		[0.0, {"bacia": Vector3(0.85, 0.10, 0.06), "tronco": Vector3(0.55, -0.14, 0.08),
			"cabeca": Vector3(-0.55, 0.18, 0),
			"ombro_e": Vector3(-1.65, 0, -0.30), "ombro_d": Vector3(-0.35, 0, 0.48),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-1.45, -0.3, 0),
			"quadril_e": Vector3(0.55, 0, -0.14), "quadril_d": Vector3(-0.75, 0.15, 0.18),
			"joelho_e": Vector3(0.35, 0, 0), "joelho_d": Vector3(1.25, 0, 0)},
			Vector3(0.02, -0.66, 0)],
		[0.5, {"bacia": Vector3(0.85, -0.10, -0.06), "tronco": Vector3(0.55, 0.14, -0.08),
			"cabeca": Vector3(-0.55, -0.18, 0),
			"ombro_e": Vector3(-0.35, 0, -0.48), "ombro_d": Vector3(-1.65, 0, 0.30),
			"cotovelo_e": Vector3(-1.45, 0.3, 0), "cotovelo_d": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.75, -0.15, -0.18), "quadril_d": Vector3(0.55, 0, 0.14),
			"joelho_e": Vector3(1.25, 0, 0), "joelho_d": Vector3(0.35, 0, 0)},
			Vector3(-0.02, -0.63, 0.04)],
		[1.0, {}, z]]}
	(d["rastejar"]["quadros"] as Array)[2][1] = (d["rastejar"]["quadros"] as Array)[0][1]
	(d["rastejar"]["quadros"] as Array)[2][2] = (d["rastejar"]["quadros"] as Array)[0][2]
	d["tossir"] = {"dur": 1.7, "loop": true, "boca": "tossir", "quadros": [
		[0.0, {"tronco": Vector3(0.10, 0, 0), "cabeca": Vector3(0.14, 0, 0),
			"ombro_d": Vector3(-0.55, 0.15, 0.22), "cotovelo_d": Vector3(-1.65, -0.35, 0),
			"ombro_e": Vector3(-0.15, 0, -0.24), "cotovelo_e": Vector3(-0.75, 0.2, 0)},
			Vector3(0, -0.01, 0)],
		[0.22, {"tronco": Vector3(0.42, 0, 0.03), "cabeca": Vector3(0.38, 0, 0),
			"ombro_d": Vector3(-0.62, 0.18, 0.24), "cotovelo_d": Vector3(-2.25, -0.40, 0),
			"ombro_e": Vector3(-0.35, 0, -0.30), "cotovelo_e": Vector3(-1.05, 0.25, 0)},
			Vector3(0, -0.045, 0.02)],
		[0.40, {"tronco": Vector3(0.30, 0, 0.02), "cabeca": Vector3(0.28, 0, 0),
			"ombro_d": Vector3(-0.58, 0.16, 0.23), "cotovelo_d": Vector3(-2.05, -0.38, 0),
			"ombro_e": Vector3(-0.25, 0, -0.27), "cotovelo_e": Vector3(-0.90, 0.22, 0)},
			Vector3(0, -0.03, 0.01)],
		[0.58, {"tronco": Vector3(0.46, 0, 0.04), "cabeca": Vector3(0.42, 0, 0),
			"ombro_d": Vector3(-0.64, 0.18, 0.25), "cotovelo_d": Vector3(-2.32, -0.42, 0),
			"ombro_e": Vector3(-0.38, 0, -0.32), "cotovelo_e": Vector3(-1.12, 0.26, 0)},
			Vector3(0, -0.052, 0.025)],
		[0.85, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.20, 0.08, 0),
			"ombro_d": Vector3(-0.50, 0.12, 0.20), "cotovelo_d": Vector3(-1.45, -0.3, 0),
			"ombro_e": Vector3(-0.18, 0, -0.25), "cotovelo_e": Vector3(-0.82, 0.2, 0)},
			Vector3(0, -0.016, 0)],
		[1.0, {}, z]]}
	(d["tossir"]["quadros"] as Array)[5][1] = (d["tossir"]["quadros"] as Array)[0][1]
	(d["tossir"]["quadros"] as Array)[5][2] = (d["tossir"]["quadros"] as Array)[0][2]
	d["empurrar"] = {"dur": 1.6, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.48, 0, 0), "cabeca": Vector3(-0.28, 0, 0),
			"ombro_e": Vector3(-1.28, -0.10, -0.26), "ombro_d": Vector3(-1.28, 0.10, 0.26),
			"cotovelo_e": Vector3(-0.22, 0, 0), "cotovelo_d": Vector3(-0.22, 0, 0),
			"quadril_e": Vector3(-0.72, 0, -0.05), "quadril_d": Vector3(0.48, 0, 0.05),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(0.28, 0, 0),
			"bacia": Vector3(0.18, 0, 0)}, Vector3(0, -0.07, 0.02)],
		[0.5, {"tronco": Vector3(0.54, 0.04, 0.02), "cabeca": Vector3(-0.32, 0, 0),
			"ombro_e": Vector3(-1.34, -0.10, -0.28), "ombro_d": Vector3(-1.30, 0.10, 0.27),
			"cotovelo_e": Vector3(-0.14, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(0.42, 0, -0.05), "quadril_d": Vector3(-0.68, 0, 0.05),
			"joelho_e": Vector3(0.32, 0, 0), "joelho_d": Vector3(0.80, 0, 0),
			"bacia": Vector3(0.20, 0.04, 0)}, Vector3(0.015, -0.085, 0.05)],
		[1.0, {}, z]]}
	(d["empurrar"]["quadros"] as Array)[2][1] = (d["empurrar"]["quadros"] as Array)[0][1]
	(d["empurrar"]["quadros"] as Array)[2][2] = (d["empurrar"]["quadros"] as Array)[0][2]
	d["puxar"] = {"dur": 1.7, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(-0.18, 0, 0), "cabeca": Vector3(0.10, 0, 0),
			"ombro_e": Vector3(-1.05, -0.12, -0.28), "ombro_d": Vector3(-1.05, 0.12, 0.28),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.55, 0, -0.05), "quadril_d": Vector3(0.35, 0, 0.05),
			"joelho_e": Vector3(0.70, 0, 0), "joelho_d": Vector3(0.25, 0, 0),
			"bacia": Vector3(-0.08, 0, 0)}, Vector3(0, -0.05, -0.02)],
		[0.45, {"tronco": Vector3(-0.34, -0.05, -0.03), "cabeca": Vector3(0.18, 0, 0),
			"ombro_e": Vector3(-0.55, -0.25, -0.38), "ombro_d": Vector3(-0.55, 0.25, 0.38),
			"cotovelo_e": Vector3(-1.65, 0.3, 0), "cotovelo_d": Vector3(-1.65, -0.3, 0),
			"quadril_e": Vector3(0.30, 0, -0.05), "quadril_d": Vector3(-0.50, 0, 0.05),
			"joelho_e": Vector3(0.28, 0, 0), "joelho_d": Vector3(0.65, 0, 0),
			"bacia": Vector3(-0.14, -0.04, 0)}, Vector3(-0.015, -0.075, -0.06)],
		[1.0, {}, z]]}
	(d["puxar"]["quadros"] as Array)[2][1] = (d["puxar"]["quadros"] as Array)[0][1]
	(d["puxar"]["quadros"] as Array)[2][2] = (d["puxar"]["quadros"] as Array)[0][2]
	d["subir_corda"] = {"dur": 1.8, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(-0.10, 0.08, 0.04), "cabeca": Vector3(-0.38, 0, 0),
			"ombro_e": Vector3(-2.85, 0, -0.18), "ombro_d": Vector3(-1.55, 0, 0.30),
			"cotovelo_e": Vector3(-0.25, 0, 0), "cotovelo_d": Vector3(-1.75, -0.2, 0),
			"quadril_e": Vector3(-1.15, -0.12, -0.16), "quadril_d": Vector3(-0.85, 0.18, 0.20),
			"joelho_e": Vector3(1.65, 0, 0), "joelho_d": Vector3(1.95, 0, 0)},
			Vector3(0.01, 0.05, 0)],
		[0.5, {"tronco": Vector3(-0.08, -0.08, -0.04), "cabeca": Vector3(-0.40, 0, 0),
			"ombro_e": Vector3(-1.55, 0, -0.30), "ombro_d": Vector3(-2.85, 0, 0.18),
			"cotovelo_e": Vector3(-1.75, 0.2, 0), "cotovelo_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.85, -0.18, -0.20), "quadril_d": Vector3(-1.15, 0.12, 0.16),
			"joelho_e": Vector3(1.95, 0, 0), "joelho_d": Vector3(1.65, 0, 0)},
			Vector3(-0.01, 0.10, 0)],
		[1.0, {}, z]]}
	(d["subir_corda"]["quadros"] as Array)[2][1] = (d["subir_corda"]["quadros"] as Array)[0][1]
	(d["subir_corda"]["quadros"] as Array)[2][2] = (d["subir_corda"]["quadros"] as Array)[0][2]
	d["passar_apertado"] = {"dur": 1.8, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.10, 1.15, 0.06), "cabeca": Vector3(0.02, -0.85, 0),
			"bacia": Vector3(0.02, 1.05, 0),
			"ombro_e": Vector3(-0.25, 0, -0.06), "ombro_d": Vector3(0.28, 0, 0.06),
			"cotovelo_e": Vector3(-0.55, 0, 0), "cotovelo_d": Vector3(-0.40, 0, 0),
			"quadril_e": Vector3(-0.35, 0.9, -0.05), "quadril_d": Vector3(0.12, 0.9, 0.05),
			"joelho_e": Vector3(0.45, 0, 0), "joelho_d": Vector3(0.22, 0, 0)},
			Vector3(0.05, -0.02, 0)],
		[0.5, {"tronco": Vector3(0.12, 1.22, -0.04), "cabeca": Vector3(0.04, -0.92, 0),
			"bacia": Vector3(0.02, 1.12, 0),
			"ombro_e": Vector3(0.24, 0, -0.06), "ombro_d": Vector3(-0.28, 0, 0.06),
			"cotovelo_e": Vector3(-0.42, 0, 0), "cotovelo_d": Vector3(-0.58, 0, 0),
			"quadril_e": Vector3(0.10, 0.95, -0.05), "quadril_d": Vector3(-0.38, 0.95, 0.05),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.48, 0, 0)},
			Vector3(0.11, -0.03, 0)],
		[1.0, {}, z]]}
	(d["passar_apertado"]["quadros"] as Array)[2][1] = (d["passar_apertado"]["quadros"] as Array)[0][1]
	(d["passar_apertado"]["quadros"] as Array)[2][2] = (d["passar_apertado"]["quadros"] as Array)[0][2]
	d["mirar_arma"] = {"dur": 1.1, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.55, {"tronco": Vector3(0.10, -0.22, 0.03), "cabeca": Vector3(0.06, 0.18, -0.05),
			"bacia": Vector3(0.03, -0.18, 0),
			"ombro_e": Vector3(-1.42, -0.28, -0.18), "ombro_d": Vector3(-1.30, 0.30, 0.34),
			"cotovelo_e": Vector3(-0.16, 0.30, 0), "cotovelo_d": Vector3(-0.72, -0.45, 0),
			"pulso_e": Vector3(-0.18, 0, 0), "pulso_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.38, 0.12, -0.06), "quadril_d": Vector3(0.28, -0.10, 0.07),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0, -0.035, 0.02)],
		[0.80, {"tronco": Vector3(0.11, -0.23, 0.03), "cabeca": Vector3(0.07, 0.19, -0.05),
			"bacia": Vector3(0.03, -0.19, 0),
			"ombro_e": Vector3(-1.44, -0.29, -0.18), "ombro_d": Vector3(-1.32, 0.31, 0.35),
			"cotovelo_e": Vector3(-0.14, 0.30, 0), "cotovelo_d": Vector3(-0.70, -0.45, 0),
			"pulso_e": Vector3(-0.18, 0, 0), "pulso_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.39, 0.12, -0.06), "quadril_d": Vector3(0.29, -0.10, 0.07),
			"joelho_e": Vector3(0.44, 0, 0), "joelho_d": Vector3(0.31, 0, 0)},
			Vector3(0.004, -0.038, 0.02)],
		[1.0, {"tronco": Vector3(0.10, -0.22, 0.03), "cabeca": Vector3(0.06, 0.18, -0.05),
			"bacia": Vector3(0.03, -0.18, 0),
			"ombro_e": Vector3(-1.42, -0.28, -0.18), "ombro_d": Vector3(-1.30, 0.30, 0.34),
			"cotovelo_e": Vector3(-0.16, 0.30, 0), "cotovelo_d": Vector3(-0.72, -0.45, 0),
			"pulso_e": Vector3(-0.18, 0, 0), "pulso_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.38, 0.12, -0.06), "quadril_d": Vector3(0.28, -0.10, 0.07),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0, -0.035, 0.02)]]}
	d["abaixar_arma"] = {"dur": 1.2, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.22, 0.03), "cabeca": Vector3(0.06, 0.18, -0.05),
			"ombro_e": Vector3(-1.42, -0.28, -0.18), "ombro_d": Vector3(-1.30, 0.30, 0.34),
			"cotovelo_e": Vector3(-0.16, 0.30, 0), "cotovelo_d": Vector3(-0.72, -0.45, 0),
			"quadril_e": Vector3(-0.38, 0.12, -0.06), "quadril_d": Vector3(0.28, -0.10, 0.07),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0, -0.035, 0.02)],
		[0.55, {"tronco": Vector3(0.06, -0.08, 0), "cabeca": Vector3(0.14, 0.05, 0),
			"ombro_e": Vector3(-0.62, -0.15, -0.22), "ombro_d": Vector3(-0.58, 0.15, 0.28),
			"cotovelo_e": Vector3(-0.55, 0.2, 0), "cotovelo_d": Vector3(-0.85, -0.3, 0),
			"quadril_e": Vector3(-0.20, 0.05, -0.04), "quadril_d": Vector3(0.14, -0.04, 0.05),
			"joelho_e": Vector3(0.26, 0, 0), "joelho_d": Vector3(0.20, 0, 0)},
			Vector3(0, -0.018, 0.01)],
		[1.0, {"tronco": Vector3(0.04, 0, 0), "cabeca": Vector3(0.08, 0, 0),
			"ombro_e": Vector3(-0.28, -0.08, -0.20), "ombro_d": Vector3(-0.30, 0.10, 0.24),
			"cotovelo_e": Vector3(-0.65, 0.15, 0), "cotovelo_d": Vector3(-0.80, -0.25, 0),
			"quadril_e": Vector3(-0.10, 0, -0.04), "quadril_d": Vector3(0.06, 0, 0.04),
			"joelho_e": Vector3(0.14, 0, 0), "joelho_d": Vector3(0.12, 0, 0)}, z]]}
	d["procurar_caixa"] = {"dur": 2.2, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.62, 0.10, 0.05), "cabeca": Vector3(0.25, 0.15, 0),
			"bacia": Vector3(0.22, 0.06, 0),
			"ombro_e": Vector3(-0.95, -0.15, -0.28), "ombro_d": Vector3(-0.70, 0.20, 0.32),
			"cotovelo_e": Vector3(-0.45, 0.2, 0), "cotovelo_d": Vector3(-0.85, -0.25, 0),
			"quadril_e": Vector3(-0.42, 0, -0.06), "quadril_d": Vector3(-0.30, 0, 0.06),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.45, 0, 0)},
			Vector3(0.02, -0.10, 0.03)],
		[0.35, {"tronco": Vector3(0.68, -0.12, -0.04), "cabeca": Vector3(0.30, -0.18, 0),
			"bacia": Vector3(0.24, -0.07, 0),
			"ombro_e": Vector3(-0.68, -0.20, -0.34), "ombro_d": Vector3(-1.02, 0.12, 0.26),
			"cotovelo_e": Vector3(-0.95, 0.25, 0), "cotovelo_d": Vector3(-0.38, -0.2, 0),
			"quadril_e": Vector3(-0.36, 0, -0.06), "quadril_d": Vector3(-0.40, 0, 0.06),
			"joelho_e": Vector3(0.50, 0, 0), "joelho_d": Vector3(0.56, 0, 0)},
			Vector3(-0.02, -0.115, 0.04)],
		[0.65, {"tronco": Vector3(0.55, 0.02, 0), "cabeca": Vector3(0.18, 0.05, 0),
			"bacia": Vector3(0.20, 0, 0),
			"ombro_e": Vector3(-0.88, -0.18, -0.30), "ombro_d": Vector3(-0.88, 0.18, 0.30),
			"cotovelo_e": Vector3(-0.70, 0.22, 0), "cotovelo_d": Vector3(-0.62, -0.22, 0),
			"quadril_e": Vector3(-0.40, 0, -0.06), "quadril_d": Vector3(-0.34, 0, 0.06),
			"joelho_e": Vector3(0.52, 0, 0), "joelho_d": Vector3(0.50, 0, 0)},
			Vector3(0, -0.095, 0.03)],
		[1.0, {}, z]]}
	(d["procurar_caixa"]["quadros"] as Array)[3][1] = (d["procurar_caixa"]["quadros"] as Array)[0][1]
	(d["procurar_caixa"]["quadros"] as Array)[3][2] = (d["procurar_caixa"]["quadros"] as Array)[0][2]
	d["guardar_mochila"] = {"dur": 2.0, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.10, -0.28, 0.06), "cabeca": Vector3(0.12, -0.35, 0),
			"ombro_d": Vector3(-0.85, 0.30, 0.45), "cotovelo_d": Vector3(-1.55, -0.45, 0),
			"ombro_e": Vector3(-0.35, -0.15, -0.30), "cotovelo_e": Vector3(-0.95, 0.3, 0)},
			Vector3(0, -0.01, 0)],
		[0.58, {"tronco": Vector3(0.14, -0.38, 0.08), "cabeca": Vector3(0.16, -0.45, 0),
			"ombro_d": Vector3(0.85, 0.45, 0.85), "cotovelo_d": Vector3(-2.35, -0.55, 0.6),
			"ombro_e": Vector3(-0.42, -0.18, -0.34), "cotovelo_e": Vector3(-1.10, 0.35, 0)},
			Vector3(0, -0.018, -0.01)],
		[0.80, {"tronco": Vector3(0.08, -0.18, 0.03), "cabeca": Vector3(0.08, -0.20, 0),
			"ombro_d": Vector3(0.30, 0.25, 0.55), "cotovelo_d": Vector3(-1.85, -0.4, 0.3),
			"ombro_e": Vector3(-0.25, -0.10, -0.24), "cotovelo_e": Vector3(-0.70, 0.22, 0)},
			Vector3(0, -0.006, 0)],
		[1.0, pe, z]]}
	d["segurar_lanterna"] = {"dur": 2.6, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.14, 0), "cabeca": Vector3(0.08, -0.18, 0),
			"ombro_e": Vector3(-0.98, -0.20, -0.24), "cotovelo_e": Vector3(-0.30, 0.15, 0),
			"pulso_e": Vector3(-0.22, 0, 0),
			"ombro_d": Vector3(0.06, 0, 0.14), "cotovelo_d": Vector3(-0.38, 0, 0),
			"quadril_e": Vector3(-0.28, 0, -0.04), "quadril_d": Vector3(0.16, 0, 0.04),
			"joelho_e": Vector3(0.34, 0, 0), "joelho_d": Vector3(0.24, 0, 0)},
			Vector3(0, -0.02, 0)],
		[0.4, {"tronco": Vector3(0.11, 0.10, 0.02), "cabeca": Vector3(0.10, 0.16, 0),
			"ombro_e": Vector3(-0.92, 0.28, -0.10), "cotovelo_e": Vector3(-0.34, 0.10, 0),
			"pulso_e": Vector3(-0.26, 0, 0),
			"ombro_d": Vector3(-0.10, 0, 0.16), "cotovelo_d": Vector3(-0.52, 0, 0),
			"quadril_e": Vector3(-0.22, 0, -0.04), "quadril_d": Vector3(0.10, 0, 0.04),
			"joelho_e": Vector3(0.30, 0, 0), "joelho_d": Vector3(0.22, 0, 0)},
			Vector3(0.01, -0.024, 0)],
		[0.75, {"tronco": Vector3(0.09, -0.04, -0.02), "cabeca": Vector3(0.16, -0.06, 0),
			"ombro_e": Vector3(-1.02, -0.05, -0.20), "cotovelo_e": Vector3(-0.26, 0.12, 0),
			"pulso_e": Vector3(-0.18, 0, 0),
			"ombro_d": Vector3(0.02, 0, 0.13), "cotovelo_d": Vector3(-0.42, 0, 0),
			"quadril_e": Vector3(-0.30, 0, -0.04), "quadril_d": Vector3(0.18, 0, 0.04),
			"joelho_e": Vector3(0.36, 0, 0), "joelho_d": Vector3(0.26, 0, 0)},
			Vector3(-0.01, -0.018, 0)],
		[1.0, {}, z]]}
	(d["segurar_lanterna"]["quadros"] as Array)[3][1] = (d["segurar_lanterna"]["quadros"] as Array)[0][1]
	(d["segurar_lanterna"]["quadros"] as Array)[3][2] = (d["segurar_lanterna"]["quadros"] as Array)[0][2]
	# --- Frente F: contextuais novas (antecipação/absorção iguais)
	d["pegar_objeto"] = {"dur": 1.9, "quadros": [
		[0.0, pe, z],
		[0.22, {"tronco": Vector3(0.16, 0.10, 0.02), "cabeca": Vector3(0.34, 0.08, 0),
			"ombro_d": Vector3(-0.35, 0.1, 0.22), "cotovelo_d": Vector3(-0.45, 0, 0),
			"quadril_e": Vector3(-0.30, 0, -0.05), "quadril_d": Vector3(0.12, 0, 0.05),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.20, 0, 0)},
			Vector3(0.01, -0.03, 0.02)],
		[0.52, {"tronco": Vector3(0.78, 0.14, 0.05), "cabeca": Vector3(0.30, 0.10, 0),
			"bacia": Vector3(0.30, 0.05, 0),
			"ombro_d": Vector3(-1.05, 0.12, 0.18), "cotovelo_d": Vector3(-0.12, 0, 0),
			"pulso_d": Vector3(-0.30, 0, 0),
			"ombro_e": Vector3(0.42, 0, -0.38), "cotovelo_e": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.72, -0.06, -0.08), "quadril_d": Vector3(-0.18, 0.06, 0.08),
			"joelho_e": Vector3(1.05, 0, 0), "joelho_d": Vector3(0.48, 0, 0)},
			Vector3(0.02, -0.24, 0.05)],
		[0.68, {"tronco": Vector3(0.72, 0.12, 0.04), "cabeca": Vector3(0.26, 0.08, 0),
			"bacia": Vector3(0.28, 0.04, 0),
			"ombro_d": Vector3(-0.92, 0.10, 0.20), "cotovelo_d": Vector3(-0.55, 0, 0),
			"ombro_e": Vector3(0.40, 0, -0.36), "cotovelo_e": Vector3(-0.32, 0, 0),
			"quadril_e": Vector3(-0.70, -0.06, -0.08), "quadril_d": Vector3(-0.20, 0.06, 0.08),
			"joelho_e": Vector3(1.02, 0, 0), "joelho_d": Vector3(0.50, 0, 0)},
			Vector3(0.02, -0.225, 0.05)],
		[1.0, {"tronco": Vector3(0.08, 0.04, 0), "cabeca": Vector3(0.14, 0.03, 0),
			"ombro_d": Vector3(-0.48, 0.08, 0.24), "cotovelo_d": Vector3(-1.15, -0.2, 0),
			"ombro_e": Vector3(-0.05, 0, -0.16), "cotovelo_e": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.14, 0, -0.04), "quadril_d": Vector3(0.02, 0, 0.04),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.14, 0, 0)}, z]]}
	d["examinar_objeto"] = {"dur": 3.0, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.06, 0), "cabeca": Vector3(0.38, -0.10, 0.05),
			"ombro_e": Vector3(-0.62, -0.18, -0.18), "ombro_d": Vector3(-0.66, 0.18, 0.18),
			"cotovelo_e": Vector3(-1.25, 0.35, 0), "cotovelo_d": Vector3(-1.30, -0.35, 0),
			"pulso_e": Vector3(-0.30, 0.3, 0), "pulso_d": Vector3(-0.30, -0.3, 0)},
			Vector3(0, -0.012, 0)],
		[0.38, {"tronco": Vector3(0.12, 0.05, -0.02), "cabeca": Vector3(0.42, 0.12, -0.06),
			"ombro_e": Vector3(-0.58, -0.22, -0.14), "ombro_d": Vector3(-0.70, 0.14, 0.22),
			"cotovelo_e": Vector3(-1.35, 0.40, 0), "cotovelo_d": Vector3(-1.18, -0.30, 0),
			"pulso_e": Vector3(-0.42, -0.35, 0), "pulso_d": Vector3(-0.22, 0.35, 0)},
			Vector3(0.006, -0.016, 0)],
		[0.72, {"tronco": Vector3(0.09, 0.0, 0.02), "cabeca": Vector3(0.34, 0.02, 0.10),
			"ombro_e": Vector3(-0.66, -0.14, -0.20), "ombro_d": Vector3(-0.60, 0.22, 0.16),
			"cotovelo_e": Vector3(-1.18, 0.30, 0), "cotovelo_d": Vector3(-1.38, -0.40, 0),
			"pulso_e": Vector3(-0.25, 0.15, 0), "pulso_d": Vector3(-0.38, -0.15, 0)},
			Vector3(-0.005, -0.011, 0)],
		[1.0, {}, z]]}
	(d["examinar_objeto"]["quadros"] as Array)[3][1] = (d["examinar_objeto"]["quadros"] as Array)[0][1]
	(d["examinar_objeto"]["quadros"] as Array)[3][2] = (d["examinar_objeto"]["quadros"] as Array)[0][2]
	d["recarregar"] = {"dur": 1.7, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.18, 0.02), "cabeca": Vector3(0.28, 0.10, 0),
			"ombro_e": Vector3(-0.85, -0.25, -0.22), "ombro_d": Vector3(-0.78, 0.28, 0.30),
			"cotovelo_e": Vector3(-0.55, 0.25, 0), "cotovelo_d": Vector3(-1.05, -0.45, 0)},
			Vector3(0, -0.02, 0)],
		[0.24, {"tronco": Vector3(0.12, -0.14, 0.02), "cabeca": Vector3(0.34, 0.08, 0),
			"ombro_e": Vector3(-0.72, -0.30, -0.18), "ombro_d": Vector3(-0.82, 0.24, 0.28),
			"cotovelo_e": Vector3(-1.15, 0.45, 0), "cotovelo_d": Vector3(-1.00, -0.40, 0),
			"pulso_e": Vector3(0.35, 0.4, 0)}, Vector3(0, -0.026, 0)],
		[0.48, {"tronco": Vector3(0.11, -0.20, 0.03), "cabeca": Vector3(0.32, 0.12, 0),
			"ombro_e": Vector3(-0.55, -0.10, -0.30), "ombro_d": Vector3(-0.80, 0.26, 0.30),
			"cotovelo_e": Vector3(-0.85, 0.15, 0), "cotovelo_d": Vector3(-1.02, -0.42, 0),
			"pulso_e": Vector3(-0.20, 0, 0)}, Vector3(0, -0.024, 0)],
		[0.72, {"tronco": Vector3(0.13, -0.16, 0.02), "cabeca": Vector3(0.26, 0.09, 0),
			"ombro_e": Vector3(-0.95, -0.28, -0.16), "ombro_d": Vector3(-0.84, 0.22, 0.28),
			"cotovelo_e": Vector3(-0.35, 0.30, 0), "cotovelo_d": Vector3(-0.98, -0.38, 0),
			"pulso_e": Vector3(0.45, 0, 0)}, Vector3(0.004, -0.03, 0)],
		[1.0, {"tronco": Vector3(0.10, -0.20, 0.02), "cabeca": Vector3(0.14, 0.14, 0),
			"ombro_e": Vector3(-1.05, -0.26, -0.20), "ombro_d": Vector3(-0.88, 0.26, 0.30),
			"cotovelo_e": Vector3(-0.42, 0.28, 0), "cotovelo_d": Vector3(-0.92, -0.42, 0)},
			Vector3(0, -0.022, 0)]]}
	d["trocar_equipamento"] = {"dur": 1.5, "quadros": [
		[0.0, {"tronco": Vector3(0.08, -0.10, 0), "cabeca": Vector3(0.18, 0.05, 0),
			"ombro_e": Vector3(-0.70, -0.20, -0.24), "ombro_d": Vector3(-0.72, 0.24, 0.28),
			"cotovelo_e": Vector3(-0.80, 0.3, 0), "cotovelo_d": Vector3(-0.95, -0.4, 0)},
			Vector3(0, -0.015, 0)],
		[0.30, {"tronco": Vector3(0.14, 0.22, -0.04), "cabeca": Vector3(0.24, -0.28, 0),
			"ombro_e": Vector3(-0.45, -0.35, -0.35), "ombro_d": Vector3(0.55, 0.40, 0.55),
			"cotovelo_e": Vector3(-1.05, 0.4, 0), "cotovelo_d": Vector3(-2.15, -0.5, 0.4)},
			Vector3(-0.01, -0.03, -0.01)],
		[0.58, {"tronco": Vector3(0.12, 0.05, 0.02), "cabeca": Vector3(0.30, -0.05, 0),
			"ombro_e": Vector3(-0.60, -0.25, -0.22), "ombro_d": Vector3(-0.85, 0.30, 0.42),
			"cotovelo_e": Vector3(-0.95, 0.35, 0), "cotovelo_d": Vector3(-1.45, -0.45, 0)},
			Vector3(0, -0.028, 0)],
		[1.0, {"tronco": Vector3(0.09, -0.14, 0.02), "cabeca": Vector3(0.12, 0.10, 0),
			"ombro_e": Vector3(-0.95, -0.24, -0.20), "ombro_d": Vector3(-0.80, 0.26, 0.30),
			"cotovelo_e": Vector3(-0.50, 0.28, 0), "cotovelo_d": Vector3(-0.98, -0.42, 0)},
			Vector3(0, -0.02, 0)]]}
	d["impacto"] = {"dur": 0.85, "boca": "aberta", "quadros": [
		[0.0, pe, z],
		[0.16, {"tronco": Vector3(-0.22, 0.14, 0.10), "cabeca": Vector3(-0.30, 0.18, 0.12),
			"bacia": Vector3(-0.08, 0.08, 0.05),
			"ombro_e": Vector3(0.55, 0, -0.55), "ombro_d": Vector3(0.48, 0, 0.52),
			"cotovelo_e": Vector3(-0.45, 0, 0), "cotovelo_d": Vector3(-0.40, 0, 0),
			"quadril_e": Vector3(0.28, 0, -0.08), "quadril_d": Vector3(-0.35, 0, 0.08),
			"joelho_e": Vector3(0.30, 0, 0), "joelho_d": Vector3(0.55, 0, 0)},
			Vector3(0.03, -0.02, -0.05)],
		[0.45, {"tronco": Vector3(0.24, -0.06, -0.04), "cabeca": Vector3(0.28, -0.08, -0.05),
			"ombro_e": Vector3(-0.55, 0.2, -0.30), "ombro_d": Vector3(-0.62, -0.42, 0.08),
			"cotovelo_e": Vector3(-0.85, 0.3, 0), "cotovelo_d": Vector3(-1.50, -0.5, 0),
			"quadril_e": Vector3(-0.22, 0, -0.05), "quadril_d": Vector3(0.10, 0, 0.05),
			"joelho_e": Vector3(0.52, 0, 0), "joelho_d": Vector3(0.34, 0, 0)},
			Vector3(0.01, -0.045, -0.02)],
		[1.0, {"tronco": Vector3(0.10, 0, 0), "cabeca": Vector3(0.16, 0, 0),
			"ombro_e": Vector3(-0.18, 0, -0.20), "ombro_d": Vector3(-0.42, -0.25, 0.12),
			"cotovelo_e": Vector3(-0.45, 0, 0), "cotovelo_d": Vector3(-1.15, -0.4, 0),
			"quadril_e": Vector3(-0.10, 0, -0.04), "quadril_d": Vector3(0.04, 0, 0.04),
			"joelho_e": Vector3(0.26, 0, 0), "joelho_d": Vector3(0.20, 0, 0)},
			Vector3(0, -0.015, 0)]]}
	d["tropecar"] = {"dur": 1.15, "quadros": [
		[0.0, pe, z],
		[0.20, {"tronco": Vector3(0.42, 0.10, 0.06), "cabeca": Vector3(-0.12, 0.08, 0),
			"ombro_e": Vector3(-1.15, 0, -0.55), "ombro_d": Vector3(-0.95, 0, 0.62),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.55, 0, 0),
			"quadril_e": Vector3(0.35, 0, -0.06), "quadril_d": Vector3(-0.65, 0, 0.10),
			"joelho_e": Vector3(0.45, 0, 0), "joelho_d": Vector3(0.85, 0, 0)},
			Vector3(0.02, -0.06, 0.06)],
		[0.48, {"tronco": Vector3(0.55, -0.08, -0.05), "cabeca": Vector3(0.05, -0.06, 0),
			"ombro_e": Vector3(-0.85, 0.15, -0.45), "ombro_d": Vector3(-1.25, -0.1, 0.50),
			"cotovelo_e": Vector3(-0.65, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.80, -0.08, -0.10), "quadril_d": Vector3(0.25, 0.05, 0.08),
			"joelho_e": Vector3(1.15, 0, 0), "joelho_d": Vector3(0.40, 0, 0)},
			Vector3(-0.015, -0.10, 0.10)],
		[0.78, {"tronco": Vector3(0.22, 0.03, 0.02), "cabeca": Vector3(0.14, 0.02, 0),
			"ombro_e": Vector3(-0.40, 0, -0.32), "ombro_d": Vector3(-0.48, 0, 0.36),
			"cotovelo_e": Vector3(-0.70, 0, 0), "cotovelo_d": Vector3(-0.65, 0, 0),
			"quadril_e": Vector3(-0.35, 0, -0.05), "quadril_d": Vector3(-0.15, 0, 0.05),
			"joelho_e": Vector3(0.60, 0, 0), "joelho_d": Vector3(0.45, 0, 0)},
			Vector3(0, -0.035, 0.04)],
		[1.0, pe, Vector3(0, 0, 0.02)]]}
	d["proteger_rosto"] = {"dur": 1.4, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.30, 0.16, 0.06), "cabeca": Vector3(0.38, 0.30, 0.08),
			"ombro_e": Vector3(-1.55, -0.45, -0.25), "ombro_d": Vector3(-1.45, 0.50, 0.30),
			"cotovelo_e": Vector3(-2.05, 0.65, 0), "cotovelo_d": Vector3(-2.15, -0.70, 0),
			"quadril_e": Vector3(-0.35, -0.06, -0.08), "quadril_d": Vector3(0.14, 0.06, 0.08),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.32, 0, 0)},
			Vector3(0.01, -0.05, -0.02)],
		[1.0, {"tronco": Vector3(0.34, 0.18, 0.07), "cabeca": Vector3(0.42, 0.34, 0.09),
			"ombro_e": Vector3(-1.60, -0.48, -0.22), "ombro_d": Vector3(-1.50, 0.54, 0.32),
			"cotovelo_e": Vector3(-2.10, 0.68, 0), "cotovelo_d": Vector3(-2.20, -0.72, 0),
			"quadril_e": Vector3(-0.38, -0.06, -0.08), "quadril_d": Vector3(0.16, 0.06, 0.08),
			"joelho_e": Vector3(0.58, 0, 0), "joelho_d": Vector3(0.34, 0, 0)},
			Vector3(0.01, -0.055, -0.02)]]}
	d["morte"] = {"dur": 2.0, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.18, {"tronco": Vector3(-0.18, 0.12, 0.10), "cabeca": Vector3(-0.26, 0.16, 0.12),
			"ombro_e": Vector3(0.45, 0, -0.50), "ombro_d": Vector3(-0.55, -0.3, 0.20),
			"cotovelo_e": Vector3(-0.40, 0, 0), "cotovelo_d": Vector3(-1.35, -0.45, 0),
			"quadril_e": Vector3(0.22, 0, -0.06), "quadril_d": Vector3(-0.30, 0, 0.08),
			"joelho_e": Vector3(0.35, 0, 0), "joelho_d": Vector3(0.60, 0, 0)},
			Vector3(0.02, -0.03, -0.04)],
		[0.48, {"tronco": Vector3(0.38, 0.08, 0.10), "cabeca": Vector3(0.34, 0.22, 0.10),
			"bacia": Vector3(-0.35, 0.04, 0.04),
			"ombro_e": Vector3(0.25, 0, -0.58), "ombro_d": Vector3(-0.35, 0, 0.55),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.60, -0.3, 0),
			"quadril_e": Vector3(-0.85, -0.08, -0.12), "quadril_d": Vector3(-0.62, 0.10, 0.14),
			"joelho_e": Vector3(1.25, 0, 0), "joelho_d": Vector3(0.95, 0, 0)},
			Vector3(0.04, -0.34, -0.06)],
		[0.78, {"bacia": Vector3(-1.25, 0.05, 0.05), "tronco": Vector3(0.05, 0.10, 0.08),
			"cabeca": Vector3(0.32, 0.40, 0.10),
			"ombro_e": Vector3(0.34, 0, -0.58), "ombro_d": Vector3(-0.24, 0, 0.64),
			"cotovelo_e": Vector3(-0.32, 0, 0), "cotovelo_d": Vector3(-0.52, -0.3, 0),
			"quadril_e": Vector3(-0.20, -0.05, -0.10), "quadril_d": Vector3(-0.45, 0.12, 0.14),
			"joelho_e": Vector3(0.28, 0, 0), "joelho_d": Vector3(0.70, 0, 0),
			"tornozelo_e": Vector3(0.38, 0, 0), "tornozelo_d": Vector3(0.32, 0, 0)},
			Vector3(0.06, -0.58, -0.09)],
		[1.0, {"bacia": Vector3(-1.40, 0.06, 0.05), "tronco": Vector3(-0.06, 0.10, 0.08),
			"cabeca": Vector3(0.30, 0.42, 0.10),
			"ombro_e": Vector3(0.30, 0, -0.55), "ombro_d": Vector3(-0.20, 0, 0.62),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.55, -0.3, 0),
			"quadril_e": Vector3(-0.12, -0.05, -0.10), "quadril_d": Vector3(-0.38, 0.12, 0.14),
			"joelho_e": Vector3(0.16, 0, 0), "joelho_d": Vector3(0.58, 0, 0),
			"tornozelo_e": Vector3(0.40, 0, 0), "tornozelo_d": Vector3(0.34, 0, 0)},
			Vector3(0.06, -0.60, -0.10)]]}
	d["levantar_chao"] = {"dur": 2.4, "quadros": [
		[0.0, (d["morte"]["quadros"] as Array)[3][1], Vector3(0.06, -0.60, -0.10)],
		[0.34, {"bacia": Vector3(-0.55, -0.05, 0), "tronco": Vector3(0.42, -0.08, 0),
			"cabeca": Vector3(0.22, -0.10, 0),
			"ombro_e": Vector3(0.55, 0, -0.45), "ombro_d": Vector3(-0.45, 0.2, 0.35),
			"cotovelo_e": Vector3(-0.25, 0, 0), "cotovelo_d": Vector3(-0.95, -0.35, 0),
			"quadril_e": Vector3(-0.95, -0.08, -0.10), "quadril_d": Vector3(-0.80, 0.10, 0.12),
			"joelho_e": Vector3(1.35, 0, 0), "joelho_d": Vector3(1.10, 0, 0)},
			Vector3(0.03, -0.48, -0.04)],
		[0.64, {"tronco": Vector3(0.52, 0.04, 0.03), "cabeca": Vector3(0.30, 0, 0),
			"bacia": Vector3(0.18, 0, 0),
			"ombro_e": Vector3(-0.55, 0, -0.30), "ombro_d": Vector3(-0.40, 0, 0.34),
			"cotovelo_e": Vector3(-0.45, 0, 0), "cotovelo_d": Vector3(-0.60, 0, 0),
			"quadril_e": Vector3(-1.05, -0.08, -0.10), "quadril_d": Vector3(-0.45, 0.08, 0.10),
			"joelho_e": Vector3(1.55, 0, 0), "joelho_d": Vector3(0.75, 0, 0)},
			Vector3(0, -0.34, 0.02)],
		[0.86, {"tronco": Vector3(0.30, 0, 0), "cabeca": Vector3(0.16, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.28), "ombro_d": Vector3(-0.32, 0, 0.30),
			"cotovelo_e": Vector3(-0.60, 0, 0), "cotovelo_d": Vector3(-0.58, 0, 0),
			"quadril_e": Vector3(-0.55, 0, -0.06), "quadril_d": Vector3(-0.35, 0, 0.06),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(0.60, 0, 0)},
			Vector3(0, -0.13, 0.03)],
		[1.0, pe, z]]}
	return d
