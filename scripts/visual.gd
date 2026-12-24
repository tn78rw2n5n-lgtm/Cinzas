extends RefCounted
## Frente visual (D): fabrica procedural de materiais PBR, decals, feixes
## de luz, vento em vegetacao e sombras de contato. Tudo gerado em codigo
## (sem asset binario), com cache estatico e mipmaps + anisotropia.
##
## O que o renderer Mobile do Godot 4 suporta de verdade e e usado aqui:
## StandardMaterial3D completo (albedo/normal/roughness/metallic/AO/
## heightmap-parallax), fog de profundidade+altura, glow, ACES,
## ReflectionProbe, MSAA/FXAA (configuracoes.gd, frente E), MultiMesh,
## shaders espaciais. O que NAO existe no Mobile (docs oficiais
## "Overview of renderers"): SSAO, SSIL, SDFGI, VoxelGI, fog volumetrico,
## SSR, TAA, FSR1/FSR2, DLSS/XeSS, Nanite/virtual texturing/tessellation.
## Substitutos honestos: AO assado no material (canal R do ORM) + sombras
## de contato, feixes por shader aditivo, poeira em particulas, LOD por
## visibility_range (grupos expostos p/ frente E auditar/aplicar).
##
## Grupos expostos: "visual_detalhe" (decals/contato/detritos),
## "visual_feixe" (feixes+poeira de feixe), "visual_vento" (vegetacao
## com shader de vento; materiais double-sided auditaveis via
## registro_materiais()).

static var _cache_texturas: Dictionary = {}
static var _cache_materiais: Dictionary = {}
static var _materiais_parallax: Array = []  # p/ ligar/desligar por qualidade
static var _registro: Array = []  # [{nome, cull, parallax}] p/ auditoria (E)
static var _nivel_textura: int = -1  # resolvido 1x a partir do Config
static var _cache_malhas: Dictionary = {}  # grama/rocha/quad unitário
static var _qualidade_aplicada: int = -1  # onda 16: dedup aplicar
static var escritas_qualidade_visual: int = 0  # QA perf onda 16
static var _quad_unitario: QuadMesh


## Quad 1x1 compartilhado: decal/feixe/quadro escalam o nó em vez de
## criar um QuadMesh por tamanho (dezenas de malhas iguais no mundo).
static func quad_unitario() -> QuadMesh:
	if _quad_unitario == null:
		_quad_unitario = QuadMesh.new()
		_quad_unitario.size = Vector2.ONE
	return _quad_unitario


# ============================================================ QUALIDADE
## Nivel efetivo (0 Baixa, 1 Media, 2 Alta) lido do autoload Config sem
## depender dele em tempo de parse (fallback Media). So leitura: quem
## manda nos niveis e a frente E (configuracoes.gd).
static func nivel() -> int:
	if _nivel_textura >= 0:
		return _nivel_textura
	_nivel_textura = 1
	var arvore: SceneTree = Engine.get_main_loop() as SceneTree
	if arvore != null and arvore.root != null:
		var cfg: Node = arvore.root.get_node_or_null("Config")
		if cfg != null and cfg.has_method("nivel_atual"):
			_nivel_textura = clampi(int(cfg.call("nivel_atual")), 0, 2)
	return _nivel_textura


## Chamado quando a qualidade muda (mundo conecta em Config.qualidade_mudou):
## parallax e o item caro por pixel que da pra desligar sem recriar nada.
static func aplicar_qualidade(nivel_novo: int) -> void:
	# Perf (onda 16): mesmo nivel ja aplicado nao revarre
	# parallax/materiais/cache (material novo ja nasce com
	# nivel() certo na criacao; a poda ja rodou na 1a vez).
	if clampi(nivel_novo, 0, 2) == _qualidade_aplicada:
		return
	escritas_qualidade_visual += 1
	_qualidade_aplicada = clampi(nivel_novo, 0, 2)
	# Nivel vigente p/ quem consultar nivel() depois (texturas novas ja
	# nascem no tamanho certo; as cacheadas nao sao refeitas).
	_nivel_textura = clampi(nivel_novo, 0, 2)
	# Poda materiais mortos (cena trocou): lista nao cresce sem fim
	# nem segura referencia entre eras.
	for i: int in range(_materiais_parallax.size() - 1, -1, -1):
		if not is_instance_valid(_materiais_parallax[i]):
			_materiais_parallax.remove_at(i)
	for m: StandardMaterial3D in _materiais_parallax:
		# Onda 17: so escreve o que muda (material ja no
		# nivel nao suja o shader a cada troca vizinha).
		if m.heightmap_enabled != (nivel_novo > 0):
			m.heightmap_enabled = nivel_novo > 0
		if m.heightmap_deep_parallax != (nivel_novo >= 2):
			m.heightmap_deep_parallax = nivel_novo >= 2
		# Deep parallax amostra a altura por camada: 12 -> 7 na Alta
		# (perto continua com relevo; o piso e visto de cima, rasante
		# so nas bordas) e 4 na Media (sem deep).
		var camadas: int = 7 if nivel_novo >= 2 else 4
		if m.heightmap_max_layers != camadas:
			m.heightmap_max_layers = camadas
		if m.heightmap_min_layers != 2:
			m.heightmap_min_layers = 2
	# 24h por nivel: Baixa sem anisotropia nos materiais de
	# superficie (mipmap linear segura o chao a 0,65 de escala;
	# aniso e banda do TBDR), Media/Alta com aniso. E despeja do
	# cache conjunto de tamanho que o nivel nao usa mais (256 da
	# Alta nao fica residente depois de cair pra Media/Baixa;
	# material vivo segura a propria referencia).
	var filtro: BaseMaterial3D.TextureFilter = \
		BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS \
		if nivel_novo == 0 else \
		BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Todos os materiais com textura (nao so superficie): vidro/
	# quadro/decal com aniso na Baixa pagava banda igual.
	for chave_m: String in _cache_materiais:
		var mat_q := _cache_materiais[chave_m] as StandardMaterial3D
		if mat_q != null and mat_q.albedo_texture != null \
				and mat_q.texture_filter != filtro:
			mat_q.texture_filter = filtro
	for chave_t: String in _cache_texturas.keys():
		if (nivel_novo < 2 and chave_t.ends_with("|256")) \
				or (nivel_novo == 0 and (chave_t.ends_with("|128")
					or chave_t.ends_with("|96"))):
			_cache_texturas.erase(chave_t)


## Lista auditavel dos materiais criados (nome, cull_mode, parallax).
static func registro_materiais() -> Array:
	return _registro.duplicate()


static func _registrar(nome: String, m: BaseMaterial3D, parallax: bool) -> void:
	# Dedup: 40 cores de tinta sao 1 linha de auditoria, nao 40
	# (a lista crescia sem teto a cada material novo da casa).
	var transparente: bool = m.transparency \
		!= BaseMaterial3D.TRANSPARENCY_DISABLED
	for entrada: Dictionary in _registro:
		if String(entrada["nome"]) == nome \
				and int(entrada["cull"]) == m.cull_mode \
				and bool(entrada["parallax"]) == parallax \
				and bool(entrada["transparente"]) == transparente:
			return
	if _registro.size() >= 160:
		_registro.pop_front()
	_registro.append({"nome": nome, "cull": m.cull_mode,
		"parallax": parallax, "transparente": transparente})


# ============================================================ ATMOSFERA
## Fonte unica da iluminacao cinematografica (Frente Z): menu, era antes
## e era depois sao o MESMO filme em tres horas do dia, nao tres
## gradings soltos. Familia pos-bomba (menu/depois): contraste 1,05,
## branco ACES 1,22 (rolloff suave: pele/parede branca nao estouram),
## glow softlight contido, fog de poeira quente com sky_affect 0,42 (o
## ceu e o mar continuam presentes atras da poeira, predio distante
## ganha profundidade sem virar borrao branco). O que muda entre menu e
## depois e a hora: menu = entardecer (ceu fundo, horizonte queimado,
## sol baixo 1,12), depois = dia empoeirado (ceu azul presente atras
## do veu cinza, sol 1,18). Antes = noite quente de casa (sem fog,
## saturacao viva 0,94, contraste 1,0: a vida antes da bomba).
## Saturacao depois 0,87 (antes 0,82 no mundo e 0,85 no gameplay, menu
## 0,93): cinza/poeira sem lavar pele nem roupa colorida.
##
## Qualidade (0 Baixa, 1 Media, 2 Alta): glow DESLIGADO na Baixa (passe
## de tela cheia fora; nenhum custo novo), intensidade/bloom sobem na
## Alta; fog um fio mais denso na Baixa (esconde pop de LOD/sombra
## curta) e mais ralo na Alta (profundidade limpa); shadow_blur por
## nivel (mesmo passe PCF, sem custo novo). Distancia/atlas de sombra
## continuam de configuracoes.gd (grupos sol/ambiente) — aqui nao se
## mexe em directional_shadow_max_distance nem em shadow_enabled.
## Sem alocacao por frame: perfil e Dictionary montado so na troca de
## era/qualidade.
## Brilho do jogador (Config.brilho 0,85-1,15): multiplica a
## exposicao do perfil. Lido na troca de era/qualidade (sem custo
## por frame); sem Config, 1,0.
static func _brilho_config() -> float:
	var arvore: SceneTree = Engine.get_main_loop() as SceneTree
	if arvore != null and arvore.root != null:
		var cfg: Node = arvore.root.get_node_or_null("Config")
		if cfg != null and "brilho" in cfg:
			return clampf(float(cfg.get("brilho")), 0.85, 1.15)
	return 1.0


## Mistura dois perfis de atmosfera (transicao de era/comodo sem
## salto de grading): numeros e cores interpolam, bool vira no
## meio, Vector3 interpola. t 0..1.
static func misturar_perfis(a: Dictionary, b: Dictionary,
		t: float) -> Dictionary:
	return misturar_perfis_em({}, a, b, t)


## Onda 25: mistura escrevendo num dicionario do
## chamador — a transicao entre eras roda por frame e
## alocava um dicionario novo (~35 chaves) a cada um;
## com o rascunho reutilizado, zero alocacao no miolo.
## Quem guarda a referencia entre chamadas usa
## misturar_perfis (copia propria), nao o rascunho.
static func misturar_perfis_em(saida: Dictionary,
		a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	t = clampf(t, 0.0, 1.0)
	saida.clear()
	# Onda 29: t=0 (inicio da transicao) e o perfil a
	# exato — merge copia sem lerp chave a chave.
	if t <= 0.0:
		saida.merge(a)
		leituras_evitadas29 += 1
		return saida
	# Onda 30: t>=1 (fim da transicao) e o perfil b
	# exato — merge sem lerp, simetrico ao t=0.
	if t >= 1.0:
		saida.merge(b)
		leituras_evitadas30 += 1
		return saida
	# Onda 26: iterar o dicionario direto — a.keys()
	# alocava um Array de ~35 chaves por frame da
	# transicao, o lixo que o rascunho veio evitar.
	for chave: Variant in a:
		var va: Variant = a[chave]
		var vb: Variant = b.get(chave, va)
		if va is Color and vb is Color:
			saida[chave] = (va as Color).lerp(vb as Color, t)
		elif va is Vector3 and vb is Vector3:
			saida[chave] = (va as Vector3).lerp(vb as Vector3, t)
		elif (va is float or va is int) and (vb is float or vb is int):
			saida[chave] = lerpf(float(va), float(vb), t)
		elif va is bool:
			saida[chave] = bool(vb) if t >= 0.5 else bool(va)
		else:
			saida[chave] = va
	return saida


## Contagem/bytes dos caches + limpeza sob pressao de memoria
## (textura/material recria sob demanda; nos vivos seguram a
## propria referencia, limpar so solta a do cache).
static func estado_cache() -> Dictionary:
	# Onda 12: perfis/luz de destaque entram no retrato
	# do cache (pressao de memoria enxerga tudo).
	# Onda 13: malhas, cores de status e perfis de
	# atmosfera tambem (retrato completo do residente).
	# Onda 14: perfis de leitura e copas das arvores
	# tambem (eram os ultimos caches fora do retrato).
	# Onda 15: registro de auditoria e materiais de
	# parallax tambem (limpar_cache ja soltava os dois,
	# o retrato nao enxergava).
	return {"texturas": _cache_texturas.size(),
		"materiais": _cache_materiais.size(),
		"perfis_comodo": _cache_perfis_comodo.size(),
		"luz_destaque": _cache_luz_destaque.size(),
		"malhas": _cache_malhas.size(),
		"cores_status": _cache_cores_status.size(),
		"perfis_atmosfera": _cache_perfis.size(),
		"perfis_leitura": _cache_perfis_leitura.size(),
		"copas": _cache_copas.size(),
		"registro": _registro.size(),
		"parallax": _materiais_parallax.size(),
		# Onda 16: escritas de qualidade no retrato (QA mede
		# o dedup do aplicar_qualidade assentado).
		"qualidade_escritas": escritas_qualidade_visual,
		"bytes_texturas_est": bytes_texturas_estimados()}


static func limpar_cache() -> int:
	var total: int = _cache_texturas.size() + _cache_materiais.size()
	_cache_texturas.clear()
	_cache_materiais.clear()
	_cache_malhas.clear()
	_registro.clear()
	_materiais_parallax.clear()
	_cache_perfis.clear()
	_cache_perfis_leitura.clear()
	# Onda 26: slots de leitura soltam junto (pressao
	# de memoria nao segura dicionario pelo atalho).
	_leitura_eras = ["", ""]
	_leitura_niveis = [-1, -1]
	_leitura_perfis = [{}, {}]
	_cache_perfis_comodo.clear()
	# Onda 27: slot de comodo solta junto (idem onda 26).
	_comodo_slot_nome = ""
	_comodo_slot_nivel = -1
	_comodo_slot_perfil = {}
	# Onda 28: slots de atmosfera/luz soltam junto.
	_atmosfera_slot_era = ""
	_atmosfera_slot_nivel = -1
	_atmosfera_slot_perfil = {}
	_luz_slot_nivel = -1
	_luz_slot_params = {}
	# Onda 12: parametros da luz de destaque tambem
	# soltam sob pressao (recriam sob demanda).
	_cache_luz_destaque.clear()
	# Onda 13: cores de status tambem soltam (2
	# variantes recriam sob demanda).
	_cache_cores_status.clear()
	# Onda 29: slot de cores de status solta junto.
	_cores_slot_daltonismo = -1
	_cores_slot = {}
	# Onda 30: slot do vidro da noite solta junto.
	_vidro_noite_slot = null
	# Onda 14: copas das arvores tambem soltam sob
	# pressao (4 variantes recriam sob demanda).
	_cache_copas.clear()
	_quad_unitario = null
	_qualidade_aplicada = -1
	return total


## Luz de destaque da inspecao (foto/violao/papagaio/quadro):
## omni curta e quente, sem sombra (barata, nao entra no orcamento
## de sombras posicionais). Quem chama remove ao devolver o objeto.
## Parametros da luz de destaque por nivel (fonte unica:
## luz_destaque le daqui, QA confere sem criar luz).
# Perf (onda 8): parametros por nivel cacheados e
# somente-leitura — inspecao nao aloca dicionario novo
# a cada objeto examinado. Quem le nao muta.
static var _cache_luz_destaque: Dictionary = {}


static func parametros_luz_destaque(nivel_q: int) -> Dictionary:
	var n: int = clampi(nivel_q, 0, 2)
	if n == _luz_slot_nivel \
			and not _luz_slot_params.is_empty():
		leituras_evitadas28 += 1
		return _luz_slot_params
	if not _cache_luz_destaque.has(n):
		# Onda 31: tabelas por match — 3 Arrays alocados
		# na criacao do cache viram constantes.
		leituras_evitadas31 += 1
		var energia31: float = 0.85
		var alcance31: float = 2.6
		var atenuacao31: float = 1.2
		match n:
			0:
				energia31 = 0.45
				alcance31 = 1.5
				atenuacao31 = 1.8
			1:
				energia31 = 0.7
				alcance31 = 2.2
				atenuacao31 = 1.4
		var params: Dictionary = {
			"energia": energia31,
			"alcance": alcance31,
			"atenuacao": atenuacao31}
		params.make_read_only()
		_cache_luz_destaque[n] = params
	_luz_slot_nivel = n
	_luz_slot_params = _cache_luz_destaque[n]
	return _luz_slot_params


static func luz_destaque(pai: Node, posicao: Vector3,
		cor: Color = Color(1.0, 0.88, 0.70)) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.name = "LuzDestaqueInspecao"
	luz.light_color = cor
	# Onda 5/6: alcance, energia e atenuacao por nivel — Baixa
	# ilumina so a peca, concentrada e mais fraca (menos pixels
	# no tile); Alta abre o respiro em volta do close.
	var params_luz: Dictionary = parametros_luz_destaque(nivel())
	luz.light_energy = float(params_luz["energia"])
	luz.omni_range = float(params_luz["alcance"])
	luz.omni_attenuation = float(params_luz["atenuacao"])
	luz.shadow_enabled = false
	luz.position = posicao
	luz.set_meta("otim_luz_prioridade", 8)
	if pai != null:
		pai.add_child(luz)
	return luz


## 474: variacao de grading por comodo sobre casa_noite (cozinha
## mais viva, quarto mais intimo, garagem fria, quintal azul):
## multiplicadores, nao perfis soltos que dessincronizam.
# Perf (onda 11): perfil de comodo cacheado por
# comodo+nivel — montar de novo (duplicate de ~35
# chaves + multiplicadores) a cada troca de comodo era
# lixo de GC; quem muta recebe copia, quem so le usa
# a versao somente-leitura sem duplicate.
static var _cache_perfis_comodo: Dictionary = {}
# Onda 27: ultimo perfil de comodo (comodo+nivel) em
# slot — pedido repetido nao monta chave String+hash.
static var _comodo_slot_nome: String = ""
static var _comodo_slot_nivel: int = -1
static var _comodo_slot_perfil: Dictionary = {}
static var leituras_evitadas27: int = 0
# Onda 28: slots de atmosfera (era+nivel, referencia ao
# cache — duplicate mutavel continua) e da luz de
# destaque (nivel) sem chave String/hash por pedido.
static var _atmosfera_slot_era: String = ""
static var _atmosfera_slot_nivel: int = -1
static var _atmosfera_slot_perfil: Dictionary = {}
static var _luz_slot_nivel: int = -1
static var _luz_slot_params: Dictionary = {}
static var leituras_evitadas28: int = 0
# Onda 25: rascunho da mistura de perfis da transicao.
static var _rascunho_mistura: Dictionary = {}


static func perfil_comodo_leitura(comodo: String,
		nivel_q: int) -> Dictionary:
	var n_comodo: int = clampi(nivel_q, 0, 2)
	if comodo == _comodo_slot_nome \
			and n_comodo == _comodo_slot_nivel \
			and not _comodo_slot_perfil.is_empty():
		leituras_evitadas27 += 1
		return _comodo_slot_perfil
	var chave_comodo: String = comodo + "|" + str(n_comodo)
	if not _cache_perfis_comodo.has(chave_comodo):
		var perfil_c: Dictionary = _perfil_comodo_impl(
			comodo, nivel_q)
		perfil_c.make_read_only()
		_cache_perfis_comodo[chave_comodo] = perfil_c
	_comodo_slot_nome = comodo
	_comodo_slot_nivel = n_comodo
	_comodo_slot_perfil = _cache_perfis_comodo[chave_comodo]
	return _comodo_slot_perfil


static func perfil_comodo(comodo: String, nivel_q: int) -> Dictionary:
	return perfil_comodo_leitura(comodo, nivel_q).duplicate()


static func _perfil_comodo_impl(comodo: String, nivel_q: int) -> Dictionary:
	var base: Dictionary = perfil_atmosfera("casa_noite", nivel_q)
	# Onda 31: multiplicadores por comodo em match — o
	# literal alocava Dictionary + 6 Arrays por criacao.
	leituras_evitadas31 += 1
	var mult_exp: float = 1.0
	var mult_sat: float = 1.0
	var rebote31: float = 0.06
	match comodo:
		"cozinha":
			mult_exp = 1.04
			mult_sat = 1.03
			rebote31 = 0.05
		"quarto":
			mult_exp = 0.94
			mult_sat = 0.97
			rebote31 = 0.03
		"garagem":
			mult_exp = 0.90
			mult_sat = 0.82
			rebote31 = 0.0
		"quintal":
			mult_exp = 0.96
			mult_sat = 0.90
			rebote31 = 0.02
	base["exposicao"] = float(base["exposicao"]) * mult_exp
	base["saturacao"] = clampf(float(base["saturacao"])
		* mult_sat, 0.0, 1.2)
	base["rebote_energia"] = rebote31
	if comodo == "quintal" or comodo == "garagem":
		base["ambiente_cor"] = Color(0.52, 0.58, 0.70)
		base["frio_energia"] = 0.14
	return base


## 476: luz azul de janela (spot sem sombra, entra pela janela e
## desenha o retangulo frio no chao/parede; fora do orcamento de
## sombras, dentro do de luzes pela prioridade meta).
static func luz_janela(pai: Node, posicao: Vector3,
		direcao: Vector3, alcance: float = 7.0) -> SpotLight3D:
	var luz := SpotLight3D.new()
	luz.name = "LuzJanelaAzul"
	luz.light_color = Color(0.45, 0.60, 0.92)
	luz.light_energy = 0.85
	luz.spot_range = clampf(alcance, 2.0, 14.0)
	luz.spot_angle = 38.0
	luz.spot_attenuation = 1.3
	luz.shadow_enabled = false
	luz.position = posicao
	luz.set_meta("otim_luz_prioridade", 6)
	if pai != null:
		pai.add_child(luz)
	if direcao.length() > 0.01 and luz.is_inside_tree():
		luz.look_at(posicao + direcao, Vector3.UP)
	return luz


## 477: luz pratica (abajur/plafom) com respiro sutil guardado em
## meta; atualizar_luzes_praticas aplica sem alocar por frame.
static func luz_pratica(pai: Node, posicao: Vector3,
		cor: Color = Color(1.0, 0.80, 0.55),
		energia: float = 0.9, alcance: float = 5.5) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.name = "LuzPratica"
	luz.light_color = cor
	luz.light_energy = energia
	luz.omni_range = clampf(alcance, 1.5, 10.0)
	luz.omni_attenuation = 1.35
	luz.shadow_enabled = false
	luz.position = posicao
	luz.set_meta("energia_base", energia)
	luz.set_meta("fase_respiro", randf() * TAU)
	luz.set_meta("otim_luz_prioridade", 7)
	if pai != null:
		pai.add_child(luz)
	return luz


static func atualizar_luzes_praticas(luzes: Array, tempo: float,
		reduzir_tremor: bool = false) -> int:
	var n: int = 0
	# Onda 29: amplitude do respiro e da chamada, nao
	# da luz — ternario 1x fora do loop (era por luz,
	# toda chamada com a casa acesa).
	var amp: float = 0.008 if reduzir_tremor else 0.03
	if luzes.size() > 1:
		leituras_evitadas29 += luzes.size() - 1
	# Onda 30: fase base do respiro 1x fora do loop
	# (era tempo * 2.1 por luz, toda chamada).
	var fase_base30: float = tempo * 2.1
	if luzes.size() > 1:
		leituras_evitadas30 += luzes.size() - 1
	for item: Variant in luzes:
		var luz := item as OmniLight3D
		if luz == null or not is_instance_valid(luz) \
				or not luz.has_meta("energia_base"):
			continue
		# Onda 19: luz apagada/fora da árvore não respira
		# (era outra, cômodo fechado) e energia assentada
		# não reescreve; retorno = escritas reais.
		if not luz.visible or not luz.is_inside_tree():
			continue
		var base: float = float(luz.get_meta("energia_base"))
		# Onda 20: luz pratica apagada (base 0) nao paga
		# sin/meta de fase por chamada.
		if base <= 0.0:
			continue
		# Onda 21: respiro abaixo do limiar de escrita
		# (0,0005) nunca escreve — assenta na base uma
		# vez e nao paga sin/meta de fase por chamada.
		if base * amp <= 0.0005:
			if absf(base - luz.light_energy) > 0.0005:
				luz.light_energy = base
				n += 1
			continue
		# Onda 22: luz com base mas sem fase (montada fora
		# de luz_pratica) respira com fase 0 em vez de
		# erro de get_meta a cada chamada.
		var fase22: float = float(luz.get_meta(
			"fase_respiro", 0.0))
		var energia: float = base * (1.0 + amp * sin(
			fase_base30 + fase22))
		if absf(energia - luz.light_energy) <= 0.0005:
			continue
		luz.light_energy = energia
		n += 1
	return n


## 478: exposicao alvo por luminancia media da cena (casa escura
## sobe um fio, rua clara desce; clamp impede lavar/estourar).
static func exposicao_por_luminancia(base: float,
		luminancia_media: float) -> float:
	var ajuste: float = clampf((0.42 - clampf(luminancia_media,
		0.0, 1.0)) * 0.35, -0.10, 0.14)
	return clampf(base + ajuste, 0.85, 1.30)


## 479: vidro de janela a noite: reflexo azulado, transparencia
## parcial (ve a rua/farol, le o vidro), sem custo de refracao.
# Onda 30: slot do vidro da noite — leitura repetida
# nao paga has + indice (dois hash) no cache.
static var _vidro_noite_slot: StandardMaterial3D = null


static func material_vidro_noite() -> StandardMaterial3D:
	if _vidro_noite_slot != null:
		leituras_evitadas30 += 1
		return _vidro_noite_slot
	var chave: String = "vidro_noite"
	if _cache_materiais.has(chave):
		_vidro_noite_slot = _cache_materiais[chave]
		return _vidro_noite_slot
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.48, 0.68, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.65
	m.roughness = 0.12
	m.emission_enabled = true
	m.emission = Color(0.10, 0.16, 0.28)
	m.emission_energy_multiplier = 0.25
	_cache_materiais[chave] = m
	_vidro_noite_slot = m
	_registrar(chave, m, false)
	return m


## 480: teto do cache com despejo dos mais antigos (pressao de
## memoria gradual, sem limpar tudo e recriar a casa inteira).
static func limitar_cache(max_texturas: int,
		max_materiais: int) -> int:
	var removidos: int = 0
	# keys()[0] alocava o array inteiro por despejo (O(n^2) sob
	# pressao de memoria, justamente quando nao pode travar).
	while _cache_texturas.size() > maxi(max_texturas, 0):
		for chave_t: String in _cache_texturas:
			_cache_texturas.erase(chave_t)
			break
		removidos += 1
	while _cache_materiais.size() > maxi(max_materiais, 0):
		for chave_m: String in _cache_materiais:
			_cache_materiais.erase(chave_m)
			break
		removidos += 1
	return removidos


## 481: paleta de status (normal x daltonismo) numa fonte so.
# Perf (onda 9): cores de status cacheadas e somente-
# leitura (2 variantes) — HUD nao aloca dicionario novo
# a cada leitura de status. Quem le nao muta.
static var _cache_cores_status: Dictionary = {}
# Onda 29: ultimo pedido de cores (daltonismo) em slot
# — leitura repetida nao paga hash do dicionario.
static var _cores_slot_daltonismo: int = -1
static var _cores_slot: Dictionary = {}
static var leituras_evitadas29: int = 0
static var leituras_evitadas30: int = 0
static var leituras_evitadas31: int = 0
static var leituras_evitadas32: int = 0
static var leituras_evitadas33: int = 0
static var leituras_evitadas34: int = 0
static var leituras_evitadas35: int = 0
# Onda 35: indices do quad partilhados — o literal
# [0, 1, 2, 0, 2, 3] alocava Array a cada malha
# gerada (grama/rocha/copa, cache miss).
const _INDICES_QUAD: Array[int] = [0, 1, 2, 0, 2, 3]


static func cores_status(daltonismo: bool) -> Dictionary:
	if int(daltonismo) == _cores_slot_daltonismo \
			and not _cores_slot.is_empty():
		leituras_evitadas29 += 1
		return _cores_slot
	if not _cache_cores_status.has(daltonismo):
		var cores: Dictionary = {
			"saude": Color(0.20, 0.55, 0.95),
			"critico": Color(0.95, 0.55, 0.10),
			"contaminacao": Color(0.85, 0.75, 0.15)} \
			if daltonismo else {
			"saude": Color(0.8, 0.52, 0.28),
			"critico": Color(0.85, 0.3, 0.22),
			"contaminacao": Color(0.62, 0.78, 0.38)}
		cores.make_read_only()
		_cache_cores_status[daltonismo] = cores
	_cores_slot_daltonismo = int(daltonismo)
	_cores_slot = _cache_cores_status[daltonismo]
	return _cores_slot


static var _cache_perfis: Dictionary = {}
# Perf (onda 10): perfil somente-leitura cacheado —
# quem so le (QA/suporte) nao paga duplicate de ~35
# chaves; perfil_atmosfera segue devolvendo copia
# mutavel pra quem muta (perfil_comodo).
static var _cache_perfis_leitura: Dictionary = {}
# Onda 26: ultimos DOIS perfis de leitura (era+nivel)
# — a transicao pede era_a e era_b alternados por
# frame e montava a chave String + hash a cada pedido;
# um slot so erraria sempre na alternancia.
static var _leitura_eras: Array[String] = ["", ""]
static var _leitura_niveis: Array[int] = [-1, -1]
static var _leitura_perfis: Array[Dictionary] = [{}, {}]
static var _leitura_slot: int = 0
static var leituras_evitadas26: int = 0


static func perfil_atmosfera(era: String, nivel_q: int) -> Dictionary:
	var n: int = clampi(nivel_q, 0, 2)
	# 24h: perfil e constante por era+nivel — montar o Dictionary
	# de ~35 chaves a cada chamada (transicao chama 2x/frame)
	# era lixo de GC no meio da cutscene. Cache + duplicate:
	# perfil_comodo muta a copia, o cache fica limpo.
	if era == _atmosfera_slot_era \
			and n == _atmosfera_slot_nivel \
			and not _atmosfera_slot_perfil.is_empty():
		leituras_evitadas28 += 1
		return _atmosfera_slot_perfil.duplicate()
	var chave_perfil: String = era + "|" + str(n)
	if not _cache_perfis.has(chave_perfil):
		_cache_perfis[chave_perfil] = \
			_perfil_atmosfera_impl(era, n)
	_atmosfera_slot_era = era
	_atmosfera_slot_nivel = n
	_atmosfera_slot_perfil = _cache_perfis[chave_perfil]
	return _atmosfera_slot_perfil.duplicate()


## Perfil de atmosfera somente-leitura (onda 10): mesma
## fonte do perfil_atmosfera, sem duplicate por leitura.
static func perfil_atmosfera_leitura(era: String,
		nivel_q: int) -> Dictionary:
	var n_leitura: int = clampi(nivel_q, 0, 2)
	for slot: int in 2:
		if era == _leitura_eras[slot] \
				and n_leitura == _leitura_niveis[slot] \
				and not _leitura_perfis[slot].is_empty():
			leituras_evitadas26 += 1
			return _leitura_perfis[slot]
	var chave_leitura: String = era + "|" + str(n_leitura)
	if not _cache_perfis_leitura.has(chave_leitura):
		var copia: Dictionary = perfil_atmosfera(era, nivel_q)
		copia.make_read_only()
		_cache_perfis_leitura[chave_leitura] = copia
	_leitura_slot = (_leitura_slot + 1) % 2
	_leitura_eras[_leitura_slot] = era
	_leitura_niveis[_leitura_slot] = n_leitura
	_leitura_perfis[_leitura_slot] = \
		_cache_perfis_leitura[chave_leitura]
	return _leitura_perfis[_leitura_slot]


static func _perfil_atmosfera_impl(era: String, nivel_q: int) -> Dictionary:
	var n: int = clampi(nivel_q, 0, 2)
	# Onda 31: fog/blur por match, sem 2 Arrays.
	leituras_evitadas31 += 1
	var fator_fog: float = 0.9
	var blur: float = 1.15
	match n:
		0:
			fator_fog = 1.12
			blur = 1.0
		1:
			fator_fog = 1.0
			blur = 1.1
	# Onda 32: glow intensidade/bloom por match — os
	# 10 Arrays de tabela alocavam na criacao do cache
	# (valores iguais por era/nivel).
	leituras_evitadas32 += 1
	var glow_i: float = 0.0
	var glow_b: float = 0.0
	if n > 0:
		match era:
			"antes":
				glow_i = 0.14 if n == 1 else 0.17
				glow_b = 0.012 if n == 1 else 0.018
			"casa_noite":
				glow_i = 0.16 if n == 1 else 0.20
				glow_b = 0.014 if n == 1 else 0.02
			"janela_noite":
				glow_i = 0.18 if n == 1 else 0.22
				glow_b = 0.016 if n == 1 else 0.022
			_:
				glow_i = 0.22 if n == 1 else 0.26
				glow_b = 0.025 if n == 1 else 0.035
	match era:
		"antes":
			return {
				"ceu_topo": Color(0.05, 0.08, 0.17),
				"ceu_horizonte": Color(0.17, 0.21, 0.34),
				"ceu_curva": 0.09, "ceu_energia": 0.9,
				"chao_fundo": Color(0.06, 0.05, 0.05),
				"chao_horizonte": Color(0.14, 0.13, 0.12),
				"chao_curva": 0.06, "sol_angulo": 10.0, "sol_curva": 0.05,
				# Ambiente baixo de proposito (frente casa): com 0,78 o
				# interior da noite lia chapado/diurno e apagava o
				# gradiente quente dos plafons; quem ilumina a casa
				# sao as omnis locais, o ambiente so segura o preto.
				# 24h: noite AZULADA pela janela (referencia:
				# casa do Joel no prologo) — ambiente frio e o
				# calor vem so dos pontos praticos (omnis/rebote).
				"ambiente_energia": 0.42, "ambiente_ceu": 0.45,
				"ambiente_cor": Color(0.46, 0.54, 0.70),
				"fog": false, "fog_cor": Color(0.66, 0.58, 0.48),
				"fog_energia": 0.94, "fog_espalha": 0.3,
				"fog_densidade": 0.004 * fator_fog, "fog_ceu": 0.42,
				"fog_altura": 6.5, "fog_altura_densidade": 0.01,
				"exposicao": 1.08, "branco": 1.22,
				"glow_intensidade": glow_i,
				"glow_forca": 0.6, "glow_bloom": glow_b,
				"brilho": 1.02, "contraste": 1.0, "saturacao": 0.94,
				"sol_rot": Vector3(-52.0, -25.0, 0.0),
				"sol_cor": Color(0.65, 0.75, 1.0), "sol_energia": 0.3,
				"sombra_opacidade": 1.0, "sombra_blur": blur,
				"frio_rot": Vector3(-42.0, 132.0, 0.0),
				# Frio sem sombra vaza pela parede: 0,15 achatava o
				# interior; 0,07 e so o luar do quintal/rua.
				"frio_cor": Color(0.45, 0.58, 0.85), "frio_energia": 0.10,
				"rebote_rot": Vector3(58.0, -24.0, 0.0),
				"rebote_cor": Color(0.85, 0.62, 0.42), "rebote_energia": 0.04,
			}
		"casa_noite":
			# Casa maior a noite (prologo expandido): interior quente
			# de plafom/abajur sobre azul de janela; sem fog, exposicao
			# um fio acima do "antes" p/ comodo longe da luz nao virar
			# preto, saturacao viva (a vida antes), glow contido so
			# p/ lampada/TV. Quem ilumina sao as omnis por comodo
			# (orcamento de luzes da otimizacao); ambiente segura o
			# preto sem achatar.
			return {
				"ceu_topo": Color(0.04, 0.06, 0.13),
				"ceu_horizonte": Color(0.13, 0.17, 0.28),
				"ceu_curva": 0.09, "ceu_energia": 0.85,
				"chao_fundo": Color(0.05, 0.04, 0.04),
				"chao_horizonte": Color(0.11, 0.10, 0.09),
				"chao_curva": 0.06, "sol_angulo": 10.0, "sol_curva": 0.05,
				"ambiente_energia": 0.38, "ambiente_ceu": 0.42,
				"ambiente_cor": Color(0.44, 0.52, 0.68),
				"fog": false, "fog_cor": Color(0.66, 0.58, 0.48),
				"fog_energia": 0.94, "fog_espalha": 0.3,
				"fog_densidade": 0.004 * fator_fog, "fog_ceu": 0.42,
				"fog_altura": 6.5, "fog_altura_densidade": 0.01,
				"exposicao": 1.08, "branco": 1.22,
				"glow_intensidade": glow_i,
				"glow_forca": 0.62, "glow_bloom": glow_b,
				"brilho": 1.02, "contraste": 1.03, "saturacao": 0.93,
				"sol_rot": Vector3(-52.0, -25.0, 0.0),
				"sol_cor": Color(0.65, 0.75, 1.0), "sol_energia": 0.25,
				"sombra_opacidade": 1.0, "sombra_blur": blur,
				"frio_rot": Vector3(-42.0, 132.0, 0.0),
				"frio_cor": Color(0.45, 0.58, 0.85), "frio_energia": 0.13,
				"rebote_rot": Vector3(58.0, -24.0, 0.0),
				"rebote_cor": Color(0.85, 0.62, 0.42), "rebote_energia": 0.06,
			}
		"janela_noite":
			# 473: janela do cafe no 2o andar: azul profundo de
			# noite tranquila (clima Life is Strange pedido), farol
			# longe presente, fog leve de distancia, interior quente
			# so no rebote. Exposicao contida: noite nao vira dia.
			return {
				"ceu_topo": Color(0.025, 0.045, 0.10),
				"ceu_horizonte": Color(0.09, 0.13, 0.23),
				"ceu_curva": 0.08, "ceu_energia": 0.8,
				"chao_fundo": Color(0.04, 0.04, 0.05),
				"chao_horizonte": Color(0.09, 0.09, 0.10),
				"chao_curva": 0.06, "sol_angulo": 10.0, "sol_curva": 0.05,
				"ambiente_energia": 0.34, "ambiente_ceu": 0.5,
				"ambiente_cor": Color(0.44, 0.52, 0.70),
				"fog": true, "fog_cor": Color(0.30, 0.38, 0.52),
				"fog_energia": 0.8, "fog_espalha": 0.2,
				"fog_densidade": 0.0035 * fator_fog, "fog_ceu": 0.5,
				"fog_altura": 8.0, "fog_altura_densidade": 0.006,
				"exposicao": 1.05, "branco": 1.22,
				"glow_intensidade": glow_i,
				"glow_forca": 0.6, "glow_bloom": glow_b,
				"brilho": 1.0, "contraste": 1.04, "saturacao": 0.92,
				"sol_rot": Vector3(-52.0, -25.0, 0.0),
				"sol_cor": Color(0.55, 0.68, 1.0), "sol_energia": 0.22,
				"sombra_opacidade": 0.9, "sombra_blur": blur,
				"frio_rot": Vector3(-42.0, 132.0, 0.0),
				"frio_cor": Color(0.42, 0.56, 0.88), "frio_energia": 0.16,
				"rebote_rot": Vector3(58.0, -24.0, 0.0),
				"rebote_cor": Color(0.85, 0.62, 0.42),
				"rebote_energia": 0.05,
			}
		"menu":
			return {
				"ceu_topo": Color(0.13, 0.19, 0.33),
				"ceu_horizonte": Color(0.74, 0.5, 0.36),
				"ceu_curva": 0.1, "ceu_energia": 1.0,
				"chao_fundo": Color(0.08, 0.07, 0.06),
				"chao_horizonte": Color(0.5, 0.4, 0.31),
				"chao_curva": 0.06, "sol_angulo": 13.0, "sol_curva": 0.055,
				"ambiente_energia": 0.5, "ambiente_ceu": 0.85,
				"ambiente_cor": Color(0.6, 0.55, 0.5),
				"fog": true, "fog_cor": Color(0.58, 0.48, 0.41),
				"fog_energia": 0.92, "fog_espalha": 0.3,
				"fog_densidade": 0.0082 * fator_fog, "fog_ceu": 0.42,
				"fog_altura": 5.5, "fog_altura_densidade": 0.011,
				"exposicao": 1.0, "branco": 1.22,
				"glow_intensidade": glow_i,
				"glow_forca": 0.68, "glow_bloom": glow_b,
				"brilho": 1.0, "contraste": 1.05, "saturacao": 0.93,
				"sol_rot": Vector3(-17.0, -50.0, 0.0),
				"sol_cor": Color(1.0, 0.72, 0.5), "sol_energia": 1.12,
				"sombra_opacidade": 0.95, "sombra_blur": blur,
				"frio_rot": Vector3(-34.0, 128.0, 0.0),
				"frio_cor": Color(0.42, 0.56, 0.86), "frio_energia": 0.26,
				"rebote_rot": Vector3(58.0, -24.0, 0.0),
				"rebote_cor": Color(0.85, 0.62, 0.42), "rebote_energia": 0.1,
			}
		_:  # "depois": dia cinza/poeira com mar presente
			return {
				"ceu_topo": Color(0.31, 0.42, 0.56),
				"ceu_horizonte": Color(0.78, 0.64, 0.5),
				"ceu_curva": 0.11, "ceu_energia": 1.02,
				"chao_fundo": Color(0.16, 0.14, 0.12),
				"chao_horizonte": Color(0.56, 0.48, 0.4),
				"chao_curva": 0.07, "sol_angulo": 15.0, "sol_curva": 0.065,
				"ambiente_energia": 0.54, "ambiente_ceu": 0.85,
				"ambiente_cor": Color(0.62, 0.57, 0.51),
				"fog": true, "fog_cor": Color(0.66, 0.58, 0.48),
				"fog_energia": 0.94, "fog_espalha": 0.3,
				"fog_densidade": 0.0074 * fator_fog, "fog_ceu": 0.42,
				"fog_altura": 6.5, "fog_altura_densidade": 0.0105,
				"exposicao": 1.0, "branco": 1.22,
				"glow_intensidade": glow_i,
				"glow_forca": 0.68, "glow_bloom": glow_b,
				"brilho": 1.0, "contraste": 1.05, "saturacao": 0.87,
				"sol_rot": Vector3(-38.0, -30.0, 0.0),
				"sol_cor": Color(1.0, 0.83, 0.63), "sol_energia": 1.18,
				"sombra_opacidade": 0.93, "sombra_blur": blur,
				"frio_rot": Vector3(-42.0, 132.0, 0.0),
				"frio_cor": Color(0.45, 0.58, 0.85), "frio_energia": 0.2,
				"rebote_rot": Vector3(58.0, -24.0, 0.0),
				"rebote_cor": Color(0.85, 0.62, 0.42), "rebote_energia": 0.14,
			}


## Aplica o perfil em Environment + ProceduralSkyMaterial + luzes
## direcionais existentes (sol/frio/rebote opcionais, null = nao mexe;
## nenhuma luz nova e criada). Quem chama: main_menu._montar_ambiente
## (era "menu") e, via integracao documentada em docs/cenario.md,
## mundo._ambiente/aplicar_era (eras "depois"/"antes"). Nao toca em
## shadow_enabled/max_distance (configuracoes.gd, grupos sol/ambiente)
## nem cria omni/spot. Exposicao: grava o alvo da era; quem tem lerp de
## exposicao (mundo._atualizar_exposicao) deve usar os mesmos alvos
## (antes 1,08 / depois 1,0 / interior 1,12).
static func aplicar_atmosfera(env: Environment, ceu_mat: ProceduralSkyMaterial,
		era: String, nivel_q: int, sol: DirectionalLight3D = null,
		frio: DirectionalLight3D = null, rebote: DirectionalLight3D = null) -> void:
	# Onda 24: perfil somente-leitura (sem duplicate por
	# chamada; _aplicar_perfil nao muta o dicionario).
	_aplicar_perfil(env, ceu_mat,
		perfil_atmosfera_leitura(era, nivel_q),
		nivel_q, sol, frio, rebote)


## 475: transicao animada de grading entre eras/comodos: aplica a
## mistura de dois perfis em t (diretor chama por frame da
## transicao; fora dela, aplicar_atmosfera direto).
static func aplicar_transicao_atmosfera(env: Environment,
		ceu_mat: ProceduralSkyMaterial, era_a: String, era_b: String,
		t: float, nivel_q: int, sol: DirectionalLight3D = null,
		frio: DirectionalLight3D = null,
		rebote: DirectionalLight3D = null) -> void:
	# Onda 23: ponta da transicao (t<=0/t>=1, o repouso
	# entre eras) aplica o perfil direto, sem alocar o
	# dicionario misturado por chamada.
	# Onda 24: perfis somente-leitura nas tres pontas —
	# misturar_perfis le sem mutar, duplicate era lixo.
	if t <= 0.0:
		_aplicar_perfil(env, ceu_mat,
			perfil_atmosfera_leitura(era_a, nivel_q),
			nivel_q, sol, frio, rebote)
	elif t >= 1.0:
		_aplicar_perfil(env, ceu_mat,
			perfil_atmosfera_leitura(era_b, nivel_q),
			nivel_q, sol, frio, rebote)
	else:
		# Onda 25: rascunho estatico reutilizado por
		# frame da transicao (lido na hora pelo
		# _aplicar_perfil, nunca guardado).
		_aplicar_perfil(env, ceu_mat, misturar_perfis_em(
			_rascunho_mistura,
			perfil_atmosfera_leitura(era_a, nivel_q),
			perfil_atmosfera_leitura(era_b, nivel_q), t),
			nivel_q, sol, frio, rebote)


static func _aplicar_perfil(env: Environment,
		ceu_mat: ProceduralSkyMaterial, p: Dictionary, nivel_q: int,
		sol: DirectionalLight3D, frio: DirectionalLight3D,
		rebote: DirectionalLight3D) -> void:
	if ceu_mat != null:
		ceu_mat.sky_top_color = p["ceu_topo"]
		ceu_mat.sky_horizon_color = p["ceu_horizonte"]
		ceu_mat.sky_curve = p["ceu_curva"]
		ceu_mat.sky_energy_multiplier = p["ceu_energia"]
		ceu_mat.ground_bottom_color = p["chao_fundo"]
		ceu_mat.ground_horizon_color = p["chao_horizonte"]
		ceu_mat.ground_curve = p["chao_curva"]
		ceu_mat.sun_angle_max = p["sol_angulo"]
		ceu_mat.sun_curve = p["sol_curva"]
	if env != null:
		env.background_energy_multiplier = 1.0
		env.ambient_light_energy = p["ambiente_energia"]
		env.ambient_light_sky_contribution = p["ambiente_ceu"]
		env.ambient_light_color = p["ambiente_cor"]
		env.fog_enabled = p["fog"]
		env.fog_light_color = p["fog_cor"]
		env.fog_light_energy = p["fog_energia"]
		env.fog_sun_scatter = p["fog_espalha"]
		env.fog_density = p["fog_densidade"]
		env.fog_sky_affect = p["fog_ceu"]
		env.fog_height = p["fog_altura"]
		env.fog_height_density = p["fog_altura_densidade"]
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = float(p["exposicao"]) * _brilho_config()
		env.tonemap_white = p["branco"]
		env.glow_enabled = nivel_q > 0
		env.glow_intensity = p["glow_intensidade"]
		env.glow_strength = p["glow_forca"]
		env.glow_bloom = p["glow_bloom"]
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		env.adjustment_enabled = true
		env.adjustment_brightness = p["brilho"]
		env.adjustment_contrast = p["contraste"]
		env.adjustment_saturation = p["saturacao"]
	if sol != null:
		sol.rotation_degrees = p["sol_rot"]
		sol.light_color = p["sol_cor"]
		sol.light_energy = p["sol_energia"]
		sol.shadow_bias = 0.05
		sol.shadow_normal_bias = 1.2
		sol.shadow_blur = p["sombra_blur"]
		sol.shadow_opacity = p["sombra_opacidade"]
	if frio != null:
		frio.rotation_degrees = p["frio_rot"]
		frio.light_color = p["frio_cor"]
		frio.light_energy = p["frio_energia"]
	if rebote != null:
		rebote.rotation_degrees = p["rebote_rot"]
		rebote.light_color = p["rebote_cor"]
		rebote.light_energy = p["rebote_energia"]


# ============================================================ CAMPOS
## Campo de ruido seamless 0..1 (FastNoiseLite em C++, rapido).
static func _campo(tamanho: int, frequencia: float, semente: int,
		tipo: int = FastNoiseLite.TYPE_SIMPLEX_SMOOTH, oitavas: int = 4) -> PackedFloat32Array:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = tipo
	ruido.frequency = frequencia
	ruido.fractal_octaves = oitavas
	ruido.fractal_gain = 0.55
	ruido.seed = semente
	var img: Image = ruido.get_seamless_image(tamanho, tamanho, false, false, false, 0.1)  # blending=true custa ~20x; toroidal ja e seamless
	img.convert(Image.FORMAT_R8)
	var dados: PackedByteArray = img.get_data()
	var campo := PackedFloat32Array()
	campo.resize(tamanho * tamanho)
	for i: int in campo.size():
		campo[i] = float(dados[i]) / 255.0
	return campo




static func _textura_de_dados(dados: PackedByteArray, tamanho: int, formato: int) -> ImageTexture:
	var img := Image.create_from_data(tamanho, tamanho, false, formato, dados)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Gera o conjunto PBR de uma superficie: albedo (cinza p/ multiplicar
## pela cor, ou colorido), normal derivada da altura, ORM empacotado
## (R=AO assado, G=roughness, B=metallic) e altura (parallax, opcional).
## Retorna Dictionary com as texturas (cacheado por tipo+tamanho).
static func conjunto(tipo: String) -> Dictionary:
	# Potencia de dois (128/96) em vez de 160/112: mipmap+repeat em
	# NPOT custa banda/cache no TBDR do A15 e a textura e ruido com
	# tiling — 128 vs 160 nao se percebe a 1 repeticao/1,4m. Baixa: 64.
	# Onda 33: tamanho por match — os 2 Arrays de
	# membership alocavam a cada chamada, ate no
	# acerto de cache (valores iguais).
	leituras_evitadas33 += 1
	var tamanho: int = 96
	match tipo:
		"asfalto", "reboco", "concreto", "ceramica", \
				"ciclovia", "pedra_portuguesa", \
				"asfalto_remendado", "madeira", "tecido", \
				"tinta", "azulejo", "chita":
			tamanho = 128
	if nivel() == 0:
		tamanho = 64
	elif nivel() >= 2:
		match tipo:
			"madeira", "tecido", "ceramica", "reboco":
				tamanho = 256
	var chave: String = tipo + "|" + str(tamanho)
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var semente: int = 7000 + tipo.hash() % 9000
	var base: PackedFloat32Array = _campo(tamanho, 0.035, semente)
	var medio: PackedFloat32Array = _campo(tamanho, 0.11, semente + 7)
	var fino: PackedFloat32Array = _campo(tamanho, 0.42, semente + 13, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var celula: PackedFloat32Array = PackedFloat32Array()
	# Onda 34: celula/com_altura por match — os 2 Arrays
	# de membership alocavam a cada geracao (cache miss).
	leituras_evitadas34 += 1
	var tem_celula: bool = false
	match tipo:
		"asfalto", "concreto", "calcada", "pedra", \
				"terra", "folhagem", "madeira", \
				"pedra_portuguesa", "ciclovia", \
				"asfalto_remendado":
			tem_celula = true
	if tem_celula:
		celula = _campo(tamanho, 0.16, semente + 29, FastNoiseLite.TYPE_CELLULAR, 1)
	else:
		celula.resize(tamanho * tamanho)
	var altura := PackedFloat32Array()
	altura.resize(tamanho * tamanho)
	var albedo := PackedByteArray()
	albedo.resize(tamanho * tamanho * 3)
	var orm := PackedByteArray()
	orm.resize(tamanho * tamanho * 3)
	var com_altura: bool = false
	match tipo:
		"asfalto", "concreto", "reboco", "ceramica", \
				"pedra", "telha", "pedra_portuguesa", \
				"ciclovia":
			com_altura = true
	var col_aux := PackedFloat32Array()
	col_aux.resize(tamanho)
	var row_aux := PackedFloat32Array()
	row_aux.resize(tamanho)
	for k: int in tamanho:
		match tipo:
			"calcada":
				# Junta de ~2px com ombro macio (3px duros a 2m/repeticao
				# liam como rejunte de ceramica de 6cm).
				var dist_junta: int = k % (tamanho / 2)
				col_aux[k] = 1.0 if dist_junta == 0 else (0.45 if dist_junta == 1 else 0.0)
				row_aux[k] = col_aux[k]
			"madeira":
				row_aux[k] = 1.0 if k % (tamanho / 4) < 2 else 0.0
			"ceramica", "azulejo":
				col_aux[k] = 1.0 if k % (tamanho / 4) < 1 else 0.0
				row_aux[k] = col_aux[k]
	for y: int in tamanho:
		var v: float = float(y) / float(tamanho)
		for x: int in tamanho:
			var i: int = y * tamanho + x
			var u: float = float(x) / float(tamanho)
			var b: float = base[i]
			var md: float = medio[i]
			var f: float = fino[i]
			var ce: float = celula[i]
			var h: float = 0.55
			var tom: float = 0.86  # multiplicador de albedo (cinza)
			var rug: float = 0.94
			var met: float = 0.0
			var cr: float = -1.0  # <0 = usa tom cinza
			var cg: float = -1.0
			var cb: float = -1.0
			match tipo:
				"asfalto":
					# Agregado FINO e de contraste baixo (Frente AW): o
					# campo fino/celular forte lia como granito salpicado
					# no close (desvio de albedo 0,113, p5-p95 131-227).
					# Variacao mora na escala media (remendo/poeira), o
					# grao so quebra a luz. Rachadura fina e rara.
					var rachadura: float = smoothstep(0.96, 0.998, 1.0 - absf(md * 2.0 - 1.0))
					h = 0.52 + (f - 0.5) * 0.3 + (ce - 0.5) * 0.15 - rachadura * 0.3
					tom = 0.79 + f * 0.05 + (ce - 0.5) * 0.035 + (b - 0.5) * 0.09 - rachadura * 0.2
					tom *= 0.95 + 0.09 * smoothstep(0.35, 0.75, b)  # remendo/poeira
					rug = 0.96 - f * 0.05
				"concreto", "calcada":
					# Poros (celular invertido), manchas, juntas na calcada.
					var poro: float = smoothstep(0.95, 0.998, ce)
					h = 0.58 + (md - 0.5) * 0.13 + (f - 0.5) * 0.05 - poro * 0.1
					tom = 0.925 + (b - 0.5) * 0.09 + (f - 0.5) * 0.025 - poro * 0.04
					tom *= 0.965 + 0.065 * smoothstep(0.3, 0.8, md)  # umidade/mancha
					rug = 0.95 - poro * 0.08
					if tipo == "calcada":
						var junta: float = maxf(col_aux[x], row_aux[y])
						h -= junta * 0.18
						tom *= 1.0 - junta * 0.13
				"reboco":
					# Massa fina de reboco com marcas largas de desempenadeira;
					# sem pontilhado/granulado forte nas paredes internas.
					var descasca: float = smoothstep(0.96, 0.995, b + (md - 0.5) * 0.08)
					var fio: float = smoothstep(0.995, 0.9998, 1.0 - absf(medio[i] * 2.0 - 1.0))
					var passada: float = sin((v * 18.0 + (md - 0.5) * 0.85) * TAU)
					var nuvem: float = (b - 0.5) * 0.72 + (md - 0.5) * 0.28
					h = 0.6 + (nuvem * 0.035) + passada * 0.004 - descasca * 0.1 - fio * 0.05
					tom = 0.972 + nuvem * 0.035 + passada * 0.002
					tom = lerpf(tom, 0.93 + f * 0.025, descasca * 0.3)
					tom *= 1.0 - fio * 0.08
					rug = 0.92 + (1.0 - md) * 0.025
				"tinta":
					# Tinta acrilica fosca (frente casa): parede lisa,
					# mas nao chapada — variacao LARGA de absorcao
					# (nuvem de ~1m na repeticao de ~3m, +-2,5% de tom
					# e um fio de temperatura quente/fria) + rolo
					# quase imperceptivel. Zero campo fino: nada de
					# salpico/granito; quem da volume e a luz caindo.
					var rolo: float = sin((v * 13.0 + (md - 0.5) * 0.3) * TAU)
					var absorcao: float = (b - 0.5) * 0.7 + (md - 0.5) * 0.3
					h = 0.55 + absorcao * 0.04 + rolo * 0.003
					tom = 0.978 + absorcao * 0.05 + rolo * 0.002
					cr = tom * (1.0 + (b - 0.5) * 0.018)
					cg = tom
					cb = tom * (1.0 - (b - 0.5) * 0.022)
					rug = 0.9 + (1.0 - md) * 0.03
				"madeira":
					# Movel de melamina/lamina (frente casa): veio
					# LONGO e discreto, sem poro celular salpicado —
					# o poro forte + fibra fina densa lia como
					# granito no guarda-roupa/armario do print.
					# Variacao mora na escala larga (b/md); o fino
					# so quebra o brilho.
					var veio_warp: float = (md - 0.5) * 1.8 + (f - 0.5) * 0.2
					var fibra: float = 0.5 + 0.5 * sin((u * 13.0 + veio_warp) * TAU)
					var fibra_fina: float = 0.5 + 0.5 * sin((u * 41.0 + (b - 0.5) * 2.4) * TAU)
					var poro_madeira: float = smoothstep(0.88, 0.98, ce) * (0.25 + f * 0.2)
					var no_madeira: float = smoothstep(0.9, 0.99, b + (md - 0.5) * 0.18)
					var veio: float = fibra * 0.85 + fibra_fina * 0.15
					h = 0.54 + (veio - 0.5) * 0.05 + (f - 0.5) * 0.015 - poro_madeira * 0.01 - no_madeira * 0.04
					tom = 0.935 + veio * 0.045 + (b - 0.5) * 0.04 - poro_madeira * 0.012 - no_madeira * 0.03
					if row_aux[y] > 0.0:  # junta entre tabuas
						h -= 0.08
						tom *= 0.9
					rug = 0.78 - veio * 0.06 + poro_madeira * 0.05
				"metal_ferrugem":
					# Chapa pintada/gasta + ferrugem alaranjada aspera.
					var ferrugem: float = smoothstep(0.58, 0.78, b + (md - 0.5) * 0.35)
					var risco: float = smoothstep(0.9, 0.99, f)
					h = 0.6 + (f - 0.5) * 0.2 - ferrugem * (0.25 + f * 0.3)
					var mistura_f: float = ferrugem * smoothstep(0.6, 0.9, md)
					cr = lerpf(lerpf(0.78, 0.52, ferrugem), 0.35, mistura_f)
					cg = lerpf(lerpf(0.8, 0.26, ferrugem), 0.18, mistura_f)
					cb = lerpf(lerpf(0.82, 0.13, ferrugem), 0.1, mistura_f)
					var brilho_m: float = 0.93 + f * 0.14 + risco * 0.15
					cr *= brilho_m
					cg *= brilho_m
					cb *= brilho_m
					rug = lerpf(0.42, 0.98, ferrugem)
					met = lerpf(0.85, 0.05, ferrugem)
				"telha":
					# Telha ceramica (Frente AW): a repeticao tem ~2m,
					# entao 10 canais = ~20cm e 6 fileiras = ~33cm
					# expostos (antes 6x4: canal de 33cm, fileira de
					# 50cm, lia como placa ondulada). Variacao POR PECA:
					# hash deterministico (canal,fileira) com wrap p/
					# nao quebrar o tiling; ~1 em 6 pecas mais queimada.
					var canal: float = 0.5 + 0.5 * sin(u * TAU * 10.0)
					var fileira: float = fmod(v * 6.0, 1.0)
					var peca_x: int = int(u * 10.0) % 10
					var peca_y: int = int(v * 6.0) % 6
					var hash_peca: float = fmod(float((peca_x * 37 + peca_y * 61 + 17) % 23) / 23.0, 1.0)
					var tom_peca: float = 0.95 + hash_peca * 0.07
					if hash_peca < 0.16:
						tom_peca *= 0.88  # peca queimada/trocada
					h = 0.35 + canal * 0.45 + smoothstep(0.82, 1.0, fileira) * 0.2 + (f - 0.5) * 0.09
					tom = (0.88 + canal * 0.14 + (b - 0.5) * 0.09) * tom_peca
					tom *= 1.0 - smoothstep(0.82, 1.0, fileira) * 0.26  # sombra da fileira
					var musgo: float = smoothstep(0.68, 0.9, md) * 0.32
					cr = lerpf(tom, 0.32, musgo)
					cg = lerpf(tom, 0.42, musgo)
					cb = lerpf(tom, 0.24, musgo)
					rug = 0.93 - canal * 0.05
				"terra", "pedra":
					var pedra_c: float = smoothstep(0.45, 0.8, ce)
					h = 0.45 + (md - 0.5) * 0.36 + (f - 0.5) * 0.16 + pedra_c * 0.2
					tom = 0.7 + md * 0.22 + (f - 0.5) * 0.11
					tom *= 0.92 + 0.15 * smoothstep(0.3, 0.8, b)
					rug = 0.99
				"tecido":
					# Trama cruzada de fios, com urdume ligeiramente irregular,
					# microfiapos e variação de tingimento em escala larga.
					var urdume: float = sin((u * 44.0 + (md - 0.5) * 0.9) * TAU)
					var trama_fio: float = sin((v * 38.0 + (f - 0.5) * 0.7) * TAU)
					var cruzamento: float = urdume * trama_fio
					var fiapo: float = smoothstep(0.82, 0.98, f + (b - 0.5) * 0.22)
					var trama: float = 0.5 + cruzamento * 0.32 + urdume * 0.12
					h = 0.5 + cruzamento * 0.02 + (md - 0.5) * 0.03 + fiapo * 0.008
					tom = 0.968 + cruzamento * 0.014 + (b - 0.5) * 0.04 - fiapo * 0.01
					rug = 0.94 + trama * 0.06
				"ceramica":
					# Esmalte com nuvens tonais suaves, microcasca de laranja,
					# juntas e raras marcas de uso; placa continua legivel.
					var rejunte: float = maxf(col_aux[x], row_aux[y])
					var placa: float = float(((x >> 5) * 7 + (y >> 5) * 13) % 5) / 5.0
					var trinca: float = smoothstep(0.994, 0.9998, 1.0 - absf(b * 2.0 - 1.0))
					# Esmalte LISO (frente casa): variacao so na escala
					# larga e fraca; campo fino fora — era o salpico
					# tipo granito do piso nos prints.
					var esmalte: float = (md - 0.5) * 0.02 + (b - 0.5) * 0.012
					var poro_esmalte: float = smoothstep(0.985, 0.999, ce) * 0.005
					h = 0.66 + esmalte * 0.06 - rejunte * 0.1 - trinca * 0.06 - poro_esmalte
					tom = 0.975 + placa * 0.01 + esmalte - poro_esmalte * 0.3
					tom = lerpf(tom, 0.9, rejunte)
					tom *= (1.0 - trinca * 0.18) * (0.985 + 0.03 * smoothstep(0.3, 0.8, md))
					rug = lerpf(0.3 + f * 0.12 + poro_esmalte, 0.92, rejunte)
				"folhagem":
					# Massa de folhas: celulas = tufos, variacao verde seca.
					var tufo: float = ce
					h = 0.4 + tufo * 0.45 + (f - 0.5) * 0.3
					# Luminancia com leve tinta verde: a cor do material
					# (verde vivo, seco, vermelho do flamboyant) manda.
					var lum: float = (0.42 + tufo * 0.62) * (0.7 + f * 0.55)
					var seco_f: float = smoothstep(0.6, 0.9, b) * 0.5
					cr = lum * lerpf(0.72, 1.05, seco_f)
					cg = lum
					cb = lum * lerpf(0.62, 0.55, seco_f)
					rug = 0.98
				"tronco":
					var casca: float = 0.5 + 0.5 * sin((u * 18.0 + (md - 0.5) * 4.0) * TAU)
					h = 0.45 + casca * 0.4 + (f - 0.5) * 0.25
					tom = 0.7 + casca * 0.32 + (b - 0.5) * 0.17
					rug = 0.99
				"asfalto_remendado":
					# Remendo de asfalto novo sobre o velho: mais escuro e
					# liso, agregado fino, junta de betume irregular nas
					# bordas do campo (a geometria do remendo e retangular;
					# a textura so da o material). Sem salpico: contraste
					# baixo, variacao em escala media.
					var junta_b: float = smoothstep(0.93, 0.998, 1.0 - absf(md * 2.0 - 1.0))
					h = 0.56 + (f - 0.5) * 0.18 + (ce - 0.5) * 0.12 + (md - 0.5) * 0.08 - junta_b * 0.14
					tom = 0.55 + f * 0.05 + (ce - 0.5) * 0.04 + (b - 0.5) * 0.08 - junta_b * 0.16
					rug = 0.89 - f * 0.05
				"ciclovia":
					# Ciclovia vermelha dos canais: tinta gasta pelo sol,
					# trechos comidos ate o asfalto cinza, trinca fina.
					# Albedo colorido; a cor do material so tinge.
					# Frente AW: vermelho mais fundo (g/r ~0,30; antes
					# 0,41 lia salmao/laranja sob o sol quente do perfil
					# Z), gasto sem virar rosa lavado nem mancha cinza.
					var comida: float = smoothstep(0.68, 0.9, md + (b - 0.5) * 0.28)
					var trinca_c: float = smoothstep(0.97, 0.998, 1.0 - absf(b * 2.0 - 1.0))
					h = 0.55 + (f - 0.5) * 0.1 - comida * 0.1 - trinca_c * 0.16
					var vermelho: float = 0.52 + (b - 0.5) * 0.13 + (f - 0.5) * 0.045
					cr = lerpf(vermelho, 0.3, comida)
					cg = lerpf(vermelho * 0.3, 0.29, comida)
					cb = lerpf(vermelho * 0.24, 0.28, comida)
					var escurece: float = 1.0 - trinca_c * 0.35
					cr *= escurece
					cg *= escurece
					cb *= escurece
					rug = lerpf(0.9, 0.97, comida)
				"pedra_portuguesa":
					# Calcadao de pedra portuguesa (praca do farol): onda
					# preto/branco com pedra irregular e junta de areia.
					# A onda vem do UV (repeticao ~2,2m na malha fundida).
					# Frente AW: onda legivel sem "vaca malhada" — pedra
					# preta e cinza-azulada gasto (0,34), branca e cinza
					# quente (0,74), warp menor, junta de areia fina.
					# 3 ciclos/repeticao (~2,2m) = faixa de onda ~0,74m,
					# inteiro p/ tiling sem costura.
					var onda: float = 0.5 + 0.5 * sin((u * 3.0 + v * 1.0 + (md - 0.5) * 0.26) * TAU)
					var pedra_p: float = smoothstep(0.4, 0.6, onda)
					var junta_p: float = smoothstep(0.93, 0.995, ce)
					h = 0.58 + (f - 0.5) * 0.12 + (ce - 0.5) * 0.1 - junta_p * 0.22
					tom = lerpf(0.34, 0.74, pedra_p) * (0.94 + f * 0.1 + (ce - 0.5) * 0.07)
					tom *= 1.0 - junta_p * 0.22
					tom *= 0.96 + 0.07 * smoothstep(0.3, 0.8, b)
					rug = 0.92
				"meio_fio":
					# Meio-fio de concreto pintado de branco, tinta comida
					# em trechos e sujeira subindo da sarjeta.
					var comida_m: float = smoothstep(0.62, 0.92, md + (f - 0.5) * 0.2)
					h = 0.57 + (md - 0.5) * 0.09 + (f - 0.5) * 0.04
					tom = lerpf(0.92, 0.74, comida_m) * (0.97 + (b - 0.5) * 0.06)
					rug = 0.94
				"faixa_pintura":
					# Tinta de faixa viaria gasta: branco quebrado, asfalto
					# aparecendo nas bordas do campo, sem grao forte.
					# Frente AW: branco de faixa nao estoura no sol
					# (base 0,88) e o desgaste aparece (asfalto comendo
					# a tinta em manchas + agregado furando o branco).
					var gasta: float = smoothstep(0.48, 0.88, b + (md - 0.5) * 0.38)
					h = 0.56 + (f - 0.5) * 0.06 - gasta * 0.1
					tom = lerpf(0.88, 0.4, gasta * 0.8) * (0.98 + (f - 0.5) * 0.04)
					tom -= smoothstep(0.78, 0.96, f) * 0.1 * gasta
					rug = lerpf(0.86, 0.95, gasta)
				"metal_pintado":
					# Metal pintado do farol (preto/branco, Frente AW):
					# multiplicador quase branco p/ a cor de vertice/
					# albedo mandar; casca de laranja fina da tinta,
					# ferrugem CONTIDA (mancha quente rara, sem virar
					# chapa enferrujada) e risco ate o metal. PBR: tinta
					# e dieletrico (metallic ~0, rug ~0,5); so o risco
					# expoe metal (metallic alto, rug baixa) e a ferrugem
					# e aspera (rug 0,95). ORM absoluto: quem chama usa
					# rugosidade_base 1,0 (ver docs/cenario.md, AW).
					var ferr_p: float = smoothstep(0.76, 0.92, b + (md - 0.5) * 0.3)
					var risco_p: float = smoothstep(0.94, 0.995, f)
					h = 0.58 + (f - 0.5) * 0.05 - ferr_p * 0.16 - risco_p * 0.05
					var base_p: float = 0.97 + (md - 0.5) * 0.04 + (f - 0.5) * 0.02
					cr = lerpf(base_p, 0.6, ferr_p)
					cg = lerpf(base_p, 0.4, ferr_p)
					cb = lerpf(base_p, 0.28, ferr_p)
					rug = lerpf(0.5 + (f - 0.5) * 0.08, 0.95, ferr_p)
					rug = lerpf(rug, 0.32, risco_p * (1.0 - ferr_p))
					met = lerpf(0.0, 0.85, risco_p * (1.0 - ferr_p))
				"azulejo":
					# Azulejo de cozinha/banheiro BR (frente casa):
					# placa 20x20 azul-petroleo gasto com desenho
					# simples (losango claro) e rejunte claro.
					# Albedo colorido; cor do material ~branca.
					var rej_a: float = maxf(col_aux[x], row_aux[y])
					var placa_a: float = float(((x >> 5) * 3 + (y >> 5) * 7) % 4) / 4.0
					var lu: float = absf(fmod(u * 4.0, 1.0) - 0.5)
					var lv: float = absf(fmod(v * 4.0, 1.0) - 0.5)
					var losango: float = smoothstep(0.3, 0.24, lu + lv)
					var gasto_a: float = smoothstep(0.62, 0.92, md + (b - 0.5) * 0.3)
					h = 0.66 - rej_a * 0.1 + losango * 0.012
					var azul_a: float = 0.34 + placa_a * 0.05 + (b - 0.5) * 0.03
					cr = lerpf(azul_a * 0.55, 0.82, losango * 0.75)
					cg = lerpf(azul_a * 0.95, 0.86, losango * 0.75)
					cb = lerpf(azul_a * 1.05, 0.8, losango * 0.75)
					cr = lerpf(cr, 0.78, gasto_a * 0.35)
					cg = lerpf(cg, 0.79, gasto_a * 0.35)
					cb = lerpf(cb, 0.74, gasto_a * 0.35)
					cr = lerpf(cr, 0.88, rej_a)
					cg = lerpf(cg, 0.86, rej_a)
					cb = lerpf(cb, 0.8, rej_a)
					rug = lerpf(0.28 + f * 0.08, 0.9, rej_a)
				"chita":
					# Chita brasileira (frente casa): fundo creme,
					# flor vermelha/laranja de miolo amarelo e
					# folha verde, estampa grande e alegre sem
					# virar salpico. Albedo colorido.
					var gu: float = fmod(u * 3.0, 1.0)
					var gv: float = fmod(v * 3.0, 1.0)
					var d_flor: float = Vector2(gu - 0.5, gv - 0.5).length()
					var petala: float = 0.5 + 0.5 * sin(atan2(gv - 0.5, gu - 0.5) * 5.0)
					var raio_flor: float = 0.2 + petala * 0.09
					var flor: float = smoothstep(raio_flor, raio_flor - 0.035, d_flor)
					var miolo: float = smoothstep(0.085, 0.06, d_flor)
					var d_folha: float = Vector2(gu - 0.06, gv - 0.94).length()
					var folha: float = smoothstep(0.17, 0.13, d_folha)
					var trama_c: float = 0.5 + 0.5 * sin(u * 160.0 * TAU) * sin(v * 150.0 * TAU)
					h = 0.5 + trama_c * 0.012
					cr = 0.9
					cg = 0.84
					cb = 0.7
					cr = lerpf(cr, 0.24, folha)
					cg = lerpf(cg, 0.46, folha)
					cb = lerpf(cb, 0.26, folha)
					var laranja_f: float = float((int(u * 3.0) + int(v * 3.0)) % 2)
					cr = lerpf(cr, lerpf(0.72, 0.85, laranja_f), flor)
					cg = lerpf(cg, lerpf(0.2, 0.42, laranja_f), flor)
					cb = lerpf(cb, 0.16, flor)
					cr = lerpf(cr, 0.92, miolo)
					cg = lerpf(cg, 0.72, miolo)
					cb = lerpf(cb, 0.2, miolo)
					var luz_c: float = 0.97 + (b - 0.5) * 0.04
					cr *= luz_c
					cg *= luz_c
					cb *= luz_c
					rug = 0.95
				_:  # generico (parede/tecido liso): sujeira suave
					h = 0.56 + (md - 0.5) * 0.1 + (f - 0.5) * 0.05
					tom = 0.965 + (b - 0.5) * 0.08 + (f - 0.5) * 0.035
					rug = 0.95
			altura[i] = clampf(h, 0.0, 1.0)
			if cr < 0.0:
				cr = tom
				cg = tom
				cb = tom
			albedo[i * 3] = int(clampf(cr, 0.0, 1.0) * 255.0)
			albedo[i * 3 + 1] = int(clampf(cg, 0.0, 1.0) * 255.0)
			albedo[i * 3 + 2] = int(clampf(cb, 0.0, 1.0) * 255.0)
			orm[i * 3 + 1] = int(clampf(rug, 0.0, 1.0) * 255.0)
			orm[i * 3 + 2] = int(clampf(met, 0.0, 1.0) * 255.0)
	# AO assado (cavidade via laplaciano da altura) + normal derivada +
	# bytes de altura, num loop so. Sem blur: barato e suficiente.
	var normal := PackedByteArray()
	normal.resize(tamanho * tamanho * 3)
	var alt_bytes := PackedByteArray()
	if com_altura:
		alt_bytes.resize(tamanho * tamanho)
	# Forca da normal e do AO assado por superficie: parede pintada
	# e tecido sao lisos (o 1.7 global era metade do granito);
	# asfalto/pedra mantem relevo, mas sem exagero.
	var forca: float = 1.3
	var escala_cavidade: float = 2.2
	match tipo:
		"tinta":
			forca = 0.3
			escala_cavidade = 0.4
		"reboco", "generico":
			forca = 0.35
			escala_cavidade = 0.9
		"tecido":
			forca = 0.38
			escala_cavidade = 0.8
		"madeira":
			forca = 0.7
			escala_cavidade = 1.4
		"ceramica", "azulejo":
			forca = 0.3
			escala_cavidade = 0.55
		"chita":
			forca = 0.25
			escala_cavidade = 0.5
		"asfalto", "asfalto_remendado":
			# Frente AW: relevo de agregado sem faiscar no rasante.
			forca = 0.8
			escala_cavidade = 1.3
		"ciclovia", "meio_fio", "faixa_pintura", "metal_pintado":
			forca = 0.55
			escala_cavidade = 1.0
		"calcada", "concreto", "pedra_portuguesa":
			forca = 0.75
			escala_cavidade = 1.4
		"telha":
			forca = 0.9
			escala_cavidade = 1.5
	for y: int in tamanho:
		var y_cima: int = ((y - 1 + tamanho) % tamanho) * tamanho
		var y_baixo: int = ((y + 1) % tamanho) * tamanho
		var y_meio: int = y * tamanho
		for x: int in tamanho:
			var i: int = y_meio + x
			var xl: float = altura[y_meio + ((x - 1 + tamanho) % tamanho)]
			var xr: float = altura[y_meio + ((x + 1) % tamanho)]
			var yu: float = altura[y_cima + x]
			var yd: float = altura[y_baixo + x]
			var cavidade: float = clampf(((xl + xr + yu + yd) * 0.25 - altura[i]) * escala_cavidade, 0.0, 0.6)
			orm[i * 3] = int((1.0 - cavidade) * 255.0)
			var nx: float = (xl - xr) * forca
			var ny: float = (yd - yu) * forca
			var inv: float = 1.0 / sqrt(nx * nx + ny * ny + 1.0)
			normal[i * 3] = int((nx * inv * 0.5 + 0.5) * 255.0)
			normal[i * 3 + 1] = int((ny * inv * 0.5 + 0.5) * 255.0)
			normal[i * 3 + 2] = int((inv * 0.5 + 0.5) * 255.0)
			if com_altura:
				alt_bytes[i] = int(altura[i] * 255.0)
	var resultado: Dictionary = {
		"albedo": _textura_de_dados(albedo, tamanho, Image.FORMAT_RGB8),
		"normal": _textura_de_dados(normal, tamanho, Image.FORMAT_RGB8),
		"orm": _textura_de_dados(orm, tamanho, Image.FORMAT_RGB8),
		"tamanho": tamanho,
	}
	if com_altura:
		resultado["altura"] = _textura_de_dados(alt_bytes, tamanho, Image.FORMAT_R8)
	_cache_texturas[chave] = resultado
	return resultado


# ============================================================ MATERIAIS
## Material PBR de superficie: cor multiplica o albedo procedural (exceto
## tipos coloridos: metal_ferrugem/folhagem/telha usam cor ~branca).
## `escala_uv`: repeticoes da textura; `triplanar`: escala em metros
## locais (superficies grandes sem esticar); `parallax`: heightmap
## (so superficies proximas planas; desligado na Baixa).
static func material_superficie(tipo: String, cor: Color, escala_uv: float = 2.0,
		triplanar: bool = false, parallax: bool = false, rugosidade_base: float = 1.0,
		escala_uv_y: float = -1.0) -> StandardMaterial3D:
	# 24h: quantiza cor (1/32), escala UV e rugosidade (0,05) —
	# cores vizinhas da casa geravam um material (e um state
	# change/draw) por tom; a diferenca e < 1/64 por canal.
	var cor_q := Color(snappedf(cor.r, 0.03125),
		snappedf(cor.g, 0.03125), snappedf(cor.b, 0.03125),
		snappedf(cor.a, 0.03125))
	escala_uv = snappedf(escala_uv, 0.05)
	if escala_uv_y > 0.0:
		escala_uv_y = snappedf(escala_uv_y, 0.05)
	rugosidade_base = snappedf(rugosidade_base, 0.05)
	var chave: String = "sup|%s|%s|%.2f|%s|%s|%.2f|%.2f" % [tipo, cor_q.to_html(), escala_uv, triplanar, parallax, rugosidade_base, escala_uv_y]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var conj: Dictionary = conjunto(tipo)
	var m := StandardMaterial3D.new()
	m.albedo_color = cor_q
	m.albedo_texture = conj["albedo"]
	m.normal_enabled = true
	m.normal_texture = conj["normal"]
	match tipo:
		"tinta":
			m.normal_scale = 0.18
		"ceramica", "azulejo":
			m.normal_scale = 0.14
		"reboco", "generico", "tecido", "chita":
			m.normal_scale = 0.22
		"madeira":
			m.normal_scale = 0.24
		"ciclovia", "meio_fio":
			m.normal_scale = 0.34
		"faixa_pintura", "metal_pintado":
			m.normal_scale = 0.22
		"asfalto":
			m.normal_scale = 0.42
		"asfalto_remendado", "calcada", "concreto", "pedra_portuguesa":
			m.normal_scale = 0.38
		"telha":
			m.normal_scale = 0.45
		_:
			m.normal_scale = 0.55
	m.roughness = rugosidade_base
	m.roughness_texture = conj["orm"]
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = conj["orm"]
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.ao_enabled = true
	m.ao_texture = conj["orm"]
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	match tipo:
		"tinta":
			m.ao_light_affect = 0.25
		"reboco", "generico", "tecido", "ceramica", "azulejo", "chita":
			m.ao_light_affect = 0.3
		"madeira", "ciclovia", "pedra_portuguesa", "meio_fio", "asfalto", "asfalto_remendado", "calcada", "concreto", "telha", "faixa_pintura", "metal_pintado":
			m.ao_light_affect = 0.5
		_:
			m.ao_light_affect = 0.7
	m.texture_filter = \
		BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS \
		if nivel() == 0 else \
		BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * escala_uv
	else:
		# escala_uv_y separado: chao/asfalto planar com densidade igual
		# nos dois eixos sem pagar triplanar (3x amostras) na tela toda.
		m.uv1_scale = Vector3(escala_uv, escala_uv_y if escala_uv_y > 0.0 else escala_uv, 1.0)
	if parallax and conj.has("altura"):
		m.heightmap_enabled = nivel() > 0
		m.heightmap_texture = conj["altura"]
		m.heightmap_scale = 0.015
		m.heightmap_deep_parallax = nivel() >= 2
		m.heightmap_min_layers = 2
		m.heightmap_max_layers = 7 if nivel() >= 2 else 4
		_materiais_parallax.append(m)
	if cor_q.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache_materiais[chave] = m
	_registrar("superficie:" + tipo, m, parallax)
	return m


## Vidro sujo: transparente, reflexo do ambiente (IBL), sujeira na
## rugosidade (risco/escorrido) e normal fraca. Sem SSR (Mobile nao tem).
static func material_vidro(cor: Color) -> StandardMaterial3D:
	var chave: String = "vidro|" + cor.to_html()
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var conj: Dictionary = conjunto("generico")
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = conj["albedo"]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.55
	m.roughness_texture = conj["orm"]
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 0.35
	m.normal_enabled = true
	m.normal_texture = conj["normal"]
	m.normal_scale = 0.25
	m.uv1_scale = Vector3(1.5, 1.5, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cache_materiais[chave] = m
	_registrar("vidro_sujo", m, false)
	return m


## Reflexo diagonal fake em vidro/tela/espelho: quad translucido
## unshaded (sem SSR no Mobile, o reflexo do ambiente e so IBL).
## Alpha baixo, sem depth write, dos dois lados; quem chama gira o
## quad ~20 graus pra faixa ler como luz da janela no vidro.
static func material_reflexo(cor: Color) -> StandardMaterial3D:
	var chave: String = "reflexo|" + cor.to_html()
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 2
	_cache_materiais[chave] = m
	_registrar("reflexo_vidro", m, false)
	return m


# ============================================================ DECALS
## Textura RGBA de decal procedural (alpha = forma). Tipos: mancha,
## rachadura, ferrugem (escorrido vertical), umidade, fuligem, oleo,
## pneu (faixa), grafite (tracos coloridos), descascado, impacto.
static func textura_decal(tipo: String) -> ImageTexture:
	var chave: String = "decal|" + tipo
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var tamanho: int = 96
	var semente: int = 31000 + tipo.hash() % 9000
	var b: PackedFloat32Array = _campo(tamanho, 0.03, semente)
	var md: PackedFloat32Array = _campo(tamanho, 0.1, semente + 7)
	var f: PackedFloat32Array = _campo(tamanho, 0.4, semente + 13, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var dados := PackedByteArray()
	dados.resize(tamanho * tamanho * 4)
	for y: int in tamanho:
		var v: float = float(y) / float(tamanho)
		for x: int in tamanho:
			var u: float = float(x) / float(tamanho)
			var i: int = y * tamanho + x
			var du: float = u - 0.5
			var dv: float = v - 0.5
			var d: float = sqrt(du * du + dv * dv) * 2.0
			var queda: float = clampf(1.0 - d, 0.0, 1.0)
			queda = queda * queda * (3.0 - 2.0 * queda)
			var alfa: float = 0.0
			var cor := Color(0.08, 0.07, 0.06)
			match tipo:
				"mancha", "oleo":
					alfa = queda * smoothstep(0.35, 0.8, b[i] + (md[i] - 0.5) * 0.4) * 0.75
					cor = Color(0.05, 0.05, 0.05) if tipo == "oleo" else Color(0.16, 0.13, 0.1)
				"rachadura":
					var linha: float = smoothstep(0.94, 0.995, 1.0 - absf(md[i] * 2.0 - 1.0))
					var linha2: float = smoothstep(0.96, 0.998, 1.0 - absf(b[i] * 2.0 - 1.0))
					alfa = maxf(linha, linha2 * 0.7) * queda * 0.9
					cor = Color(0.04, 0.04, 0.04)
				"ferrugem", "umidade":
					# Escorrido: faixa vertical com bordas de ruido.
					var faixa: float = smoothstep(0.42, 0.12, absf(u - 0.5) + (md[i] - 0.5) * 0.22)
					alfa = faixa * (1.0 - v * 0.72) * (0.35 + 0.65 * b[i]) * 0.8
					alfa *= smoothstep(0.0, 0.1, u) * smoothstep(1.0, 0.9, u) * smoothstep(0.0, 0.05, v) * smoothstep(1.0, 0.82, v)
					cor = Color(0.42, 0.22, 0.1) if tipo == "ferrugem" else Color(0.13, 0.16, 0.13)
				"fuligem":
					alfa = queda * (0.45 + 0.55 * md[i]) * 0.85
					cor = Color(0.03, 0.03, 0.03)
				"pneu":
					var faixa_p: float = smoothstep(0.3, 0.16, absf(u - 0.5))
					var sulco: float = 0.65 + 0.35 * sin(v * TAU * 22.0)
					alfa = faixa_p * sulco * smoothstep(0.0, 0.12, v) * smoothstep(1.0, 0.88, v) * 0.8
					cor = Color(0.04, 0.04, 0.04)
				"grafite":
					var traco: float = smoothstep(0.9, 0.99, 1.0 - absf(md[i] * 2.0 - 1.0))
					var traco2: float = smoothstep(0.92, 0.995, 1.0 - absf(b[i] * 2.0 - 1.0))
					alfa = maxf(traco, traco2) * queda * 0.85
					cor = Color(0.75, 0.2, 0.35).lerp(Color(0.15, 0.45, 0.8), 1.0 if b[i] >= 0.5 else 0.0)
				"descascado":
					alfa = smoothstep(0.58, 0.66, b[i] + (f[i] - 0.5) * 0.2) * queda * 0.9
					cor = Color(0.45, 0.38, 0.3) * (0.8 + f[i] * 0.4)
				"impacto":
					var anel: float = smoothstep(0.16, 0.05, absf(d - 0.45))
					var raios: float = smoothstep(0.93, 0.995, 1.0 - absf(f[i] * 2.0 - 1.0)) * queda
					alfa = maxf(anel * 0.38 * (0.35 + 0.65 * md[i]), raios * 0.8) * 0.9
					cor = Color(0.1, 0.09, 0.08)
				"contato":
					alfa = queda * 0.62
					cor = Color(0.02, 0.02, 0.02)
				"cinza":
					# Poeira/cinza assentada (era depois): veu claro e
					# irregular sobre asfalto/calcada/telhado, sem salpico.
					alfa = queda * smoothstep(0.3, 0.85, md[i] + (b[i] - 0.5) * 0.35) * 0.55
					cor = Color(0.64, 0.62, 0.58)
			dados[i * 4] = int(clampf(cor.r, 0.0, 1.0) * 255.0)
			dados[i * 4 + 1] = int(clampf(cor.g, 0.0, 1.0) * 255.0)
			dados[i * 4 + 2] = int(clampf(cor.b, 0.0, 1.0) * 255.0)
			dados[i * 4 + 3] = int(clampf(alfa, 0.0, 1.0) * 255.0)
	var tex: ImageTexture = _textura_de_dados(dados, tamanho, Image.FORMAT_RGBA8)
	_cache_texturas[chave] = tex
	return tex


static func material_decal(tipo: String, intensidade: float = 1.0) -> StandardMaterial3D:
	var chave: String = "matdecal|%s|%.2f" % [tipo, intensidade]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = textura_decal(tipo)
	m.albedo_color = Color(1, 1, 1, intensidade)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.roughness = 0.96
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	# Decal e frontal: anisotropia aqui e banda jogada fora.
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.render_priority = 1
	_cache_materiais[chave] = m
	_registrar("decal:" + tipo, m, false)
	return m


## Decal em plano (1-2cm fora da superficie, sem colisor). Decal node e
## suportado no Mobile, mas plano+shader e mais barato, sem limite de
## cluster e verificavel nas capturas locais (Compatibility nao tem Decal).
## rot_graus orienta o plano: chao = (-90, giro, 0); parede sul (+Z) = 0.
static func decal(pai: Node, tipo: String, pos: Vector3, rot_graus: Vector3,
		tamanho: Vector2, intensidade: float = 1.0, faixa_visivel: float = 48.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Decal_" + tipo
	mi.set_meta("rotulo", "Decal_" + tipo)
	mi.mesh = quad_unitario()
	mi.material_override = material_decal(tipo, intensidade)
	mi.position = pos
	mi.rotation_degrees = rot_graus
	mi.scale = Vector3(tamanho.x, tamanho.y, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = faixa_visivel
	mi.visibility_range_end_margin = 6.0
	mi.add_to_group("visual_detalhe")
	pai.add_child(mi)
	return mi


## Sombra de contato / AO de canto em lote (1 draw call): planos com
## gradiente radial escuro sob objetos e junto a paredes. `itens` =
## Array de [pos: Vector3, tamanho: Vector2, giro_y_graus: float].
static func sombras_contato(pai: Node, nome: String, itens: Array, intensidade: float = 0.85) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y  # orientação própria: não é o unitário +Z
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = itens.size()
	var minimo := Vector3(1e9, 1e9, 1e9)
	var maximo := Vector3(-1e9, -1e9, -1e9)
	for i: int in itens.size():
		var item: Array = itens[i]
		var pos: Vector3 = item[0]
		var tam: Vector2 = item[1]
		var giro: float = deg_to_rad(float(item[2])) if item.size() > 2 else 0.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(tam.x, 1.0, tam.y)), pos))
		minimo = minimo.min(pos)
		maximo = maximo.max(pos)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.set_meta("rotulo", nome)
	mmi.multimesh = mm
	mmi.material_override = material_decal("contato", intensidade)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if itens.size() > 0:
		mmi.custom_aabb = AABB(minimo - Vector3(4, 2, 4), (maximo - minimo) + Vector3(8, 4, 8))
	mmi.visibility_range_end = 60.0
	mmi.visibility_range_end_margin = 8.0
	mmi.add_to_group("visual_detalhe")
	pai.add_child(mmi)
	return mmi


# ============================================================ FEIXES
const _SHADER_FEIXE: String = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.85, 0.62, 0.16);
uniform float intensidade = 1.0;
varying vec2 uv_local;
void vertex() { uv_local = UV; }
void fragment() {
	// UV.y: 0 na origem (janela/fresta), 1 na ponta. Bordas macias em x,
	// desvanecimento ao longo do comprimento e perto da camera (fresnel
	// invertido evita o plano "cortando" a vista).
	// Borda mais larga e macia (pow 1.6, nao quadrado): volume legivel
	// sem a faixa branca dura no centro do plano.
	float borda = pow(sin(uv_local.x * 3.14159), 1.6);
	float comprimento = pow(1.0 - uv_local.y, 1.35);
	// Nasce macio na fresta (sem disco duro na origem) e a poeira em
	// estrias lentas quebra a superficie lisa do plano.
	float nascimento = smoothstep(0.0, 0.1, uv_local.y);
	float estria = 0.94 + 0.12 * sin(uv_local.x * 43.98 + uv_local.y * 9.0 - TIME * 0.3)
		* sin(uv_local.y * 22.0 + TIME * 0.2);
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float suave = smoothstep(0.0, 0.45, facing);
	ALBEDO = cor.rgb;
	ALPHA = cor.a * intensidade * borda * comprimento * nascimento * estria * suave;
}
"""

static var _shader_feixe: Shader


## Feixe de luz macio (volumetria fake): dois planos cruzados com shader
## aditivo. `origem` na fresta, `direcao` normalizada do sol, `comprimento`
## e `largura` em metros. Grupo visual_feixe (qualidade pode esconder).
static func feixe(pai: Node, origem: Vector3, direcao: Vector3, comprimento: float,
		largura: float, intensidade: float = 1.0, cor: Color = Color(1.0, 0.85, 0.62, 0.15)) -> Node3D:
	if _shader_feixe == null:
		_shader_feixe = Shader.new()
		_shader_feixe.code = _SHADER_FEIXE
	var raiz := Node3D.new()
	raiz.name = "FeixeLuz"
	raiz.set_meta("rotulo", "FeixeLuz")
	raiz.position = origem
	pai.add_child(raiz)
	# Eixo Y local aponta contra a direcao (UV.y cresce p/ ponta em -Y do quad
	# virado): orienta -Y local ao longo da direcao do feixe.
	var dir: Vector3 = direcao.normalized()
	var lado: Vector3 = dir.cross(Vector3.UP)
	if lado.length() < 0.05:
		lado = dir.cross(Vector3.RIGHT)
	lado = lado.normalized()
	var frente: Vector3 = lado.cross(dir).normalized()
	raiz.global_transform = Transform3D(Basis(lado, -dir, frente), origem)
	var chave_feixe: String = "feixe|%s|%.3f" % [cor.to_html(), intensidade]
	var mat: ShaderMaterial = _cache_materiais.get(chave_feixe) as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = _shader_feixe
		mat.set_shader_parameter("cor", cor)
		mat.set_shader_parameter("intensidade", intensidade)
		_cache_materiais[chave_feixe] = mat
	for giro: float in [0.0, PI * 0.5]:
		var mi := MeshInstance3D.new()
		mi.mesh = quad_unitario()
		mi.material_override = mat
		mi.position = Vector3(0, -comprimento * 0.5, 0)
		mi.rotation.y = giro
		mi.scale = Vector3(largura, comprimento, 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 55.0
		mi.visibility_range_end_margin = 6.0
		raiz.add_child(mi)
	raiz.add_to_group("visual_feixe")
	return raiz


# ============================================================ VENTO
const _SHADER_VENTO: String = """
#define COM_NORMAL 1
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float forca_vento = 0.06;
uniform float altura_ref = 0.5;
uniform float escala_uv = 1.0;
uniform float alpha_corte = 0.0;
varying vec3 pos_mundo;
varying float fase;
void vertex() {
	// Fase por instancia a partir da posicao no mundo: dessincroniza sem
	// precisar de INSTANCE_CUSTOM; peso pela altura local (base fixa).
	vec4 origem_mundo = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	fase = origem_mundo.x * 1.37 + origem_mundo.z * 2.11;
	float peso = clamp(VERTEX.y / altura_ref, 0.0, 1.0);
	peso = peso * peso;
	float t = TIME * 1.6 + fase;
	// Rajada viajante: a onda atravessa o bairro (fase espacial), nao
	// so dessincroniza por instancia.
	float rajada = 0.55 + 0.45 * sin(TIME * 0.5 - (origem_mundo.x + origem_mundo.z) * 0.09 + fase * 0.12);
	vec2 balanco = vec2(sin(t) + 0.5 * sin(t * 2.7), cos(t * 0.83)) * forca_vento * rajada * peso;
	VERTEX.xz += balanco;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 tex = texture(tex_albedo, UV * escala_uv);
	ALBEDO = tex.rgb * tint.rgb * COLOR.rgb;
	// Translucidez fake de folha contra o sol (sem SSS no Mobile):
	// copa nao vira silhueta preta quando o sol esta atras dela. Tom
	// quente (luz atravessando folha) em vez de cinza lavado, e
	// specular baixo p/ nao faiscar branco no contraluz.
	BACKLIGHT = ALBEDO * vec3(0.6, 0.52, 0.36);
	ROUGHNESS = 0.97;
	SPECULAR = 0.14;
#if COM_NORMAL
	NORMAL_MAP = texture(tex_normal, UV * escala_uv).rgb;
	NORMAL_MAP_DEPTH = 0.55;
#endif
	if (alpha_corte > 0.0) {
		ALPHA = tex.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_corte;
	}
}
"""

static var _shader_vento: Shader
static var _shader_vento_sem_normal: Shader


## Material de vegetacao com vento dessincronizado por instancia.
## alpha_corte > 0 = alpha scissor (grama/folhas cruzadas).
static func material_vento(tipo: String, tint: Color, forca: float = 0.06,
		altura_ref: float = 0.5, escala_uv: float = 1.0, alpha_corte: float = 0.0,
		textura_albedo: Texture2D = null, com_normal: bool = true) -> ShaderMaterial:
	var chave_v: String = "vento|%s|%s|%.3f|%.2f|%.2f|%.2f|%d|%s" % [tipo, tint.to_html(), forca, altura_ref, escala_uv, alpha_corte, textura_albedo.get_instance_id() if textura_albedo != null else 0, com_normal]
	if _cache_materiais.has(chave_v):
		return _cache_materiais[chave_v]
	if _shader_vento == null:
		_shader_vento = Shader.new()
		_shader_vento.code = _SHADER_VENTO
		# Variante sem normal map: grama alpha-scissor e folha seca no
		# chao pagavam 1 amostra/pixel a toa (fill alto, relevo invisivel).
		_shader_vento_sem_normal = Shader.new()
		_shader_vento_sem_normal.code = _SHADER_VENTO.replace("#define COM_NORMAL 1", "#define COM_NORMAL 0")
	var conj: Dictionary = conjunto(tipo)
	var mat := ShaderMaterial.new()
	mat.shader = _shader_vento if com_normal else _shader_vento_sem_normal
	mat.set_shader_parameter("tex_albedo", textura_albedo if textura_albedo != null else conj["albedo"])
	mat.set_shader_parameter("tex_normal", conj["normal"])
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("forca_vento", forca)
	mat.set_shader_parameter("altura_ref", altura_ref)
	mat.set_shader_parameter("escala_uv", escala_uv)
	mat.set_shader_parameter("alpha_corte", alpha_corte)
	_cache_materiais[chave_v] = mat
	_registro.append({"nome": "vento:" + tipo, "cull": BaseMaterial3D.CULL_DISABLED,
		"parallax": false, "transparente": alpha_corte > 0.0})
	return mat


## Textura de tufo de grama (laminas procedurais, alpha) p/ planos cruzados.
static func textura_grama() -> ImageTexture:
	var chave: String = "grama_alpha"
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var tamanho: int = 128
	var md: PackedFloat32Array = _campo(tamanho, 0.14, 9911)
	var dados := PackedByteArray()
	dados.resize(tamanho * tamanho * 4)  # nasce transparente
	var rng := RandomNumberGenerator.new()
	rng.seed = 1612
	# Laminas desenhadas direto no buffer: colunas estreitas que afinam
	# e entortam pro topo (46 laminas x 160 linhas, sem varrer a imagem).
	for lamina: int in 52:
		var base_u: float = rng.randf()
		var altura_l: float = rng.randf_range(0.55, 1.0)
		var entorta: float = rng.randf_range(-0.16, 0.16)
		var meia: float = rng.randf_range(0.008, 0.02)
		var tom_lamina: float = rng.randf()
		var linhas: int = int(altura_l * float(tamanho))
		for linha: int in linhas:
			var v: float = float(linha) / float(tamanho)  # 0 base, 1 topo
			var y: int = tamanho - 1 - linha
			var centro: float = base_u + entorta * v * v
			var meia_largura: float = meia * (1.0 - v / altura_l * 0.85)
			var x0: int = maxi(0, int((centro - meia_largura) * float(tamanho)))
			var x1: int = mini(tamanho - 1, int((centro + meia_largura) * float(tamanho)))
			for x: int in range(x0, x1 + 1):
				var i: int = y * tamanho + x
				var seco: float = smoothstep(0.45, 0.85, md[i])
				var brilho: float = 0.75 + tom_lamina * 0.55 + v * 0.3
				dados[i * 4] = int(clampf(lerpf(0.2, 0.52, seco) * brilho, 0.0, 1.0) * 255.0)
				dados[i * 4 + 1] = int(clampf(lerpf(0.4, 0.46, seco) * brilho, 0.0, 1.0) * 255.0)
				dados[i * 4 + 2] = int(clampf(lerpf(0.14, 0.22, seco) * brilho, 0.0, 1.0) * 255.0)
				dados[i * 4 + 3] = 255
	var tex: ImageTexture = _textura_de_dados(dados, tamanho, Image.FORMAT_RGBA8)
	_cache_texturas[chave] = tex
	return tex


## Malha de grama: dois planos cruzados (X) com UV 0..1, base em y=0.
static func malha_grama(largura: float = 0.55, altura: float = 0.42) -> ArrayMesh:
	var chave_g: String = "grama|%.3f|%.3f" % [largura, altura]
	if _cache_malhas.has(chave_g):
		return _cache_malhas[chave_g] as ArrayMesh
	leituras_evitadas35 += 1
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	for ang: float in [0.0, PI * 0.5]:
		var dir := Vector3(cos(ang), 0, sin(ang)) * largura * 0.5
		var n := Vector3(-sin(ang), 0.35, cos(ang)).normalized()
		var cantos: Array = [
			[-dir, Vector2(0, 1)], [dir, Vector2(1, 1)],
			[dir + Vector3(0, altura, 0), Vector2(1, 0)],
			[-dir + Vector3(0, altura, 0), Vector2(0, 0)],
		]
		for idx: int in _INDICES_QUAD:
			verts.append(cantos[idx][0])
			normais.append(n)
			uvs.append(cantos[idx][1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache_malhas[chave_g] = mesh
	return mesh


## Rocha subdividida e deslocada por ruido (substituto honesto de
## tessellation, que o Mobile nao tem): esfera segmentada com vertices
## empurrados e normais facetadas. Decorativo, sem colisor.
static func malha_rocha(raio: float = 0.32, semente: int = 4242) -> ArrayMesh:
	var chave_r: String = "rocha|%.3f|%d" % [raio, semente]
	if _cache_malhas.has(chave_r):
		return _cache_malhas[chave_r] as ArrayMesh
	leituras_evitadas35 += 1
	var seg: int = 7
	var aneis: int = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var ruido := FastNoiseLite.new()
	ruido.frequency = 1.6
	ruido.seed = semente
	var pontos: Array = []  # [anel][seg] Vector3
	for a: int in aneis + 1:
		var phi: float = PI * float(a) / float(aneis)
		var linha: Array = []
		for s: int in seg:
			var theta: float = TAU * float(s) / float(seg)
			var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var desloc: float = 1.0 + ruido.get_noise_3dv(dir * 1.8) * 0.38
			var p: Vector3 = dir * raio * desloc
			p.y *= 0.72
			linha.append(p)
		pontos.append(linha)
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	for a: int in aneis:
		for s: int in seg:
			var s2: int = (s + 1) % seg
			var quad: Array = [pontos[a][s], pontos[a][s2], pontos[a + 1][s2], pontos[a + 1][s]]
			var uv_quad: Array = [Vector2(float(s) / seg, float(a) / aneis),
				Vector2(float(s + 1) / seg, float(a) / aneis),
				Vector2(float(s + 1) / seg, float(a + 1) / aneis),
				Vector2(float(s) / seg, float(a + 1) / aneis)]
			for idx: int in _INDICES_QUAD:
				verts.append(quad[idx])
			var n1: Vector3 = (quad[1] - quad[0]).cross(quad[2] - quad[0]).normalized()
			var n2: Vector3 = (quad[2] - quad[0]).cross(quad[3] - quad[0]).normalized()
			for n: Vector3 in [n1, n1, n1, n2, n2, n2]:
				normais.append(n)
			for idx: int in _INDICES_QUAD:
				uvs.append(uv_quad[idx])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache_malhas[chave_r] = mesh
	return mesh


static var _cache_copas: Dictionary = {}


## Copa irregular barata: esfera deslocada por ruido (silhueta nao e
## bola de sinuca), ~150 tris contra ~470 da SphereMesh 18x12, com cor
## de vertice (base escura -> topo claro + manchas) que o shader de
## vento multiplica — profundidade sem custo por pixel. Raio unitario;
## quem chama escala. 4 variantes cacheadas p/ fundir em MultiMesh.
static func malha_copa(variante: int) -> ArrayMesh:
	var v: int = absi(variante) % 4
	if _cache_copas.has(v):
		return _cache_copas[v]
	leituras_evitadas35 += 1
	var seg: int = 11
	var aneis: int = 7
	var ruido := FastNoiseLite.new()
	ruido.frequency = 1.35
	ruido.fractal_octaves = 3
	ruido.seed = 5100 + v * 733
	var pontos: Array = []
	var cores_p: Array = []
	for a: int in aneis + 1:
		var phi: float = PI * float(a) / float(aneis)
		var linha: Array = []
		var linha_c: Array = []
		for s2: int in seg:
			var theta: float = TAU * float(s2) / float(seg)
			var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var n1: float = ruido.get_noise_3dv(dir * 1.9)
			var n2: float = ruido.get_noise_3dv(dir * 4.2 + Vector3(9, 0, 0))
			var desloc: float = 1.0 + n1 * 0.24 + n2 * 0.09
			# Achata o polo inferior: copa apoia nos galhos, nao flutua.
			if dir.y < -0.55:
				desloc *= 0.82
			linha.append(dir * desloc)
			var altura_t: float = clampf(dir.y * 0.5 + 0.5, 0.0, 1.0)
			var brilho: float = lerpf(0.76, 1.46, altura_t) * (0.88 + n2 * 0.30)
			linha_c.append(Color(brilho * 0.94, brilho, brilho * 0.88))
		pontos.append(linha)
		cores_p.append(linha_c)
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	for a: int in aneis:
		for s2: int in seg:
			var s3: int = (s2 + 1) % seg
			var quad: Array = [pontos[a][s2], pontos[a][s3], pontos[a + 1][s3], pontos[a + 1][s2]]
			var quad_c: Array = [cores_p[a][s2], cores_p[a][s3], cores_p[a + 1][s3], cores_p[a + 1][s2]]
			var uv_quad: Array = [Vector2(float(s2) / seg, float(a) / aneis),
				Vector2(float(s3) / seg, float(a) / aneis),
				Vector2(float(s3) / seg, float(a + 1) / aneis),
				Vector2(float(s2) / seg, float(a + 1) / aneis)]
			for idx: int in _INDICES_QUAD:
				verts.append(quad[idx])
				# Normal suave aproximada: radial puxada pro centro.
				normais.append((quad[idx] as Vector3).normalized())
				uvs.append(uv_quad[idx])
				cores.append(quad_c[idx])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cores
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache_copas[v] = mesh
	return mesh


## Bytes estimados das texturas geradas (RGBA8/RGB8 + mipmaps), p/ relatorio.
static func bytes_texturas_estimados() -> int:
	var total: int = 0
	var vistos: Dictionary = {}
	for valor: Variant in _cache_texturas.values():
		var texturas: Array = []
		if valor is Dictionary:
			for t: Variant in (valor as Dictionary).values():
				if t is Texture2D:
					texturas.append(t)
		elif valor is Texture2D:
			texturas.append(valor)
		for tex: Texture2D in texturas:
			if vistos.has(tex.get_rid()):
				continue
			vistos[tex.get_rid()] = true
			var img: Image = tex.get_image()
			var bpp: int = 4
			if img != null:
				match img.get_format():
					Image.FORMAT_RGB8: bpp = 3
					Image.FORMAT_R8: bpp = 1
					Image.FORMAT_RG8: bpp = 2
			total += int(float(tex.get_width() * tex.get_height() * bpp) * 1.333)
	return total

# ============================================================ IMAGENS
## Quadros/fotos/poster e tela de TV desenhados em codigo (sem asset
## binario): cena simples mas reconhecivel — paisagem, familia, farol —
## em vez de retangulo colorido vazio. Sem grao/ruido (o usuario pediu
## parede lisa; quadro tambem nao salpica).

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (p - (a + ab * t)).length()


static func _elipse(p: Vector2, centro: Vector2, raios: Vector2) -> float:
	var d: Vector2 = (p - centro) / raios
	return d.length()


static func _retangulo(p: Vector2, centro: Vector2, metade: Vector2) -> bool:
	return absf(p.x - centro.x) < metade.x and absf(p.y - centro.y) < metade.y


## Textura de quadro por tipo: praia, familia, farol, campo, retrato, poster.
static func textura_quadro(tipo: String) -> ImageTexture:
	var chave: String = "quadro|" + tipo
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	# Onda 35: retrato por match — o Array de
	# membership alocava a cada textura de quadro
	# gerada (cache miss).
	leituras_evitadas35 += 1
	var retrato: bool = false
	match tipo:
		"poster", "retrato":
			retrato = true
	var largura: int = 120 if retrato else 160
	var altura: int = 160 if retrato else 120
	var dados := PackedByteArray()
	dados.resize(largura * altura * 3)
	for y: int in altura:
		var v: float = float(y) / float(altura)
		for x: int in largura:
			var u: float = float(x) / float(largura)
			var p := Vector2(u, v)
			var cor := Color(0.8, 0.78, 0.72)
			match tipo:
				"praia":
					if v < 0.44:
						cor = Color(0.45, 0.68, 0.88).lerp(Color(0.92, 0.86, 0.66), v / 0.44)
					elif v < 0.72:
						cor = Color(0.16, 0.52, 0.6).lerp(Color(0.35, 0.72, 0.72), (v - 0.44) / 0.28)
						if sin(u * 90.0 + v * 160.0) > 0.92:
							cor = cor.lerp(Color.WHITE, 0.5)
					else:
						cor = Color(0.9, 0.8, 0.58).lerp(Color(0.82, 0.68, 0.44), (v - 0.72) / 0.28)
					if _elipse(p, Vector2(0.73, 0.26), Vector2(0.075, 0.1)) < 1.0:
						cor = Color(0.98, 0.85, 0.45)
					# Coqueiro torto a esquerda (tronco curvo + palmas).
					var tronco: float = _seg_dist(p, Vector2(0.16, 1.0), Vector2(0.24, 0.34))
					if tronco < 0.016:
						cor = Color(0.32, 0.24, 0.16)
					for ang: float in [-2.6, -2.0, -1.35, -0.7, -0.15]:
						var ponta := Vector2(0.24, 0.34) + Vector2(cos(ang), sin(ang) * 0.7) * 0.17
						if _seg_dist(p, Vector2(0.24, 0.34), ponta) < 0.012:
							cor = Color(0.16, 0.42, 0.2)
				"familia":
					cor = Color(0.74, 0.62, 0.48).lerp(Color(0.62, 0.5, 0.38), v)
					if _retangulo(p, Vector2(0.82, 0.3), Vector2(0.13, 0.24)):
						cor = Color(0.75, 0.84, 0.88)
					if v > 0.82:
						cor = Color(0.5, 0.38, 0.26)
					var pessoas: Array = [
						[0.24, 0.42, Color(0.55, 0.4, 0.3), Color(0.25, 0.38, 0.58), Color(0.1, 0.08, 0.06)],
						[0.44, 0.36, Color(0.68, 0.5, 0.38), Color(0.72, 0.36, 0.3), Color(0.16, 0.1, 0.07)],
						[0.62, 0.5, Color(0.62, 0.46, 0.34), Color(0.32, 0.52, 0.36), Color(0.09, 0.07, 0.05)],
						[0.79, 0.4, Color(0.5, 0.37, 0.28), Color(0.78, 0.68, 0.48), Color(0.55, 0.53, 0.5)],
					]
					for pessoa: Array in pessoas:
						var cx: float = pessoa[0]
						var topo: float = pessoa[1]
						# Ombros/tronco, cabeca e cabelo (cap so no topo).
						if _elipse(p, Vector2(cx, topo + 0.34), Vector2(0.098, 0.21)) < 1.0 and v > topo + 0.13:
							cor = pessoa[3]
						if _elipse(p, Vector2(cx, topo), Vector2(0.062, 0.098)) < 1.0:
							cor = pessoa[2]
						if _elipse(p, Vector2(cx, topo - 0.032), Vector2(0.066, 0.08)) < 1.0 and v < topo - 0.01:
							cor = pessoa[4]
				"farol":
					cor = Color(0.16, 0.2, 0.42).lerp(Color(0.92, 0.55, 0.32), clampf(v / 0.62, 0.0, 1.0))
					if v > 0.68:
						cor = Color(0.12, 0.3, 0.42).lerp(Color(0.2, 0.42, 0.5), (v - 0.68) / 0.32)
					var estrela: float = fposmod(sin(float(x * 37 + y * 91)) * 43758.5, 1.0)
					if v < 0.4 and estrela > 0.997:
						cor = Color(0.95, 0.95, 0.9)
					# Feixe de luz pra direita.
					if u > 0.34 and absf(v - (0.3 + (u - 0.34) * 0.16)) < 0.02 + (u - 0.34) * 0.09:
						cor = cor.lerp(Color(1.0, 0.9, 0.6), 0.45)
					# Torre afunilada com faixas vermelhas/brancas.
					if v > 0.3 and v < 0.82:
						var meia: float = lerpf(0.035, 0.065, (v - 0.3) / 0.52)
						if absf(u - 0.3) < meia:
							cor = Color(0.85, 0.3, 0.24) if int(v * 9.0) % 2 == 0 else Color(0.93, 0.9, 0.84)
					if _retangulo(p, Vector2(0.3, 0.27), Vector2(0.045, 0.04)):
						cor = Color(1.0, 0.88, 0.5)
					if _elipse(p, Vector2(0.3, 0.86), Vector2(0.2, 0.09)) < 1.0:
						cor = Color(0.2, 0.18, 0.16)
				"campo":
					cor = Color(0.55, 0.75, 0.9).lerp(Color(0.88, 0.9, 0.78), clampf(v / 0.5, 0.0, 1.0))
					var morro1: float = 0.52 + sin(u * 5.0) * 0.05
					var morro2: float = 0.68 + sin(u * 4.0 + 2.0) * 0.045
					if v > morro2:
						cor = Color(0.34, 0.58, 0.28)
					elif v > morro1:
						cor = Color(0.45, 0.66, 0.34)
					if _elipse(p, Vector2(0.16, 0.2), Vector2(0.06, 0.08)) < 1.0:
						cor = Color(0.98, 0.86, 0.48)
					# Casinha com telhado e arvore.
					if _retangulo(p, Vector2(0.66, 0.72), Vector2(0.09, 0.09)):
						cor = Color(0.92, 0.86, 0.72)
					if v > 0.56 and v < 0.65 and absf(u - 0.66) < (0.65 - v) * 1.5:
						cor = Color(0.72, 0.34, 0.22)
					if _retangulo(p, Vector2(0.66, 0.76), Vector2(0.025, 0.05)):
						cor = Color(0.4, 0.28, 0.18)
					if _seg_dist(p, Vector2(0.3, 0.86), Vector2(0.3, 0.6)) < 0.014:
						cor = Color(0.36, 0.26, 0.17)
					for centro_copa: Vector2 in [Vector2(0.3, 0.5), Vector2(0.22, 0.58), Vector2(0.38, 0.58)]:
						if _elipse(p, centro_copa, Vector2(0.09, 0.12)) < 1.0:
							cor = Color(0.22, 0.5, 0.24)
				"retrato":
					cor = Color(0.24, 0.42, 0.46).lerp(Color(0.16, 0.3, 0.36), v)
					if _elipse(p, Vector2(0.5, 0.46), Vector2(0.2, 0.36)) < 1.0:
						cor = Color(0.2, 0.13, 0.09)  # cabelo comprido
					if _elipse(p, Vector2(0.5, 0.94), Vector2(0.3, 0.26)) < 1.0:
						cor = Color(0.62, 0.3, 0.34)  # vestido
					if _elipse(p, Vector2(0.5, 0.42), Vector2(0.125, 0.19)) < 1.0:
						cor = Color(0.72, 0.54, 0.42)  # rosto
					if _elipse(p, Vector2(0.5, 0.3), Vector2(0.14, 0.13)) < 1.0 and v < 0.36:
						cor = Color(0.2, 0.13, 0.09)
				_:  # poster
					cor = Color(0.1, 0.14, 0.3).lerp(Color(0.3, 0.2, 0.42), v)
					if _elipse(p, Vector2(0.5, 0.44), Vector2(0.24, 0.32)) < 1.0:
						cor = Color(0.95, 0.58, 0.26)
					var montanha: float = 0.78 - absf(u - 0.3) * 0.55
					var montanha2: float = 0.84 - absf(u - 0.72) * 0.6
					if v > minf(montanha, montanha2):
						cor = Color(0.12, 0.16, 0.26)
					if v > 0.9:
						cor = Color(0.85, 0.72, 0.3) if int(u * 12.0) % 2 == 0 else Color(0.6, 0.24, 0.24)
			var i: int = (y * largura + x) * 3
			dados[i] = int(clampf(cor.r, 0.0, 1.0) * 255.0)
			dados[i + 1] = int(clampf(cor.g, 0.0, 1.0) * 255.0)
			dados[i + 2] = int(clampf(cor.b, 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(largura, altura, false, Image.FORMAT_RGB8, dados)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache_texturas[chave] = tex
	return tex


## Material de imagem (quadro/foto/poster/tela): albedo + emissao leve
## da mesma imagem pra cena ler no escuro sem virar lampada.
static func material_imagem(tex: Texture2D, energia: float = 0.14, rugosidade: float = 0.55, so_emissao: bool = false) -> StandardMaterial3D:
	var chave: String = "imagem|%d|%.2f|%.2f|%s" % [tex.get_rid().get_id(), energia, rugosidade, so_emissao]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	if so_emissao:
		m.albedo_color = Color.BLACK
	m.roughness = rugosidade
	m.emission_enabled = true
	# MULTIPLY: o padrao ADD soma a cor branca por cima da imagem
	# (tela de TV branca, quadro lavado nas capturas).
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color.WHITE
	m.emission_texture = tex
	m.emission_energy_multiplier = energia
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_materiais[chave] = m
	_registrar("imagem", m, false)
	return m


static func material_quadro(tipo: String) -> StandardMaterial3D:
	return material_imagem(textura_quadro(tipo), 0.05, 0.5)


## Tela do noticiario desenhada: estudio, mapa e apresentador de terno
## (ombros, camisa, gravata, cabelo) — nao mais esfera-ovo. A tarja e
## os textos AO VIVO/manchete continuam em geometria por cima.
static func textura_tv() -> ImageTexture:
	var chave: String = "tela_tv"
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var largura: int = 256
	var altura: int = 160
	var dados := PackedByteArray()
	dados.resize(largura * altura * 3)
	for y: int in altura:
		var v: float = float(y) / float(altura)
		for x: int in largura:
			var u: float = float(x) / float(largura)
			var p := Vector2(u, v)
			# Estudio: gradiente azul + paineis verticais de luz.
			var cor: Color = Color(0.1, 0.2, 0.45).lerp(Color(0.2, 0.38, 0.68), 1.0 - v)
			if int(u * 14.0) % 3 == 0:
				cor = cor.lerp(Color(0.45, 0.65, 0.95), 0.35)
			if v > 0.84:
				cor = Color(0.08, 0.14, 0.32)
			# Painel do mapa a direita com massa de terra.
			if _retangulo(p, Vector2(0.76, 0.38), Vector2(0.19, 0.26)):
				cor = Color(0.16, 0.34, 0.55)
				for massa: Array in [[0.7, 0.3, 0.09, 0.13], [0.8, 0.42, 0.11, 0.15], [0.73, 0.52, 0.07, 0.09]]:
					if _elipse(p, Vector2(massa[0], massa[1]), Vector2(massa[2], massa[3])) < 1.0:
						cor = Color(0.35, 0.62, 0.38)
				if _elipse(p, Vector2(0.83, 0.47), Vector2(0.02, 0.03)) < 1.0:
					cor = Color(0.9, 0.3, 0.22)
			# Apresentador a esquerda: terno, camisa, gravata, rosto.
			var cx: float = 0.3
			if v > 0.52:
				var meia_ombro: float = lerpf(0.13, 0.21, clampf((v - 0.52) / 0.48, 0.0, 1.0))
				if absf(u - cx) < meia_ombro:
					cor = Color(0.1, 0.12, 0.22)
				if absf(u - cx) < lerpf(0.055, 0.015, clampf((v - 0.52) / 0.3, 0.0, 1.0)) and v < 0.84:
					cor = Color(0.92, 0.92, 0.9)
				if absf(u - cx) < 0.014 and v > 0.55 and v < 0.86:
					cor = Color(0.68, 0.16, 0.18)
			if _retangulo(p, Vector2(cx, 0.5), Vector2(0.028, 0.045)):
				cor = Color(0.66, 0.48, 0.36)
			for lado_orelha: float in [-1.0, 1.0]:
				if _elipse(p, Vector2(cx + lado_orelha * 0.062, 0.36), Vector2(0.014, 0.028)) < 1.0:
					cor = Color(0.72, 0.53, 0.4)
			if _elipse(p, Vector2(cx, 0.35), Vector2(0.062, 0.115)) < 1.0:
				cor = Color(0.78, 0.58, 0.44)
				# Sombra suave de um lado do rosto (volume sem grao).
				if u > cx + 0.03:
					cor = cor.darkened(0.12)
			if _elipse(p, Vector2(cx, 0.265), Vector2(0.066, 0.075)) < 1.0 and v < 0.315:
				cor = Color(0.14, 0.11, 0.09)
			for lado_olho: float in [-1.0, 1.0]:
				if _elipse(p, Vector2(cx + lado_olho * 0.026, 0.36), Vector2(0.008, 0.011)) < 1.0:
					cor = Color(0.12, 0.1, 0.09)
				if _seg_dist(p, Vector2(cx + lado_olho * 0.04, 0.335), Vector2(cx + lado_olho * 0.014, 0.33)) < 0.006:
					cor = Color(0.2, 0.15, 0.12)
			if _seg_dist(p, Vector2(cx - 0.02, 0.435), Vector2(cx + 0.02, 0.435)) < 0.006:
				cor = Color(0.55, 0.34, 0.28)
			# Pilula vermelha atras do texto AO VIVO (canto superior).
			if _retangulo(p, Vector2(0.145, 0.085), Vector2(0.115, 0.055)):
				cor = Color(0.78, 0.14, 0.12)
			var i: int = (y * largura + x) * 3
			dados[i] = int(clampf(cor.r, 0.0, 1.0) * 255.0)
			dados[i + 1] = int(clampf(cor.g, 0.0, 1.0) * 255.0)
			dados[i + 2] = int(clampf(cor.b, 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(largura, altura, false, Image.FORMAT_RGB8, dados)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache_texturas[chave] = tex
	return tex


static func material_tela_tv() -> StandardMaterial3D:
	return material_imagem(textura_tv(), 0.95, 0.35, true)


# ============================================================ FOLHAS (cards)
## Textura de aglomerado de folhas (alpha) p/ cards de copa profissional:
## ~240 elipses sobrepostas em tons de verde com sombra no miolo e luz na
## borda — a silhueta recortada do alpha-scissor substitui a "bola de
## massinha" das copas esféricas. 256² RGBA, gerada 1x e cacheada.
static func textura_folhas() -> ImageTexture:
	var chave: String = "folhas_alpha"
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var tamanho: int = 256
	var dados := PackedByteArray()
	dados.resize(tamanho * tamanho * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	# Folhas de tras pra frente: escuras e grandes primeiro, claras e
	# menores por cima (profundidade dentro do proprio card).
	for folha: int in 260:
		var t: float = float(folha) / 260.0
		var ang: float = rng.randf() * TAU
		var raio_c: float = pow(rng.randf(), 0.6) * 0.42
		var cx: float = 0.5 + cos(ang) * raio_c
		var cy: float = 0.5 + sin(ang) * raio_c * 0.92
		var rx: float = rng.randf_range(0.035, 0.085) * (1.15 - t * 0.4)
		var ry: float = rx * rng.randf_range(0.45, 0.7)
		var giro: float = rng.randf() * PI
		var cos_g: float = cos(giro)
		var sin_g: float = sin(giro)
		var luz: float = 0.72 + t * 0.85 + rng.randf_range(-0.1, 0.2)
		var seco: float = rng.randf() * 0.35
		var cr: float = clampf(lerpf(0.13, 0.42, seco) * luz, 0.0, 1.0)
		var cg: float = clampf(lerpf(0.3, 0.44, seco) * luz, 0.0, 1.0)
		var cb: float = clampf(lerpf(0.1, 0.16, seco) * luz, 0.0, 1.0)
		var x0: int = maxi(0, int((cx - rx * 1.4) * float(tamanho)))
		var x1: int = mini(tamanho - 1, int((cx + rx * 1.4) * float(tamanho)))
		var y0: int = maxi(0, int((cy - rx * 1.4) * float(tamanho)))
		var y1: int = mini(tamanho - 1, int((cy + rx * 1.4) * float(tamanho)))
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var dx: float = float(x) / float(tamanho) - cx
				var dy: float = float(y) / float(tamanho) - cy
				var lx: float = dx * cos_g + dy * sin_g
				var ly: float = -dx * sin_g + dy * cos_g
				var d: float = (lx * lx) / (rx * rx) + (ly * ly) / (ry * ry)
				if d < 1.0:
					var i: int = (y * tamanho + x) * 4
					var borda: float = 0.82 + 0.18 * (1.0 - d)
					dados[i] = int(cr * borda * 255.0)
					dados[i + 1] = int(cg * borda * 255.0)
					dados[i + 2] = int(cb * borda * 255.0)
					dados[i + 3] = 255
	var tex: ImageTexture = _textura_de_dados(dados, tamanho, Image.FORMAT_RGBA8)
	_cache_texturas[chave] = tex
	return tex


## Material dos cards de copa: vento por shader + alpha-scissor + cor de
## vertice (cada card com seu tom). altura_ref = y local onde o balanco
## satura (copa inteira balanca, tronco nao usa este material).
static func material_folhas(altura_ref: float = 2.0, forca: float = 0.045) -> ShaderMaterial:
	return material_vento("folhagem", Color.WHITE, forca, altura_ref, 1.0, 0.4,
		textura_folhas(), false)


## Textura de flores p/ cards de copa florida (ipe rosa/amarelo, ixora):
## cachos claros quase brancos — a cor vem do vertice (rosa, amarelo,
## vermelho), sem o verde da textura de folhas sujando a flor.
static func textura_flores() -> ImageTexture:
	var chave: String = "flores_alpha"
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var tamanho: int = 256
	var dados := PackedByteArray()
	dados.resize(tamanho * tamanho * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218
	for flor: int in 340:
		var t: float = float(flor) / 340.0
		var ang: float = rng.randf() * TAU
		var raio_c: float = pow(rng.randf(), 0.55) * 0.43
		var cx: float = 0.5 + cos(ang) * raio_c
		var cy: float = 0.5 + sin(ang) * raio_c * 0.92
		var rx: float = rng.randf_range(0.028, 0.062) * (1.15 - t * 0.35)
		var ry: float = rx * rng.randf_range(0.6, 0.9)
		var giro: float = rng.randf() * PI
		var cos_g: float = cos(giro)
		var sin_g: float = sin(giro)
		var luz: float = 0.62 + t * 0.5 + rng.randf_range(-0.08, 0.14)
		var x0: int = maxi(0, int((cx - rx * 1.4) * float(tamanho)))
		var x1: int = mini(tamanho - 1, int((cx + rx * 1.4) * float(tamanho)))
		var y0: int = maxi(0, int((cy - rx * 1.4) * float(tamanho)))
		var y1: int = mini(tamanho - 1, int((cy + rx * 1.4) * float(tamanho)))
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var dx: float = float(x) / float(tamanho) - cx
				var dy: float = float(y) / float(tamanho) - cy
				var lx: float = dx * cos_g + dy * sin_g
				var ly: float = -dx * sin_g + dy * cos_g
				var d: float = (lx * lx) / (rx * rx) + (ly * ly) / (ry * ry)
				if d < 1.0:
					var i: int = (y * tamanho + x) * 4
					var miolo: float = 0.75 + 0.25 * (1.0 - d)
					dados[i] = int(clampf(luz * miolo, 0.0, 1.0) * 255.0)
					dados[i + 1] = int(clampf(luz * miolo * 0.94, 0.0, 1.0) * 255.0)
					dados[i + 2] = int(clampf(luz * miolo * 0.9, 0.0, 1.0) * 255.0)
					dados[i + 3] = 255
	var tex: ImageTexture = _textura_de_dados(dados, tamanho, Image.FORMAT_RGBA8)
	_cache_texturas[chave] = tex
	return tex


## Material dos cards de copa florida (vento + alpha-scissor + cor de
## vertice tingindo a flor clara da textura).
static func material_flores(altura_ref: float = 2.0, forca: float = 0.04) -> ShaderMaterial:
	return material_vento("folhagem", Color.WHITE, forca, altura_ref, 1.0, 0.4,
		textura_flores(), false)
