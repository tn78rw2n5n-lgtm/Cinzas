extends Node
## QA Onda 19 (24h) — integracao onda 18: animacoes antigas
## sem chamador ligadas pelo diretor (cocar/alongar/ajeitar
## oculos/ler livro/examinar/pegar chave/limpar mesa/bater
## palmas, duas maos corrigidas na onda 18), mobile de
## conchas da casa 18, som de palma/chave no contato dos
## quadros e guardas de escrita camera/hud/visual/otim.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas19.tscn

const Preservacao := preload(
	"res://docs/ferramentas/qa_preservacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Visual := preload("res://scripts/visual.gd")

const NOVAS19: Array = ["cocar_cabeca",
	"alongar_pescoco_mao", "ajeitar_oculos", "ler_livro",
	"examinar_objeto", "pegar_chave", "limpar_mesa",
	"bater_palmas"]

var _ok: int = 0
var _falha: int = 0


func ok(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falha += 1
		print("  FALHA  ", nome)


func _anim(corpo: Node) -> String:
	return String(corpo.get("animacao_atual")) \
		if corpo != null else "?"


func _livre(corpo: Node) -> void:
	if corpo.has_method("parar_animacao"):
		corpo.parar_animacao()
	corpo.set("animacao_atual", "")
	corpo.set("_anim_saindo", false)


func _ready() -> void:
	Engine.time_scale = 10.0
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_sistemas19")
	Salvamento.apagar("user://progresso.json")
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	gp.set_process(false)
	var marley: Node3D = gp.get("_marley")
	marley.set_physics_process(false)
	var corpo: Node = gp.get("_corpo_marley")
	var atores: Dictionary = gp.get("_atores")
	var amaric: Node = atores["amaric"]
	var josias: Node = atores["josias"]

	# --- As 8 antigas tocam pelo diretor ---
	corpo.set("sentado", false)
	for nome_anim: String in NOVAS19:
		_livre(corpo)
		gp.set("_rota_timers", [])
		gp.call("_animacao", "marley", nome_anim)
		var info: Dictionary = corpo.call(
			"info_animacao", nome_anim)
		ok(_anim(corpo) == nome_anim
			and float(info.get("dur", 0.0)) > 0.0,
			"diretor toca %s" % nome_anim)
	_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Audio novo: palma/conchas sintetizam e cacheiam ---
	var palma: AudioStreamWAV = Audio.palma_som(0)
	ok(palma != null and palma.data.size() > 1000,
		"palma_som sintetiza")
	ok(Audio.palma_som(0) == palma,
		"palma_som cacheia a variacao")
	var conchas: AudioStreamWAV = Audio.conchas_mobile(1)
	ok(conchas != null and conchas.data.size() > 10000,
		"conchas_mobile sintetiza")
	ok(Audio.conchas_mobile(1) == conchas,
		"conchas_mobile cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui palma/conchas")

	# --- Palma/chave: som so no contato dos quadros ---
	var sons0: int = int(gp.get("_sons_contato18"))
	gp.call("_animacao", "marley", "bater_palmas")
	ok(int(gp.get("_sons_contato18")) == sons0,
		"palma nao soa no disparo")
	gp.call("_processar_rota", 0.85, marley.global_position)
	ok(int(gp.get("_sons_contato18")) == sons0 + 1,
		"primeira palma soa no contato 0,36")
	gp.call("_processar_rota", 0.85, marley.global_position)
	ok(int(gp.get("_sons_contato18")) == sons0 + 2,
		"segunda palma soa no contato 0,74")
	_livre(corpo)
	gp.set("_rota_timers", [])
	var sons1: int = int(gp.get("_sons_contato18"))
	gp.call("_animacao", "marley", "pegar_chave")
	gp.call("_processar_rota", 0.75, marley.global_position)
	ok(int(gp.get("_sons_contato18")) == sons1 + 1,
		"chave tilinta ao pegar (fase 0,28)")
	_livre(corpo)
	gp.set("_rota_timers", [])
	# Troca de animacao antes do contato cancela o som.
	var sons2: int = int(gp.get("_sons_contato18"))
	gp.call("_animacao", "marley", "bater_palmas")
	_livre(corpo)
	gp.call("_animacao", "marley", "cocar_cabeca")
	gp.call("_processar_rota", 2.0, marley.global_position)
	ok(int(gp.get("_sons_contato18")) == sons2,
		"palma cancelada nao soa com a mao longe")
	_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Giros novos da inspecao (append nos ciclos) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["caderno", 13, "examinar_objeto"],
		["bancada", 30, "pegar_chave"],
		["bancada", 31, "limpar_mesa"],
		["animal", 13, "bater_palmas"],
		["caixinha", 17, "examinar_objeto"],
		["quadro", 1, "ajustar_quadro_parede"],
		["quadro", 2, "olhar_fotografia"],
		["quadro", 3, "examinar_objeto"],
		# Onda 21: ciclo do quadro cresceu 3 -> 5
		# (examinar/pendurar o quadro do farol); a volta
		# ao inicio agora e no giro 6, nao no 4.
		["quadro", 4, "examinar_quadro"],
	]
	for caso: Array in giros_teste:
		gp.set("_inspecao_no", no_fake)
		gp.set("_inspecao_tipo", String(caso[0]))
		gp.set("_inspecao_fase", "examinar")
		gp.set("_inspecao_pode_pegar", false)
		gp.set("_inspecao_giros", int(caso[1]) - 1)
		gp.set("_inspecao_t", 9.0)
		_livre(corpo)
		gp.set("_rota_timers", [])
		gp.call("_girar_inspecao", 1)
		ok(_anim(corpo) == String(caso[2]),
			"giro %s #%d: %s (%s)" % [String(caso[0]),
				int(caso[1]), String(caso[2]),
				_anim(corpo)])
	# Encerrar para loop novo (nao vaza pra exploracao).
	gp.set("_inspecao_tipo", "caderno")
	_livre(corpo)
	gp.call("_animacao", "marley", "examinar_objeto")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para examinar_objeto")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Idle longo: coca a cabeca e alonga o pescoco ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	gp.set("_andar_casa", 0)
	gp.set("_celular_ambiente_t", 999.0)
	gp.set("_conchas_t", 999.0)
	gp.set("_exploracao_parado_t", 8.5)
	gp.set("_exploracao_descanso_feito", false)
	marley.global_position = Vector3(-3.0, 0.0, -8.0)
	marley.velocity = Vector3.ZERO
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	gp.call("_processar_rota", 28.7, marley.global_position)
	ok(_anim(corpo) == "ajustar_camiseta",
		"idle ajeita a camiseta (%s)" % _anim(corpo))
	gp.call("_processar_rota", 2.9, marley.global_position)
	ok(_anim(corpo) == "cocar_cabeca",
		"idle longo coca a cabeca (%s)" % _anim(corpo))
	gp.call("_processar_rota", 2.9, marley.global_position)
	ok(_anim(corpo) == "alongar_pescoco_mao",
		"idle alonga o pescoco (%s)" % _anim(corpo))
	_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Conchas do mobile: perto ouve, longe nao ---
	var conchas0: int = int(gp.get("_conchas_ouvidas19"))
	marley.global_position = Vector3(3.4, 2.6, -6.4)
	gp.set("_conchas_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_conchas_ouvidas19")) == conchas0 + 1,
		"conchas tilintam perto da varanda leste")
	marley.global_position = Vector3(-4.0, 0.0, -8.0)
	gp.set("_conchas_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_conchas_ouvidas19")) == conchas0 + 1,
		"conchas nao tocam longe do mobile")
	gp.set("_explorando_casa", false)

	# --- Ouvinte geral coca/alonga; Josias ajeita/le ---
	gp.call("_sentar_ator", "amaric", true, "mesa")
	var viu_geral: bool = false
	for i_fala: int in 120:
		_livre(amaric)
		gp.call("_atualizar_falante",
			"MARLEY: Fala de teste numero %d da mesa."
			% i_fala, "")
		if _anim(amaric) in ["cocar_cabeca",
				"alongar_pescoco_mao"]:
			viu_geral = true
			break
	ok(viu_geral, "ouvinte sentado coca/alonga ouvindo")
	gp.call("_sentar_ator", "josias", true, "mesa")
	var viu_josias: bool = false
	for i_fala2: int in 160:
		_livre(josias)
		gp.call("_atualizar_falante",
			"MARLEY: Outra fala de teste %d pro avo."
			% i_fala2, "")
		if _anim(josias) in ["ajeitar_oculos",
				"cocar_cabeca", "ler_livro"]:
			viu_josias = true
			break
	ok(viu_josias,
		"Josias ouvinte ajeita oculos/coca/le livro")
	# Falante cede: cocar/ler nao seguram a conversa.
	_livre(amaric)
	amaric.set("sentado", true)
	gp.call("_animacao", "amaric", "cocar_cabeca")
	gp.call("_atualizar_falante",
		"AMARIC: Agora quem fala sou eu.", "")
	ok(_anim(amaric) == "sentado_conversando_mesa_mixamo",
		"cocar cede pra conversa ao falar (%s)"
		% _anim(amaric))
	_livre(josias)
	josias.set("sentado", true)
	gp.call("_animacao", "josias", "ler_livro")
	gp.call("_atualizar_falante",
		"JOSIAS: Deixa eu contar uma coisa.", "")
	ok(_anim(josias) == "sentado_conversando_mesa_mixamo",
		"ler livro cede pra conversa ao falar (%s)"
		% _anim(josias))
	gp.call("_atualizar_falante", "", "")
	gp.set("_rota_timers", [])

	# --- Camera: transform assentado nao reescreve ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		await get_tree().process_frame
		await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas19"))
		await get_tree().process_frame
		await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas19")) > ev0,
			"camera assentada evita escrita de transform")
		rig.set_process(false)

	# --- HUD: margens cacheadas ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null and hud.has_method("_margens"):
		hud.call("_margens")
		var mg0: int = int(hud.get("margens_evitadas19"))
		var m1: Vector4 = hud.call("_margens")
		var m2: Vector4 = hud.call("_margens")
		ok(m1 == m2
			and int(hud.get("margens_evitadas19")) > mg0,
			"margens do hud cacheadas por viewport/janela")

	# --- Visual: luz pratica invisivel nao respira ---
	var luz: OmniLight3D = Visual.luz_pratica(self,
		Vector3.ZERO, Color(1, 0.8, 0.55), 0.9, 5.0)
	var energia0: float = luz.light_energy
	luz.visible = false
	var escritas: int = Visual.atualizar_luzes_praticas(
		[luz], 3.7)
	ok(escritas == 0 and luz.light_energy == energia0,
		"luz pratica invisivel nao escreve energia")
	luz.visible = true
	escritas = Visual.atualizar_luzes_praticas([luz], 3.7)
	ok(escritas == 1 and luz.light_energy != energia0,
		"luz pratica visivel respira")
	var energia1: float = luz.light_energy
	escritas = Visual.atualizar_luzes_praticas([luz], 3.7)
	ok(escritas == 0 and luz.light_energy == energia1,
		"energia assentada nao reescreve")
	luz.queue_free()

	print("QA SISTEMAS19: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
