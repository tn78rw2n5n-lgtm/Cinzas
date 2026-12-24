extends Node3D
## Câmera terceira pessoa PRÓXIMA: enquadramento do quadril pra cima, atrás
## das costas, um pouco acima dos ombros, SEM zoom manual. Arraste na metade
## direita da tela (ou botão direito do mouse).
## Enquadramento aprovado e INTOCADO: âncora 1,55m, braço 2,15m, FOV 46.
## O que mudou é só a colisão: o SpringArm3D varre uma ESFERA (não um raio
## fino), então a câmera não atravessa parede/canto/móvel nem entra no
## cenário pela quina; encurta rápido pra não clipar e RECUPERA suave
## (sem estalo) quando o caminho abre.
##
## Robustez (print do usuário: câmera dentro da geometria da vala):
## 1) teleporte/corte de cena: a âncora NÃO desliza (lerp) através do
##    cenário — distância grande da âncora pro alvo = snap imediato;
## 2) impacto grande (girar rápido contra a parede): encurta no mesmo
##    frame, sem os ~0,27m/frame de clip do move_toward antigo;
## 3) varredura final da esfera da âncora até a posição calculada:
##    mesmo com âncora atrasada/pitch extremo, a câmera nunca é
##    posicionada dentro de geometria. Em espaço livre nada muda:
##    mesmo braço, mesma altura, mesmo FOV.

const Otimizacao := preload("res://scripts/otimizacao.gd")
const COMPRIMENTO_BRACO: float = 2.15
const RAIO_ESFERA: float = 0.24  # volume da câmera na varredura
const COMPRIMENTO_MINIMO: float = 0.2
const SNAP_ANCORA: float = 1.2  # acima disto é teleporte/corte, não andar
const IMPACTO_IMEDIATO: float = 0.35  # encurtar mais que isto = já, sem clip
# Arraste (Frente AN, medido): o giro ia direto pro yaw — um evento
# coalescido de 300px girava 1,8 rad (103°) num frame só, e jitter de
# 1px passava inteiro. Agora o arraste move um ALVO e o yaw/pitch
# perseguem com amortecimento exponencial (tau~55ms): o total do
# arraste é o mesmo (sensibilidade das opções intacta), só espalha
# por ~0,15s; sem arraste, converge e para (zero drift). Micro-giro
# intencional não é comido por zona morta — é só filtrado.
const TAXA_ARRASTE: float = 18.0
# Tremor de sintomas (Frente AN): rotação visual mínima na câmera,
# lida de alvo.tremor_atual (player). No máximo (1,0): yaw 0,0032 rad
# (~0,18°), pitch 0,0024, roll 0,0016, senos lentos dessincronizados
# — mão tremendo, nunca enjoativo. Zero no padrão = rotação zero.
# É só rotação da câmera: posição/braço/colisão não mudam.
const TREMOR_YAW_MAX: float = 0.0032
const TREMOR_PITCH_MAX: float = 0.0024
const TREMOR_ROLL_MAX: float = 0.0016

var altura_ancora: float = 1.55
var alvo: Node3D  # Marley

var _yaw: float = 0.0
var _pitch: float = -0.14
var _yaw_alvo: float = 0.0
var _pitch_alvo: float = -0.14
var _tempo_tremor: float = 0.0
# Enquadramento cinematografico (dialogo/cutscene na casa): desloca
# a camera pro lado (regra dos tercos, sujeito fora do centro) com
# respiracao lenta de +-1,2 cm. Entra/sai suave; desligado = posicao
# aprovada exata. Reduzir tremor (Config) zera a respiracao.
var _cine_ativo: bool = false
var _cine_lado: float = 1.0
var _cine_lado_atual: float = 1.0  # desliza pro alvo (onda 3)
var _cine_peso: float = 0.0
var _tempo_cine: float = 0.0
const CINE_DESLOCAMENTO: float = 0.28
const CINE_RESPIRACAO: float = 0.012
# Teto do comodo (casa): Y de mundo que a camera nao pode passar.
# -INF = sem teto (rua). Quem monta a cena informa por comodo.
var _teto_y: float = -INF
var _piso_y: float = INF  # chao do comodo/garagem (camera nao entra)
var _encurtamentos: int = 0
var _tam_viewport_cache: Vector2 = Vector2.ZERO
var _vp_check_t: float = 0.0  # throttle do rect (onda 7)
var escritas_camera: int = 0  # QA perf: transforms escritos
var escritas_foco_inspecao: int = 0  # QA perf onda 9
var escritas_foco_suave: int = 0  # QA perf onda 10
var escritas_postura: int = 0  # QA perf onda 10
var escritas_janela: int = 0  # QA perf onda 11
var escritas_limites_pitch: int = 0  # QA perf onda 11
var escritas_cine: int = 0  # QA perf onda 12
var escritas_limites_comodo: int = 0  # QA perf onda 12
var escritas_inspecao_cam: int = 0  # QA perf onda 13
var escritas_inspecao_tamanho: int = 0  # QA perf onda 13
var escritas_alvo_cam: int = 0  # QA perf onda 14
var escritas_teto_cam: int = 0  # QA perf onda 14
var escritas_piso_cam: int = 0  # QA perf onda 14
var escritas_andar_cam: int = 0  # QA perf onda 15
var escritas_yaw_cam: int = 0  # QA perf onda 16
var _insp_raio_visto: float = -1.0
var _nivel_far_cache: int = -1  # far so escreve na troca
# Micro-cutscene de inspecao (foto/violao/papagaio/quadros): peso
# 0..1 com ease, foco em mundo, distancia e giro orbital. So
# apresentacao: nao trava gameplay, nao muda ancora/yaw aprovados;
# desligar devolve suave a camera de sempre. A varredura final
# continua valendo (nao atravessa parede/objeto ao aproximar).
var _insp_ativo: bool = false
var _insp_peso: float = 0.0
var _insp_foco: Vector3 = Vector3.ZERO
var _insp_distancia: float = 0.55
var _insp_giro: float = 0.0
const TETO_FOLGA: float = 0.25
var _alvo_tem_tremor: bool = false
var _alvo_conhecido: Node3D
var _arrastando_mouse: bool = false
var _braco: SpringArm3D
var _camera: Camera3D
var _comprimento: float = COMPRIMENTO_BRACO  # comprimento suavizado atual
var _esfera: SphereShape3D
var _params_varredura: PhysicsShapeQueryParameters3D
var _excluido_varredura: RID
## Contadores pra QA: varreduras de esfera feitas x evitadas em
## espaco livre assentado (cast_motion e o custo fixo do rig).
var varreduras_feitas: int = 0
var varreduras_evitadas: int = 0
# Onda 19: escritas de transform assentadas evitadas
# (rotação/posição iguais não reescrevem o nó).
var escritas_evitadas19: int = 0
# Onda 20: ancora assentada nao reescreve global_position.
var escritas_evitadas20: int = 0
# Onda 21: lead assentado em zero nao paga lerp/length.
var escritas_evitadas21: int = 0
# Onda 22: altura/cine-lado/foco-suave assentados nao
# pagam move_toward por frame parado.
var escritas_evitadas22: int = 0
var escritas_evitadas23: int = 0
var escritas_evitadas24: int = 0
var escritas_evitadas25: int = 0
var escritas_evitadas26: int = 0
var escritas_evitadas27: int = 0
var escritas_evitadas28: int = 0
var escritas_evitadas29: int = 0
var escritas_evitadas30: int = 0
var escritas_evitadas31: int = 0
var escritas_evitadas32: int = 0
var escritas_evitadas33: int = 0
var escritas_evitadas34: int = 0
var escritas_evitadas35: int = 0
# Onda 27: pitch_min/max do teto/piso por entradas
# exatas (sobra/falta + comprimento) — parado dentro
# de casa nao paga asin/clampf/maxf por frame.
var _pitch_min_sobra: float = INF
var _pitch_min_comp: float = -1.0
var _pitch_min_cache: float = 0.0
var _pitch_max_falta: float = INF
var _pitch_max_comp: float = -1.0
var _pitch_max_cache: float = 0.0
# Onda 26: caches do near (por comprimento exato) e do
# FOV base (por tamanho de viewport) — assentados, nao
# pagam smoothstep nem atan/tan por frame.
var _near_comp_cache: float = -1.0
var _near_cache: float = 0.08
var _fov_tam_cache: Vector2 = Vector2.ZERO
var _fov_base_cache: float = 46.0
# Onda 4: ultima varredura livre (de/para) — pose parada de
# dialogo/cutscene nao paga cast_motion todo frame de novo.
var _varredura_livre_de: Vector3 = Vector3.INF
var _varredura_livre_para: Vector3 = Vector3.INF
var _tempo_rig: float = 0.0
var _varredura_livre_t: float = -10.0
# Onda 500 (426-437): andar/escada, janela do cafe, inspecao
# vertical/tamanho, pitch por contexto, postura, lead, near continuo,
# anti-bombeamento do braco, multitouch, arraste fino e foco suave.
var _limite_teto_alvo: float = -INF
var _limite_piso_alvo: float = INF
var _transicao_andar: bool = false
var _janela_ativo: bool = false
var _janela_peso: float = 0.0
var _janela_foco: Vector3 = Vector3.ZERO
var _janela_lado: float = 1.0
var _insp_pitch: float = 0.12
var _pitch_min_ctx: float = -0.85
var _pitch_max_ctx: float = 0.65
var _altura_alvo: float = 1.55
var _pos_alvo_anterior: Vector3 = Vector3.INF
var _lead: Vector3 = Vector3.ZERO
var _segura_braco_s: float = 0.0
var _toque_camera_id: int = -1
var _foco_suave: Vector3 = Vector3.ZERO
var _foco_suave_peso: float = 0.0
var _foco_suave_max: float = 0.0
# Transicao cutscene->gameplay (Frente C 24h): a camera do rig nasce
# EXATAMENTE na pose da camera dirigida (posicao/basis/FOV) e desliza
# pra pose aprovada em ~1,1s smootherstep — sem corte seco na saida
# da cutscene nem salto de enquadramento. So apresentacao: ancora,
# yaw/pitch e braco aprovados nao mudam; no fim o peso e 1 exato e
# nada resta da transicao. definir_yaw (teleporte/restore) cancela.
var _trans_ativa: bool = false
var _trans_t: float = 1.0
var _trans_dur: float = 1.1
var _trans_de_pos: Vector3 = Vector3.ZERO
var _trans_de_basis: Basis = Basis.IDENTITY
var _trans_de_fov: float = 46.0
# Foco da inspecao persegue o objeto (pegar levanta a peca): alvo
# novo desliza, nao teleporta o olhar no meio da micro-cutscene.
var _insp_foco_alvo: Vector3 = Vector3.ZERO
var _tempo_respiro_cam: float = 0.0


func montar() -> void:
	if _braco != null:
		return  # remontar duplicava braco/camera e vazava nos
	_braco = SpringArm3D.new()
	_braco.spring_length = COMPRIMENTO_BRACO
	_esfera = SphereShape3D.new()
	_esfera.radius = RAIO_ESFERA
	_braco.shape = _esfera
	# Com shape, quem segura a distância da parede é o raio da esfera
	# (medido no Godot 4.3: margin não soma além da esfera); margin fica
	# como folga extra caso a varredura caia pra raio.
	_braco.margin = 0.1
	_braco.collision_mask = 1  # cenário (StaticBody3D do mundo)
	add_child(_braco)
	# A câmera NÃO é filha do braço: o braço só mede (get_hit_length) e
	# quem posiciona é o _process, suavizando o comprimento. Filha do
	# braço, ela estalava de volta ao sair de perto da parede.
	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.near = 0.08
	_camera.far = 220.0
	_camera.position = Vector3(0.0, 0.0, _comprimento)
	add_child(_camera)
	if alvo != null:
		if alvo is CollisionObject3D:
			_braco.add_excluded_object((alvo as CollisionObject3D).get_rid())
		_yaw = alvo.rotation.y + PI
		global_position = alvo.global_position + Vector3.UP * altura_ancora
	_yaw_alvo = _yaw
	_pitch_alvo = _pitch
	rotation = Vector3(_pitch, _yaw, 0.0)


## Corte/teleporte/transicao cutscene->gameplay: snap do yaw atual
## E do alvo (sem giro residual), do pitch (sem deriva do arraste
## feito durante a cutscene), da ancora no alvo (sem deslizar
## atraves da parede do comodo quando o corte e curto, < 1,2 m) e
## do comprimento (recomeca no braco cheio e a colisao encurta no
## primeiro frame se precisar — nunca nasce dentro da geometria
## porque a varredura final roda antes de desenhar).
func definir_yaw(yaw: float) -> void:
	# Perf (onda 16): snap assentado (mesmo yaw, sem transicao
	# nem lead, rig ja na ancora do alvo) nao reescreve
	# transform/rotacao — diretor reaplica no corte repetido.
	# Onda 34: yaw exato assentado (corte repetido com o
	# mesmo valor) nao paga os 3 is_equal_approx.
	if escritas_yaw_cam > 0 and yaw == _yaw \
			and yaw == _yaw_alvo and rotation.y == yaw:
		if not _trans_ativa and _lead == Vector3.ZERO \
				and alvo != null and is_instance_valid(alvo) \
				and _braco != null \
				and global_position.distance_squared_to(
					alvo.global_position
					+ Vector3.UP * altura_ancora) < 0.0001:
			escritas_evitadas34 += 1
			return
	if escritas_yaw_cam > 0 and is_equal_approx(yaw, _yaw) \
			and is_equal_approx(yaw, _yaw_alvo) \
			and not _trans_ativa and _lead == Vector3.ZERO \
			and alvo != null and is_instance_valid(alvo) \
			and _braco != null \
			and global_position.distance_squared_to(
				alvo.global_position
				+ Vector3.UP * altura_ancora) < 0.0001 \
			and is_equal_approx(rotation.y, yaw):
		return
	escritas_yaw_cam += 1
	_yaw = yaw
	_yaw_alvo = yaw
	_pitch_alvo = _pitch
	_arrastando_mouse = false
	_lead = Vector3.ZERO  # teleporte nao herda lead de corrida
	_pos_alvo_anterior = Vector3.INF
	_trans_ativa = false  # teleporte/restore: sem deslize herdado
	_trans_t = 1.0
	if alvo != null and is_instance_valid(alvo) and _braco != null:
		global_position = alvo.global_position \
			+ Vector3.UP * altura_ancora
		_comprimento = COMPRIMENTO_BRACO
		rotation = Vector3(_pitch, _yaw, 0.0)


## Liga/desliga o enquadramento cinematografico. `lado` -1/+1 escolhe
## de que lado o sujeito fica fora do centro. Integracao: diretor de
## cutscene/dialogo chama (true, lado) ao entrar e (false) ao sair.
func definir_enquadramento_cinematografico(ativo: bool,
		lado: float = 1.0) -> void:
	# Perf (onda 12): enquadramento assentado (mesmo
	# ativo/lado, diretor chama por fala) nao reescreve.
	var novo_lado_cine: float = -1.0 if lado < 0.0 else 1.0
	# Onda 34: lado exato (+-1) nao paga is_equal_approx.
	if ativo == _cine_ativo and escritas_cine > 0 \
			and (novo_lado_cine == _cine_lado
				or is_equal_approx(novo_lado_cine,
					_cine_lado)):
		if novo_lado_cine == _cine_lado:
			escritas_evitadas34 += 1
		return
	escritas_cine += 1
	_cine_ativo = ativo
	_cine_lado = novo_lado_cine


func peso_cinematografico() -> float:
	return _cine_peso


## Informa o teto do comodo atual (Y de mundo); INF/-INF limpa.
## Com teto baixo o pitch que levantaria a camera pra dentro do
## forro e limitado e a posicao final nunca passa de teto-folga.
func definir_teto(y_mundo: float) -> void:
	# Perf (onda 14): teto assentado nao reescreve
	# (diretor chama por comodo/cena).
	var novo_teto: float = y_mundo if is_finite(y_mundo) else -INF
	if novo_teto == _teto_y and escritas_teto_cam > 0:
		return
	escritas_teto_cam += 1
	_teto_y = novo_teto


## Piso do comodo (Y de mundo); INF limpa. Simetrico ao teto:
## pitch que abaixaria a camera pra dentro do chao/escombro e
## limitado e a posicao final nunca desce de piso+folga. Vale
## garagem/quintal/vala, onde o chao sobe em relacao a ancora.
func definir_piso(y_mundo: float) -> void:
	# Perf (onda 14): piso assentado nao reescreve.
	var novo_piso: float = y_mundo if is_finite(y_mundo) else INF
	if novo_piso == _piso_y and escritas_piso_cam > 0:
		return
	escritas_piso_cam += 1
	_piso_y = novo_piso


## Limites do comodo atual de uma vez (casa maior: quarto baixo,
## garagem com teto proprio, quintal sem teto). INF/-INF = livre.
## Integracao: diretor/encenacao chama ao trocar de comodo.
func definir_limites_comodo(teto_y: float, piso_y: float) -> void:
	# Perf (onda 12): limites assentados nao reescrevem
	# teto/piso (diretor chama a cada troca de cena);
	# com transicao de andar em curso, o instantaneo
	# continua mandando como antes.
	var teto_novo_c: float = teto_y if is_finite(teto_y) else -INF
	var piso_novo_c: float = piso_y if is_finite(piso_y) else INF
	if not _transicao_andar and escritas_limites_comodo > 0 \
			and teto_novo_c == _teto_y \
			and piso_novo_c == _piso_y:
		return
	escritas_limites_comodo += 1
	_transicao_andar = false
	definir_teto(teto_y)
	definir_piso(piso_y)


## Troca de alvo limpa: exclui o corpo novo da varredura (e tira o
## velho), snap da ancora (sem deslizar pela parede) e braco cheio
## (a colisao encurta no 1o frame). Atribuir `alvo` direto continua
## valendo pro montar inicial.
func definir_alvo(novo: Node3D) -> void:
	# Perf (onda 14): alvo assentado nao re-exclui o
	# corpo da varredura nem limpa o conhecido
	# (diretor chama por cena; so a troca escreve).
	if novo == alvo and escritas_alvo_cam > 0:
		return
	escritas_alvo_cam += 1
	if _braco != null and alvo is CollisionObject3D \
			and alvo != novo:
		_braco.remove_excluded_object(
			(alvo as CollisionObject3D).get_rid())
	alvo = novo
	_alvo_conhecido = null
	if _braco != null and alvo is CollisionObject3D:
		_braco.add_excluded_object(
			(alvo as CollisionObject3D).get_rid())
	if alvo != null and is_instance_valid(alvo):
		global_position = alvo.global_position \
			+ Vector3.UP * altura_ancora
		_comprimento = COMPRIMENTO_BRACO


## FOV vertical p/ manter o campo horizontal aprovado (46 em
## 16:9) em telas mais estreitas (expand/janela): aspecto menor
## sobe o FOV ate 54; mais largo mantem 46 (sem distorcer).
static func fov_para_aspecto(aspecto: float) -> float:
	if aspecto <= 0.1 or aspecto >= 16.0 / 9.0:
		return 46.0
	var horiz: float = 2.0 * atan(tan(deg_to_rad(23.0)) * (16.0 / 9.0))
	return clampf(rad_to_deg(2.0 * atan(tan(horiz * 0.5) / aspecto)),
		46.0, 54.0)


## Liga/desliga a inspecao de objeto. Integracao (gameplay/
## encenacao): ao interagir com foto/violao/papagaio/quadro,
## definir_inspecao(true, posicao_global_do_objeto, 0.55) +
## hud.definir_inspecao("Foto da familia") + Visual.luz_destaque;
## devolver/pular = definir_inspecao(false) + hud.definir_inspecao("").
## Girar: hud sinal inspecao_girar -> girar_inspecao(0.6).
func definir_inspecao(ativo: bool, foco_global: Vector3 = Vector3.ZERO,
		distancia: float = 0.55) -> void:
	# Perf (onda 13): inspecao assentada (mesmo ativo/
	# foco/distancia, giro/pitch ja no padrao) nao
	# reescreve o alvo; objeto novo ou giro em curso
	# continua resetando como antes.
	# Onda 35: inspecao exata assentada nao paga os
	# 3 is_equal_approx do repetido.
	if ativo == _insp_ativo and escritas_inspecao_cam > 0 \
			and (not ativo or (foco_global == _insp_foco_alvo
				and clampf(distancia, 0.3, 1.2) == _insp_distancia
				and _insp_giro == 0.0
				and _insp_pitch == 0.12)):
		escritas_evitadas35 += 1
		return
	if ativo == _insp_ativo and escritas_inspecao_cam > 0 \
			and (not ativo or (foco_global == _insp_foco_alvo
				and is_equal_approx(
					clampf(distancia, 0.3, 1.2), _insp_distancia)
				and is_equal_approx(_insp_giro, 0.0)
				and is_equal_approx(_insp_pitch, 0.12))):
		return
	escritas_inspecao_cam += 1
	_insp_ativo = ativo
	if ativo:
		_insp_foco = foco_global
		_insp_foco_alvo = foco_global
		_insp_distancia = clampf(distancia, 0.3, 1.2)
		_insp_giro = 0.0
		_insp_pitch = 0.12


## Objeto inspecionado mudou de lugar (pegar/devolver): o foco
## desliza atras dele em vez de estalar o olhar.
func atualizar_foco_inspecao(foco_global: Vector3) -> void:
	# Perf (onda 9): foco assentado (peca parada na mao)
	# nao reescreve o alvo todo frame.
	if _insp_ativo and foco_global != _insp_foco_alvo:
		_insp_foco_alvo = foco_global
		escritas_foco_inspecao += 1


## Entrada suave cutscene->gameplay: captura a pose da camera
## dirigida e mistura pra pose aprovada. Chamar DEPOIS de
## definir_yaw e de tornar a camera do rig a atual.
var escritas_transicao_cam: int = 0  # QA perf onda 17
func transicao_de_pose(pos_global: Vector3, basis_global: Basis,
		fov: float, duracao: float = 1.1) -> void:
	# Perf (onda 17): mesma pose de origem com a transicao
	# ja em curso nao rearma o relogio (diretor reaplicava
	# no corte e a entrada recomecava do zero).
	if _trans_ativa and pos_global == _trans_de_pos \
			and basis_global.orthonormalized() == _trans_de_basis \
			and is_equal_approx(clampf(fov, 30.0, 70.0),
				_trans_de_fov) \
			and is_equal_approx(clampf(duracao, 0.2, 3.0),
				_trans_dur):
		return
	escritas_transicao_cam += 1
	_trans_de_pos = pos_global
	_trans_de_basis = basis_global.orthonormalized()
	_trans_de_fov = clampf(fov, 30.0, 70.0)
	_trans_dur = clampf(duracao, 0.2, 3.0)
	_trans_t = 0.0
	_trans_ativa = true


func cancelar_transicao() -> void:
	# Perf (onda 17): cancelar ja cancelado nao conta.
	if not _trans_ativa and is_equal_approx(_trans_t, 1.0) \
			and escritas_transicao_cam > 0:
		return
	escritas_transicao_cam += 1
	_trans_ativa = false
	_trans_t = 1.0


## 0 = ainda na pose da cutscene, 1 = pose aprovada exata (QA).
func peso_transicao() -> float:
	return _trans_t if _trans_ativa else 1.0


func girar_inspecao(delta_yaw: float) -> void:
	if _insp_ativo:
		_insp_giro = wrapf(_insp_giro + delta_yaw, -PI, PI)


func peso_inspecao() -> float:
	return _insp_peso


## Diagnostico p/ QA/debug (sem efeito colateral).
func estado_camera() -> Dictionary:
	return {"comprimento": _comprimento, "yaw": _yaw,
		"pitch": _pitch, "teto_y": _teto_y, "piso_y": _piso_y,
		"cine_peso": _cine_peso, "encurtamentos": _encurtamentos,
		"varreduras_feitas": varreduras_feitas,
		"varreduras_evitadas": varreduras_evitadas,
		"near": _camera.near if _camera != null else 0.0,
		"far": _camera.far if _camera != null else 0.0,
		"fov": _camera.fov if _camera != null else 0.0,
		"inspecao_peso": _insp_peso, "janela_peso": _janela_peso,
		"transicao_peso": peso_transicao(),
		"insp_foco": _insp_foco, "insp_distancia": _insp_distancia,
		"altura_ancora": altura_ancora, "lead": _lead,
		"foco_suave_peso": _foco_suave_peso}


## 426: troca de andar/escada da casa de 2 andares: teto/piso
## deslizam em ~0,6s em vez de estalar na soleira da escada (o
## limite instantaneo antigo cortava o pitch de uma vez ao cruzar
## o patamar). definir_limites_comodo continua instantaneo.
func definir_andar(teto_y: float, piso_y: float) -> void:
	var teto_novo: float = teto_y if is_finite(teto_y) else -INF
	var piso_novo: float = piso_y if is_finite(piso_y) else INF
	# Perf (onda 9): mesmo andar de novo nao rearma a
	# transicao de limites (exploracao chama por scan).
	if teto_novo == _limite_teto_alvo \
			and piso_novo == _limite_piso_alvo \
			and escritas_andar_cam > 0:
		return
	escritas_andar_cam += 1
	_limite_teto_alvo = teto_novo
	_limite_piso_alvo = piso_novo
	_transicao_andar = true


## 427: enquadramento da janela do cafe (2o andar, pos-janta):
## camera recua pro lado/altura de quem observa a Farolandia de
## cima, olhar mistura pro foco distante (farol/rua) e o braco
## aprovado nao muda (sem zoom manual). Desligar devolve exato.
func definir_janela(ativo: bool, foco_global: Vector3 = Vector3.ZERO,
		lado: float = 1.0) -> void:
	# Perf (onda 11): janela assentada (mesmo foco/lado,
	# diretor chama por fase) nao reescreve o alvo.
	var novo_lado: float = -1.0 if lado < 0.0 else 1.0
	# Onda 35: lado exato (+-1) idem, sem approx.
	if ativo == _janela_ativo and escritas_janela > 0 \
			and (not ativo or (foco_global == _janela_foco \
				and novo_lado == _janela_lado)):
		escritas_evitadas35 += 1
		return
	if ativo == _janela_ativo and escritas_janela > 0 \
			and (not ativo or (foco_global == _janela_foco \
				and is_equal_approx(novo_lado, _janela_lado))):
		return
	escritas_janela += 1
	_janela_ativo = ativo
	if ativo:
		_janela_foco = foco_global
		_janela_lado = novo_lado


func peso_janela() -> float:
	return _janela_peso


## 428: inspecao tambem inclina (ver o verso da foto / tampo do
## violao / topo da gaiola): pitch orbital limitado, sem virar.
func girar_inspecao_vertical(delta_pitch: float) -> void:
	if _insp_ativo:
		_insp_pitch = clampf(_insp_pitch + delta_pitch, -0.55, 0.75)


## 429: distancia de inspecao pelo TAMANHO do objeto: foto pequena
## chega perto (0,38m), violao/papagaio recuam (ate 1,05m) sem
## cortar a peca no quadro. Raio em metros do objeto.
func definir_inspecao_tamanho(raio_objeto_m: float) -> float:
	# Perf (onda 13): tamanho assentado (mesmo raio,
	# diretor chama por objeto) nao reescreve a
	# distancia de inspecao.
	# Onda 35: raio exato repetido idem, sem approx.
	if raio_objeto_m == _insp_raio_visto \
			and escritas_inspecao_tamanho > 0:
		escritas_evitadas35 += 1
		return _insp_distancia
	if is_equal_approx(raio_objeto_m, _insp_raio_visto) \
			and escritas_inspecao_tamanho > 0:
		return _insp_distancia
	_insp_raio_visto = raio_objeto_m
	escritas_inspecao_tamanho += 1
	_insp_distancia = clampf(0.34 + maxf(raio_objeto_m, 0.0) * 2.4,
		0.36, 1.05)
	return _insp_distancia


## 430: limites de pitch por contexto (escada: olhar degrau sem
## enfiar a camera no teto; janela: nao olhar pro chao). Padrao =
## faixa aprovada de sempre; (INF,-INF) restaura.
func definir_limites_pitch(minimo: float, maximo: float) -> void:
	var novo_min: float = -0.85
	var novo_max: float = 0.65
	if is_finite(minimo) and is_finite(maximo):
		novo_min = clampf(minf(minimo, maximo), -0.85, 0.65)
		novo_max = clampf(maxf(minimo, maximo), -0.85, 0.65)
	# Perf (onda 11): limites assentados nao reescrevem
	# nem reclampam o alvo (exploracao chama por andar).
	# Onda 35: limites exatos repetidos idem.
	if novo_min == _pitch_min_ctx \
			and novo_max == _pitch_max_ctx \
			and escritas_limites_pitch > 0:
		escritas_evitadas35 += 1
		return
	if is_equal_approx(novo_min, _pitch_min_ctx) \
			and is_equal_approx(novo_max, _pitch_max_ctx) \
			and escritas_limites_pitch > 0:
		return
	escritas_limites_pitch += 1
	_pitch_min_ctx = novo_min
	_pitch_max_ctx = novo_max
	_pitch_alvo = clampf(_pitch_alvo, _pitch_min_ctx, _pitch_max_ctx)


## 431: altura da ancora por postura (sofa/mesa sentado, agachado
## examinando, em pe aprovado 1,55): desliza, nao teleporta.
func definir_postura(postura: String) -> float:
	var nova_altura: float = 1.55
	match postura:
		"sentado":
			nova_altura = 1.08
		"agachado":
			nova_altura = 1.24
	# Perf (onda 10): postura assentada nao reescreve
	# a altura alvo (diretor chama por cena/frame).
	# Onda 35: altura exata assentada nao paga approx.
	if nova_altura == _altura_alvo \
			and escritas_postura > 0:
		escritas_evitadas35 += 1
		return _altura_alvo
	if not is_equal_approx(nova_altura, _altura_alvo):
		_altura_alvo = nova_altura
		escritas_postura += 1
	return _altura_alvo


## 433: near CONTINUO pelo comprimento do braco (antes binario
## 0,03/0,08 estalava a profundidade ao cruzar 0,6m na porta).
static func near_para_comprimento(comprimento: float) -> float:
	return lerpf(0.03, 0.08,
		smoothstep(0.5, 1.2, clampf(comprimento, 0.2, 2.15)))


## 437: foco suave de conversa: olhar mistura pro interlocutor sem
## mover a camera nem roubar o arraste (peso maximo 0..0,65).
func definir_foco_suave(foco_global: Vector3, peso_max: float) -> void:
	# Desligar (peso 0) mantem o ponto: quem chama passa
	# Vector3.ZERO e o olhar varria pra origem do mundo
	# enquanto o peso decaia na saida da cutscene (onda 3).
	# Perf (onda 10): foco suave assentado (mesmo ponto
	# e peso, dialogo parado) nao reescreve o alvo.
	var novo_peso: float = clampf(peso_max, 0.0, 0.65)
	if is_equal_approx(novo_peso, _foco_suave_max) \
			and (peso_max <= 0.0
				or foco_global == _foco_suave):
		return
	if peso_max > 0.0:
		_foco_suave = foco_global
	_foco_suave_max = novo_peso
	escritas_foco_suave += 1


func _unhandled_input(event: InputEvent) -> void:
	# Durante cutscene a camera atual e a do diretor: arraste na
	# tela nao pode girar o rig escondido e devolver o gameplay
	# olhando pra parede. Sem camera montada, idem.
	if _camera == null or not _camera.current:
		_arrastando_mouse = false
		return
	# 435: multitouch dono unico: o 1o dedo do lado da camera manda;
	# segundo dedo (analogico escorregando p/ direita) nao gira junto
	# nem rouba o giro no meio do gesto. Canhoto inverte o lado.
	var canhoto: bool = "analogico_canhoto" in Config \
		and bool(Config.get("analogico_canhoto"))
	if event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		var metade_t: float = get_viewport().get_visible_rect().size.x * 0.5
		var lado_camera: bool = toque.position.x < metade_t \
			if canhoto else toque.position.x > metade_t
		if toque.pressed and lado_camera and _toque_camera_id == -1:
			_toque_camera_id = toque.index
		elif not toque.pressed and toque.index == _toque_camera_id:
			_toque_camera_id = -1
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		var metade: float = get_viewport().get_visible_rect().size.x * 0.5
		var no_lado: bool = arrasto.position.x < metade \
			if canhoto else arrasto.position.x > metade
		if no_lado and (_toque_camera_id == -1 \
				or arrasto.index == _toque_camera_id):
			_toque_camera_id = arrasto.index
			_girar(arrasto.relative)
	elif event is InputEventMouseButton:
		var botao := event as InputEventMouseButton
		if botao.button_index == MOUSE_BUTTON_RIGHT:
			_arrastando_mouse = botao.pressed
	elif event is InputEventMouseMotion and _arrastando_mouse:
		var movimento := event as InputEventMouseMotion
		_girar(movimento.relative)


func _girar(relativo: Vector2) -> void:
	# Sensibilidade das opções aplicada no alvo: total do arraste é
	# exatamente relativo*sens, como antes — o _process só suaviza.
	var sens: float = Config.sensibilidade
	# Curva de arraste: gesto rapido/longo gira ate 1,6x (virar pra
	# tras sem 3 arrastes); gesto curto mantem a sensibilidade exata
	# das opcoes (precisao no close da casa nao muda).
	# Onda 33: arraste curto (<=18px, o gesto de
	# precisao) tem fator 1,0 exato sem raiz — so o
	# arraste longo paga length() pra curva.
	var fator: float = 1.0
	if relativo.length_squared() > 324.0:
		fator = 1.0 + clampf(
			(relativo.length() - 18.0) / 120.0, 0.0, 0.6)
	else:
		escritas_evitadas33 += 1
	var sinal_y: float = -1.0 if Config.inverter_camera_y else 1.0
	# 436: arraste fino em inspecao/janela (girar a foto nao pode
	# varrer 90 graus com o gesto de virar o corpo).
	var fino: float = 0.45 if (_insp_ativo or _janela_ativo) else 1.0
	_yaw_alvo -= relativo.x * sens * fator * fino
	_pitch_alvo = clampf(
		_pitch_alvo - sinal_y * relativo.y * sens * fator * fino,
		_pitch_min_ctx, _pitch_max_ctx)
	# Mantém alvo e atual na mesma volta pra lerp_angle não dar a
	# volta longa nem perder precisão após horas girando.
	var volta: float = wrapf(_yaw_alvo, -PI, PI) - _yaw_alvo
	if volta != 0.0:
		_yaw_alvo += volta
		_yaw += volta


## Perf (onda 8): transform assentado nao reescreve a
## camera todo frame (inspecao/janela/foco parados);
## so escreve se origem ou base mudaram de verdade.
func _escrever_transform_camera(gt: Transform3D) -> void:
	if _camera == null:
		return
	var atual: Transform3D = _camera.global_transform
	if atual.origin.distance_squared_to(gt.origin) < 1e-8 \
			and atual.basis.x.distance_squared_to(gt.basis.x) < 1e-8 \
			and atual.basis.y.distance_squared_to(gt.basis.y) < 1e-8 \
			and atual.basis.z.distance_squared_to(gt.basis.z) < 1e-8:
		return
	escritas_camera += 1
	_camera.global_transform = gt


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo) or _braco == null:
		return
	_tempo_rig += delta
	# 426: limites do andar deslizam (escada/patamar sem estalo).
	if _transicao_andar:
		var passo: float = delta * 4.5
		_teto_y = move_toward(_teto_y, _limite_teto_alvo, passo) \
			if is_finite(_teto_y) and is_finite(_limite_teto_alvo) \
			else _limite_teto_alvo
		_piso_y = move_toward(_piso_y, _limite_piso_alvo, passo) \
			if is_finite(_piso_y) and is_finite(_limite_piso_alvo) \
			else _limite_piso_alvo
		if _teto_y == _limite_teto_alvo \
				and _piso_y == _limite_piso_alvo:
			_transicao_andar = false
	# 431: postura desliza a ancora (sentar no sofa nao salta).
	# Onda 22: assentada na altura alvo, sem move_toward.
	if altura_ancora == _altura_alvo:
		escritas_evitadas22 += 1
	else:
		altura_ancora = move_toward(altura_ancora, _altura_alvo,
			delta * 1.6)
	# 432: lead horizontal limitado (correr nao deixa a camera
	# atrasada; parado o lead zera, enquadramento aprovado exato).
	if _pos_alvo_anterior != Vector3.INF and delta > 0.001:
		var salto: Vector3 = alvo.global_position \
			- _pos_alvo_anterior
		# Onda 28: comprimento horizontal 1x — o salto
		# pagava length() 3D e depois vel.length() (outra
		# raiz) por frame com alvo vivo.
		# Onda 31: salto horizontal ao quadrado — so
		# comparava com 8*delta, a raiz era desperdicio.
		var salto_h2: float = salto.x * salto.x \
			+ salto.z * salto.z
		escritas_evitadas31 += 1
		if salto.length_squared() > 0.1225:
			_lead = Vector3.ZERO  # teleporte curto nao e corrida
			salto = Vector3.ZERO
			salto_h2 = 0.0
		var vel: Vector3 = salto / delta
		vel.y = 0.0
		var teto_salto: float = 8.0 * delta
		var lead_alvo: Vector3 = (vel * 0.055).limit_length(0.18) \
			if salto_h2 < teto_salto * teto_salto \
			else Vector3.ZERO
		escritas_evitadas28 += 1
		if lead_alvo == Vector3.ZERO and _lead == Vector3.ZERO:
			# Onda 21: parado assentado, lerp de zero pra
			# zero todo frame nao muda enquadramento.
			escritas_evitadas21 += 1
		else:
			_lead = _lead.lerp(lead_alvo,
				1.0 - exp(-delta * 6.0))
			if lead_alvo == Vector3.ZERO \
					and _lead.length_squared() < 0.000004:
				_lead = Vector3.ZERO
	_pos_alvo_anterior = alvo.global_position
	var destino: Vector3 = alvo.global_position + _lead \
		+ Vector3.UP * altura_ancora
	# Onda 28: distancia ao destino 1x por frame (snap,
	# assentado e varredura livre liam a mesma conta 3x).
	var dist2_destino: float = \
		global_position.distance_squared_to(destino)
	if dist2_destino > SNAP_ANCORA * SNAP_ANCORA:
		# Teleporte/corte: deslizar a âncora pelo cenário punha a
		# câmera dentro da parede da vala por vários frames.
		global_position = destino
		dist2_destino = 0.0  # snap: varredura le o pos-snap
	elif global_position == destino:
		# Onda 20: parado e assentado, lerp escrevia a
		# mesma posicao todo frame.
		escritas_evitadas20 += 1
	elif dist2_destino < 0.00000001:
		# Assenta exato uma vez (lerp assintotico nunca
		# chegava); depois o guarda acima segura.
		global_position = destino
		dist2_destino = 0.0
	else:
		# Exponencial (k=15,9 = mesmo passo do antigo delta*14 a
		# 60Hz): a FPS baixo a âncora alcança no mesmo tempo real,
		# sem o clamp virar snap nem a câmera atrasar em câmera lenta.
		global_position = global_position.lerp(destino,
			1.0 - exp(-delta * 15.9))
	# Arraste suavizado: yaw/pitch perseguem o alvo; epsilon fecha
	# exato (parado é parado, sem drift residual).
	if _yaw != _yaw_alvo or _pitch != _pitch_alvo:
		# Onda 19: propriedade direta (o setter do Config
		# já clampa 0,7–1,4); get/in por frame, não.
		var suav: float = Config.camera_suavidade
		var peso: float = 1.0 - exp(-delta * TAXA_ARRASTE / suav)
		_yaw = lerp_angle(_yaw, _yaw_alvo, peso)
		_pitch = lerpf(_pitch, _pitch_alvo, peso)
		if absf(angle_difference(_yaw, _yaw_alvo)) < 0.0001:
			_yaw = _yaw_alvo
		if absf(_pitch - _pitch_alvo) < 0.0001:
			_pitch = _pitch_alvo
	if _teto_y > -INF:
		# Pitch minimo (camera mais alta) que o teto permite com o
		# braco atual: altura = ancora - sin(pitch)*comprimento.
		var sobra: float = (_teto_y - TETO_FOLGA) - global_position.y
		var pitch_min: float
		if sobra == _pitch_min_sobra \
				and _comprimento == _pitch_min_comp:
			pitch_min = _pitch_min_cache
			escritas_evitadas27 += 1
		else:
			_pitch_min_sobra = sobra
			_pitch_min_comp = _comprimento
			_pitch_min_cache = -asin(clampf(
				sobra / maxf(_comprimento, 0.2), -1.0, 1.0))
			pitch_min = _pitch_min_cache
		# So o pitch ATUAL cede ao teto: comer o alvo fazia a
		# camera nunca voltar a olhar pra cima ao sair do comodo.
		_pitch = maxf(_pitch, pitch_min)
	if _piso_y < INF:
		var sobra_piso: float = global_position.y - (_piso_y + TETO_FOLGA)
		var pitch_max: float
		if sobra_piso == _pitch_max_falta \
				and _comprimento == _pitch_max_comp:
			pitch_max = _pitch_max_cache
			escritas_evitadas27 += 1
		else:
			_pitch_max_falta = sobra_piso
			_pitch_max_comp = _comprimento
			_pitch_max_cache = asin(clampf(
				sobra_piso / maxf(_comprimento, 0.2), -1.0, 1.0))
			pitch_max = _pitch_max_cache
		_pitch = minf(_pitch, pitch_max)  # alvo preservado (idem)
	var rot_rig := Vector3(_pitch, _yaw, 0.0)
	if rotation != rot_rig:
		rotation = rot_rig
	else:
		escritas_evitadas19 += 1
	# Peso cinematografico entra/sai em ~0,8 s, sem salto de posicao.
	var cine_alvo: float = 1.0 if _cine_ativo else 0.0
	if _cine_peso == cine_alvo:
		# Onda 25: peso cine assentado (fora de cutscene,
		# o caso comum) nao paga comparacao+move_toward
		# por frame; so o contador registra o repouso.
		escritas_evitadas25 += 1
	else:
		_cine_peso = move_toward(_cine_peso, cine_alvo, delta * 1.25)
	# Onda 24: relogio do respiro cine so anda com peso
	# vivo (fora de cutscene e o caso comum); congelado
	# em zero, o respiro retoma sem salto de fase.
	if _cine_peso > 0.001:
		_tempo_cine += delta
	else:
		escritas_evitadas24 += 1
	# Colisão: encurta rápido (não clipa na parede), alonga suave
	# (recuperação sem estalo quando sai do canto).
	var desejado: float = clampf(_braco.get_hit_length(),
		COMPRIMENTO_MINIMO, COMPRIMENTO_BRACO)
	if desejado < _comprimento - 0.01 and _segura_braco_s <= 0.0:
		_encurtamentos += 1  # eventos, nao frames encurtando
	if desejado < _comprimento - 0.01:
		_segura_braco_s = 0.25  # 434: segura antes de alongar
	elif _segura_braco_s <= 0.0:
		# Onda 23: segura do braco ja zerada nao paga
		# maxf por frame parado.
		escritas_evitadas23 += 1
	else:
		_segura_braco_s = maxf(_segura_braco_s - delta, 0.0)
	if desejado < _comprimento - IMPACTO_IMEDIATO:
		_comprimento = desejado  # impacto: clipar é pior que o salto
	elif desejado < _comprimento:
		_comprimento = move_toward(_comprimento, desejado, delta * 16.0)
	elif _segura_braco_s > 0.0:
		pass  # batente de porta: nao bombeia alonga/encurta
	elif desejado == _comprimento:
		# Onda 24: braco assentado no comprimento desejado
		# (espaco livre, o caso comum) nao paga exp/lerp
		# por frame parado.
		escritas_evitadas24 += 1
	else:
		# Delta limitado a 50ms: um hitch não vira estalo, mas a FPS
		# baixo (20-30) a recuperação anda em tempo real, sem o
		# teto antigo de 18ms deixá-la ~3x mais lenta (slow-motion).
		_comprimento = lerpf(_comprimento, desejado,
			1.0 - exp(-minf(delta, 0.05) * 3.2))
	# Lado dos tercos desliza (~0,45s): inverter o sinal de uma
	# vez saltava a camera 0,56m lateral a cada troca de fala
	# (plano/contraplano virava corte seco, onda 3).
	if _cine_lado_atual == _cine_lado:
		escritas_evitadas22 += 1
	else:
		_cine_lado_atual = move_toward(_cine_lado_atual,
			_cine_lado, delta * 4.4)
	var respiro: float = 0.0
	if _cine_peso > 0.001 and not Config.reduzir_tremor:
		respiro = sin(_tempo_cine * TAU * 0.22) * CINE_RESPIRACAO
	var pos_cam := Vector3(
		CINE_DESLOCAMENTO * _cine_lado_atual * _cine_peso,
		respiro * _cine_peso, _comprimento)
	if _camera.position != pos_cam:
		_camera.position = pos_cam
	else:
		escritas_evitadas19 += 1
	# 427: janela do cafe entra/sai em ~1,4s (contemplacao, nao
	# corte): desloca lado/altura e o olhar mistura pro foco.
	var janela_alvo: float = 1.0 if _janela_ativo else 0.0
	if _janela_peso == janela_alvo:
		# Onda 23: peso da janela assentado (fora do cafe
		# e o caso comum) nao paga move_toward por frame.
		escritas_evitadas23 += 1
	else:
		_janela_peso = move_toward(_janela_peso, janela_alvo,
			delta / 1.4)
	if _janela_peso > 0.001:
		var tj: float = _janela_peso * _janela_peso \
			* (3.0 - 2.0 * _janela_peso)
		_camera.position.x += 0.34 * _janela_lado * tj
		_camera.position.y += 0.16 * tj
	if _teto_y > -INF and _camera.global_position.y > _teto_y - TETO_FOLGA:
		# Ultima linha: desce a camera (local Y ~ mundo Y / cos pitch)
		# em vez de entrar no forro; direcao do olhar nao muda.
		var excesso: float = _camera.global_position.y \
			- (_teto_y - TETO_FOLGA)
		_camera.position.y -= excesso / maxf(cos(_pitch), 0.5)
	if _piso_y < INF and _camera.global_position.y < _piso_y + TETO_FOLGA:
		var falta: float = (_piso_y + TETO_FOLGA) \
			- _camera.global_position.y
		_camera.position.y += falta / maxf(cos(_pitch), 0.5)
	# Near adaptativo: braco encurtado contra parede = camera a
	# centimetros da geometria; near 0,08 cortava parede/rosto no
	# close. Perto encurta o near (profundidade ainda ok: far curto
	# por qualidade compensa), longe volta ao aprovado.
	var near_alvo: float
	if _comprimento == _near_comp_cache:
		near_alvo = _near_cache
		escritas_evitadas26 += 1
	else:
		_near_comp_cache = _comprimento
		_near_cache = near_para_comprimento(_comprimento)
		near_alvo = _near_cache
	# Onda 30: near assentado exato nao paga approx.
	if _camera.near == near_alvo:
		escritas_evitadas30 += 1
	elif not is_equal_approx(_camera.near, near_alvo):
		_camera.near = near_alvo
	# Far por qualidade: Baixa nao desenha alem da neblina (150m
	# cobre rua/farol); Alta mantem o fundo. Menos profundidade =
	# menos overdraw de predio distante no tile GPU.
	# Perf (onda 7): nivel lido 1x e far so escreve quando o
	# nivel muda (array novo + escrita todo frame, nao).
	var nivel_cam: int = Config.nivel_atual()
	if nivel_cam != _nivel_far_cache:
		_nivel_far_cache = nivel_cam
		# Onda 32: far por match, sem Array na troca
		# de nivel (valores iguais).
		escritas_evitadas32 += 1
		match nivel_cam:
			0:
				_camera.far = 150.0
			1:
				_camera.far = 190.0
			_:
				_camera.far = 230.0
	# FOV por aspecto + foco cinematografico: inspecao estreita
	# ~4 graus (peca ganha presenca) e janela ~2 (contemplacao),
	# sempre pelo peso — desligado volta o FOV aprovado exato.
	# Perf (onda 7): rect do viewport conferido na taxa do
	# nivel (resize/rotacao e raro); entre conferencias o
	# cache manda e o FOV nao muda.
	_vp_check_t -= delta
	if _vp_check_t <= 0.0 or _tam_viewport_cache == Vector2.ZERO:
		_vp_check_t = Otimizacao.intervalo_viewport_camera(
			nivel_cam)
		var tam_vp: Vector2 = get_viewport().get_visible_rect().size
		if tam_vp.y > 0.0:
			_tam_viewport_cache = tam_vp
	var tam_vp: Vector2 = _tam_viewport_cache
	var fov_base: float
	if tam_vp == _fov_tam_cache:
		fov_base = _fov_base_cache
		escritas_evitadas26 += 1
	else:
		_fov_tam_cache = tam_vp
		_fov_base_cache = fov_para_aspecto(
			tam_vp.x / tam_vp.y) if tam_vp.y > 0.0 else 46.0
		fov_base = _fov_base_cache
	# Onda 28: sem inspecao nem janela (exploracao, o
	# caso comum) o FOV alvo e o base exato, sem as
	# multiplicacoes dos pesos zerados por frame.
	var fov_alvo: float = fov_base
	if _insp_peso > 0.0 or _janela_peso > 0.0:
		fov_alvo = fov_base - 4.0 * _insp_peso \
			- 2.0 * _janela_peso * (1.0 - _insp_peso)
	else:
		escritas_evitadas28 += 1
	# Onda 30: fov assentado exato idem.
	if _camera.fov == fov_alvo:
		escritas_evitadas30 += 1
	elif not is_equal_approx(_camera.fov, fov_alvo) \
			and not _trans_ativa:
		_camera.fov = fov_alvo
	_aplicar_tremor(delta)
	# Inspecao: peso entra/sai em ~0,9s com smoothstep; posicao
	# mistura da aprovada pra perto do foco (orbita pelo giro) e o
	# olhar mistura pro objeto. Peso 0 = camera aprovada exata.
	var insp_alvo: float = 1.0 if _insp_ativo else 0.0
	if _insp_peso == insp_alvo:
		# Onda 25: peso de inspecao assentado (exploracao,
		# o caso comum) idem, sem move_toward por frame.
		escritas_evitadas25 += 1
	else:
		_insp_peso = move_toward(_insp_peso, insp_alvo, delta / 0.9)
	if _insp_ativo and _insp_foco != _insp_foco_alvo:
		_insp_foco = _insp_foco.lerp(_insp_foco_alvo,
			1.0 - exp(-delta * 7.0))
		if _insp_foco.distance_squared_to(_insp_foco_alvo) < 0.000004:
			_insp_foco = _insp_foco_alvo
	# Onda 25: relogio do respiro da inspecao so anda
	# com peso vivo; fora dela congela sem salto de
	# fase ao retomar (mesmo guarda do cine, onda 24).
	if _insp_peso > 0.001:
		_tempo_respiro_cam += delta
	else:
		escritas_evitadas25 += 1
	if _insp_peso > 0.001:
		var t_insp: float = _insp_peso * _insp_peso \
			* (3.0 - 2.0 * _insp_peso)
		var foco_local: Vector3 = to_local(_insp_foco)
		var recuo := Vector3(sin(_insp_giro) * cos(_insp_pitch),
			sin(_insp_pitch),
			cos(_insp_giro) * cos(_insp_pitch)) * _insp_distancia
		var pos_insp: Vector3 = foco_local + recuo
		# Respiracao de mao segurando (6mm, lenta): close vivo sem
		# enjoo; reduzir_tremor zera.
		if not Config.reduzir_tremor:
			pos_insp.y += sin(_tempo_respiro_cam * TAU * 0.18) * 0.006
			pos_insp.x += sin(_tempo_respiro_cam * TAU * 0.13 + 1.3) \
				* 0.004
		_camera.position = _camera.position.lerp(pos_insp, t_insp)
		var dir_olhar: Vector3 = _insp_foco - _camera.global_position
		# Onda 30: limiar ao quadrado, sem raiz.
		if dir_olhar.length_squared() > 0.0001:
			var base_alvo := Basis.looking_at(
				dir_olhar.normalized(), Vector3.UP)
			var gt: Transform3D = _camera.global_transform
			gt.basis = gt.basis.slerp(base_alvo, t_insp)
			_escrever_transform_camera(gt)
	if _janela_peso > 0.001 and _insp_peso < 0.001:
		var tj2: float = _janela_peso * _janela_peso \
			* (3.0 - 2.0 * _janela_peso)
		var dir_j: Vector3 = _janela_foco - _camera.global_position
		if dir_j.length_squared() > 0.0025:
			var gt_j: Transform3D = _camera.global_transform
			gt_j.basis = gt_j.basis.slerp(Basis.looking_at(
				dir_j.normalized(), Vector3.UP), tj2 * 0.85)
			_escrever_transform_camera(gt_j)
	# 437: foco suave de conversa (so olhar, peso limitado).
	if _foco_suave_peso == _foco_suave_max:
		escritas_evitadas22 += 1
	else:
		_foco_suave_peso = move_toward(_foco_suave_peso,
			_foco_suave_max, delta * 1.8)
	if _foco_suave_peso > 0.001 and _insp_peso < 0.001 \
			and _janela_peso < 0.001:
		var dir_f: Vector3 = _foco_suave - _camera.global_position
		if dir_f.length_squared() > 0.0025:
			var gt_f: Transform3D = _camera.global_transform
			gt_f.basis = gt_f.basis.slerp(Basis.looking_at(
				dir_f.normalized(), Vector3.UP), _foco_suave_peso)
			_escrever_transform_camera(gt_f)
	# Transicao cutscene->gameplay por cima de tudo: mistura a pose
	# capturada da camera dirigida com a pose aprovada calculada
	# neste frame (smootherstep: velocidade zero nas duas pontas).
	if _trans_ativa:
		_trans_t = minf(1.0, _trans_t + delta / _trans_dur)
		var kt: float = _trans_t
		var suave_t: float = kt * kt * kt * (kt * (kt * 6.0 - 15.0) \
			+ 10.0)
		var gt_t: Transform3D = _camera.global_transform
		gt_t.origin = _trans_de_pos.lerp(gt_t.origin, suave_t)
		gt_t.basis = _trans_de_basis.slerp(
			gt_t.basis.orthonormalized(), suave_t)
		_escrever_transform_camera(gt_t)
		_camera.fov = lerpf(_trans_de_fov, fov_alvo, suave_t)
		if _trans_t >= 1.0:
			_trans_ativa = false
			_camera.fov = fov_alvo
	# Espaco livre comprovado pelo braco (hit = braco cheio) com a
	# ancora assentada no alvo: a esfera ja varreu esse caminho,
	# cast_motion de novo e custo fixo sem informacao nova. Qualquer
	# duvida (parede perto, ancora atrasada, encurtando) varre.
	if _trans_ativa:
		# Pose da cutscene ja era segura e a aprovada tambem; varrer
		# o caminho entre elas deformava o deslize (x/y escalados).
		varreduras_evitadas += 1
	elif desejado >= COMPRIMENTO_BRACO - 0.001 \
			and _comprimento >= COMPRIMENTO_BRACO - 0.001 \
			and _cine_peso < 0.001 and _janela_peso < 0.001 \
			and dist2_destino < 0.0004:
		varreduras_evitadas += 1
	else:
		_varredura_final(nivel_cam)


## Tremor visual de sintomas: só rotação local da câmera (posição e
## colisão intactas). Sem tremor, rotação exatamente zero e nenhum
## seno é calculado. has_method cacheado por alvo (sem alocação).
func _aplicar_tremor(delta: float) -> void:
	if alvo != _alvo_conhecido:
		_alvo_conhecido = alvo
		_alvo_tem_tremor = alvo != null \
			and alvo.has_method("definir_multiplicadores_sistemas")
	# Onda 30: sem alvo de tremor e rotacao ja zerada
	# (exploracao, o caso comum) sai sem ler Config.
	if not _alvo_tem_tremor \
			and _camera.rotation == Vector3.ZERO:
		escritas_evitadas30 += 1
		return
	var tremor: float = float(alvo.get("tremor_atual")) \
		if _alvo_tem_tremor else 0.0
	if Config.reduzir_tremor:
		tremor *= 0.2  # acessibilidade: sintoma presente, sem enjoo
	if tremor < 0.001:
		if _camera.rotation != Vector3.ZERO:
			_camera.rotation = Vector3.ZERO
		return
	_tempo_tremor += delta
	var t: float = _tempo_tremor
	_camera.rotation = Vector3(
		sin(t * TAU * 2.3 + 1.7) * TREMOR_PITCH_MAX * tremor,
		sin(t * TAU * 1.7) * TREMOR_YAW_MAX * tremor,
		sin(t * TAU * 1.3 + 0.6) * TREMOR_ROLL_MAX * tremor)


## Última linha de defesa: varre a esfera da câmera da âncora até a
## posição final; se o caminho bate antes, puxa a câmera pra fração
## segura. Cobre âncora ainda atrasada, pitch extremo e qualquer
## divergência entre o braço e a posição suavizada. Sem obstáculo,
## não toca em nada (enquadramento idêntico).
func _varredura_final(nivel_cam: int = -1) -> void:
	var de: Vector3 = global_position
	var para: Vector3 = _camera.global_position
	var movimento: Vector3 = para - de
	# Onda 29: assentada (o caso comum) sai por
	# length_squared, sem raiz por frame.
	if movimento.length_squared() < 0.0025:
		escritas_evitadas29 += 1
		return
	# Mesma pose da ultima varredura livre (dialogo parado,
	# respiro de mm): o caminho ja foi comprovado, nao varre.
	# Tolerancia por nivel (onda 5): Baixa 3cm, Media/Alta 2cm.
	# Onda 19: nível lido 1x no _process e passado pra cá
	# (era +2 chamadas de nivel_atual por frame aqui).
	var nivel_var: int = nivel_cam if nivel_cam >= 0 \
		else Config.nivel_atual()
	var tol_cache: float = Otimizacao.tolerancia_cache_camera(
		nivel_var)
	# Onda 6: dentro do intervalo do nivel a tolerancia dobra
	# (dialogo assentado com respiro de mm nao paga cast_motion
	# a 60Hz na Baixa/Media; Alta mantem a tolerancia de sempre
	# todo frame). Passado o intervalo, varre e renova o cache.
	var intervalo_var: float = \
		Otimizacao.intervalo_varredura_camera(nivel_var)
	if intervalo_var > 0.0 \
			and _tempo_rig - _varredura_livre_t < intervalo_var:
		tol_cache *= 2.0
	# Onda 29: tol ao quadrado 1x (eram duas contas
	# iguais na mesma condicao, todo frame).
	var tol2: float = tol_cache * tol_cache
	if de.distance_squared_to(_varredura_livre_de) < tol2 \
			and para.distance_squared_to(_varredura_livre_para) \
				< tol2:
		varreduras_evitadas += 1
		return
	if _params_varredura == null:
		_params_varredura = PhysicsShapeQueryParameters3D.new()
		_params_varredura.shape = _esfera
		_params_varredura.collision_mask = 1
	# Exclude acompanha o alvo atual (troca de alvo nao pode deixar
	# o corpo novo colidindo com a propria camera).
	var rid_alvo: RID = (alvo as CollisionObject3D).get_rid() \
		if alvo is CollisionObject3D else RID()
	if rid_alvo != _excluido_varredura:
		_excluido_varredura = rid_alvo
		_params_varredura.exclude = [rid_alvo] \
			if rid_alvo.is_valid() else []
	_params_varredura.transform = Transform3D(Basis.IDENTITY, de)
	_params_varredura.motion = movimento
	varreduras_feitas += 1
	var fracoes: PackedFloat32Array = get_world_3d().direct_space_state \
		.cast_motion(_params_varredura)
	if fracoes.is_empty() or fracoes[0] >= 1.0:
		_varredura_livre_de = de
		_varredura_livre_para = para
		_varredura_livre_t = _tempo_rig
		return
	_varredura_livre_de = Vector3.INF
	_varredura_livre_para = Vector3.INF
	# fracoes[0] = até onde a esfera vai sem tocar; encosta sem
	# entrar. Sem piso artificial: o max(...,0,1) antigo EMPURRAVA
	# a camera pra dentro da parede quando ela estava a <10cm.
	# Onda 29: comprimento do movimento 1x, reusado
	# na fracao segura (eram duas raizes no acerto).
	var movimento_len: float = movimento.length()
	var segura: float = fracoes[0] * movimento_len
	_comprimento = minf(_comprimento, segura)
	# Escala a posicao local inteira: direcao preservada (so
	# encurtar z deformava o deslocamento cine/inspecao e o
	# olhar calculado antes apontava pra outro lugar).
	var fracao: float = segura / maxf(movimento_len, 0.001)
	_camera.position *= fracao
	if _insp_peso > 0.001:
		var dir_i: Vector3 = _insp_foco - _camera.global_position
		if dir_i.length_squared() > 0.0001:  # onda 31
			var gt_i: Transform3D = _camera.global_transform
			gt_i.basis = gt_i.basis.slerp(Basis.looking_at(
				dir_i.normalized(), Vector3.UP),
				_insp_peso * _insp_peso
				* (3.0 - 2.0 * _insp_peso))
			_camera.global_transform = gt_i
