extends Node
## Autoload "Config": opções persistidas (user://) + qualidade adaptativa.
## Qualidade: 0=Baixa, 1=Média, 2=Alta, 3=Automática (ajusta por FPS com
## histerese, tetos pensados pro iPhone 13, nunca crasha: só reduz escala
## de renderização 3D, MSAA, sombras, glow e partículas).
## A UI/legenda NUNCA é reduzida: scaling_3d só afeta o render 3D, o HUD
## (canvas) continua na resolução cheia em qualquer nível.

signal qualidade_mudou(nivel: int)

const CAMINHO: String = "user://configuracoes.cfg"

var sensibilidade: float = 0.005
var volume: float = 0.8
var dificuldade: int = 1  # 0 Fácil, 1 Normal, 2 Difícil
var qualidade: int = 3    # 0 Baixa, 1 Média, 2 Alta, 3 Automática

var _nivel_auto: int = 1
var _tempo_avaliacao: float = 0.0
var _tempo_estavel: float = 0.0
var _soma_fps: float = 0.0
var _amostras: int = 0


func _ready() -> void:
	carregar()
	aplicar_volume()
	# Aplica a qualidade depois que a primeira cena existir.
	call_deferred("aplicar_qualidade")


func carregar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CAMINHO) == OK:
		sensibilidade = clampf(float(cfg.get_value("opcoes", "sensibilidade", sensibilidade)), 0.001, 0.02)
		volume = clampf(float(cfg.get_value("opcoes", "volume", volume)), 0.0, 1.0)
		dificuldade = clampi(int(cfg.get_value("opcoes", "dificuldade", dificuldade)), 0, 2)
		qualidade = clampi(int(cfg.get_value("opcoes", "qualidade", qualidade)), 0, 3)


func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("opcoes", "sensibilidade", sensibilidade)
	cfg.set_value("opcoes", "volume", volume)
	cfg.set_value("opcoes", "dificuldade", dificuldade)
	cfg.set_value("opcoes", "qualidade", qualidade)
	cfg.save(CAMINHO)


func aplicar_volume() -> void:
	var db: float = -60.0
	if volume > 0.01:
		db = linear_to_db(volume)
	AudioServer.set_bus_volume_db(0, db)


func _nivel_efetivo() -> int:
	if qualidade == 3:
		return _nivel_auto
	return qualidade


## Nível realmente em uso (0 Baixa, 1 Média, 2 Alta) — resolve a Automática.
func nivel_atual() -> int:
	return _nivel_efetivo()


func aplicar_qualidade() -> void:
	var nivel: int = _nivel_efetivo()
	var raiz: Viewport = get_tree().root
	match nivel:
		0:  # Baixa: protege FPS/calor, mantém leitura da cena
			raiz.scaling_3d_scale = 0.65
			raiz.msaa_3d = Viewport.MSAA_DISABLED
		1:  # Média
			raiz.scaling_3d_scale = 0.85
			raiz.msaa_3d = Viewport.MSAA_2X
		_:  # Alta (teto seguro pro iPhone 13)
			raiz.scaling_3d_scale = 1.0
			raiz.msaa_3d = Viewport.MSAA_2X
	for no: Node in get_tree().get_nodes_in_group("sol"):
		var luz := no as DirectionalLight3D
		if luz != null:
			luz.shadow_enabled = nivel > 0
			# Sombra direcional é o custo fixo maior no mobile: distância
			# menor na Média mantém o miolo da rua sombreado sem pagar o
			# mapa inteiro do bairro.
			luz.directional_shadow_max_distance = [40.0, 55.0, 70.0][nivel]
	# Glow (bloom) é passe de tela cheia: fora na Baixa, dentro no resto.
	# O WorldEnvironment do mundo entra no grupo "ambiente".
	for no: Node in get_tree().get_nodes_in_group("ambiente"):
		var we := no as WorldEnvironment
		if we != null and we.environment != null:
			we.environment.glow_enabled = nivel > 0
	for no: Node in get_tree().get_nodes_in_group("particulas"):
		var p := no as GPUParticles3D
		if p != null:
			p.amount_ratio = [0.35, 0.7, 1.0][nivel]
	# Vegetação densa (MultiMesh): reduz instâncias visíveis na Baixa/Média
	# sem recriar geometria. Decorativo distante some só na Baixa.
	for no: Node in get_tree().get_nodes_in_group("vegetacao_densa"):
		var mmi := no as MultiMeshInstance3D
		if mmi != null and mmi.multimesh != null:
			var total: int = mmi.multimesh.instance_count
			var fracao: float = [0.35, 0.7, 1.0][nivel]
			mmi.multimesh.visible_instance_count = int(float(total) * fracao)
	for no: Node in get_tree().get_nodes_in_group("decor_distante"):
		var n3 := no as Node3D
		if n3 != null:
			n3.visible = nivel > 0
	qualidade_mudou.emit(nivel)


func _process(delta: float) -> void:
	if qualidade != 3:
		return
	# Automática: avalia a cada 2s; desce rápido se cair, sobe devagar
	# (histerese) pra não oscilar.
	_soma_fps += float(Engine.get_frames_per_second())
	_amostras += 1
	_tempo_avaliacao += delta
	if _tempo_avaliacao < 2.0:
		return
	var fps_medio: float = _soma_fps / float(maxi(_amostras, 1))
	_soma_fps = 0.0
	_amostras = 0
	_tempo_avaliacao = 0.0
	# Desce rápido (protege FPS/calor), sobe só com folga sustentada:
	# no iPhone 13 subir cedo demais esquenta e o nível fica ioiô.
	if fps_medio < 27.0 and _nivel_auto > 0:
		_nivel_auto -= 1
		_tempo_estavel = 0.0
		aplicar_qualidade()
	elif fps_medio > 57.0 and _nivel_auto < 2:
		_tempo_estavel += 2.0
		if _tempo_estavel >= 10.0:
			_nivel_auto += 1
			_tempo_estavel = 0.0
			aplicar_qualidade()
	else:
		_tempo_estavel = 0.0
