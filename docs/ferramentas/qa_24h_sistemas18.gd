extends Node
## QA Onda 18 (24h) — integracao das 16 animacoes curtas da
## onda 17 no diretor (gameplay): foto/papagaio/cafe/celular
## ambiente/cozinha da Marquise/idle/despedida do Kaick,
## ciclos de girar da inspecao, som na fase de contato
## (info_animacao) e cache de info do diretor.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas18.tscn

const Preservacao := preload(
	"res://docs/ferramentas/qa_preservacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")

const NOVAS17: Array = ["segurar_fotografia",
	"guardar_celular_bolso", "tirar_celular_bolso",
	"apagar_luz_interruptor", "encher_copo_torneira",
	"lavar_maos_pia", "secar_maos_toalha",
	"acariciar_papagaio", "amarrar_cadarco",
	"acenar_despedida", "encolher_ombros",
	"esfregar_rosto_cansaco", "ajustar_camiseta",
	"pousar_xicara_mesa", "servir_cafe_garrafa",
	"cumprimentar_mao"]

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
		"qa_24h_sistemas18")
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
	var marquise: Node = atores["marquise"]
	var amaric: Node = atores["amaric"]

	# --- As 16 da onda 17 tocam pelo diretor, com contato ---
	corpo.set("sentado", false)
	for nome_anim: String in NOVAS17:
		_livre(corpo)
		gp.set("_rota_timers", [])
		gp.call("_animacao", "marley", nome_anim)
		var info: Dictionary = corpo.call(
			"info_animacao", nome_anim)
		ok(_anim(corpo) == nome_anim
			and float(info.get("dur", 0.0)) > 0.0
			and (info.get("contato", {}) as Dictionary).has(
				"fase"),
			"diretor toca %s (contato %s)" % [nome_anim,
				str((info.get("contato", {}) as Dictionary)
					.get("fase", "?"))])
	_livre(corpo)

	# Cache de info do diretor: repetir nao remonta a def.
	var hits0: int = int(gp.get("_info_anim_cache_hits"))
	gp.call("_animacao", "marley", "segurar_fotografia")
	_livre(corpo)
	gp.call("_animacao", "marley", "segurar_fotografia")
	ok(int(gp.get("_info_anim_cache_hits")) > hits0,
		"cache info_animacao acerta na repeticao")
	_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Foto examinar segura com as duas maos ---
	ok(String(gp.call("_anim_examinar_inspecao", "foto"))
		== "segurar_fotografia",
		"inspecao foto examinar: segurar_fotografia")

	# --- Papagaio: oferece semente, depois acaricia ---
	var no_animal: Node3D = null
	for no: Node in get_tree().get_nodes_in_group(
			"inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 != null and String(n3.get_meta(
				"tipo_inspecao", "")) == "animal":
			no_animal = n3
			break
	ok(no_animal != null, "papagaio inspecionavel presente")
	if no_animal != null:
		gp.set("_inspecao_no", no_animal)
		gp.set("_inspecao_tipo", "animal")
		gp.set("_inspecao_fase", "pegar")
		gp.set("_inspecao_t", 0.01)
		gp.set("_inspecao_pode_pegar", false)
		_livre(corpo)
		gp.call("_processar_inspecao", 0.02)
		ok(_anim(corpo) == "oferecer_semente_papagaio",
			"papagaio examinar: oferece semente (%s)"
			% _anim(corpo))
		gp.call("_processar_rota", 3.7, marley.global_position)
		ok(_anim(corpo) == "acariciar_papagaio",
			"papagaio: acaricia depois da semente (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para o loop do papagaio")
		_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Xicara devolver pousa na mesa, som no contato ---
	gp.set("_inspecao_tipo", "xicara")
	gp.set("_inspecao_fase", "examinar")
	gp.set("_inspecao_no", no_animal)
	gp.set("_inspecao_pode_pegar", false)
	var sons0: int = int(gp.get("_sons_contato18"))
	gp.call("_devolver_inspecao")
	ok(_anim(corpo) == "pousar_xicara_mesa",
		"xicara devolver: pousar_xicara_mesa (%s)"
		% _anim(corpo))
	gp.call("_processar_rota", 1.2, marley.global_position)
	ok(int(gp.get("_sons_contato18")) > sons0,
		"som da xicara no contato, nao no clique")
	gp.call("_encerrar_inspecao", true)
	_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Cozinha da Marquise: encher/lavar/secar/apagar ---
	gp.set("_etapa", 0)  # PROLOGO
	gp.set("_explorando_casa", false)
	marquise.set("sentado", false)
	_livre(marquise)
	gp.call("_animacao", "marquise",
		"colar_postit_parede_estudo")
	gp.call("_processar_rota", 3.3, marley.global_position)
	ok(_anim(marquise) == "encher_copo_torneira",
		"Marquise enche o copo (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.1, marley.global_position)
	ok(_anim(marquise) == "lavar_maos_pia",
		"Marquise lava as maos (%s)" % _anim(marquise))
	gp.call("_processar_rota", 4.3, marley.global_position)
	ok(_anim(marquise) == "secar_maos_toalha",
		"Marquise seca as maos (%s)" % _anim(marquise))
	gp.call("_processar_rota", 2.9, marley.global_position)
	ok(_anim(marquise) == "apagar_luz_interruptor",
		"Marquise apaga a luz (%s)" % _anim(marquise))
	var sons1: int = int(gp.get("_sons_contato18"))
	gp.call("_processar_rota", 0.7, marley.global_position)
	ok(int(gp.get("_sons_contato18")) > sons1,
		"clique do interruptor no contato")
	_livre(marquise)
	gp.set("_rota_timers", [])

	# --- Celular ambiente: guarda no fim, tira no proximo ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	gp.set("_celular_ambiente_t", 0.0)
	marley.global_position = Vector3(-3.0, 0.0, -8.0)
	marley.velocity = Vector3.ZERO
	(atores["marquise"] as Node3D).global_position = \
		Vector3(2.0, 0.0, -13.0)
	(atores["marquise"] as Node3D).visible = true
	marquise.set("sentado", false)
	_livre(marquise)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(marquise) == "falando_celular_mixamo",
		"celular ambiente comeca (%s)" % _anim(marquise))
	gp.call("_processar_rota", 12.5, marley.global_position)
	ok(_anim(marquise) == "guardar_celular_bolso",
		"celular ambiente guarda no bolso (%s)"
		% _anim(marquise))
	_livre(marquise)  # curta terminou no jogo real
	gp.call("_processar_rota", 31.2, marley.global_position)
	ok(_anim(marquise) == "tirar_celular_bolso",
		"celular ambiente tira do bolso (%s)"
		% _anim(marquise))
	_livre(marquise)
	gp.set("_rota_timers", [])

	# --- Idle longo: amarra cadarco, ajeita camiseta ---
	gp.set("_andar_casa", 0)
	gp.set("_exploracao_parado_t", 8.5)
	gp.set("_exploracao_descanso_feito", false)
	marley.velocity = Vector3.ZERO
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(corpo) == "apoiar_parede_descanso",
		"idle descansa na parede (%s)" % _anim(corpo))
	gp.call("_processar_rota", 25.3, marley.global_position)
	ok(_anim(corpo) == "amarrar_cadarco",
		"idle longo amarra o cadarco (%s)" % _anim(corpo))
	gp.call("_processar_rota", 3.5, marley.global_position)
	ok(_anim(corpo) == "ajustar_camiseta",
		"idle ajeita a camiseta (%s)" % _anim(corpo))
	_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Cafe: pega xicara e serve da garrafa parado ---
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", false)
	marley.global_position = gp.call("_ponto_cafe")
	marley.velocity = Vector3.ZERO
	_livre(corpo)
	gp.call("_interagir_exploracao")
	ok(bool(gp.get("_com_cafe")), "cafe pego na cozinha")
	gp.call("_processar_rota", 1.7, marley.global_position)
	_livre(corpo)  # abrir armario terminou
	gp.call("_processar_rota", 0.8, marley.global_position)
	ok(_anim(corpo) == "passar_cafe",
		"cafe passa no coador (%s)" % _anim(corpo))
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(corpo) == "pegar_xicara",
		"cafe pega a xicara (%s)" % _anim(corpo))
	gp.call("_processar_rota", 1.9, marley.global_position)
	ok(_anim(corpo) == "servir_cafe_garrafa",
		"cafe serve da garrafa (%s)" % _anim(corpo))
	_livre(corpo)
	gp.set("_rota_timers", [])
	gp.set("_explorando_casa", false)

	# --- Ouvinte sentado encolhe/ajeita; falante conversa ---
	gp.call("_sentar_ator", "amaric", true, "mesa")
	var viu_ouvinte18: bool = false
	for i_fala: int in 80:
		_livre(amaric)
		gp.call("_atualizar_falante",
			"MARLEY: Fala de teste numero %d da mesa."
			% i_fala, "")
		if _anim(amaric) in ["encolher_ombros",
				"ajustar_camiseta"]:
			viu_ouvinte18 = true
			break
	ok(viu_ouvinte18,
		"ouvinte sentado encolhe/ajeita ouvindo")
	_livre(amaric)
	amaric.set("sentado", true)
	gp.call("_animacao", "amaric", "encolher_ombros")
	gp.call("_atualizar_falante",
		"AMARIC: Agora quem fala sou eu.", "")
	ok(_anim(amaric) == "sentado_conversando_mesa_mixamo",
		"encolher cede pra conversa ao falar (%s)"
		% _anim(amaric))
	gp.call("_atualizar_falante", "", "")
	gp.set("_rota_timers", [])

	# --- Despedida: cumprimenta e acena (corpo do Kaick) ---
	var kaick: Node = gp.get("_kaick")
	ok(kaick != null, "Kaick presente")
	if kaick != null:
		_livre(kaick)
		gp.call("_animacao", "kaick", "cumprimentar_mao")
		ok(_anim(kaick) == "cumprimentar_mao",
			"Kaick cumprimenta (%s)" % _anim(kaick))
		_livre(kaick)
		gp.call("_animacao", "kaick", "acenar_despedida")
		ok(_anim(kaick) == "acenar_despedida",
			"Kaick acena de despedida (%s)" % _anim(kaick))
		_livre(kaick)

	print("QA SISTEMAS18: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
