extends Node3D
## Capítulo 1 — prólogo + sequência obrigatória do início, jogável:
## 0) PRÓLOGO (~6min37 sem pular, pulável; falas com intervalo entre elas): cidade normal, café com a família,
##    jornais/TV da guerra, mensagem do Kaick, explosão, apagão de 2 dias
## 1) acordar e sair dos escombros ferido, mancando
## 2) pertences na casa destruída, sem marcador
## 3) rádio no meio dos escombros: Amaric fragmentado ("...estou na
##    Barr...") e corte definitivo — sem contato recorrente depois
## 4) Marley se recompõe (Barra) e a placa da Farolândia define o
## destino: CHEGAR AO FAROL (capitulo1.gd manda na sequência)
## 5) porta de madeira como ponte sobre o vão da rua
## 6) voz -> 7) resgate da vizinha + ESCOLHA MORAL
## 8) área comercial (Mercado Ultra é cenário, não destino):
## contaminados Cena 7 -> 9) limite leste -> avenida do farol:
## viga/carro/corda Canal 4/alambrado/passagem estreita (sem volta)
## 10) praça do Farol: tiros, encontro com Kaick, suprimentos com
## Kaick acompanhando, saída cooperativa, tela Capítulo 1/2 Atalaia.

const MundoScript := preload("res://scripts/mundo.gd")
const PlayerScript := preload("res://scripts/player.gd")
const PersonagemScript := preload("res://scripts/personagem.gd")
const CameraScript := preload("res://scripts/camera_rig.gd")
const HudScript := preload("res://scripts/hud.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Prologo := preload("res://scripts/prologo.gd")
const C := preload("res://scripts/construtor.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const Visual := preload("res://scripts/visual.gd")
const CorpoHumano := preload("res://scripts/corpo_mint.gd")
const Capitulo1 := preload("res://scripts/capitulo1.gd")
# Integração (Frente H): IA/sistemas/core ligados de verdade no loop.
const ContaminadoNo := preload("res://scripts/ia/contaminado_no.gd")
const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
const MaquinaEstados := preload("res://scripts/core/maquina_estados.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")

const CAMINHO_SAVE: String = "user://progresso.json"
const VERSAO_SAVE: int = 1
# Área comercial (frente do Mercado Ultra): 4 contaminados humanos —
# o primeiro sentado (Cena 7 do roteiro), dois em patrulha curta, um
# em repouso. Dormem invisíveis até o gatilho da Cena 7 (etapa MERCADO).
const CONTAMINADOS_AREA: Array = [
	{"pos": Vector3(36.5, 0.0, 0.5), "rot": -0.8, "seed": 7101,
		"agressividade": 0.62, "sentado": true, "altura": 1.74,
		"pele": Color(0.55, 0.5, 0.44), "camisa": Color(0.34, 0.3, 0.26)},
	{"pos": Vector3(36.0, 0.0, 3.2), "rot": -1.57, "seed": 7232,
		"agressividade": 0.72, "sentado": false, "altura": 1.82,
		"pele": Color(0.47, 0.35, 0.27), "camisa": Color(0.26, 0.3, 0.34),
		"waypoints": [Vector3(33.0, 0.0, 3.2), Vector3(39.0, 0.0, 3.2)]},
	{"pos": Vector3(41.0, 0.0, -1.5), "rot": 0.4, "seed": 7363,
		"agressividade": 0.48, "sentado": false, "altura": 1.66,
		"pele": Color(0.62, 0.48, 0.38), "camisa": Color(0.4, 0.32, 0.3),
		"waypoints": [Vector3(41.0, 0.0, -1.5), Vector3(44.0, 0.0, 2.0)]},
	{"pos": Vector3(45.5, 0.0, -3.0), "rot": -2.2, "seed": 7494,
		"agressividade": 0.84, "sentado": false, "altura": 1.78,
		"pele": Color(0.52, 0.4, 0.32), "camisa": Color(0.3, 0.3, 0.26)}]

# Esconderijos plausíveis da área comercial pra busca da IA (Frente
# AE): interior do mercado (prateleiras/balcão), carro queimado,
# calçada da máscara e esquina leste — cobertura real do cenário,
# não pontos mágicos. A IA escolhe até 2 perto da última posição.
const ESCONDERIJOS_COMERCIAL: Array = [
	Vector3(33.0, 0.0, -6.0), Vector3(42.0, 0.0, -6.0),
	Vector3(36.6, 0.0, -8.6), Vector3(30.0, 0.0, 8.8),
	Vector3(25.2, 0.0, -4.6), Vector3(45.0, 0.0, 4.0)]

# FIM = tela Capítulo 1 concluído. Valores novos no fim (save antigo
# continua legível: MERCADO/FIM mantêm os números).
enum Etapa { PROLOGO, ESCOMBROS, PERTENCES, RADIO, RECOMPOR, PORTA, ATRAVESSAR, VOZ, RESGATE, MERCADO, FIM, ESCOLHA, ROTA, FAROL, SUPRIMENTOS, COOPERATIVO, DESPEDIDA }

var _mundo: Node3D
var _marley: CharacterBody3D
var _hud: CanvasLayer
var _etapa: int = Etapa.PROLOGO
var _falas: Array = []
var _fala_tempo: float = 0.0
# Intervalo entre falas: a legenda atual sai e só depois do respiro
# (Prologo.intervalo_entre) a próxima entra — nunca uma em cima da
# outra, nem quando a fila recebe fala nova no meio.
var _fala_ativa: bool = false
var _em_intervalo_fala: bool = false
var _intervalo_fala_restante: float = 0.0
var _ultima_fala_texto: String = ""
var _em_cutscene: bool = false
var _pertences: Dictionary = {}
var _carregando_porta: bool = false
var _ponte_pronta: bool = false
var _marta: Node3D
var _contaminados: Array = []       # nós contaminado_no.gd (IA viva)
var _corpos_contaminados: Array = []  # corpo visual filho de cada nó
var _grupo_alerta: RefCounted       # alerta coletivo sem telepatia
var _contaminado_ativo: bool = false  # encontro da área comercial ligado
var _alerta_som_em: Dictionary = {}  # nó -> próximo instante de som
var _chiado: AudioStreamPlayer
var _pausa: PanelContainer
var _pausa_aviso: Label  # resultado do "Salvar checkpoint" (Frente U)
var _interacao_atual: String = ""
# Diretor do prólogo
var _atores: Dictionary = {}
var _passos: Array = []
var _passo_i: int = -1
var _prologo_t: float = 0.0
var _cam_cut: Camera3D
var _cam_de: Vector3
var _cam_para: Vector3
var _alvo_de: Vector3
var _alvo_para: Vector3
var _movimentos: Array = []
var _fade_alvo: float = 0.0
var _fade_atual: float = 0.0
var _flash_atual: float = 0.0
var _tremor: float = 0.0
var _tempo_tremor: float = 0.0  # fase contínua do impacto; evita ruído aleatório por frame
var _som_ambiente: AudioStreamPlayer
var _som_extra: AudioStreamPlayer
# Polimento prólogo/áudio: camada (tensão/avião sob o ambiente), deriva e
# FOV por plano, gestos por passo, ações agendadas (sentar, explosão após
# o silêncio), velocidade de fade por cena e flicker da tela da TV.
var _som_camada: AudioStreamPlayer
var _duracao_atual: float = 1.0
# Respiro sem legenda depois do passo atual do prólogo (ver
# Prologo.intervalo_entre): câmera/atores terminam o plano no
# silêncio e só então a próxima fala entra.
var _intervalo_atual: float = 0.0
var _intervalo_prologo_restante: float = 0.0
var _em_intervalo_prologo: bool = false
var _deriva_atual: Vector3 = Vector3.ZERO
var _alvo_deriva_atual: Vector3 = Vector3.ZERO
var _fov_de: float = 46.0
var _fov_para: float = 46.0
# Exploracao livre da casa (2026-12-23): entre a chamada da
# Marquise e o jantar, e pos-janta ate o cafe na janela do 2o
# andar. Roteiro/falas intactos: o diretor pausa, o jogador
# explora, e o proximo passo do roteiro retoma igual.
var _explorando_casa: bool = false
var _exploracao_antes_feita: bool = false
var _exploracao_pos_feita: bool = false
var _pos_janta: bool = false
var _com_cafe: bool = false
var _inspecao_t: float = 0.0
var _inspecao_no: Node3D
var _cafe_cutscene_t: float = 0.0
# Micro-cutscene de inspecao em fases (Frente C 24h): pegar (mao
# encontra a peca, ela desliza ate a frente do peito) -> examinar
# (girar/devolver, tempo de leitura do texto) -> devolver (peca
# volta ao transform original exato da meta). Pulavel em qualquer
# fase, sem travar: devolver e curto e o 2o toque assenta ja.
var _inspecao_fase: String = ""  # pegar/examinar/devolver
var _inspecao_tipo: String = ""
var _inspecao_pode_pegar: bool = false
var _inspecao_giro_alvo: float = 0.0
var _inspecao_de: Transform3D = Transform3D.IDENTITY
var _inspecao_para: Transform3D = Transform3D.IDENTITY
var _inspecao_centro_offset: Vector3 = Vector3.ZERO
var _inspecao_centro_local: Vector3 = Vector3.ZERO
var _inspecao_centro_alvo: Vector3 = Vector3.ZERO
var _inspecao_giro_atual: float = 0.0
var _inspecao_som_variacao: int = 0
var _inspecao_vistos: Dictionary = {}  # nome -> vezes examinado
var _inspecao_luz: OmniLight3D  # destaque quente na peca (onda 3)
var _inspecionavel_atual: Node3D  # histerese do prompt
var _janela_casa_no: Node3D  # cache: find_child por frame, nao
var _virar_para_yaw: float = 0.0
var _virar_para_t: float = 0.0
var _cafe_fase: String = ""  # apoiar/beber (sequencial, nao junto)
var _trilha_noite: Node  # controlador violao/piano (audio)
var _cafe_trilha_pendente: bool = false
var _saida_exploracao_t: float = -1.0  # fade de saida p/ cutscene
var _andar_casa: int = -1  # 0 terreo, 1 escada, 2 segundo andar
var _y_anterior_exploracao: float = 0.0
var _escada_cafe_feita: bool = false
var _escada_anim: String = ""  # subir/descer apoiado em curso
var _escada_parado_t: float = 0.0  # idle no degrau (sentar)
var _escada_sentado: bool = false
var _patamar_feito: bool = false  # parar_patamar 1x por subida
var _escada_yaw: float = 0.0
# Onda 7: escada com corpo da onda 6 (escuta no degrau, sentar
# de lado na segunda vez) e idle de exploracao (apoiar na
# parede descansando depois de parado de verdade).
var _escada_escuta_feita: bool = false
var _escada_sentou_vezes: int = 0
var _escada_sentado_lateral: bool = false
var _exploracao_parado_t: float = 0.0
var _exploracao_descanso_feito: bool = false
var _andar_scan_t: float = 0.0  # throttle do andar da casa (perf)
var _andar_scans: int = 0
# Onda 8: caches de leitura da fala (expressao/gesto sao funcao
# pura da legenda), grupo de inspecionaveis cacheado e throttle
# do prompt da exploracao por nivel — contadores p/ QA medir.
var _cache_expr_fala: Dictionary = {}
var _cache_expr_fala_hits: int = 0
var _cache_gesto_fala: Dictionary = {}
var _cache_gesto_fala_hits: int = 0
var _cache_emocao_acao: Dictionary = {}
var _cache_emocao_acao_hits: int = 0
var _celular_mao_t: float = 0.0  # perf onda 10: taxa por nivel
var _celular_escritas: int = 0  # QA perf onda 10/11 (mao+mesa)
var _celular_brilho_escritas: int = 0  # QA perf onda 12
var _celular_brilho_t: float = 0.0
var _celular_brilho_visto: float = -1.0
var _celular_mesa_assentado: bool = false  # perf onda 11
var _boca_escrita_t: float = 0.0  # perf onda 11: taxa por nivel
var _boca_escritas: int = 0  # QA perf onda 11
var _porta_pos_vista: Vector3 = Vector3.INF  # perf onda 10
var _porta_yaw_visto: float = INF
var _porta_escritas: int = 0  # QA perf onda 10
var _luz_inspecao_t: float = 0.0
var _luz_inspecao_escritas: int = 0
var _duck_db_cache: float = 0.0
var _duck_fator_cache: float = -1.0
var _grupo_inspecao_cache: Array = []
var _grupo_inspecao_scans: int = 0
var _prompt_casa_t: float = 0.0
var _prompt_casa_pos: Vector3 = Vector3.INF
var _prompt_casa_scans: int = 0
var _escritas_volume: int = 0  # QA perf: escritas de volume_db
var _item_uso_seq: int = 0  # timer de item nao vaza pro proximo
var _dialogo_cine: bool = false  # letterbox/cine do _dizer cutscene
var _respiro_cam_t: float = 0.0
var _gestos: Array = []
var _agendadas: Array = []
var _fade_vel: float = 0.55
var _fade_de: float = 0.0
var _fade_t: float = 1.0
var _fade_dur: float = 0.0
var _fade_alvo_visto: float = 0.0
var _fade_vel_vista: float = 0.55
var _flash_espera: float = 0.0
var _tv_flicker_t: float = 0.0
var _tv_flicker_escritas: int = 0  # QA perf onda 13
var _luz_rosto_escrita_t: float = 0.0  # perf onda 14
var _luz_rosto_escritas: int = 0  # QA perf onda 14
var _lanterna_alcance_escritas: int = 0  # QA perf onda 15
var _tv_flicker_escrita_t: float = 0.0
# Encenação (correção visual): celular fino com tela acesa preso à mão
# direita do Marley (osso pulso_d) ou pousado na mesa do jantar;
# animações nomeadas com fallback p/ gesto.
var _celular: Node3D
var _celular_modo: String = "mao"  # "mao" | "mesa"
var _celular_tela_mat: StandardMaterial3D
var _celular_brilho: float = 0.0
var _celular_transicao: float = 1.0
var _celular_de: Transform3D
var _esqueleto_marley: Skeleton3D
var _gesto_celular_t: float = 0.0
var _anim_parar_em: Dictionary = {}
# Onda 18: info_animacao monta Dictionary novo (contato/giro
# duplicados) a cada chamada; o diretor chama por encenacao e
# a def e a mesma p/ todo corpo — cache por nome, sem alocacao
# repetida no frame da fala/inspecao. Sons no contato da onda
# 17 contam p/ QA medir a sincronia sem ouvir.
var _info_anim_cache: Dictionary = {}
var _info_anim_cache_hits: int = 0
var _sons_contato18: int = 0
var _virar180_t: float = -1.0  # >=0: virar_180_mixamo em curso
var _virar180_yaw0: float = 0.0
var _virar180_sinal: float = 1.0
var _virar180_giro: Array = []  # ator -> s restantes p/ parar_animacao()
# Onda 16 Mixamo: contexto do assento por ator (mesa/sofa) pro
# falante sentado conversar com o clipe certo; celular ambiente
# da Marquise na exploracao; Kaick juntando/parando/virando.
var _assento_contexto: Dictionary = {}
var _celular_ambiente_t: float = 18.0
# Onda 19: móbile de conchas da varanda leste (casa 18)
# tilinta no vento quando o Marley está perto, na
# exploração — som com lugar, sem loop grudado.
var _conchas_t: float = 6.0
var _conchas_ouvidas19: int = 0
# Onda 20: relogio de pendulo da sala e porta-chaves do
# hall (casa 19) soam perto, na exploracao.
var _pendulo_t: float = 3.0
var _pendulo_ouvidos20: int = 0
var _chaves_t: float = 9.0
var _chaves_ouvidas20: int = 0
# Onda 21: toca-discos/vinis da sala e catavento da
# sacada (casa 20) soam perto, na exploracao.
var _vinil_t: float = 7.0
var _vinil_ouvidos21: int = 0
var _catavento_t: float = 5.0
var _catavento_ouvidos21: int = 0
# Onda 22: bandeirinhas da sacada e torneira da mangueira
# da garagem (casa 21) soam perto, na exploracao.
var _bandeirinhas_t: float = 4.0
var _bandeirinhas_ouvidas22: int = 0
var _torneira_t: float = 8.0
var _torneira_ouvida22: int = 0
# Onda 23: samambaia da varanda e caixa de correio do
# quintal (casa 22) soam perto, na exploracao.
var _samambaia_t: float = 6.0
var _samambaia_ouvida23: int = 0
var _correio_t: float = 10.0
var _correio_ouvido23: int = 0
# Onda 24: pendulo da parede sul da sala e chaveiro do
# hall de entrada (casa 23) soam perto, na exploracao.
var _pendulo_sul_t: float = 5.0
var _pendulo_sul_ouvido24: int = 0
var _chaveiro_t: float = 11.0
var _chaveiro_ouvido24: int = 0
# Onda 25: mobile de conchas da sala e panelas suspensas
# da cozinha (casa 24) soam perto, na exploracao.
var _mobile_sala_t: float = 6.0
var _mobile_sala_ouvido25: int = 0
var _panelas_t: float = 9.0
var _panelas_ouvidas25: int = 0
# Onda 26: xicaras penduradas da cozinha, catavento
# central da sacada, planta pendente do quarto superior
# e latas da prateleira da garagem (casa 25) soam perto.
var _xicaras_pend_t: float = 7.0
var _xicaras_pend_ouvidas26: int = 0
var _catavento_central_t: float = 5.0
var _catavento_central_ouvido26: int = 0
var _planta_pendente_t: float = 9.0
var _planta_pendente_ouvida26: int = 0
var _latas_garagem_t: float = 13.0
var _latas_garagem_ouvidas26: int = 0
# Onda 27: sino de vento da sacada, pendente da mesinha
# da sala, ferramentas do muro do quintal e frascos da
# prateleira de toalhas do banheiro (casa 26) soam perto.
var _sino_vento_t: float = 6.0
var _sino_vento_ouvido27: int = 0
var _pendente_sala_t: float = 11.0
var _pendente_sala_ouvido27: int = 0
var _ferramentas_muro_t: float = 14.0
var _ferramentas_muro_ouvidas27: int = 0
var _frascos_toalha_t: float = 9.0
var _frascos_toalha_ouvidos27: int = 0
# Onda 28: comedouro de passaros e casinha do cachorro
# do quintal/varanda, nicho de vela do corredor e mobile
# de origami do quarto 3 (casa 27) soam perto.
var _comedouro_t: float = 8.0
var _comedouro_ouvido28: int = 0
var _casinha_cachorro_t: float = 12.0
var _casinha_cachorro_ouvida28: int = 0
var _nicho_vela_t: float = 10.0
var _nicho_vela_ouvido28: int = 0
var _mobile_origami_t: float = 7.0
var _mobile_origami_ouvido28: int = 0
# Onda 29: piscina inflavel do quintal leste, aquario
# da cozinha, globo do estar superior e porta-chaves do
# hall (casa 28) soam perto, na exploracao.
var _piscina_t: float = 9.0
var _piscina_ouvida29: int = 0
var _aquario_t: float = 8.0
var _aquario_ouvido29: int = 0
var _globo_t: float = 13.0
var _globo_ouvido29: int = 0
var _porta_chaves_t: float = 15.0
var _porta_chaves_ouvido29: int = 0
# Onda 30: telescopio da sacada, telefone fixo da
# cozinha, cesta de basquete do quintal e patins do
# hall (casa 29) soam perto, na exploracao.
var _telescopio_t: float = 11.0
var _telescopio_ouvido30: int = 0
var _telefone_fixo_t: float = 17.0
var _telefone_fixo_ouvido30: int = 0
var _cesta_basquete_t: float = 13.0
var _cesta_basquete_ouvida30: int = 0
var _patins_t: float = 15.0
var _patins_ouvidos30: int = 0
# Onda 31: pipa do quintal leste, pebolim do estar
# superior, prancha do quarto do Marley e compressor
# da garagem (casa 30) soam perto, na exploracao.
var _pipa_t: float = 12.0
var _pipa_ouvida31: int = 0
var _pebolim_t: float = 16.0
var _pebolim_ouvido31: int = 0
var _prancha_t: float = 19.0
var _prancha_ouvida31: int = 0
var _compressor_t: float = 21.0
var _compressor_ouvido31: int = 0
# Onda 32: rede da sacada oeste, caixa de som do estar
# superior e guarda-chuvas do hall (casa 31) soam perto,
# na exploracao.
var _rede_sacada_t: float = 14.0
var _rede_sacada_ouvida32: int = 0
var _caixa_som_t: float = 18.0
var _caixa_som_ouvida32: int = 0
var _guarda_chuvas_t: float = 16.0
var _guarda_chuvas_ouvidos32: int = 0
# Onda 33: mobile de avioezinhos do quarto do Marley,
# bicicleta pendurada da garagem e planta pendente da
# sacada (casa 32) soam perto, na exploracao.
var _mobile_avioes_t: float = 15.0
var _mobile_avioes_ouvido33: int = 0
var _bicicleta_garagem_t: float = 20.0
var _bicicleta_garagem_ouvida33: int = 0
var _planta_sacada_t: float = 13.0
var _planta_sacada_ouvida33: int = 0
# Onda 34: cadeira de balanco da sacada e varal de
# fotos do quarto do Marley (casa 33) soam perto, na
# exploracao. Alvo/cesta/camera/mala/liquidificador
# parados nao soam sozinhos; entram pelos gestos.
var _balanco_sacada_t: float = 11.0
var _balanco_sacada_ouvido34: int = 0
var _varal_fotos_t: float = 14.0
var _varal_fotos_ouvido34: int = 0
# Onda 35: ventilador de pe do estar superior e
# cafeteira da cozinha (casa 34) soam perto, na
# exploracao. Correio/prateleira/aspirador/pintura
# parados nao soam sozinhos; entram pelos gestos.
var _ventilador_pe_t: float = 9.0
var _ventilador_pe_ouvido35: int = 0
var _cafeteira_t: float = 12.0
var _cafeteira_ouvida35: int = 0
var _kaick_modo_anterior: String = ""
var _kaick_vel_anterior: float = 0.0
var _kaick_juntar_cd: float = 0.0
var _kaick_juntar_vezes: int = 0
var _kaick_virar_t: float = -1.0
var _kaick_virar_yaw0: float = 0.0
var _kaick_virar_giro: Array = []
var _kaick_virar_cd: float = 0.0
# Onda 4 perf: ponto do cafe cacheado (grupo nao varre por frame)
# e scan de inspecionavel com throttle no prompt da exploracao.
var _ponto_cafe_cache: Vector3 = Vector3.INF
var _inspecao_scan_t: float = 0.0
var _inspecao_scans: int = 0
var _inspecao_scan_pos: Vector3 = Vector3.INF
var _inspecao_scan_yaw: float = 0.0
# Onda 5: giro da inspecao conta p/ segunda acao por tipo;
# throttles de CPU por nivel (scan de interacao/sistemas
# lentos) com contadores pra QA medir sem chutar.
var _inspecao_giros: int = 0
var _interacao_scan_t: float = 0.0
var _interacao_scans: int = 0
var _interacao_scan_pos: Vector3 = Vector3.INF
var _interacao_scan_chave: String = ""
var _sistemas_lentos_t: float = 0.0
var _sistemas_lentos_rodadas: int = 0
var _kaick_subpassos_ultimo: int = 0
const SENTADO_Y: float = 0.06  # compensa bacia sentada afundada no assento
const CELULAR_MESA_POS := Vector3(2.8, 0.758, -12.92)
# Animação nomeada (frente de personagens) -> gesto atual equivalente,
# usado só se a API de animações ainda não existir no personagem.
const ANIM_FALLBACK: Dictionary = {
	"levantar_sofa": "suspiro", "sentar_sofa": "suspiro",
	"deitar_sofa": "suspiro", "levantar_mesa": "suspiro",
	"sentar_mesa": "suspiro", "deitar_cama": "suspiro",
	"levantar_cama": "suspiro", "espreguicar": "suspiro",
	"proteger_cabeca": "suspiro", "comer": "beber", "beber": "beber",
	"mexer_celular": "celular", "digitar": "celular",
	"servir_mesa": "servir",
	"beijar_cabeca": "beijo", "abracar": "beijo",
	"procurar_caixa": "olhar", "olhar_tv": "olhar",
	"abrir_porta": "enfase",
	"desligar_tv": "enfase", "pegar_prato": "enfase",
	"lavar_louca": "enfase", "guardar_mochila": "enfase",
	"pegar_controle": "enfase", "chamar": "enfase",
}
var _tv_malha: MeshInstance3D
# Ambiente da cidade viva (frente D): era/área + ducking sob diálogo.
var _ambiente_cidade: Node
var _voz_dialogo: Node  # VozDialogo (audio_sintetico, Frente AB)
# Boca sincronizada com a voz (Frente BQ): o VozDialogo não expõe
# envelope, mas o stream da fala é cacheado e legível — o envelope
# real sai do PCM uma vez por fala (no pré-aquecimento do intervalo,
# junto da síntese) em bins de 20ms; por frame é só indexar e chamar
# definir_fala_amplitude no corpo de quem fala. Sem envelope (rádio,
# contaminado, formato inesperado) a boca fica no procedural (-1).
const BOCA_BINS_POR_S: float = 50.0
const BOCA_CACHE_TETO: int = 10
var _boca_corpo: Node = null  # corpo recebendo o envelope agora
var _boca_envelope: PackedFloat32Array = PackedFloat32Array()
var _boca_t: float = 0.0  # s desde o início da voz (relógio real)
var _boca_cache: Dictionary = {}  # chave da fala -> envelope
var _boca_cache_ordem: Array[String] = []
# Resultado do último uso/fabricação na pausa (Frente BU): vai no
# `aviso` do painel de sobrevivência da HUD (BT) a cada atualização.
var _pausa_aviso_sobrevivencia: String = ""
var _dificuldade_runtime_ligada: bool = false
var _mult_sistemas_t: float = 0.0  # relógio dos multiplicadores
var _sobrecarregado_avisado: bool = false
var _fome_avisada: bool = false
var _sede_avisada: bool = false
var _area_audio: String = ""
var _dialogo_audio: bool = false
# Capítulo 1 "O Farol": capitulo1.gd manda em etapas/objetivos/
# diálogos (falas do roteiro; lacunas marcadas seguem marcadas);
# gameplay alimenta eventos físicos e executa os efeitos.
var _capitulo1: RefCounted
var _tv_material_original: Material
var _otim: Node
# Integração: referências cacheadas (antes get_node("CorpoMarley") 13x),
# FSM das etapas, sistemas do jogador, sons espaciais, lanterna de
# peito, luz de preenchimento do rosto e estado discreto do HUD.
var _corpo_marley: Node3D
var _rig: Node3D
var _fsm: RefCounted
var _jog: RefCounted  # sistemas/estado_jogador.gd via capitulo1
var _sons_espaciais: Node3D
var _lanterna: SpotLight3D
var _lanterna_acesa: bool = false
var _luz_rosto: OmniLight3D
var _objetivo_base: String = ""
var _extra_db: float = -60.0
# Isenção do duck de diálogo só pro som extra atual (explosão do
# prólogo, Frente BI/BE): o estrondo corta a legenda, não o
# contrário. Qualquer _tocar_extra seguinte sem a isenção volta ao
# duck normal; ao terminar de tocar, a isenção também cai.
var _extra_sem_duck: bool = false
var _camada_db: float = -60.0
var _duck_fator: float = 1.0
var _tensao_db: float = -60.0
var _luz_ambiente_ia: float = 0.45
var _morte_tratada: bool = false
# Rota do Farol (Frente I): Kaick ator, placa, escolha, suprimentos,
# estrutura cooperativa, concreto sem-volta, tela de conclusão.
var _kaick: Node3D
var _kaick_ativo: bool = false       # revelado e acompanhando
var _placa_feita: bool = false
var _escolha_ui: PanelContainer
var _suprimentos: Dictionary = {}    # id -> {no, item, pego}
var _suprimentos_pegos: int = 0
var _estrutura_saida: Node3D
var _estrutura_aberta: bool = false
var _concreto_sem_volta: Node3D
var _tela_fim: PanelContainer
var _rota_timers: Array = []         # [restante, Callable]
var _encontro_passo: int = 0
var _marley_parado_t: float = 0.0
var _primeiro_levantou: bool = false
var _confronto_fechado: bool = false
# Kaick acompanhando (Frente Y): steering com sondas físicas (sem
# navmesh pesado), separação, catch-up só fora de vista e estados
# cooperativos explícitos à prova de soft-lock/repetição.
const KAICK_RAIO: float = 0.34          # cápsula de sondagem do corpo
const KAICK_SEPARACAO: float = 1.15     # distância mínima do Marley
const KAICK_PONTO_SUSTENTAR := Vector3(65.95, 0.0, 33.0)
const KAICK_PONTO_BOCA := Vector3(66.1, 0.0, 33.0)  # espera ajuda
const ESTRUTURA_X_FECHADA: float = 66.8
const ESTRUTURA_X_ABERTA: float = 69.0
var _kaick_vel: Vector3 = Vector3.ZERO  # velocidade XZ suavizada
var _kaick_modo: String = "ausente"      # seguir/esperar/explorar/...
var _kaick_preso_t: float = 0.0         # sem progredir (obstáculo)
var _kaick_desvio_alvo: Vector3 = Vector3.ZERO
var _kaick_desvio_t: float = 0.0        # waypoint lateral anti-preso
var _kaick_lado: float = 1.0            # lado do slot de conversa
var _kaick_olhar_t: float = 0.0         # relógio do olhar em volta
var _kaick_waypoints: Array = []        # travessia cooperativa
var _kaick_metricas: Dictionary = {"reposicionamentos": 0,
	"desvios": 0, "preso_max_s": 0.0, "dist_min_marley": 99.0}
var _coop_estado: String = ""  # indo_sustentar/sustentando/aguardando/atravessando
var _coop_tempo: float = 0.0
var _dinamico_pendente: Array = []  # gatilhos opcionais aguardando fila livre
# Integrações (Frente M): pickups do mundo (pistola/máscara/kit) pelo
# mesmo botão de interação e estado do modo cutscene da otimização
# (dedup: _avaliar_lods só roda quando ativa/foco realmente mudam).
var _pickups: Dictionary = {}  # id -> {no, texto, pego}
# Arma na mão (Frente BO): prop preso ao osso pulso_d do Marley,
# um modelo por arma equipável, visível só o da equipada. O anexo
# mora na raiz do corpo, que o rebuild de LOD/era libera — por isso
# a sincronização recria quando a referência morre (ver
# _sincronizar_arma_mao, chamado por sinal e 1x/s no loop).
var _arma_anexo: BoneAttachment3D
var _arma_props: Dictionary = {}  # id -> Node3D
var _arma_mao_t: float = 0.0
var _otim_cutscene_ativa: bool = false
var _otim_cutscene_foco: Node3D


func _ready() -> void:
	_mundo = MundoScript.new()
	_mundo.name = "Mundo"
	add_child(_mundo)
	_mundo.montar()

	_marley = PlayerScript.new()
	_marley.name = "Marley"
	_marley.position = _mundo.pos_spawn
	_marley.rotation.y = PI * 0.5  # de frente pra cozinha; câmera respira na sala
	add_child(_marley)
	var colisao := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.34
	capsula.height = 1.9
	colisao.shape = capsula
	colisao.position = Vector3(0, 0.95, 0)
	_marley.add_child(colisao)
	var corpo: Node3D = PersonagemScript.new()
	corpo.name = "CorpoMarley"
	_marley.add_child(corpo)
	# Marley é quem a câmera vê de perto: LOD subdividido (>100k tris)
	# na Média/Alta; na Baixa cai pra malha completa (~37k).
	corpo.montar({
		"identidade": "marley",
		"altura": 1.9, "pele": Color(0.70, 0.54, 0.44),
		"camisa": Color(0.31, 0.36, 0.41), "calca": Color(0.24, 0.27, 0.36),
		"cabelo": Color(0.09, 0.06, 0.04), "olhos": Color(0.12, 0.32, 0.16),
		"cavanhaque": true, "volume": 1.05, "estilo_cabelo": "social",
		"idade": 0.12, "etnia_afr": 0.35, "etnia_asi": 0.1, "era": "antes",
		"lod": "perto" if Config.nivel_atual() >= 1 else "medio",
	})
	corpo.set("agachado", true)  # acorda soterrado, se arrastando
	_corpo_marley = corpo
	_marley.set("personagem", corpo)
	_marley.set("controle_ativo", false)
	_marley.set("ferido", true)

	_rig = CameraScript.new()
	_rig.name = "CameraRig"
	_rig.set("alvo", _marley)
	add_child(_rig)
	_rig.montar()

	_hud = HudScript.new()
	_hud.name = "HUD"
	_hud.set("marley", _marley)
	add_child(_hud)
	_hud.montar()
	_hud.interagir_pressionado.connect(_interagir)
	_hud.pausa_pressionado.connect(_alternar_pausa)
	# Girar/Devolver da inspecao: os sinais existiam no HUD mas
	# ninguem ouvia — os botoes eram decoracao.
	if _hud.has_signal("inspecao_girar"):
		_hud.inspecao_girar.connect(
			func() -> void: _girar_inspecao(1.0))
		_hud.inspecao_girar_esquerda.connect(
			func() -> void: _girar_inspecao(-1.0))
		_hud.inspecao_devolver.connect(_devolver_inspecao)
	_montar_pausa()
	_montar_audio()
	_montar_marta()
	_montar_contaminados()
	_montar_pickups()
	_montar_rota_farol()
	_montar_familia()
	_montar_fsm(Etapa.PROLOGO)
	# Ruído do corpo do Marley alimenta a IA (passo/pouso/escalada);
	# o som do passo em si continua do pool do player, por superfície.
	_marley.passo_dado.connect(_ao_passo_dado)
	_marley.pousou.connect(_ao_pousar)
	_marley.escalada_evento.connect(_ao_evento_escalada)
	Config.aplicar_qualidade()
	# Trilha noite/cafe pre-aquecida no carregamento: entrar() na
	# janela nao sintetiza 40 s de audio no frame da cutscene.
	call_deferred("_preaquecer_trilha")
	# Sons de movimento (passo/escalada/pouso) são do player (pool próprio,
	# superfície e fase sincronizadas) — não duplicar aqui.
	Config.qualidade_mudou.connect(_ao_mudar_qualidade)
	# Otimização: culling/LOD/setores/orçamento (frente E). Personagens
	# registrados com prioridade — perto (>100k) só pra quem está perto
	# e dentro do orçamento do nível (Baixa 0, Média 1, Alta 2).
	_otim = Otimizacao.new()
	_otim.name = "Otimizacao"
	add_child(_otim)
	_otim.iniciar(self)
	_otim.definir_alvo(_marley)
	_otim.registrar_interior(AABB(Vector3(-5, 0, -15.5), Vector3(10, 4, 9)))
	_registrar_lod_personagem(_corpo_marley, 100)
	for nome_ator: String in _atores.keys():
		_registrar_lod_personagem(_atores[nome_ator], 60)
	_registrar_lod_personagem(_marta, 50)
	# Kaick também entra no orçamento (foco de diálogo na praça pede
	# "perto" via definir_cutscene; oculto não conta nem troca).
	_registrar_lod_personagem(_kaick, 55)
	# Contaminados fora do LOD dinâmico: dormentes longe da câmera e o
	# rebuild de malha do personagem invalida referências internas
	# (olhos) — corpo médio fixo é o custo certo pra 4 NPCs de área.
	# Lanterna/luz de rosto depois da auditoria da otimização: luz
	# posicional registrada em setor seria desligada por distância.
	_montar_lanterna_e_luz()
	# Checkpoint válido além do prólogo retoma de onde parou (save via
	# core/salvamento); sem save, o prólogo roda palavra por palavra.
	var salvo: Dictionary = _ler_checkpoint()
	if not salvo.is_empty():
		_restaurar_checkpoint(salvo)
	else:
		_iniciar_prologo()


func _preaquecer_trilha() -> void:
	# Async (worker): o deferred sincronico travava segundos no
	# carregamento; a camada "completa" fria travava na janela.
	Audio.preaquecer_trilha_async()


func _registrar_lod_personagem(corpo: Node, prioridade: int) -> void:
	if corpo == null or not corpo.has_method("definir_lod"):
		return
	_otim.registrar_personagem(corpo, prioridade,
		func(lod: String) -> void: corpo.definir_lod(lod))


## Modo cutscene/diálogo da otimização (Frente L): foco (quem fala) e
## Marley em "perto", orçamento maior; false devolve a política
## agressiva de gameplay. Dedup aqui porque cada chamada reavalia
## LODs — fala seguida do mesmo ator não reavalia à toa.
func _definir_cutscene_otim(ativa: bool, foco: Node3D = null) -> void:
	if not ativa:
		foco = null
	if ativa == _otim_cutscene_ativa and foco == _otim_cutscene_foco:
		return
	_otim_cutscene_ativa = ativa
	_otim_cutscene_foco = foco
	if _otim != null and _otim.has_method("definir_cutscene"):
		_otim.definir_cutscene(ativa, foco)


## Quem fala numa legenda ("MARLEY: ...", "[rádio] AMARIC: ...") ->
## nó registrado no orçamento de LOD. Narração/rádio/TV: Marley (é
## quem a câmera acompanha; Amaric do rádio nem está em cena).
func _foco_da_fala(legenda: String) -> Node3D:
	var texto: String = legenda.to_upper()
	if texto.begins_with("MARLEY:"):
		return _corpo_marley
	if texto.contains("KAIQUE:") or texto.contains("KAICK:") \
			or texto.begins_with("DESCONHECIDO:"):
		return _kaick
	if texto.contains("MARTA:") or texto.begins_with("VIZINHA:"):
		return _marta
	for nome: String in ["amaric", "marquise", "josias"]:
		if texto.contains(nome.to_upper() + ":") \
				and _etapa == Etapa.PROLOGO:
			return _atores.get(nome)
	return _corpo_marley


## Pré-aquecimento escalonado durante o prólogo (fila do otimizacao,
## 1 tarefa/0,12s, dedup por rótulo): os LODs que Marta/Kaick vão
## trocar na aproximação/resgate/encontro e os dos contaminados
## nascem quentes no cache, sem hitch frio no encontro. As opções
## replicam o que personagem.gd entrega ao corpo_humano (idade
## padrão 0,18 e sujeira_pele da era) — é a chave do cache.
func _agendar_preaquecimento_personagens() -> void:
	if _otim == null or not _otim.has_method("agendar_preaquecimento"):
		return
	var fila: Array = []  # [opcoes, sujeira_pele, rotulo]
	for i: int in CONTAMINADOS_AREA.size():
		for lod: String in ["distante", "perto"]:
			fila.append([_opcoes_contaminado(CONTAMINADOS_AREA[i]),
				0.9, "contaminado%d:%s" % [i + 1, lod]])
	for lod: String in ["distante", "longe", "perto"]:
		fila.append([_opcoes_kaick(), 0.42, "kaick:" + lod])
	# Marta por último: é o encontro mais próximo do fim do prólogo,
	# fica no topo do LRU do cache.
	for lod: String in ["distante", "longe", "perto"]:
		fila.append([_opcoes_marta(), 0.42, "marta:" + lod])
	for item: Array in fila:
		var opcoes: Dictionary = (item[0] as Dictionary).duplicate()
		opcoes["lod"] = String(item[2]).split(":")[1]
		opcoes["sujeira_pele"] = float(item[1])
		if not opcoes.has("idade"):
			opcoes["idade"] = 0.18
		_otim.agendar_preaquecimento(
			CorpoHumano.preaquecer.bind(opcoes), String(item[2]))


## Qualidade manda no LOD do Marley (perto >100k só com folga).
func _ao_mudar_qualidade(nivel: int) -> void:
	# Onda 15: alcance da lanterna acompanha o nivel na
	# troca (antes so nascia com o nivel do montar; baixar
	# pra Baixa no meio do capitulo mantinha o feixe da
	# Alta). Assentado nao reescreve.
	if _lanterna != null:
		var alcance_novo: float = Otimizacao.alcance_lanterna(nivel)
		if not is_equal_approx(alcance_novo, _lanterna.spot_range):
			_lanterna.spot_range = alcance_novo
			_lanterna_alcance_escritas += 1
	if _corpo_marley != null and _corpo_marley.has_method("definir_lod"):
		_corpo_marley.definir_lod("perto" if nivel >= 1 else "medio")
	if _voz_dialogo != null:
		_voz_dialogo.definir_qualidade(nivel)
	# Trocar de nivel invalida o pre-aquecimento (a chave da voz
	# carrega a qualidade): reagenda async as falas da fila e o
	# proximo passo do prologo, senao a proxima fala sintetiza
	# fria sincrona no frame da legenda (onda 3).
	# Onda 17: mesmo teto do _dizer — trocar de nivel no
	# meio de cutscene longa enfileirava a cena inteira no
	# worker (disputa de CPU com o jogo); o intervalo entre
	# falas pre-aquece a seguinte de qualquer forma.
	var teto_qual: int = _teto_preaquecer_voz(nivel)
	for i_qual: int in mini(teto_qual, _falas.size()):
		var fala: Array = _falas[i_qual]
		_preaquecer_voz_boca(String(fala[0]),
			maxf(float(fala[1]),
				Prologo.duracao_legenda(String(fala[0]))), "neutro")
	if _etapa == Etapa.PROLOGO and _passo_i + 1 < _passos.size():
		var proximo: Array = _passos[_passo_i + 1]
		_preaquecer_voz_boca(String(proximo[1]),
			Prologo.duracao_exibicao(proximo),
			_emocao_da_acao(String(proximo[4])))


func _montar_audio() -> void:
	_som_ambiente = AudioStreamPlayer.new()
	add_child(_som_ambiente)
	_som_extra = AudioStreamPlayer.new()
	add_child(_som_extra)
	_som_camada = AudioStreamPlayer.new()
	add_child(_som_camada)
	_chiado = AudioStreamPlayer.new()
	_chiado.stream = Audio.chiado_radio()
	_chiado.volume_db = -16.0
	add_child(_chiado)
	# Cidade viva: loops por era/área + eventos distantes, com
	# crossfade e ducking. Pré-aquece as bases do prólogo e do
	# pós-bomba em segundo plano (1 som a cada 0,22s, sem engasgo).
	_ambiente_cidade = Audio.criar_ambiente_cidade()
	add_child(_ambiente_cidade)
	# Sons posicionais (contaminado/tiro/impacto/interação no mundo).
	_sons_espaciais = Audio.criar_sons_espaciais()
	add_child(_sons_espaciais)
	# Voz sintética provisória por personagem (Frente AB + A/200):
	# vocaliza a legenda e termina antes dela sair; WhatsApp/rubrica
	# recusam, TV/jornalista vocaliza broadcast, [rádio] abafa.
	# Ducking continua do gameplay.
	_voz_dialogo = Audio.criar_voz_dialogo()
	add_child(_voz_dialogo)
	# Trilha da noite por camadas (violao na casa, piano assume
	# na janela): controlador com fade/duck proprios. Antes o
	# cafe tocava "completa" no _som_camada e o loop principal
	# sobrescrevia o volume com _camada_db todo frame.
	_trilha_noite = Audio.criar_trilha_noite()
	_trilha_noite.volume_db = -17.0
	add_child(_trilha_noite)
	_voz_dialogo.definir_qualidade(Config.nivel_atual())
	Audio.preaquecer_ambiente_cidade(true, "casa")
	Audio.preaquecer_ambiente_cidade(false, "casa")


## Emoção da voz quando a encenação já a declara (expr_* do passo);
## sem marcador, neutro aqui — quem toca infere do texto da legenda
## (_emocao_resolvida). Roteiro intacto: a voz interpreta, não edita.
func _emocao_da_acao(acao: String) -> String:
	# Perf (onda 9): leitura pura da acao cacheada por
	# texto exato (teto 32, despeja metade) — a cadeia
	# de ~70 "in" nao roda de novo a cada fala do passo.
	if _cache_emocao_acao.has(acao):
		_cache_emocao_acao_hits += 1
		# Perf (onda 10): hit promove pra cauda (LRU).
		var guardada_acao: String = String(_cache_emocao_acao[acao])
		_cache_emocao_acao.erase(acao)
		_cache_emocao_acao[acao] = guardada_acao
		return guardada_acao
	var resultado: String = _emocao_da_acao_sem_cache(acao)
	if _cache_emocao_acao.size() >= 32:
		for chave: String in _cache_emocao_acao.keys().slice(0, 16):
			_cache_emocao_acao.erase(chave)
	_cache_emocao_acao[acao] = resultado
	return resultado


func _emocao_da_acao_sem_cache(acao: String) -> String:
	if "expr_medo" in acao:
		return "medo"
	if "expr_tristeza" in acao or "expr_sofrimento" in acao:
		return "tristeza"
	if "expr_raiva" in acao:
		return "raiva"
	if "expr_alegria" in acao:
		return "alegria"
	if "expr_surpresa" in acao:
		return "surpresa"
	if "expr_carinho" in acao:
		return "carinho"
	if "expr_cansaco" in acao:
		return "cansaco"
	if "expr_urgencia" in acao:
		return "urgencia"
	# Expressoes das ondas 2-3 viram emocao de voz propria
	# (audio_sintetico EMOCOES_VOZ), nao caem no neutro.
	if "expr_ansiedade" in acao:
		return "ansiedade"
	if "expr_panico" in acao:
		return "panico"
	if "expr_luto" in acao:
		return "choro"
	if "expr_culpa" in acao:
		return "culpa"
	if "expr_frustracao" in acao:
		return "frustracao"
	# Determinacao de estudo (onda 14) antes da generica:
	# "expr_determinacao_estudo" contem "expr_determinacao".
	if "expr_determinacao_estudo" in acao:
		return "determinacao_estudo"
	if "expr_determinacao" in acao or "expr_orgulho" in acao:
		return "determinacao"
	if "expr_esperanca" in acao:
		return "esperanca"
	if "expr_gratidao" in acao:
		return "gratidao"
	if "expr_ternura" in acao:
		return "carinho"
	if "expr_serenidade" in acao:
		return "serenidade"
	if "expr_curiosidade" in acao:
		return "curiosidade"
	if "expr_nojo" in acao:
		return "nojo"
	if "expr_tedio" in acao:
		return "cansaco"
	# Expressoes da onda 4 viram emocao de voz propria (onda 5).
	if "expr_saudade" in acao:
		return "saudade"
	if "expr_desamparo" in acao:
		return "desamparo"
	if "expr_teimosia" in acao:
		return "teimosia"
	if "expr_impaciencia" in acao:
		return "impaciencia"
	if "expr_duvida" in acao:
		return "duvida"
	if "expr_confianca" in acao:
		return "confianca"
	# Sonolencia (onda 11) antes do sono: "expr_sonolencia"
	# contem "expr_sono" como substring.
	if "expr_sonolencia" in acao:
		return "sonolencia"
	if "expr_sono" in acao:
		return "sono"
	if "expr_frio" in acao:
		return "frio"
	# Expressoes da onda 5 viram emocao de voz propria (onda 6;
	# carinho ja existia e esta acima).
	if "expr_desespero" in acao:
		return "desespero"
	if "expr_coragem" in acao:
		return "coragem"
	if "expr_irritacao" in acao:
		return "irritacao"
	if "expr_alerta" in acao:
		return "alerta"
	if "expr_calor" in acao:
		return "calor"
	if "expr_fome" in acao:
		return "fome"
	if "expr_sede" in acao:
		return "sede"
	# Expressoes da onda 6 viram emocao de voz propria (onda 7).
	if "expr_admiracao" in acao:
		return "admiracao"
	if "expr_desapontamento" in acao:
		return "desapontamento"
	if "expr_empolgacao" in acao:
		return "empolgacao"
	if "expr_constrangimento" in acao:
		return "constrangimento"
	if "expr_enjoo" in acao:
		return "enjoo"
	if "expr_pressa" in acao:
		return "pressa"
	if "expr_dor_contida" in acao:
		return "dor_contida"
	if "expr_vigilia" in acao:
		return "vigilia"
	# Expressoes da onda 7 viram emocao de voz propria (onda 8).
	if "expr_melancolia" in acao:
		return "melancolia"
	if "expr_euforia" in acao:
		return "euforia"
	if "expr_timidez" in acao:
		return "timidez"
	if "expr_preocupacao" in acao:
		return "preocupacao"
	if "expr_assombro" in acao:
		return "assombro"
	if "expr_resignacao" in acao:
		return "resignacao"
	if "expr_saciedade" in acao:
		return "saciedade"
	if "expr_desdem" in acao:
		return "desdem"
	# Expressoes da onda 8 viram emocao de voz propria (onda 9).
	if "expr_nostalgia" in acao:
		return "nostalgia"
	if "expr_encanto" in acao:
		return "encanto"
	if "expr_apreensao" in acao:
		return "apreensao"
	if "expr_contemplacao" in acao:
		return "contemplacao"
	if "expr_arrependimento" in acao:
		return "arrependimento"
	if "expr_incredulidade" in acao:
		return "incredulidade"
	if "expr_satisfacao" in acao:
		return "satisfacao"
	if "expr_acolhimento" in acao:
		return "acolhimento"
	# Expressoes da onda 9 viram emocao de voz propria (onda 10).
	if "expr_entusiasmo" in acao:
		return "entusiasmo"
	if "expr_hesitacao" in acao:
		return "hesitacao"
	if "expr_protecao" in acao:
		return "protecao"
	if "expr_despedida" in acao:
		return "despedida"
	if "expr_reencontro" in acao:
		return "reencontro"
	if "expr_apetite" in acao:
		return "apetite"
	if "expr_descanso" in acao:
		return "descanso"
	if "expr_pertencimento" in acao:
		return "pertencimento"
	# Expressoes da onda 10 viram emocao de voz propria (onda 11).
	if "expr_aconchego" in acao:
		return "aconchego"
	if "expr_inquietacao" in acao:
		return "inquietacao"
	if "expr_devaneio" in acao:
		return "devaneio"
	if "expr_cumplicidade" in acao:
		return "cumplicidade"
	if "expr_estranheza" in acao:
		return "estranheza"
	if "expr_mansidao" in acao:
		return "mansidao"
	if "expr_aperto_peito" in acao:
		return "aperto_peito"
	if "expr_leveza" in acao:
		return "leveza"
	# Expressoes da onda 11 viram emocao de voz propria (onda 12).
	if "expr_abrigo" in acao:
		return "abrigo"
	if "expr_sobressalto" in acao:
		return "sobressalto"
	if "expr_intimidade" in acao:
		return "intimidade"
	if "expr_pudor" in acao:
		return "pudor"
	if "expr_desvelo" in acao:
		return "desvelo"
	if "expr_quietude" in acao:
		return "quietude"
	if "expr_aguardo" in acao:
		return "aguardo"
	# Expressoes da onda 12 viram emocao de voz propria
	# (onda 13).
	if "expr_realizacao" in acao:
		return "realizacao"
	if "expr_desafogo" in acao:
		return "desafogo"
	if "expr_empenho" in acao:
		return "empenho"
	if "expr_distracao" in acao:
		return "distracao"
	if "expr_perplexidade" in acao:
		return "perplexidade"
	if "expr_zelo" in acao:
		return "zelo"
	if "expr_afobacao" in acao:
		return "afobacao"
	if "expr_relaxamento" in acao:
		return "relaxamento"
	# Expressoes da onda 13 viram emocao de voz propria
	# (onda 14).
	if "expr_contentamento" in acao:
		return "contentamento"
	if "expr_sossego" in acao:
		return "sossego"
	if "expr_expectativa" in acao:
		return "expectativa"
	if "expr_cordialidade" in acao:
		return "cordialidade"
	if "expr_atencao" in acao:
		return "atencao"
	if "expr_receio" in acao:
		return "receio"
	if "expr_descontracao" in acao:
		return "descontracao"
	if "expr_apreco" in acao:
		return "apreco"
	# Expressoes da onda 14 viram emocao de voz propria
	# (onda 15): rosto e voz dizem a mesma coisa.
	if "expr_foco_estudo" in acao:
		return "foco_estudo"
	if "expr_interesse" in acao:
		return "interesse"
	if "expr_compreensao" in acao:
		return "compreensao"
	if "expr_confusao_estudo" in acao:
		return "confusao_estudo"
	if "expr_esforco_mental" in acao:
		return "esforco_mental"
	if "expr_alivio_estudo" in acao:
		return "alivio_estudo"
	if "expr_espanto_estudo" in acao:
		return "espanto_estudo"
	# determinacao_estudo lida antes da generica, acima.
	return "neutro"


## Emoção final da fala: declarada pela encenação manda; neutra
## infere do texto/momento (léxico + pontuação no audio_sintetico).
## Pré-aquecer, tocar e envelope resolvem igual — cache e boca
## batem com a voz que toca.
func _emocao_resolvida(legenda: String, emocao: String) -> String:
	if emocao != "" and emocao != "neutro":
		return emocao
	return Audio.emocao_inferida(legenda)


## Para a voz ao pular/interromper: fade limpo, nada vaza pra cena
## seguinte nem pro intervalo entre falas. A boca desliga junto
## (amplitude volta a -1 e o falando que ligamos cai) — pular nunca
## deixa boca mexendo no silêncio.
func _parar_voz() -> void:
	_desligar_boca()
	if _voz_dialogo != null:
		_voz_dialogo.parar_voz()


## Corpo em cena de quem fala na legenda, ou null sem boca:
## WhatsApp/rubrica (personagem_da_legenda recusa), TV (voz vem do
## aparelho, sem corpo), rádio (voz
## sem corpo em cena) e contaminado (sem corpo único). Família só
## no prólogo — depois ela está escondida e a voz é do rádio.
func _corpo_falante(legenda: String) -> Node:
	if legenda.strip_edges().begins_with("[rádio"):
		return null
	match Audio.personagem_da_legenda(legenda):
		"marley":
			return _corpo_marley
		"kaick":
			return _kaick
		"marta":
			return _marta
		"amaric", "marquise", "josias":
			if _etapa == Etapa.PROLOGO:
				return _atores.get(
					Audio.personagem_da_legenda(legenda))
	return null


## Envelope real da voz da fala: pico do PCM por bin de 20ms,
## mapeado pra 0..1 (pausa/consoante fechada perto de 0, vogal
## tônica perto de 1). Mesmo stream que o tocar_voz toca (cache do
## audio_sintetico acerta: mesmos argumentos), stride 3 no pico —
## medido igual ao stride 1 e ~4x mais barato. Cache FIFO pequeno;
## vazio = sem envelope, boca procedural.
func _envelope_da_voz(legenda: String, duracao: float,
		emocao: String) -> PackedFloat32Array:
	emocao = _emocao_resolvida(legenda, emocao)
	var chave: String = "%s|%.1f|%s|%d" % [legenda,
		snappedf(duracao, 0.1), emocao, Config.nivel_atual()]
	if _boca_cache.has(chave):
		# Perf (onda 11): hit promove pra cauda (LRU) — o
		# envelope da fala repetida da cena nao e despejado
		# pela fala antiga so por ter nascido cedo.
		_boca_cache_ordem.erase(chave)
		_boca_cache_ordem.append(chave)
		return _boca_cache[chave]
	var envelope := PackedFloat32Array()
	var stream: AudioStreamWAV = Audio.voz_fala("", legenda,
		duracao, emocao, Config.nivel_atual())
	if stream != null and not stream.stereo \
			and stream.format == AudioStreamWAV.FORMAT_16_BITS:
		var dados: PackedByteArray = stream.data
		var amostras: int = dados.size() / 2
		var por_bin: int = maxi(1,
			int(float(stream.mix_rate) / BOCA_BINS_POR_S))
		envelope.resize(int(ceil(float(amostras) / float(por_bin))))
		var i: int = 0
		while i < amostras:
			var valor: float = absf(
				float(dados.decode_s16(i * 2)) / 32767.0)
			var bin_i: int = i / por_bin
			if valor > envelope[bin_i]:
				envelope[bin_i] = valor
			i += 3
		for b: int in envelope.size():
			envelope[b] = pow(clampf(
				(envelope[b] - 0.02) / 0.55, 0.0, 1.0), 0.75)
	_boca_cache[chave] = envelope
	_boca_cache_ordem.append(chave)
	while _boca_cache_ordem.size() > BOCA_CACHE_TETO:
		_boca_cache.erase(_boca_cache_ordem.pop_front())
	return envelope


## Pre-aquece a voz no worker (onda 3): antes a sintese fria
## sincrona de 124-177ms caia no frame do intervalo. O envelope
## da boca nasce no tocar, varrendo o PCM ja em cache (stride 3,
## ~1-3ms) — barato perto da sintese que saiu da main thread.
## Quantas falas futuras pre-aquecer de uma vez por nivel
## grafico: o worker e 1 por vez e disputa CPU com o jogo —
## na Baixa (aparelho fraco) so as 2 proximas; o intervalo
## entre falas pre-aquece a seguinte, nenhuma fala fica fria
## por falta de fila, so nao enfileira a cena inteira.
func _teto_preaquecer_voz(nivel: int) -> int:
	match clampi(nivel, 0, 2):
		0:
			return 2
		1:
			return 4
		_:
			return 99


func _preaquecer_voz_boca(legenda: String, duracao: float,
		emocao: String) -> void:
	emocao = _emocao_resolvida(legenda, emocao)
	Audio.preaquecer_voz_async("", legenda, duracao, emocao,
		Config.nivel_atual())


## Toca a voz da legenda e liga a boca de quem fala no envelope
## dela. Recusa do sistema (WhatsApp/TV/rubrica) ou falante sem
## corpo em cena (rádio) = nenhuma boca. Fora do prólogo ninguém
## ligava o falando — é aqui, só no ator falante, e desliga no
## fim da voz/intervalo/pular (ver _desligar_boca).
func _tocar_voz_com_boca(legenda: String, duracao: float,
		emocao: String = "neutro") -> void:
	emocao = _emocao_resolvida(legenda, emocao)
	_desligar_boca()
	if _voz_dialogo == null:
		return
	if not _voz_dialogo.tocar_voz("", legenda, duracao, emocao):
		return
	var corpo: Node = _corpo_falante(legenda)
	if corpo == null or not corpo.has_method(
			"definir_fala_amplitude"):
		return
	_boca_corpo = corpo
	_boca_envelope = _envelope_da_voz(legenda, duracao, emocao)
	_boca_t = 0.0
	corpo.set("falando", true)
	# Envelope vazio: -1 mantém o procedural do personagem.
	corpo.definir_fala_amplitude(
		0.0 if not _boca_envelope.is_empty() else -1.0)


## Desliga a boca: amplitude volta a -1 (procedural) e o falando
## cai — no intervalo a boca está fechada e quieta, nunca mexendo
## no respiro. Idempotente (intervalo, fim e pular chamam).
func _desligar_boca() -> void:
	if _boca_corpo != null and is_instance_valid(_boca_corpo):
		if _boca_corpo.has_method("definir_fala_amplitude"):
			_boca_corpo.definir_fala_amplitude(-1.0)
		_boca_corpo.set("falando", false)
	_boca_corpo = null
	_boca_envelope = PackedFloat32Array()
	_boca_t = 0.0


## Por frame: um índice e uma chamada no falante — custo nulo.
## Relógio real (delta sem teto): a voz toca em tempo real, o
## teto de 0,05s é só do relógio de cena/legenda. Envelope acabou
## = voz acabou (ela termina antes da legenda sair): desliga e a
## boca fecha no resto da exibição.
func _atualizar_boca(delta: float) -> void:
	if _boca_corpo == null:
		return
	if not is_instance_valid(_boca_corpo):
		_desligar_boca()
		return
	if _boca_envelope.is_empty():
		return  # sem envelope: falando ligado, boca procedural
	_boca_t += delta
	var bin_i: int = int(_boca_t * BOCA_BINS_POR_S)
	if bin_i >= _boca_envelope.size():
		_desligar_boca()
		return
	# Perf (onda 11): amplitude escrita na taxa do nivel
	# (otimizacao fonte unica); o bin anda pelo relogio
	# real, so a escrita respira na Baixa/Media.
	_boca_escrita_t = maxf(0.0, _boca_escrita_t - delta)
	if _boca_escrita_t > 0.0:
		return
	_boca_escrita_t = Otimizacao.intervalo_boca_amplitude(
		Config.nivel_atual())
	_boca_corpo.definir_fala_amplitude(_boca_envelope[bin_i])
	_boca_escritas += 1


## Liga era/área do ambiente da cidade (só chama em mudança).
func _audio_era_area(antes: bool, area: String, intensidade: float = 1.0) -> void:
	if _ambiente_cidade == null:
		return
	var chave: String = ("antes:" if antes else "depois:") + area
	if chave != _area_audio:
		_area_audio = chave
		_ambiente_cidade.definir_era_area(antes, area)
		if _sons_espaciais != null and _sons_espaciais.has_method("definir_interior"):
			_sons_espaciais.definir_interior(area == "casa")
	_ambiente_cidade.definir_intensidade(intensidade)


## Opções dos atores nomeados num lugar só: identidade explícita
## (docs/personagens.md — aposenta a inferência por combinação) e a
## MESMA dict alimenta montar() e o pré-aquecimento de LOD, senão o
## cache do corpo_humano (chave = opções completas) não acerta.
func _opcoes_marta() -> Dictionary:
	return {
		"identidade": "vizinha",
		"altura": 1.58, "pele": Color(0.62, 0.44, 0.34), "feminino": true,
		"camisa": Color(0.55, 0.4, 0.42), "calca": Color(0.36, 0.3, 0.38), "era": "depois",
		"cabelo": Color(0.45, 0.42, 0.4), "largura": 1.12, "idade": 0.72,
	}


func _opcoes_kaick() -> Dictionary:
	return {
		"identidade": "kaick", "oculos": true,
		"altura": 1.75, "pele": Color(0.58, 0.42, 0.32),
		"camisa": Color(0.24, 0.3, 0.26), "calca": Color(0.2, 0.2, 0.24),
		"cabelo": Color(0.08, 0.06, 0.05), "cavanhaque": true,
		"estilo_cabelo": "cacheado", "era": "depois", "perfil": "kaick",
	}


func _opcoes_contaminado(def: Dictionary) -> Dictionary:
	return {
		"identidade": "contaminado",
		"altura": float(def["altura"]), "pele": def["pele"],
		"camisa": def["camisa"], "calca": Color(0.22, 0.22, 0.2),
		"cabelo": Color(0.12, 0.1, 0.08), "largura": 0.84,
		"contaminado": true, "sujeira": 0.9, "era": "depois",
	}


func _montar_marta() -> void:
	_marta = PersonagemScript.new()
	_marta.name = "DonaMarta"
	_marta.position = _mundo.pos_marta + Vector3(0, 0.05, -0.4)
	_marta.rotation.y = 0.5
	add_child(_marta)
	_marta.montar(_opcoes_marta())
	_marta.set("agachado", true)  # presa sob a viga


## Quatro contaminados de verdade (contaminado_no + IA pura + grupo):
## corpo visual filho, sinais ligados em saúde/áudio/HUD. Nascem
## dormentes (invisíveis, sem processar) — o encontro acorda no mesmo
## gatilho de suspense de antes (etapa MERCADO, x > 27), então a
## sequência e as falas não mudam; o que muda é que agora eles ouvem,
## veem, investigam, perseguem e atacam de verdade.
func _montar_contaminados() -> void:
	_grupo_alerta = GrupoAlerta.new()
	for i: int in CONTAMINADOS_AREA.size():
		var def: Dictionary = CONTAMINADOS_AREA[i]
		var no: CharacterBody3D = ContaminadoNo.new()
		no.name = "Contaminado%d" % (i + 1)
		no.position = def["pos"]
		no.rotation.y = float(def["rot"])
		add_child(no)
		var corpo: Node3D = PersonagemScript.new()
		corpo.name = "Corpo"
		no.add_child(corpo)
		corpo.montar(_opcoes_contaminado(def))
		corpo.set("curvado", true)
		corpo.set("sentado", bool(def["sentado"]))
		var rot: float = float(def["rot"])
		var params: Dictionary = {"seed": int(def["seed"]),
			"dificuldade": _dificuldade_atual(),
			"agressividade": float(def["agressividade"]),
			"sentado": bool(def["sentado"]),
			# Frente da IA = frente do corpo (senão enxerga de costas).
			"frente": Vector3(sin(rot), 0.0, cos(rot))}
		if def.has("waypoints"):
			params["waypoints"] = def["waypoints"]
		no.configurar(params, _marley, _grupo_alerta)
		# Provedor próprio: o raycast interno do nó monta o exclude com
		# append() numa propriedade (não escreve de volta), então o raio
		# sempre bate no Marley e a IA nunca enxerga. Aqui o exclude vai
		# numa atribuição só. (Correção na origem: contaminado_no.gd.)
		no.definir_provedor_contexto(_contexto_contaminado.bind(no))
		no.ataque_acertou.connect(_ao_ataque_contaminado.bind(no))
		no.ataque_iniciado.connect(_ao_contaminado_atacar.bind(no))
		no.estado_mudou.connect(_ao_contaminado_estado.bind(no))
		no.recuou_ferido.connect(_ao_contaminado_ferido.bind(no))
		no.neutralizado.connect(_ao_contaminado_neutralizado.bind(no))
		no.visible = false
		no.process_mode = Node.PROCESS_MODE_DISABLED
		_contaminados.append(no)
		_corpos_contaminados.append(corpo)


## Modelo simples e legível de cada arma equipável, construído ao
## longo de +Z (frente do personagem; cano/lâmina pra +Z, origem na
## empunhadura). Mesmo modelo no pickup do mundo e na mão do Marley
## — o que ele pega é o que aparece na mão. Sem colisão (prop),
## isento da otimização (não funde nem some por setor).
func _modelo_arma(id: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Arma_" + id
	raiz.set_meta("otim_isento", true)
	var metal := Color(0.13, 0.13, 0.15)
	var madeira := Color(0.32, 0.20, 0.12)
	match id:
		"faca":
			C.caixa(raiz, "Cabo", Vector3(0, 0, -0.05),
				Vector3(0.035, 0.045, 0.11), madeira, false,
				Vector3.ZERO, 0.8)
			C.caixa(raiz, "Guarda", Vector3(0, 0, 0.02),
				Vector3(0.07, 0.015, 0.02), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.caixa(raiz, "Lamina", Vector3(0, 0.005, 0.14),
				Vector3(0.012, 0.05, 0.22), Color(0.62, 0.64, 0.66),
				false, Vector3.ZERO, 0.3, 0.8)
			C.caixa(raiz, "Ponta", Vector3(0, 0.0, 0.27),
				Vector3(0.012, 0.04, 0.05), Color(0.62, 0.64, 0.66),
				false, Vector3(45, 0, 0), 0.3, 0.8)
		"pistola":
			C.caixa(raiz, "Ferrolho", Vector3(0, 0.03, 0.05),
				Vector3(0.045, 0.055, 0.20), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.cilindro(raiz, "Cano", Vector3(0, 0.035, 0.17),
				0.016, 0.016, 0.05, metal, false, Vector3(90, 0, 0),
				10, 0.45)
			C.caixa(raiz, "Cabo", Vector3(0, -0.06, -0.045),
				Vector3(0.04, 0.13, 0.055), Color(0.2, 0.18, 0.17),
				false, Vector3(12, 0, 0), 0.7)
			C.caixa(raiz, "GuardaMato", Vector3(0, -0.025, 0.03),
				Vector3(0.012, 0.045, 0.07), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.caixa(raiz, "Mira", Vector3(0, 0.068, 0.13),
				Vector3(0.01, 0.02, 0.015), metal, false,
				Vector3.ZERO, 0.45, 0.65)
		"espingarda":
			C.caixa(raiz, "Receptor", Vector3.ZERO,
				Vector3(0.055, 0.075, 0.24), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.cilindro(raiz, "Cano", Vector3(0, 0.025, 0.36),
				0.021, 0.021, 0.52, metal, false, Vector3(90, 0, 0),
				12, 0.45)
			C.cilindro(raiz, "TuboCarregador",
				Vector3(0, -0.028, 0.30), 0.017, 0.017, 0.42,
				metal, false, Vector3(90, 0, 0), 10, 0.45)
			C.caixa(raiz, "Bomba", Vector3(0, -0.032, 0.24),
				Vector3(0.06, 0.055, 0.17), madeira, false,
				Vector3.ZERO, 0.8)
			C.caixa(raiz, "Coronha", Vector3(0, -0.045, -0.26),
				Vector3(0.05, 0.11, 0.30), madeira, false,
				Vector3(-8, 0, 0), 0.8)
			C.caixa(raiz, "Soleira", Vector3(0, -0.065, -0.41),
				Vector3(0.052, 0.13, 0.02), Color(0.16, 0.15, 0.15),
				false, Vector3(-8, 0, 0), 0.7)
	return raiz


## Arma equipada aparece na mão direita (osso pulso_d); as outras
## somem. Recria o anexo se o rebuild de LOD/era do corpo liberou
## a raiz antiga (referência morta nunca é reusada). No prólogo
## nada aparece — arma é do pós-bomba. Palma medida nas juntas do
## corpo (pulso_d -> base dos dedos ≈ (-0,05; -0,06; -0,04)).
func _sincronizar_arma_mao() -> void:
	if _corpo_marley == null:
		return
	if not is_instance_valid(_arma_anexo):
		var esqueleto := _corpo_marley.find_child("Esqueleto", true,
			false) as Skeleton3D
		if esqueleto == null or esqueleto.find_bone("pulso_d") < 0:
			return
		_arma_anexo = BoneAttachment3D.new()
		_arma_anexo.name = "AnexoArmaMao"
		_arma_anexo.bone_name = "pulso_d"
		esqueleto.add_child(_arma_anexo)
		_arma_props.clear()
		for id_arma: String in ["faca", "pistola", "espingarda"]:
			var prop: Node3D = _modelo_arma(id_arma)
			prop.name = "ArmaMao_" + id_arma
			prop.position = Vector3(-0.04, -0.05, -0.01)
			prop.rotation_degrees = Vector3(8, 0, 0)
			prop.visible = false
			_arma_anexo.add_child(prop)
			_arma_props[id_arma] = prop
	var equipada: String = _jog.inventario.arma_equipada() \
		if _jog != null else ""
	# Porte/empunhadura (Frente BY): mesma sincronização do prop —
	# pickup/troca (arma_trocada), etapa (_ir_etapa), restore e o
	# tick de 1x/s passam todos por aqui. No prólogo, mão vazia.
	_corpo_marley.definir_arma_porte(
		equipada if _etapa != Etapa.PROLOGO else "")
	for id_prop: String in _arma_props.keys():
		var prop_no: Node3D = _arma_props[id_prop]
		if is_instance_valid(prop_no):
			prop_no.visible = id_prop == equipada \
				and _etapa != Etapa.PROLOGO


## Animação corporal existente de arma (trocar_equipamento /
## recarregar do personagem.gd), só no pós-bomba e fora de
## cutscene — gesto de cutscene/prólogo nunca é atropelado.
func _animar_arma(nome: String, duracao: float = -1.0) -> void:
	if _etapa == Etapa.PROLOGO or _em_cutscene \
			or _corpo_marley == null:
		return
	_corpo_marley.tocar_animacao(nome, duracao)


## Pickups do pós-bomba (pistola/máscara/kit/espingarda) pelo mesmo
## botão de interação: máscara no caminho da área comercial (antes
## da radiação do mercado), pistola sobre o balcão do Mercado Ultra
## (risco/recompensa entre os contaminados), kit na avenida do
## farol entre a viga e o carro. Sem colisão (não bloqueiam rota),
## ocultos no prólogo, estado salvo no checkpoint. Pegar já deixa
## utilizável (máscara equipada; pistola/espingarda equipadas e
## recarregando) — não há botão de equipar/recarregar no jogo.
##
## Espingarda (Frente BO): deitada junto à parede do FUNDO do
## mercado (41,9; 0,09; -15,15), atrás das gôndolas e a ~9 m da
## entrada — fora do caminho crítico (a rota passa na frente do
## mercado, rumo ao farol) e só alcançável cruzando a área
## comercial já acordada (Cena 7 dispara em x > 27, bem antes) e
## atravessando o interior irradiado até o fundo. Não trivializa a
## Cena 7: quem chega lá já se expôs aos 4 contaminados e à
## radiação, a munição é mínima (base 5 escalada pela dificuldade:
## Fácil 8 = pente 4 + 4, Normal 5 = 4 + 1, Difícil 3 no pente),
## o botão de atirar só aparece com contaminado a <2,1 m, a
## cadência é 1,1 s, a recarga 2,6 s vulnerável e cada tiro (raio
## de ruído 62 m) chama o bairro inteiro. Nos suprimentos do Farol
## ela seria recompensa morta (nenhum combate depois do encontro);
## no fundo do mercado é escolha de risco com uso imediato — e o
## que sobrar de cartucho segue pro Capítulo 2.
func _montar_pickups() -> void:
	var defs: Array = [
		["mascara", Vector3(25.2, 0.12, -4.6), "Pegar a máscara",
			Vector3(0.32, 0.24, 0.26), Color(0.3, 0.42, 0.4)],
		["pistola", Vector3(36.6, 1.16, -7.5), "Pegar a pistola",
			Vector3(0.3, 0.09, 0.18), Color(0.12, 0.12, 0.14)],
		["kit_medico", Vector3(57.6, 0.18, 19.6), "Pegar kit médico",
			Vector3(0.44, 0.36, 0.34), Color(0.82, 0.82, 0.8)],
	]
	for def: Array in defs:
		var id: String = String(def[0])
		var no: Node3D = C.caixa(self, "Pickup_" + id, def[1], def[3],
			def[4], false, Vector3(0, 24, 0), 0.55,
			0.65 if id == "pistola" else 0.0)
		if id == "kit_medico":
			# Cruz vermelha sobre a tampa: leitura imediata de longe.
			C.caixa(no, "CruzKitH", Vector3(0, 0.19, 0),
				Vector3(0.26, 0.03, 0.09), Color(0.72, 0.16, 0.14),
				false)
			C.caixa(no, "CruzKitV", Vector3(0, 0.19, 0),
				Vector3(0.09, 0.03, 0.26), Color(0.72, 0.16, 0.14),
				false)
		elif id == "mascara":
			C.cilindro(no, "FiltroMascara", Vector3(0, -0.02, 0.16),
				0.07, 0.07, 0.09, Color(0.2, 0.22, 0.22), false,
				Vector3(90, 0, 0), 12, 0.6)
		no.visible = false  # pós-bomba; _preparar_pos_prologo mostra
		_pickups[id] = {"no": no, "texto": String(def[2]),
			"pego": false}
	# Espingarda no fundo do mercado (ver cabeçalho): modelo de
	# verdade deitado junto à parede do fundo, não caixa genérica —
	# lê como arma longa de longe, sem colisão nem marcador.
	var espingarda_no: Node3D = _modelo_arma("espingarda")
	espingarda_no.name = "Pickup_espingarda"
	espingarda_no.position = Vector3(41.9, 0.09, -15.15)
	espingarda_no.rotation_degrees = Vector3(0, -18, 0)
	add_child(espingarda_no)
	espingarda_no.visible = false  # pós-bomba, como os demais
	_pickups["espingarda"] = {"no": espingarda_no,
		"texto": "Pegar a espingarda", "pego": false}
	# Loot de sobrevivência do mundo (Frente AK): 8 pontos pano/álcool/
	# kit_incompleto já modelados, no grupo loot_sobrevivencia e em
	# mundo.loot_sobrevivencia[id] com meta pronta. Registra no MESMO
	# _pickups: botão existente coleta, some da cena e o checkpoint
	# (pickups_pegos) persiste — restore marca pego sem duplicar.
	# Visibilidade é da era do mundo; _preparar_pos_prologo reafirma
	# visible = not pego depois do aplicar_era.
	var loot: Dictionary = _mundo.get("loot_sobrevivencia")
	if loot != null:
		for id_loot: String in loot.keys():
			var no_loot: Node3D = loot[id_loot]
			if no_loot == null or _pickups.has(id_loot):
				continue
			_pickups[id_loot] = {"no": no_loot,
				"texto": String(no_loot.get_meta(
					"texto_interacao", "Pegar")),
				"pego": false,
				"item": String(no_loot.get_meta("item", "")),
				"quantidade": int(no_loot.get_meta("quantidade", 1))}


func _pegar_pickup(id: String) -> void:
	if not _pickups.has(id) or _jog == null:
		return
	var pickup: Dictionary = _pickups[id]
	if bool(pickup["pego"]):
		return
	# Loot de sobrevivência: item empilhável com teto — mochila cheia
	# NÃO consome o ponto (fica no mundo pra voltar depois).
	if pickup.has("item"):
		var item_loot: String = String(pickup["item"])
		var entrou: int = _jog.inventario.adicionar(item_loot,
			int(pickup.get("quantidade", 1)))
		if entrou <= 0:
			_hud.mostrar_aviso(
				"Mochila cheia — não coube. Fica aqui pra depois.",
				3.0, false)
			return
		pickup["pego"] = true
		(pickup["no"] as Node3D).visible = false
		_som_espacial(Audio.interagir_pegar(),
			_marley.global_position, -14.0)
		var aviso_loot: String = "Guardado na mochila."
		match item_loot:
			"pano":
				aviso_loot = "Pano limpo guardado. Com álcool, vira bandagem (pausa)."
			"alcool":
				aviso_loot = "Álcool guardado — bandagem ou completar kit (pausa)."
			"kit_incompleto":
				aviso_loot = "Kit incompleto: álcool completa ele (pausa)."
		_hud.mostrar_aviso(aviso_loot, 3.4, true)
		_animacao("marley", "pegar_objeto")
		_salvar_checkpoint()
		return
	pickup["pego"] = true
	(pickup["no"] as Node3D).visible = false
	_som_espacial(Audio.interagir_pegar(), _marley.global_position, -14.0)
	# Corpo pega o que a mao pegou (ondas 2-3): kit pesado nas
	# duas maos, espingarda acomodada nos bracos, resto examina.
	match id:
		"kit_medico":
			_animacao("marley", "pegar_caixa_chao")
		"espingarda":
			_animacao("marley", "segurar_caixa")
		"pistola":
			_animacao("marley", "inspecionar_objeto")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido", "expr_ansiedade")
		_:
			_animacao("marley", "inspecionar_objeto")
	match id:
		"mascara":
			_jog.inventario.adicionar("mascara", 1)
			_jog.inventario.equipar_mascara(true)
			_dizer([["MARLEY: Uma máscara. Melhor respirar por isso do que esse ar.", 3.4]])
		"pistola":
			_jog.inventario.adicionar("pistola", 1)
			# Recursos pela dificuldade: Fácil acha mais munição,
			# Difícil menos (nunca zero — ver dificuldade.gd).
			_jog.inventario.adicionar("municao_9mm",
				Dificuldade.quantidade_recurso(8, _dificuldade_atual()))
			_jog.inventario.equipar("pistola")
			_jog.inventario.recarregar()
			_dizer([["MARLEY: Uma pistola... e munição. Tomara que eu não precise.", 3.6]])
		"espingarda":
			_jog.inventario.adicionar("espingarda", 1)
			# Escassez (Frente BO): base 5 cartuchos escalada pela
			# dificuldade — Fácil 8 (pente 4 + reserva 4), Normal 5
			# (4 + 1), Difícil 3 (pente nem enche). Sem fala nova:
			# o aviso é UI, como os de loot/sobrecarga.
			_jog.inventario.adicionar("municao_espingarda",
				Dificuldade.quantidade_recurso(5,
					_dificuldade_atual()))
			_jog.inventario.equipar("espingarda")
			_jog.inventario.recarregar()
			_hud.mostrar_aviso(
				"Espingarda — poucos cartuchos. Cada tiro chama o bairro.",
				3.6, false)
		"kit_medico":
			_jog.inventario.adicionar("kit_medico", 1)
			if _capitulo1 != null:
				_capitulo1.adicionar_item("kit_medico", 1)
			_dizer([["MARLEY: Kit médico. Isso aqui vale ouro agora.", 3.2]])
	_salvar_checkpoint()


## Lanterna de peito (SpotLight no tronco, sem sombra por orçamento) +
## luz de preenchimento quente e fraca que acompanha o Marley no
## pós-bomba: rosto nunca escurece de vez em interior/contraluz.
func _montar_lanterna_e_luz() -> void:
	_lanterna = SpotLight3D.new()
	_lanterna.name = "LanternaPeito"
	_lanterna.position = Vector3(0.0, 1.38, 0.24)
	_lanterna.rotation.y = PI  # frente do personagem é +Z; spot mira -Z
	_lanterna.light_color = Color(1.0, 0.92, 0.78)
	_lanterna.light_energy = 2.4
	# Alcance por nivel (onda 7): Baixa feixe mais curto.
	_lanterna.spot_range = Otimizacao.alcance_lanterna(
		Config.nivel_atual())
	_lanterna.spot_angle = 40.0
	_lanterna.spot_attenuation = 1.1
	_lanterna.shadow_enabled = false
	_lanterna.visible = false
	_lanterna.set_meta("otim_isento", true)  # luz de narrativa
	_marley.add_child(_lanterna)
	_luz_rosto = OmniLight3D.new()
	_luz_rosto.name = "PreenchimentoRosto"
	_luz_rosto.position = Vector3(0.0, 1.7, 0.6)
	_luz_rosto.light_color = Color(1.0, 0.9, 0.8)
	_luz_rosto.light_energy = 0.0
	_luz_rosto.omni_range = 4.5
	_luz_rosto.omni_attenuation = 1.6
	_luz_rosto.shadow_enabled = false
	_luz_rosto.set_meta("otim_isento", true)
	_marley.add_child(_luz_rosto)


## Acende/apaga a lanterna: clique, feixe e o fato que a IA enxerga
## (alvo_iluminado alimenta a percepção — sentado levanta com luz).
func _definir_lanterna(acesa: bool) -> void:
	if acesa == _lanterna_acesa:
		return
	_lanterna_acesa = acesa
	_lanterna.visible = acesa
	_tocar_extra(Audio.lanterna_clique(), -14.0)
	if _etapa != Etapa.PROLOGO and not _em_cutscene \
			and _corpo_marley != null \
			and String(_corpo_marley.get("animacao_atual")) == "":
		# Onda 5: polegar no interruptor e feixe levantado;
		# ao acender, varre os dois lados conferindo o escuro
		# (loop curto pelo parar agendado do _animacao).
		_animacao("marley",
			"acender_lanterna" if acesa else "apagar_lanterna")
		if acesa:
			_rota_agendar(2.6, func() -> void:
				if _lanterna_acesa and not _em_cutscene \
						and _etapa != Etapa.PROLOGO \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "varrer_lanterna"))


# ------------------------------------------------- integração (Frente H)
## FSM das etapas (core/maquina_estados): transição fora da sequência
## declarada é recusada com aviso em vez de silenciosa. Se recusar
## (bug de fluxo), a sequência NÃO trava: avisa e ressincroniza.
func _montar_fsm(etapa_inicial: int) -> void:
	_fsm = MaquinaEstados.new()
	var nomes: Dictionary = {Etapa.PROLOGO: "prologo",
		Etapa.ESCOMBROS: "escombros", Etapa.PERTENCES: "pertences",
		Etapa.RADIO: "radio", Etapa.RECOMPOR: "recompor",
		Etapa.PORTA: "porta", Etapa.ATRAVESSAR: "atravessar",
		Etapa.VOZ: "voz", Etapa.RESGATE: "resgate",
		Etapa.ESCOLHA: "escolha", Etapa.MERCADO: "contaminados",
		Etapa.ROTA: "rota_farol", Etapa.FAROL: "farol",
		Etapa.SUPRIMENTOS: "suprimentos",
		Etapa.COOPERATIVO: "cooperativo",
		Etapa.DESPEDIDA: "despedida", Etapa.FIM: "tela_concluido"}
	for i: int in nomes.keys():
		_fsm.registrar_estado(i, String(nomes[i]))
	var fluxo: Array = [[Etapa.PROLOGO, Etapa.ESCOMBROS],
		[Etapa.ESCOMBROS, Etapa.PERTENCES],
		[Etapa.PERTENCES, Etapa.RADIO], [Etapa.RADIO, Etapa.RADIO],
		[Etapa.RADIO, Etapa.RECOMPOR], [Etapa.RECOMPOR, Etapa.PORTA],
		[Etapa.PORTA, Etapa.ATRAVESSAR],
		[Etapa.ATRAVESSAR, Etapa.VOZ], [Etapa.VOZ, Etapa.RESGATE],
		[Etapa.RESGATE, Etapa.ESCOLHA], [Etapa.ESCOLHA, Etapa.MERCADO],
		[Etapa.MERCADO, Etapa.ROTA], [Etapa.ROTA, Etapa.FAROL],
		[Etapa.FAROL, Etapa.SUPRIMENTOS],
		[Etapa.SUPRIMENTOS, Etapa.COOPERATIVO],
		[Etapa.COOPERATIVO, Etapa.DESPEDIDA],
		[Etapa.DESPEDIDA, Etapa.FIM], [Etapa.FIM, Etapa.FIM]]
	for par: Array in fluxo:
		_fsm.permitir(int(par[0]), int(par[1]))
	_fsm.iniciar(etapa_inicial)
	_etapa = etapa_inicial


func _ir_etapa(nova: int) -> void:
	if _fsm == null or not _fsm.ir_para(nova):
		push_warning("gameplay: transição de etapa recusada %d -> %d; ressincronizando" % [_etapa, nova])
		_montar_fsm(nova)
	else:
		_etapa = nova
	# Etapa manda na visibilidade da arma na mão (prólogo esconde;
	# restore/fim do prólogo mostra a equipada sem esperar o tick).
	_sincronizar_arma_mao()


## Objetivo do HUD limpo: ferimento/contaminação/arma agora moram no
## painel de sistemas do HUD (ligar_sistemas) — as marcas
## "[machucado]" anexadas aqui duplicavam a informação e saíram.
func _definir_objetivo(texto: String) -> void:
	_objetivo_base = texto
	_atualizar_objetivo_hud()


func _atualizar_objetivo_hud() -> void:
	if _hud == null:
		return
	_hud.definir_objetivo(_objetivo_base)


## Liga os sistemas do jogador (saúde/radiação/inventário/interação/
## furtividade) nos sinais: ruído -> IA, dano/cura/faixa -> HUD e
## corpo, recarga/item -> áudio. Nenhum sistema conhece HUD/cena.
## Dificuldade vigente (menu -> Config, persistida nas opções).
## Lida na montagem/restauração: trocar no menu e continuar um
## checkpoint antigo aplica o perfil novo sem tocar no save.
func _dificuldade_atual() -> int:
	return Dificuldade.normalizar(Config.dificuldade)


func _ligar_sistemas() -> void:
	if _jog == null:
		return
	# Cura/limpeza/radiação pelo perfil (depois do carregar() do
	# restore: só multiplicadores, estado salvo intacto).
	_jog.aplicar_dificuldade(_dificuldade_atual())
	# Dificuldade em runtime (Frente AC): trocar na pausa vale já no
	# jogador e nos contaminados vivos, sem esperar checkpoint — é o
	# que a nota "Vale já e fica salvo." promete. Conexão única (o
	# Config é autoload; religar sistemas não duplica o ouvinte).
	if not _dificuldade_runtime_ligada:
		_dificuldade_runtime_ligada = true
		Config.dificuldade_mudou.connect(func(nivel: int) -> void:
			if _jog != null:
				_jog.aplicar_dificuldade(nivel)
			for no: Node in _contaminados:
				var ia_no: RefCounted = no.get("ia")
				if ia_no != null:
					ia_no.definir_dificuldade(nivel))
	# Necessidades (Frente AF): fome/sede ligadas — decaem devagar e
	# só cobram no fundo (<25, via multiplicadores); comer/beber na
	# pausa repõem. Valores restaurados do save ficam intactos.
	_jog.ativar_necessidades(true)
	_jog.ruido_emitido.connect(_ao_ruido_emitido)
	_jog.item_usado.connect(_ao_item_usado)
	# Sinais novos da AF -> HUD existente (toast discreto, sem barra
	# nova): sangramento, sintomas por faixa, sobrecarga, efeito
	# interrompido por golpe.
	_jog.saude.sangramento_mudou.connect(_ao_sangramento_mudou)
	_jog.saude.efeito_interrompido.connect(_ao_efeito_interrompido)
	_jog.radiacao.sintomas_mudaram.connect(_ao_sintomas_mudaram)
	_jog.inventario.peso_mudou.connect(_ao_peso_mudou)
	_jog.saude.morreu.connect(_ao_marley_morrer)
	_jog.inventario.recarga_iniciada.connect(
		func(_arma: String, dur: float) -> void:
			_tocar_extra(Audio.recarga_arma(), -16.0)
			# Corpo recarrega junto (animação existente esticada
			# pra duração real: pistola 1,6 s, espingarda 2,6 s).
			_animar_arma("recarregar", dur))
	# Arma na mão (Frente BO): trocar de arma troca o prop no
	# pulso_d e toca trocar_equipamento; quando a recarga vem logo
	# atrás (pickup de pistola/espingarda), ela assume o corpo pelo
	# crossfade — a troca continua valendo pra faca/trocas futuras.
	_jog.inventario.arma_trocada.connect(
		func(_arma: String) -> void:
			_sincronizar_arma_mao()
			_animar_arma("trocar_equipamento"))
	# Restore/pos-prólogo: prop reflete a arma salva sem esperar
	# troca; pente vazio com reserva recarrega sozinho (checkpoint
	# salvo no meio da recarga não deixa arma morta na mão — não há
	# botão de recarregar).
	_sincronizar_arma_mao()
	if _jog.inventario.arma_equipada() not in ["", "faca"] \
			and _jog.inventario.municao_no_pente() <= 0 \
			and _jog.inventario.municao_reserva() > 0:
		_jog.inventario.recarregar()
	# Painel discreto de sistemas (saúde/contaminação/arma/máscara):
	# só sinais, sincroniza uma vez — depois do montar() e com _jog
	# criado (docs/menu-hud.md). Religar não duplica conexão.
	_hud.ligar_sistemas(_jog)
	_registrar_interagiveis()


## Registro de interagíveis do sistema de interação (candidato por
## distância/prioridade/frente). A etapa continua decidindo o que está
## habilitado; o registro decide QUAL item está na frente do Marley.
func _registrar_interagiveis() -> void:
	var inter: RefCounted = _jog.interacao
	inter.registrar("escombros", _mundo.pos_spawn,
		{"raio_m": 2.2, "prioridade": 3, "texto": "Empurrar os escombros"})
	var textos: Dictionary = {"mochila": "Pegar a mochila",
		"faca": "Pegar a faca", "garrafa": "Pegar a garrafa",
		"foto": "Pegar a foto"}
	for id: String in _mundo.itens.keys():
		var item: Node3D = _mundo.itens[id]
		inter.registrar("item:" + id, item.global_position,
			{"raio_m": 1.7, "prioridade": 2,
			"texto": String(textos.get(id, "Pegar"))})
	inter.registrar("porta", _mundo.porta.global_position,
		{"raio_m": 2.0, "prioridade": 2,
		"texto": "Pegar a porta de madeira"})
	inter.registrar("marta", _mundo.pos_marta,
		{"raio_m": 2.6, "prioridade": 3, "texto": "Ajudar a vizinha"})


func _ao_item_usado(item: String) -> void:
	_tocar_extra(Audio.interagir_pegar(), -16.0)
	# Usar item mora no corpo (onda 4): curativo enrola a
	# atadura, agua abre a garrafa e fecha depois, comida
	# corta o pao. So com o corpo livre e fora de cutscene —
	# nunca rouba a animacao da cena.
	if _etapa == Etapa.PROLOGO or _em_cutscene \
			or _corpo_marley == null \
			or String(_corpo_marley.get("animacao_atual")) != "":
		return
	# Sequencia do uso (onda 7): timer do item anterior
	# (enxaguar a boca da agua) nao dispara no meio do
	# proximo item (comer) se o jogador encadear usos.
	_item_uso_seq += 1
	var seq_uso: int = _item_uso_seq
	match item:
		"kit_medico", "bandagem":
			# Tira o kit da mochila antes do curativo
			# (onda 5); dor contida no rosto (onda 6).
			_animacao("marley", "tirar_item_mochila")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_dor_contida")
			_rota_agendar(2.8, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "fazer_curativo")
					# Curativo feito: arrependimento do
					# descuido (onda 8).
					_corpo_marley.set("gesto_pedido",
						"expr_arrependimento"))
		"agua":
			# Abre, bebe do cantil com a cabeca pra tras e
			# fecha (onda 5) — sede no rosto durante o gole.
			_animacao("marley", "abrir_garrafa")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido", "expr_sede")
			_rota_agendar(2.2, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "beber_cantil"))
			# Fecha depois do gole (loop do cantil para ~8,2s;
			# fechar aos 6,4s era barrado pelo corpo ocupado).
			_rota_agendar(8.6, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) in ["",
							"beber_cantil"]:
					_animacao("marley", "fechar_garrafa"))
			# Enxagua a boca depois do gole (onda 6):
			# poeira de cinza sai da garganta.
			_rota_agendar(11.4, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "enxaguar_boca")
					# Sede matada: satisfacao (onda 8).
					_corpo_marley.set("gesto_pedido",
						"expr_satisfacao"))
			# Boca limpa de cinza: leveza (onda 10) depois
			# da satisfacao, guardada pela sequencia do item.
			_rota_agendar(14.4, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_leveza"))
			# Garganta limpa assenta: quietude (onda 11)
			# depois da leveza, guardada pela sequencia.
			_rota_agendar(20.4, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_quietude"))
			# Corpo solta de vez: relaxamento (onda 12)
			# depois da quietude, guardado pela sequencia.
			_rota_agendar(26.4, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_relaxamento"))
			# Garganta limpa: sossego (onda 13) depois
			# do relaxamento, guardado pela sequencia.
			_rota_agendar(32.4, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_sossego"))
			# Corpo solta: alivio de estudo (onda 14)
			# depois do sossego, guardado pela sequencia.
			_rota_agendar(38.4, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_alivio_estudo"))
		"comida":
			# Abre a lata na pinca antes de comer (onda 5);
			# comer_lata nasce sentado, entao em pe ele corta
			# o pao como antes — fome no rosto na abertura.
			_animacao("marley", "abrir_lata")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido", "expr_fome")
			_rota_agendar(2.8, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "cortar_pao")
					# Comeu: satisfacao (onda 8), nao fome.
					_corpo_marley.set("gesto_pedido",
						"expr_satisfacao"))
			# Cheiro da comida: apetite (onda 9) antes do
			# proximo gole/mordida, guardado pela sequencia.
			_rota_agendar(5.8, func() -> void:
				if seq_uso == _item_uso_seq and _etapa != Etapa.PROLOGO \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_apetite"))


func _ao_sangramento_mudou(ativo: bool, _taxa: float) -> void:
	if _hud == null:
		return
	if ativo:
		if _corpo_marley != null and not _em_cutscene:
			_corpo_marley.set("gesto_pedido",
				"expr_dor_contida")
		_hud.mostrar_aviso(
			"Sangrando — bandagem ou kit estanca (pausa).", 3.6, false)
	else:
		_hud.mostrar_aviso("O sangramento parou.", 2.6, true)


func _ao_efeito_interrompido(fonte: String) -> void:
	if _hud == null:
		return
	var nome: String = "comida" if fonte == "comida" else "água"
	if _corpo_marley != null and not _em_cutscene:
		# Golpe cortou o efeito: arrependimento (onda 8).
		_corpo_marley.set("gesto_pedido",
			"expr_arrependimento")
	_hud.mostrar_aviso(
		"O golpe cortou o efeito da %s." % nome, 3.0, false)


func _ao_sintomas_mudaram(sintomas: Dictionary) -> void:
	if _hud == null:
		return
	match String(sintomas.get("faixa", "")):
		"exposto":
			if _corpo_marley != null and not _em_cutscene:
				# Ar pesado: apreensao (onda 8); mao
				# protege a boca em seguida (onda 9).
				_corpo_marley.set("gesto_pedido",
					"expr_apreensao")
				_rota_agendar(3.0, func() -> void:
					if not _em_cutscene \
							and _corpo_marley != null:
						_corpo_marley.set("gesto_pedido",
							"expr_protecao"))
				# Ar pesado nao solta: aperto no peito
				# (onda 10) depois da protecao.
				_rota_agendar(6.0, func() -> void:
					if not _em_cutscene \
							and _corpo_marley != null:
						_corpo_marley.set("gesto_pedido",
							"expr_aperto_peito"))
				# Espera o ar limpar: aguardo (onda 11)
				# depois do aperto no peito.
				_rota_agendar(9.0, func() -> void:
					if not _em_cutscene \
							and _corpo_marley != null:
						_corpo_marley.set("gesto_pedido",
							"expr_aguardo"))
				# Olhar vaga esperando o ar: distracao
				# (onda 12) depois do aguardo.
				_rota_agendar(12.0, func() -> void:
					if not _em_cutscene \
							and _corpo_marley != null:
						_corpo_marley.set("gesto_pedido",
							"expr_distracao"))
				# Ar nao limpa: receio (onda 13) depois
				# da distracao, guardado pela cutscene.
				_rota_agendar(15.0, func() -> void:
					if not _em_cutscene \
							and _corpo_marley != null:
						_corpo_marley.set("gesto_pedido",
							"expr_receio"))
				# Forca o ar: esforco mental (onda 14)
				# depois do receio, guardado pela cutscene.
				_rota_agendar(18.0, func() -> void:
					if not _em_cutscene \
							and _corpo_marley != null:
						_corpo_marley.set("gesto_pedido",
							"expr_esforco_mental"))
			_hud.mostrar_aviso(
				"Ar pesado na garganta. Máscara ajuda.", 3.4, false)
		"contaminado":
			if _corpo_marley != null and not _em_cutscene:
				_corpo_marley.set("gesto_pedido",
					"expr_apreensao")
			_hud.mostrar_aviso(
				"Contaminação subindo — mira e passo pesam.", 3.6, false)
		"critico":
			if _corpo_marley != null and not _em_cutscene:
				_corpo_marley.set("gesto_pedido",
					"expr_enjoo")
			_hud.mostrar_aviso(
				"Contaminação crítica. Sai daqui e se trata.", 3.8, false)


func _ao_peso_mudou(_peso_kg: float, fracao: float) -> void:
	# Só avisa na travessia pra sobrecarga (peso_mudou dispara a cada
	# item); aliviar a mochila rearma o aviso.
	if fracao > 1.0 and not _sobrecarregado_avisado:
		_sobrecarregado_avisado = true
		# Peso esquenta: enrola a manga e calor no rosto
		# (onda 5), so com o corpo livre fora de cutscene.
		if _etapa != Etapa.PROLOGO and not _em_cutscene \
				and _corpo_marley != null \
				and String(_corpo_marley.get(
					"animacao_atual")) == "":
			_animacao("marley", "enrolar_manga")
			_corpo_marley.set("gesto_pedido", "expr_calor")
		if _hud != null:
			_hud.mostrar_aviso(
				"Mochila pesada demais — o passo arrasta.", 3.4, false)
	elif fracao <= 1.0:
		_sobrecarregado_avisado = false


func _ao_ruido_emitido(pos: Vector3, tipo: String, raio_m: float) -> void:
	if not _contaminado_ativo:
		return
	for no: Node in _contaminados:
		no.ouvir_ruido(pos, tipo, raio_m)


func _ao_passo_dado(superficie: String, velocidade: float,
		_lado: int) -> void:
	if _jog == null or _etapa == Etapa.PROLOGO:
		return
	_jog.ruido_de_passo(_marley.global_position, velocidade,
		bool(_corpo_marley.get("agachado")),
		bool(_marley.get("correndo")), superficie)


func _ao_pousar(forca: float) -> void:
	if _jog == null or _etapa == Etapa.PROLOGO or forca < 2.5:
		return
	_jog.emitir_ruido(_marley.global_position, "queda_corpo")


func _ao_evento_escalada(_nome: String) -> void:
	if _jog == null or _etapa == Etapa.PROLOGO:
		return
	_jog.emitir_ruido(_marley.global_position, "passo")


## Ataque de contaminado acerta: saúde + contaminação + som + HUD.
func _ao_ataque_contaminado(dano: float, no: Node3D) -> void:
	if _jog == null:
		return
	# Golpe forte abre sangramento (Frente AF): bandagem/kit na pausa
	# estanca; sem tratar, drena até coagular.
	_jog.receber_ataque_contaminado(dano, true)
	_som_espacial(Audio.impacto_corpo(), no.global_position, -10.0)
	_tocar_extra(Audio.dano_marley(), -12.0)
	_marley.set("ferido", true)


func _ao_contaminado_atacar(no: Node3D) -> void:
	_som_espacial(Audio.contaminado_ataque(), no.global_position, -9.0)
	# Susto do bote: assombro (onda 7), fora de cutscene.
	if _corpo_marley != null and not _em_cutscene:
		_corpo_marley.set("gesto_pedido", "expr_assombro")


func _ao_contaminado_estado(_de: int, para: int, no: Node3D) -> void:
	# Suspeita/investigar/perseguir têm voz espacial (com respiro por
	# indivíduo pra não virar coro); o resto é silêncio e corpo.
	if para not in [2, 3, 4]:  # SUSPEITA, INVESTIGAR, PERSEGUIR
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	if agora < float(_alerta_som_em.get(no, 0.0)):
		return
	_alerta_som_em[no] = agora + 4.0
	var variacao: int = _contaminados.find(no) % 2
	_som_espacial(Audio.contaminado_alerta(variacao),
		no.global_position, -11.0 if para < 4 else -7.0)


func _ao_contaminado_ferido(no: Node3D) -> void:
	_som_espacial(Audio.contaminado_ferido(), no.global_position, -10.0)


func _ao_contaminado_neutralizado(no: Node3D) -> void:
	# Fora de combate sem presumir morte em tela: cai de joelhos.
	var idx: int = _contaminados.find(no)
	if idx >= 0:
		var corpo: Node = _corpos_contaminados[idx]
		corpo.set("sentado", false)
		corpo.set("agachado", true)
		corpo.set("velocidade_visual", 0.0)
	no.process_mode = Node.PROCESS_MODE_DISABLED


func _ao_marley_morrer() -> void:
	if _morte_tratada:
		return
	_morte_tratada = true
	_parar_voz()
	_marley.set("controle_ativo", false)
	_fade_alvo = 1.0
	_fade_vel = 0.8
	_dizer([["[o mundo apaga. Respira... de novo.]", 3.2]], true)
	# Volta ao último checkpoint (a cena recarrega e restaura o save).
	var tween: Tween = create_tween()
	tween.tween_interval(3.4)
	tween.tween_callback(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())


func _som_espacial(stream: AudioStream, pos: Vector3,
		volume_db: float) -> void:
	if _sons_espaciais != null:
		_sons_espaciais.tocar(stream, pos + Vector3.UP * 1.2,
			volume_db)


## Acorda o encontro da área comercial (mesmo gatilho/falas de antes).
func _ativar_contaminados() -> void:
	_contaminado_ativo = true
	for no: Node in _contaminados:
		no.visible = true
		no.process_mode = Node.PROCESS_MODE_INHERIT
	_som_espacial(Audio.contaminado(),
		(_contaminados[0] as Node3D).global_position, -6.0)
	_tocar_dialogo_cap("cena7_encontro")


## Golpe com a arma equipada (botão interagir perto de contaminado):
## faca é silenciosa e curta; pistola/espingarda resolvem por raio e
## o ruído do tiro chama o bairro (inventário emite via _jog.atirar).
func _golpear() -> void:
	if _jog == null:
		return
	var pos: Vector3 = _marley.global_position
	var tiro: Dictionary = _jog.atirar(pos)
	if not bool(tiro.get("disparou", false)):
		return
	var arma: String = String(tiro["arma"])
	var dano: float = float(tiro["dano"])
	var alcance: float = float(tiro["alcance_m"])
	var frente: Vector3 = _marley.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	# Dispersão de mira (Frentes AF+AN): sintomas/tremor desviam o
	# tiro dentro do raio da arma; faca é corpo a corpo, sem desvio.
	# Mira firme (1/0) = só a base da arma, como sempre foi.
	if arma != "faca":
		var base_rad: float = 0.02 if arma == "pistola" else 0.045
		var desvio: float = randf_range(-1.0, 1.0) \
			* _marley.dispersao_mira_rad(base_rad)
		frente = frente.rotated(Vector3.UP, desvio)
	if arma == "faca":
		_som_espacial(Audio.faca_golpe(), pos, -14.0)
	else:
		_som_espacial(Audio.tiro_pistola() if arma == "pistola"
			else Audio.tiro_espingarda(), pos, -4.0, )
	# Alvo: contaminado ativo mais próximo dentro do alcance e do arco.
	var alvo: Node3D = null
	var melhor: float = alcance
	for no: Node in _contaminados:
		if not no.visible or no.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var delta: Vector3 = (no as Node3D).global_position - pos
		delta.y = 0.0
		var dist: float = delta.length()
		if dist > alcance or dist >= melhor:
			continue
		if dist > 0.4 and frente.dot(delta.normalized()) < 0.25:
			continue
		melhor = dist
		alvo = no
	if alvo != null:
		alvo.aplicar_dano(dano, pos)
		_som_espacial(Audio.impacto_corpo(), alvo.global_position, -9.0)
	# Pente zerou com reserva: recarga automática (sem botão próprio,
	# o jogador ficaria com a pistola morta na mão).
	if arma != "faca" and _jog.inventario.municao_no_pente() <= 0 \
			and _jog.inventario.municao_reserva() > 0:
		_jog.inventario.recarregar()


# ------------------------------------------------------- save/checkpoint
## Checkpoint via core/salvamento (atômico + backup + checksum):
## etapa, posição, pertences, capítulo e sistemas do jogador.
## Feedback do salvar manual: linha dentro do painel de pausa (é
## onde o dedo tocou) + toast do HUD, que continua visível ao
## fechar a pausa. Salvamento automático segue silencioso.
func _avisar_resultado_salvar(resultado: String, erro: int = 0) -> void:
	var texto: String = HudScript.texto_resultado_salvar(resultado, erro)
	if texto == "":
		return
	if _pausa_aviso != null:
		_pausa_aviso.text = texto
		_pausa_aviso.add_theme_color_override("font_color",
			Color(0.62, 0.85, 0.55) if resultado == "salvo"
			else Color(1.0, 0.62, 0.5))
	if _hud != null and _hud.has_method("mostrar_aviso"):
		_hud.mostrar_aviso(texto, 3.2, resultado == "salvo")


func _salvar_checkpoint(manual: bool = false) -> bool:
	if _etapa == Etapa.PROLOGO or _capitulo1 == null:
		if manual:
			_avisar_resultado_salvar("prologo")
		return false
	# Checkpoint de morto é armadilha: pausar na tela da morte e
	# salvar gravava HP 0 e o reload restaurava o zumbi (QA Q).
	if _morte_tratada or (_jog != null and _jog.saude.hp() <= 0.0):
		if manual:
			_avisar_resultado_salvar("morto")
		return false
	var dados: Dictionary = {
		# Informativo (qual perfil gerou o checkpoint): a restauração
		# NÃO força este valor — quem manda é Config.dificuldade, pra
		# trocar no menu valer num save antigo. Save sem a chave (de
		# antes da Frente U) restaura igual; VERSAO_SAVE inalterada.
		"dificuldade": _dificuldade_atual(),
		"etapa": _etapa,
		"posicao": [_marley.global_position.x,
			_marley.global_position.y, _marley.global_position.z],
		"rotacao_y": _marley.rotation.y,
		"pertences": _pertences.duplicate(),
		"carregando_porta": _carregando_porta,
		"ponte_pronta": _ponte_pronta,
		"contaminado_ativo": _contaminado_ativo,
		"lanterna_acesa": _lanterna_acesa,
		"objetivo": _objetivo_base,
		"capitulo1": _capitulo1.salvar_estado(),
		"jogador": _jog.salvar() if _jog != null else {},
		"placa_feita": _placa_feita,
		"kaick_ativo": _kaick_ativo,
		"suprimentos_pegos": _suprimentos_pegos,
		"suprimentos_ids": _suprimentos.keys().filter(
			func(id: String) -> bool:
				return bool(_suprimentos[id]["pego"])),
		"estrutura_aberta": _estrutura_aberta,
		# Opcionais (Frente Y): save antigo sem as chaves restaura
		# igual (Kaick ao lado do Marley, cooperativo deduzido da
		# etapa/evento); build antiga ignora as chaves novas.
		"kaick_coop": _coop_estado,
		"kaick_pos": [_kaick.global_position.x,
			_kaick.global_position.y, _kaick.global_position.z] \
			if _kaick != null else [],
		"primeiro_levantou": _primeiro_levantou,
		"confronto_fechado": _confronto_fechado,
		"pickups_pegos": _pickups.keys().filter(
			func(id: String) -> bool:
				return bool(_pickups[id]["pego"])),
	}
	var erro: Error = Salvamento.salvar(CAMINHO_SAVE, dados, VERSAO_SAVE)
	if erro != OK:
		push_warning("gameplay: checkpoint não salvou (%s)" % erro)
		if manual:
			_avisar_resultado_salvar("erro", int(erro))
		return false
	if manual:
		_tocar_extra(Audio.nota_checkpoint(), -18.0)
		_avisar_resultado_salvar("salvo")
	return true


func _ler_checkpoint() -> Dictionary:
	var r: Dictionary = Salvamento.carregar(CAMINHO_SAVE, VERSAO_SAVE)
	if not bool(r.get("ok", false)):
		return {}
	var dados: Dictionary = r["dados"]
	var etapa: int = int(dados.get("etapa", 0))
	if etapa <= Etapa.PROLOGO or etapa > Etapa.DESPEDIDA:
		return {}
	var pos: Variant = dados.get("posicao", [])
	if typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 3:
		return {}
	return dados


## Retoma do checkpoint: mesmo pós-prólogo, estado salvo por cima.
func _restaurar_checkpoint(dados: Dictionary) -> void:
	_preparar_pos_prologo(dados.get("capitulo1", {}),
		dados.get("jogador", {}))
	var etapa: int = int(dados["etapa"])
	_montar_fsm(etapa)
	_pertences = (dados.get("pertences", {}) as Dictionary).duplicate()
	for id: String in _pertences.keys():
		if _mundo.itens.has(id):
			(_mundo.itens[id] as Node3D).visible = false
		if _jog != null:
			_jog.interacao.remover("item:" + id)
		if id == "mochila" and _corpo_marley.has_method("anexar_mochila"):
			_corpo_marley.anexar_mochila()
	if etapa != Etapa.ESCOMBROS:
		_mundo.escombros_spawn.visible = false
	_ponte_pronta = bool(dados.get("ponte_pronta", false))
	if _ponte_pronta:
		_colocar_ponte(6.0)
	_carregando_porta = bool(dados.get("carregando_porta", false))
	_marley.set("carregando_porta", _carregando_porta)
	if etapa in [Etapa.MERCADO, Etapa.ROTA, Etapa.FAROL,
			Etapa.SUPRIMENTOS, Etapa.COOPERATIVO, Etapa.DESPEDIDA,
			Etapa.FIM]:
		_marta.set("agachado", false)
		_mundo.escombros_marta.visible = false
	_marley.set("ferido", etapa not in [Etapa.MERCADO, Etapa.ROTA,
		Etapa.FAROL, Etapa.SUPRIMENTOS, Etapa.COOPERATIVO,
		Etapa.DESPEDIDA, Etapa.FIM])
	_placa_feita = bool(dados.get("placa_feita", false))
	_kaick_ativo = bool(dados.get("kaick_ativo", false))
	if _kaick != null:
		_kaick.visible = _kaick_ativo
		# Posição ao lado do Marley é aplicada depois de restaurar a
		# posição dele (abaixo) — aqui ele ainda está no spawn (QA Q).
	_suprimentos_pegos = int(dados.get("suprimentos_pegos", 0))
	for id_sup: String in dados.get("suprimentos_ids", []):
		if _suprimentos.has(id_sup):
			_suprimentos[id_sup]["pego"] = true
			(_suprimentos[id_sup]["no"] as Node3D).visible = false
	# Contagem coerente com os ids (save editado/antigo com contador
	# divergente não pode trancar nem liberar a saída sozinho; a
	# foto opcional não conta como suprimento).
	if dados.has("suprimentos_ids"):
		var contados: int = 0
		for id_sup2: String in _suprimentos.keys():
			if id_sup2 != "foto" and bool(_suprimentos[id_sup2]["pego"]):
				contados += 1
		_suprimentos_pegos = contados
	# Save antigo sem a chave: nenhum pickup pego (inventário salvo
	# continua valendo; pegar de novo não duplica arma/máscara).
	for id_pickup: String in dados.get("pickups_pegos", []):
		if _pickups.has(id_pickup):
			_pickups[id_pickup]["pego"] = true
			(_pickups[id_pickup]["no"] as Node3D).visible = false
	_estrutura_aberta = bool(dados.get("estrutura_aberta", false))
	if _estrutura_aberta and _estrutura_saida != null:
		# Posição absoluta (não +=): restaurar/abrir duas vezes não
		# empurra a estrutura cada vez mais pra leste.
		_estrutura_saida.position.x = ESTRUTURA_X_ABERTA
		_estrutura_saida.rotation_degrees.z = 18.0
	if _capitulo1 != null and bool(_capitulo1.flags().get(
			"sem_volta_passagem_estreita", false)):
		_mostrar_concreto_sem_volta()
	_corpo_marley.set("agachado", etapa == Etapa.ESCOMBROS)
	var pos: Array = dados["posicao"]
	_marley.position = Vector3(float(pos[0]), float(pos[1]),
		float(pos[2]))
	_marley.rotation = Vector3(0.0, float(dados.get("rotacao_y", 0.0)), 0.0)
	_marley.velocity = Vector3.ZERO
	_rig.definir_yaw(_marley.rotation.y + PI)
	if bool(dados.get("lanterna_acesa", false)):
		_definir_lanterna(true)
	if bool(dados.get("contaminado_ativo", false)):
		_contaminado_ativo = true
		for no: Node in _contaminados:
			no.visible = true
			no.process_mode = Node.PROCESS_MODE_INHERIT
	_primeiro_levantou = bool(dados.get("primeiro_levantou", false))
	_confronto_fechado = bool(dados.get("confronto_fechado", false))
	# Kaick pós-encontro: ao lado do Marley em ponto LIVRE validado
	# (nunca dentro de carro/estrutura/parede) e estado cooperativo
	# coerente com etapa+próximo evento — qualquer etapa pós-Kaick.
	_restaurar_kaick(dados, etapa)
	_definir_objetivo(String(dados.get("objetivo", "")))
	# Etapas cuja cena/timer não sobrevive ao reload (save manual no
	# meio da cutscene/sequência): rearma o que faltava, senão o
	# restore nascia em soft-lock sem interação nem saída (QA Q).
	match etapa:
		Etapa.ESCOLHA:
			_mostrar_escolha_vizinha()
		Etapa.RESGATE, Etapa.RECOMPOR:
			# A cutscene já foi vista/salva no meio: fecha a cena
			# pelo mesmo caminho do fim dela (eventos + checkpoint).
			_ao_terminar_cutscene()
		Etapa.FAROL:
			if _kaick_ativo:
				# Encontro interrompido: retoma diálogo + timers.
				_iniciar_encontro_kaick()
		Etapa.COOPERATIVO:
			# _restaurar_kaick já deixou Kaick sustentando/aguardando
			# e a estrutura aberta (o timer da abertura não sobrevive
			# ao reload; reabrir aqui é o anti-soft-lock do QA Q).
			pass
		Etapa.DESPEDIDA:
			if _tela_fim != null:
				_tela_fim.visible = true
	# Arma salva já na mão no restore (a etapa só assentou agora).
	_sincronizar_arma_mao()



# ---------------------------------------------------------------- prólogo
func _ator(nome: String, pos: Vector3, rot_y: float, opcoes: Dictionary) -> Node3D:
	# Família/vizinho do prólogo: era antes, pele e roupa limpas.
	if not opcoes.has("era") and not opcoes.has("sujeira"):
		opcoes["era"] = "antes"
	var corpo: Node3D = PersonagemScript.new()
	corpo.name = nome
	corpo.position = pos
	corpo.rotation.y = rot_y
	add_child(corpo)
	corpo.montar(opcoes)
	_atores[nome.to_lower()] = corpo
	return corpo


func _montar_familia() -> void:
	_ator("Amaric", Vector3(3.32, SENTADO_Y, -12.52), -2.9, {
		"identidade": "amaric",
		"altura": 1.88, "pele": Color(0.47, 0.32, 0.23), "largura": 1.28,
		"barriga": 0.09, "barba": true, "volume": 1.3, "estilo_cabelo": "curto", "calcado": "bota",
		"camisa": Color(0.42, 0.36, 0.26), "calca": Color(0.3, 0.28, 0.24),
		"cabelo": Color(0.05, 0.04, 0.03), "olhos": Color(0.1, 0.07, 0.05), "idade": 0.55, "etnia_afr": 0.9, "etnia_asi": 0.0,
	})
	_ator("Marquise", Vector3(1.82, 0, -12.85), 1.98, {
		"identidade": "marquise",
		"altura": 1.58, "pele": Color(0.82, 0.64, 0.52), "feminino": true,
		"largura": 1.14, "barriga": 0.015, "volume": 1.16, "estilo_cabelo": "comprido",
		"camisa": Color(0.24, 0.46, 0.43), "calca": Color(0.4, 0.36, 0.44), "estampa": true,
		"cabelo": Color(0.76, 0.60, 0.33), "olhos": Color(0.14, 0.36, 0.18), "idade": 0.5, "etnia_afr": 0.15,
	})
	var josias: Node3D = _ator("Josias", Vector3(2.35, SENTADO_Y, -14.01), 0.72, {  # onda35: cadeira sul encostada 0,24 m
		"identidade": "josias",
		"altura": 1.7, "pele": Color(0.5, 0.34, 0.24), "largura": 0.82,
		"barba": true, "volume": 0.84, "estilo_cabelo": "grisalho", "postura": 0.55, "botoes": true,
		"camisa": Color(0.62, 0.6, 0.54), "calca": Color(0.36, 0.34, 0.3),
		"cabelo": Color(0.78, 0.78, 0.76), "olhos": Color(0.12, 0.09, 0.06), "idade": 0.92,
	})
	josias.set("gestos_idle", false)  # postura vem da opção; sem curvado exagerado
	_ator("Vizinho", Vector3(-16.0, 0, 8.8), PI * 0.5, {
		"altura": 1.76, "pele": Color(0.6, 0.44, 0.32),
		"camisa": Color(0.3, 0.42, 0.55), "calca": Color(0.25, 0.25, 0.3),
		"cabelo": Color(0.08, 0.06, 0.04), "lod": "longe",
	})
	_atores["marley"] = _marley
	# Cadeiras das cabeceiras são do mundo (corrigidas na integração:
	# saíram de dentro da geladeira/pia pros lugares de Amaric e
	# Marquise) — sem cadeira duplicada do diretor.
	_montar_celular()
	_atores["marta"] = _marta
	# Marta/vizinho não estão no roteiro do prólogo: só depois da bomba.
	_marta.visible = false
	(_atores["vizinho"] as Node3D).visible = false


## Celular fino (7,2x14,8x0,9cm) com tela acesa e conversa simples
## (cabeçalho verde + balões), câmera atrás e botão lateral. O
## transform é dirigido por _atualizar_celular: preso à mão direita
## (osso pulso_d + dedos) ou pousado de tela pra cima na mesa.
func _montar_celular() -> void:
	_celular = Node3D.new()
	_celular.name = "CelularMarley"
	add_child(_celular)
	C.caixa(_celular, "CorpoCelular", Vector3.ZERO, Vector3(0.072, 0.148, 0.009), Color(0.05, 0.05, 0.07), false, Vector3.ZERO, 0.3, 0.5)
	var tela: Node3D = C.caixa(_celular, "TelaCelular", Vector3(0, 0, 0.0052), Vector3(0.064, 0.136, 0.002), Color(0.72, 0.82, 0.88), false, Vector3.ZERO, 0.2, 0.0, 1.15)
	for no: Node in tela.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.material_override != null:
			mi.material_override = mi.material_override.duplicate()
			_celular_tela_mat = mi.material_override as StandardMaterial3D
	C.caixa(_celular, "CabecalhoChat", Vector3(0, 0.057, 0.0068), Vector3(0.064, 0.021, 0.0012), Color(0.05, 0.42, 0.36), false, Vector3.ZERO, 0.4, 0.0, 0.75)
	C.caixa(_celular, "BalaoChat1", Vector3(-0.011, 0.033, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.92, 0.93, 0.92), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "BalaoChat2", Vector3(0.011, 0.009, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.62, 0.88, 0.66), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "BalaoChat3", Vector3(-0.011, -0.015, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.92, 0.93, 0.92), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "BalaoChat4", Vector3(0.011, -0.039, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.62, 0.88, 0.66), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "CampoTextoChat", Vector3(0, -0.061, 0.0068), Vector3(0.056, 0.013, 0.0012), Color(0.95, 0.95, 0.94), false, Vector3.ZERO, 0.5, 0.0, 0.7)
	C.cilindro(_celular, "CameraCelular", Vector3(-0.022, 0.057, -0.0052), 0.007, 0.007, 0.002, Color(0.1, 0.12, 0.2), false, Vector3(90, 0, 0), 12, 0.25)
	C.caixa(_celular, "BotaoLateral", Vector3(0.037, 0.028, 0), Vector3(0.003, 0.03, 0.006), Color(0.16, 0.16, 0.2), false, Vector3.ZERO, 0.35, 0.5)


## Corpo animado de um ator (Marley mora dentro do player).
func _corpo_de(nome: String) -> Node:
	if nome == "marley":
		return _corpo_marley
	if nome == "kaick":
		# Kaick nao mora em _atores (montado na rota do Farol):
		# sem isto _animacao("kaick", ...) era no-op silencioso.
		return _kaick
	return _atores.get(nome)


## Senta/levanta com o ajuste de altura do assento (bacia sentada do
## personagem fica em 0,46 e afundava no assento de 0,48/sofá 0,50;
## +6cm põe o quadril no assento sem flutuar o pé de forma visível).
func _sentar_ator(nome: String, sentado: bool,
		contexto: String = "") -> void:
	var corpo: Node = _corpo_de(nome)
	if corpo != null:
		corpo.set("sentado", sentado)
	var ator: Node3D = _marley if nome == "marley" else _atores.get(nome)
	if ator != null:
		ator.position.y = SENTADO_Y if sentado else 0.0
	# Onda 16: onde o ator sentou (mesa da janta x sofa) decide
	# o clipe de conversa do falante; levantar limpa o contexto.
	if sentado and contexto != "":
		_assento_contexto[nome] = contexto
	elif not sentado:
		_assento_contexto.erase(nome)


## Contexto do assento: declarado pelo diretor; sem declaracao,
## a posicao real decide (mesa 3,1/-13,4, sofa -2,6/-9,3) — QA e
## qualquer sentada fora do roteiro caem no clipe certo igual.
func _contexto_assento(nome: String) -> String:
	var declarado: String = String(_assento_contexto.get(nome, ""))
	if declarado != "":
		return declarado
	var ator: Node3D = _marley if nome == "marley" \
		else _atores.get(nome)
	if ator == null:
		return ""
	var pos: Vector3 = ator.global_position
	if Vector2(pos.x - 3.1, pos.z + 13.4).length() < 2.3:
		return "mesa"
	if Vector2(pos.x + 2.6, pos.z + 9.3).length() < 1.7:
		return "sofa"
	return ""


## Animação nomeada da cutscene (API da frente de personagens:
## tocar_animacao(nome) -> bool, parar_animacao()). Nome que a API
## não conhece (servir_mesa, beijar_cabeca, olhar_tv...) cai pro
## gesto equivalente de hoje — nunca quebra nem congela o ator.
## Cíclicas (comer/digitar) e transições que seguram pose ganham
## parar_animacao() agendado pra pose voltar ao estado do diretor.
## Integracao Mixamo (onda 1/24h): toca o clipe convertido e, se o
## JSON nao estiver no repo/clipe ausente, cai no gesto procedural
## equivalente — nunca congela nem quebra a encenacao. parar_em
## agenda parar_animacao() (loop/segura voltam a pose do diretor).
func _animacao_mixamo(nome: String, clipe: String, fallback: String,
		parar_em: float = 0.0) -> bool:
	var corpo: Node = _corpo_de(nome)
	if corpo != null and String(corpo.get("animacao_atual")) == clipe \
			and not bool(corpo.get("_anim_saindo")):
		# Mesmo clipe ja tocando: so estende o parar, sem
		# reiniciar a pose no meio do gesto.
		if parar_em > 0.0:
			_anim_parar_em[nome] = parar_em
		return true
	if corpo != null and corpo.has_method("tocar_animacao") \
			and bool(corpo.tocar_animacao(clipe)):
		# Integracao onda 16/17: reafirmar loop durante a
		# saida (parar_animacao) mantem a fase no corpo, mas
		# quem parou limpou animacao_atual (diretor/QA) e o
		# estado publico ficava "" com o clipe tocando — a
		# troca de falante nao parava a conversa, o ambiente
		# da Marquise via corpo livre e o QA16 caiu 41/42 na
		# arvore assentada. Diretor confere a pos-condicao.
		if String(corpo.get("animacao_atual")) != clipe:
			corpo.set("animacao_atual", clipe)
		if parar_em > 0.0:
			_anim_parar_em[nome] = parar_em
		return true
	if fallback != "":
		_animacao(nome, fallback)
	return false


## Remap do diretor pras animacoes das ondas 2-3: a acao do
## roteiro/encenacao nao muda (roteiro intacto), quem muda e o
## corpo que executa — digitar vira celular nas duas maos,
## comer sentado vira colher, abraco vira abraco forte etc.
func _anim_remap(nome: String, anim: String, corpo: Node) -> String:
	match anim:
		"digitar":
			return "celular_duas_maos"
		"mexer_celular":
			return "celular_uma_mao"
		"comer":
			return "comer_colher" if corpo != null \
				and bool(corpo.get("sentado")) else anim
		"abracar":
			return "abracar_forte"
		"proteger_rosto":
			return "cobrir_rosto"
		# Onda 5: acao antiga do roteiro, corpo da onda 4 —
		# beijo na cabeca vira beijo na testa segurando os
		# ombros, tossir vira tossir no cotovelo, servir a mesa
		# despeja em circulos, lavar louca esfrega em circulos
		# na pia, controle da TV fica numa mao so.
		"beijar_cabeca":
			return "beijar_testa"
		"tossir":
			return "tossir_cotovelo"
		"servir_mesa":
			# Onda 7: servir a mesa e pegar a panela com as
			# duas maos (passar_cafe e coador, nao jantar).
			return "pegar_panela"
		"lavar_louca":
			# Onda 7: lavar louca na pia e lavar_prato
			# (limpar_janela era o pano generico).
			return "lavar_prato"
		"pegar_controle":
			# Onda 9: controle da TV aponta e aperta
			# (corpo da onda 8), nao celular generico.
			return "apontar_controle_tv"
		# Onda 6: acao antiga, corpo da onda 5 — luz vira
		# lanterna com polegar no interruptor, procurar no
		# bolso vira abrir a mochila no ziper, oculos do
		# Josias limpa/coloca com as duas maos.
		"acender_luz":
			return "acender_lanterna"
		"apagar_luz":
			return "apagar_lanterna"
		"procurar_bolso":
			return "abrir_mochila"
		"limpar_oculos_velho":
			return "limpar_oculos"
		# Onda 7: acao antiga, corpo da onda 6 — levantar do
		# sofa deitado empurra com as duas maos e senta;
		# verificar a febre e a mao na testa do outro.
		"levantar_sofa":
			return "levantar_sofa_deitado"
		"verificar_febre":
			return "medir_temperatura_outro"
		# Onda 8: acao antiga, corpo da onda 7 — violao sai
		# do suporte e pousa com cuidado, foto emoldurada
		# pega com as duas maos, janela a noite e maos no
		# peitoril olhando longe (nao espiar generico).
		"pegar_violao":
			return "tirar_violao_suporte"
		"guardar_violao":
			return "pousar_violao"
		"pegar_retrato":
			return "pegar_foto_moldura"
		"espiar_janela":
			return "olhar_janela_noite"
		# Onda 9: acao antiga, corpo da onda 8 — travessa
		# pega/poe com as duas maos, mala agacha e trava,
		# espelho inclina olhando o reflexo.
		"pegar_travessa":
			return "pegar_travessa_mesa"
		"por_travessa":
			return "por_travessa_mesa"
		"abrir_bolsa":
			return "abrir_mala"
		"fechar_bolsa":
			return "fechar_mala"
		"olhar_no_espelho":
			return "olhar_espelho"
		# Onda 10: acao antiga, corpo da onda 9 — prato
		# sai do armario alto, caixa de papelao abre/
		# carrega/pousa com o peso no corpo.
		"pegar_prato":
			return "pegar_prato_armario"
		"procurar_caixa":
			return "abrir_caixa_papelao"
		"segurar_caixa":
			return "carregar_caixa_papelao"
		"pegar_caixa_chao":
			return "pegar_caixa_papelao"
		"colocar_caixa_chao":
			return "pousar_caixa_papelao"
		# Onda 11: acao antiga, corpo da onda 10 — sacola
		# de mercado agacha com peso, compras vao pra
		# geladeira, cafe coa no pano, ceu da noite segura
		# o olhar, cachorro chama batendo na coxa.
		"pegar_sacola":
			return "pegar_sacola_mercado"
		"guardar_compras":
			return "guardar_compras_geladeira"
		"fazer_cafe":
			return "coar_cafe_pano"
		"olhar_ceu":
			return "olhar_ceu_noite"
		"chamar_cachorro":
			return "chamar_cachorro_quintal"
		# Onda 12: acao antiga, corpo da onda 11 — porta do
		# quarto empurra/fecha devagar sem bater (a do
		# prologo), janela vira sentar/levantar do peitoril,
		# espelho penteia e alisa a camisa olhando o reflexo.
		"abrir_porta":
			return "abrir_porta_quarto_devagar"
		"fechar_porta":
			return "fechar_porta_quarto_devagar"
		"sentar_janela":
			return "sentar_peitoril_janela"
		"levantar_janela":
			return "levantar_peitoril_janela"
		"pentear_cabelo":
			return "pentear_cabelo_espelho"
		"ajeitar_camisa":
			return "ajeitar_camisa_espelho"
		# Onda 13: acao antiga, corpo da onda 12 — garagem
		# empurra/puxa a porta manual pra cima/baixo, carro
		# abre/fecha a porta lateral e senta/levanta do
		# banco com o peso no corpo.
		"abrir_garagem":
			return "abrir_porta_garagem_manual"
		"fechar_garagem":
			return "fechar_porta_garagem_manual"
		"abrir_carro":
			return "abrir_porta_carro_garagem"
		"fechar_carro":
			return "fechar_porta_carro_garagem"
		"sentar_carro":
			return "sentar_banco_carro"
		"levantar_carro":
			return "levantar_banco_carro"
		# Onda 14: acao antiga, corpo da onda 13 — portao
		# da saida do capitulo empurra/fecha como portao
		# de pedestre, cadeira/rede da varanda senta/
		# levanta com o peso no corpo, correio sai da
		# caixa na pinca.
		"abrir_portao":
			return "abrir_portao_pedestre"
		"fechar_portao":
			return "fechar_portao_pedestre"
		"sentar_cadeira":
			return "sentar_cadeira_varanda"
		"levantar_cadeira":
			return "levantar_cadeira_varanda"
		"sentar_rede":
			return "sentar_rede_varanda"
		"levantar_rede":
			return "levantar_rede_varanda"
		"pegar_correio":
			return "pegar_correio_caixa"
		# Onda 15: acao antiga, corpo da onda 14 — canto
		# de estudo senta/levanta da cadeira com o peso
		# no corpo, notebook abre/fecha com as maos,
		# fone poe/tira com as duas maos, mochila sai
		# de lado da cadeira.
		"sentar_estudo":
			return "sentar_cadeira_estudo"
		"levantar_estudo":
			return "levantar_cadeira_estudo"
		"abrir_notebook":
			return "abrir_notebook_mesa"
		"fechar_notebook":
			return "fechar_notebook_mesa"
		"por_fone":
			return "por_fone_ouvido_estudo"
		"tirar_fone":
			return "tirar_fone_ouvido_estudo"
		"pegar_mochila":
			return "pegar_mochila_cadeira_estudo"
	return anim


func _animacao(nome: String, anim: String) -> void:
	var corpo: Node = _corpo_de(nome)
	anim = _anim_remap(nome, anim, corpo)
	if corpo != null and corpo.has_method("tocar_animacao"):
		# Info real da animacao (dur/loop/segura): parar no fim
		# do ciclo, nao num 4,0s generico que cortava loop no
		# meio ou segurava pose alem da cena.
		var info: Dictionary = {}
		if _info_anim_cache.has(anim):
			_info_anim_cache_hits += 1
			info = _info_anim_cache[anim]
		elif corpo.has_method("info_animacao"):
			info = corpo.info_animacao(anim)
			if not info.is_empty():
				_info_anim_cache[anim] = info
		var dur_info: float = float(info.get("dur", 0.0))
		var eh_loop: bool = bool(info.get("loop", false))
		var eh_segura: bool = bool(info.get("segura", false))
		var dur: float = 4.0
		if dur_info > 0.0:
			if eh_loop:
				dur = clampf(dur_info * 2.0, 3.0, 7.0)
			elif eh_segura:
				dur = dur_info + 1.2
			else:
				dur = dur_info + 0.15
		match anim:
			"comer":
				# Dois ciclos completos de 3,15s: a animação termina
				# na pose neutra, nunca no meio da mão indo à boca.
				dur = 6.3
			"beber":
				# Dois ciclos completos de 3,4s, incluindo gole,
				# pausa e descida do copo.
				dur = 6.8
			"celular_duas_maos":
				# WhatsApp: dois ciclos de polegar; a renovacao
				# do diretor estende sem reiniciar (abaixo).
				dur = 5.6
			"abracar_forte":
				# Segura o contato; quem solta e soltar_abraco
				# ou o parar agendado, nunca um corte no meio.
				dur = 4.6
		if String(corpo.get("animacao_atual")) == anim \
				and not bool(corpo.get("_anim_saindo")):
			# Ja tocando (loop renovado pelo diretor/inspecao):
			# estende o parar, pose continua de onde esta.
			_anim_parar_em[nome] = dur
			return
		if bool(corpo.tocar_animacao(anim)):
			# Idem _animacao_mixamo: loop reafirmado na
			# saida nao pode deixar animacao_atual "".
			if String(corpo.get("animacao_atual")) != anim:
				corpo.set("animacao_atual", anim)
			_anim_parar_em[nome] = dur
			# Cozinha da Marquise em sequencia (onda 6):
			# lavou o prato, seca; pegou a panela, tampa.
			# Guardado pelo prologo: nao vaza pra exploracao.
			if nome == "marquise" and anim == "lavar_prato":
				_rota_agendar(4.5, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa:
						_animacao("marquise",
							"secar_prato"))
			elif nome == "marquise" and anim == "pegar_panela":
				_rota_agendar(4.2, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa:
						_animacao("marquise",
							"tampar_panela"))
			# Cozinha em sequencia (onda 7): secou o prato,
			# corta os legumes; tampou, prova o tempero e
			# serve o prato — guardado pelo prologo e pelo
			# corpo em pe (sentada a mesa nao cozinha).
			elif nome == "marquise" and anim == "secar_prato":
				_rota_agendar(4.0, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")):
						_animacao("marquise",
							"cortar_legumes"))
			elif nome == "marquise" and anim == "tampar_panela":
				_rota_agendar(3.6, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")):
						_animacao("marquise",
							"provar_tempero"))
			# Cozinha em sequencia (onda 8): cortou os
			# legumes, abre a gaveta e escolhe o talher na
			# pinca; serviu o prato, passa o prato e pousa
			# a travessa — mesmo guarda do prologo/em pe.
			elif nome == "marquise" and anim == "cortar_legumes":
				_rota_agendar(4.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")):
						_animacao("marquise",
								"abrir_gaveta_talheres"))
			elif nome == "marquise" \
					and anim == "abrir_gaveta_talheres":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")):
						_animacao("marquise",
								"pegar_talher_gaveta"))
			elif nome == "marquise" and anim == "servir_prato":
				_rota_agendar(3.6, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")):
						_animacao("marquise",
								"passar_prato_mesa"))
			elif nome == "marquise" \
					and anim == "passar_prato_mesa":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")):
						_animacao("marquise",
								"por_travessa_mesa"))
			elif nome == "marquise" and anim == "provar_tempero":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")):
						_animacao("marquise",
							"servir_prato"))
			# Cozinha em sequencia (onda 9): escolheu o
			# talher, volta pra panela de arroz e prova;
			# pousou a travessa, serve a sopa, passa a
			# tigela, abre o suco e serve o copo — mesmo
			# guarda do prologo/em pe, timers nao vazam.
			elif nome == "marquise" \
					and anim == "pegar_talher_gaveta":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["pegar_talher_gaveta", ""]:
						_animacao("marquise",
							"mexer_arroz_panela"))
			elif nome == "marquise" \
					and anim == "mexer_arroz_panela":
				_rota_agendar(4.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["mexer_arroz_panela", ""]:
						_animacao("marquise",
							"provar_arroz_colher"))
			elif nome == "marquise" \
					and anim == "por_travessa_mesa":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["por_travessa_mesa", ""]:
						_animacao("marquise",
							"servir_sopa_tigela"))
			elif nome == "marquise" \
					and anim == "servir_sopa_tigela":
				_rota_agendar(4.0, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["servir_sopa_tigela", ""]:
						_animacao("marquise",
							"passar_tigela_mesa"))
			elif nome == "marquise" \
					and anim == "passar_tigela_mesa":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["passar_tigela_mesa", ""]:
						_animacao("marquise",
							"abrir_garrafa_suco"))
			elif nome == "marquise" \
					and anim == "abrir_garrafa_suco":
				_rota_agendar(3.2, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["abrir_garrafa_suco", ""]:
						_animacao("marquise",
							"servir_suco_copo"))
			# Cozinha em sequencia (onda 11): serviu o
			# suco, esquenta o leite, coa o cafe no pano,
			# poe o acucar e sopra a xicara — mesmo guarda
			# do prologo/em pe/predecessora, timer nao vaza.
			elif nome == "marquise" \
					and anim == "servir_suco_copo":
				_rota_agendar(3.6, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["servir_suco_copo", ""]:
						_animacao("marquise",
							"esquentar_leite_fogao"))
			elif nome == "marquise" \
					and anim == "esquentar_leite_fogao":
				_rota_agendar(4.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["esquentar_leite_fogao", ""]:
						_animacao("marquise",
							"coar_cafe_pano"))
			elif nome == "marquise" \
					and anim == "coar_cafe_pano":
				_rota_agendar(4.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["coar_cafe_pano", ""]:
						_animacao("marquise",
							"por_acucar_cafe"))
			elif nome == "marquise" \
					and anim == "por_acucar_cafe":
				_rota_agendar(3.2, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["por_acucar_cafe", ""]:
						_animacao("marquise",
							"soprar_cafe_xicara"))
			# Cozinha em sequencia (onda 12): soprou a xicara,
			# poe o copo de volta e confere a hora no relogio
			# (corpo da onda 11), mesmo guarda da cadeia.
			elif nome == "marquise" \
					and anim == "soprar_cafe_xicara":
				_rota_agendar(3.2, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["soprar_cafe_xicara", ""]:
						_animacao("marquise",
							"por_copo_criado_mudo"))
			elif nome == "marquise" \
					and anim == "por_copo_criado_mudo":
				_rota_agendar(3.0, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["por_copo_criado_mudo", ""]:
						_animacao("marquise",
							"conferir_hora_relogio"))
			# Casa em sequencia (onda 13): conferiu a hora,
			# limpa as maos no pano e dobra o lencol da
			# lavanderia (corpo da onda 12), mesmo guarda.
			elif nome == "marquise" \
					and anim == "conferir_hora_relogio":
				_rota_agendar(3.0, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["conferir_hora_relogio", ""]:
						_animacao("marquise",
							"limpar_maos_pano_garagem"))
			elif nome == "marquise" \
					and anim == "limpar_maos_pano_garagem":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["limpar_maos_pano_garagem", ""]:
						_animacao("marquise",
							"dobrar_lencol_lavanderia"))
			# Casa em sequencia (onda 14): dobrou o lencol,
			# rega o vaso da varanda e limpa a mesa de fora
			# (corpo da onda 13), mesmo guarda do prologo.
			elif nome == "marquise" \
					and anim == "dobrar_lencol_lavanderia":
				_rota_agendar(3.4, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["dobrar_lencol_lavanderia", ""]:
						_animacao("marquise",
							"regar_vaso_varanda"))
			elif nome == "marquise" \
					and anim == "regar_vaso_varanda":
				_rota_agendar(3.6, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["regar_vaso_varanda", ""]:
						_animacao("marquise",
							"limpar_mesa_varanda_pano"))
			# Casa em sequencia (onda 15): limpou a mesa da
			# varanda, arruma a mesa de estudo com o pano e
			# cola o post-it na parede (corpo da onda 14),
			# mesmo guarda do prologo/em pe/predecessora.
			elif nome == "marquise" \
					and anim == "limpar_mesa_varanda_pano":
				_rota_agendar(3.8, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["limpar_mesa_varanda_pano", ""]:
						_animacao("marquise",
							"arrumar_mesa_estudo_pano"))
			elif nome == "marquise" \
					and anim == "arrumar_mesa_estudo_pano":
				_rota_agendar(3.8, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["arrumar_mesa_estudo_pano", ""]:
						_animacao("marquise",
							"colar_postit_parede_estudo"))
			# Cozinha em sequencia (onda 18, corpo da onda 17):
			# colou o post-it, enche o copo na torneira, lava
			# as maos na pia, seca na toalha e apaga a luz do
			# interruptor ao sair — mesmo guarda do prologo/
			# em pe/predecessora, timer nao vaza pra exploracao.
			elif nome == "marquise" \
					and anim == "colar_postit_parede_estudo":
				_rota_agendar(3.2, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["colar_postit_parede_estudo", ""]:
						_animacao("marquise",
								"encher_copo_torneira"))
			elif nome == "marquise" \
					and anim == "encher_copo_torneira":
				_rota_agendar(3.0, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["encher_copo_torneira", ""]:
						_animacao("marquise",
								"lavar_maos_pia"))
			elif nome == "marquise" \
					and anim == "lavar_maos_pia":
				_rota_agendar(4.2, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["lavar_maos_pia", ""]:
						_animacao("marquise",
								"secar_maos_toalha"))
			elif nome == "marquise" \
					and anim == "secar_maos_toalha":
				_rota_agendar(2.8, func() -> void:
					if _etapa == Etapa.PROLOGO \
							and not _explorando_casa \
							and not bool(_corpo_de(
								"marquise").get("sentado")) \
							and String(_corpo_de("marquise").get(
								"animacao_atual")) in ["secar_maos_toalha", ""]:
						_animacao("marquise",
								"apagar_luz_interruptor"))
			# Sons do gesto na casa (50b): rangido do móvel ao
			# sentar/levantar e colher no prato ao comer, na
			# posição de quem faz o gesto.
			var pos_som: Vector3 = (corpo as Node3D).global_position \
				if corpo is Node3D else Vector3.ZERO
			match anim:
				"sentar_sofa", "sentar_mesa":
					_som_espacial(Audio.rangido_movel(true,
						randi() % 3), pos_som, -16.0)
				"levantar_sofa", "levantar_mesa":
					_som_espacial(Audio.rangido_movel(false,
						randi() % 3), pos_som, -16.0)
				"comer", "comer_colher":
					_som_espacial(Audio.colher_prato(randi() % 3),
						pos_som, -18.0)
				# Onda 18: som no CONTATO da animacao nova
				# (fase de info_animacao x dur), nao no disparo
				# — clique do interruptor, xicara pousando e
				# celular no bolso soam quando a mao encosta.
				"apagar_luz_interruptor":
					_som_no_contato(nome, anim,
						Audio.lanterna_clique(), pos_som, -17.0)
				"pousar_xicara_mesa":
					_som_no_contato(nome, anim,
						Audio.cafe_som("pousar", randi() % 3),
						pos_som, -15.0)
				"guardar_celular_bolso", "tirar_celular_bolso":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "tecido",
							randi() % 3), pos_som, -19.0)
				"encher_copo_torneira":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "vidro",
							randi() % 3), pos_som, -18.0)
				# Onda 19: animação antiga não tem contato
				# nos metadados — a fase vem dos quadros
				# (palmas fecham em 0,36/0,74; a mão chega
				# na chave em 0,28), som só no encontro.
				"bater_palmas":
					_som_no_contato(nome, anim,
						Audio.palma_som(randi() % 3),
						pos_som, -14.0, 0.36)
					_som_no_contato(nome, anim,
						Audio.palma_som(randi() % 3),
						pos_som, -15.0, 0.74)
				"pegar_chave":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "metal",
							randi() % 3), pos_som, -17.0, 0.28)
				# Onda 20: chave na fechadura (porta-chaves
				# do hall, casa 19), clique do abajur
				# (luminaria do estar superior) e papel do
				# livro (pilha do estar) no contato.
				"destrancar_porta", "trancar_porta":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -16.0, 0.45)
				"acender_abajur", "apagar_abajur":
					_som_no_contato(nome, anim,
						Audio.lanterna_clique(), pos_som,
						-17.0, 0.40)
				"pegar_livro", "empilhar_livros_mesa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "papel",
							randi() % 3), pos_som, -18.0, 0.35)
				# Onda 21: quadro do farol encosta na parede
				# (casa 20), colher na panela da cozinha,
				# toalha no toalheiro e vassoura no chao da
				# garagem soam no contato, nao no disparo.
				"pendurar_quadro":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver", "quadro",
							randi() % 3), pos_som, -17.0, 0.45)
				"mexer_panela":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -18.0, 0.35)
				"pendurar_toalha_banheiro":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver", "tecido",
							randi() % 3), pos_som, -19.0, 0.45)
				"varrer_garagem_vassoura":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -19.0, 0.35)
				# Onda 22: mangueira no suporte da garagem
				# (casa 21), copo no armario das canecas,
				# antena da TV da sala do aparador e camisa
				# no varal da sacada das bandeirinhas soam
				# no contato, nao no disparo.
				"guardar_mangueira_suporte":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver", "tecido",
							randi() % 3), pos_som, -19.0, 0.45)
				"guardar_copo_armario":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver",
							"ceramica", randi() % 3),
							pos_som, -17.0, 0.40)
				"ajustar_antena_tv":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -18.0, 0.35)
				"pendurar_camisa_varal":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver", "tecido",
							randi() % 3), pos_som, -19.0, 0.45)
				# Onda 23: cesto de revistas pousa no estar
				# superior (casa 22), post-it sai da cortica
				# do escritorio, saco de lixo fecha no portao
				# da caixa de correio e regador enche pra
				# samambaia — som no contato, nao no disparo.
				"pousar_cesto_roupa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver", "tecido",
							randi() % 3), pos_som, -19.0, 0.45)
				"tirar_postit_parede_estudo":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "papel",
							randi() % 3), pos_som, -18.0, 0.35)
				"amarrar_saco_lixo_calcada":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -19.0, 0.40)
				"carregar_regador_varanda":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "metal",
							randi() % 3), pos_som, -18.0, 0.35)
				# Onda 24: banco da varanda leste recebe o
				# peso (casa 23), leite volta pra geladeira
				# junto aos temperos, pneu da bicicleta do
				# hall enche e gaveta do criado-mudo fecha
				# no quarto dos pais — contato, nao disparo.
				"sentar_banco_quintal":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver",
							"madeira", randi() % 3),
							pos_som, -19.0, 0.45)
				"por_leite_geladeira":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver",
							"vidro", randi() % 3),
							pos_som, -18.0, 0.40)
				"encher_pneu_bicicleta":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -18.0, 0.35)
				"fechar_gaveta_criado_mudo":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver",
							"madeira", randi() % 3),
							pos_som, -18.0, 0.40)
				# Onda 25: cadeira da cozinha sob as panelas
				# suspensas (casa 24) recebe o peso, guarda-
				# chuva do guarda-chuveiro do hall abre, horta
				# da jardinagem da varanda rega e chave de
				# ignicao gira no carro do painel de ferramentas.
				"sentar_cadeira_cozinha":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver",
							"madeira", randi() % 3),
						pos_som, -19.0, 0.45)
				"abrir_guarda_chuva":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar",
							"tecido", randi() % 3),
						pos_som, -19.0, 0.40)
				"regar_horta":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar",
							"tecido", randi() % 3),
						pos_som, -19.0, 0.35)
				"girar_chave_ignicao":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar",
							"metal", randi() % 3),
						pos_som, -18.0, 0.35)
				# Onda 26: mapa emoldurado da sala (casa
				# 25) encosta/aponta/rota no papel e na
				# moldura, xicara sai/volta do trilho das
				# penduradas, escova e pente no armario
				# de espelho do banheiro — contato, nao
				# disparo.
				"pendurar_mapa_parede_estudo":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver",
							"quadro", randi() % 3),
						pos_som, -17.0, 0.45)
				"apontar_mapa_parede_estudo", \
						"seguir_rota_mapa_estudo":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar",
							"papel", randi() % 3),
						pos_som, -19.0, 0.35)
				"pegar_foto_moldura":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar",
							"quadro", randi() % 3),
						pos_som, -18.0, 0.35)
				"pegar_xicara_armario", \
						"guardar_xicara_armario":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar",
							"ceramica", randi() % 3),
						pos_som, -17.0, 0.40)
				"escovar_dentes":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar",
							"plastico", randi() % 3),
						pos_som, -19.0, 0.35)
				"pentear_cabelo_espelho":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar",
							"tecido", randi() % 3),
						pos_som, -20.0, 0.35)
				# Onda 27: lampada do pendente da sala
				# (casa 26) rosqueia, livro volta pra
				# prateleira do quarto 2, toalha da
				# prateleira do banheiro seca a mao,
				# manta do cesto do estar superior dobra,
				# mangueira do muro do quintal enrola e
				# pa do muro junta o po — contato.
				"trocar_lampada":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "vidro",
							randi() % 3), pos_som, -18.0, 0.40)
				"guardar_livro_estante":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver",
							"papel", randi() % 3),
						pos_som, -18.0, 0.45)
				"secar_maos_toalha":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -20.0, 0.35)
				"dobrar_cobertor", "enrolar_mangueira":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -19.0, 0.40)
				"juntar_po_pa_lixo":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "metal",
							randi() % 3), pos_som, -18.0, 0.35)
				# Onda 28: vidro do quadro de formatura
				# limpa, foto do nicho do corredor olha,
				# agua do comedouro borrifa, cachorro da
				# casinha acaricia, chapeu pendura no
				# cabideiro da varanda, planta da
				# prateleira do estar rega e papel do
				# origami dobra (casa 27) — contato.
				"limpar_janela":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "vidro",
							randi() % 3), pos_som, -20.0, 0.40)
				"olhar_fotografia":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "papel",
							randi() % 3), pos_som, -20.0, 0.35)
				"borrifar_agua_planta":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -19.0, 0.35)
				"acariciar_cachorro":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -20.0, 0.40)
				"pendurar_casaco_cabide":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver", "tecido",
							randi() % 3), pos_som, -19.0, 0.45)
				"regar_planta":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "ceramica",
							randi() % 3), pos_som, -19.0, 0.40)
				"dobrar_carta_bolso":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "papel",
							randi() % 3), pos_som, -20.0, 0.40)
				# Onda 29: globo do estar gira, teclado do
				# quarto superior tecla, mangueira enche a
				# piscina do quintal, racao cai no aquario
				# da cozinha, linha da vara amarra na
				# garagem, chave pendura no hall e tecido
				# costura no quarto dos pais (casa 28).
				"girar_antena_radio":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -20.0, 0.40)
				"digitar_notebook_mesa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -20.0, 0.35)
				"regar_planta_mangueira":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -19.0, 0.40)
				"alimentar_papagaio":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "papel",
							randi() % 3), pos_som, -20.0, 0.35)
				"amarrar_sacola":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -20.0, 0.40)
				"pendurar_chave":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("devolver", "metal",
							randi() % 3), pos_som, -19.0, 0.45)
				"costurar":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -20.0, 0.40)
				# Onda 30: telescopio da sacada olha o ceu,
				# baquetas tamborilam na bateria do quarto,
				# monofone do telefone fixo atende na
				# cozinha, mira aponta pra cesta do
				# quintal, maquina de escrever anota no
				# estar superior, peca do xadrez aponta e
				# cadarco do patins amarra no hall (casa 29).
				"olhar_ceu_noite":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -20.0, 0.40)
				"tamborilar_mesa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "madeira",
							randi() % 3), pos_som, -19.0, 0.35)
				"atender_celular":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "plastico",
							randi() % 3), pos_som, -20.0, 0.40)
				"apontar_longe":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -20.0, 0.45)
				"anotar_caderno_estudo":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -20.0, 0.35)
				"apontar_lapis_caderno":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "madeira",
							randi() % 3), pos_som, -20.0, 0.40)
				"amarrar_cadarco":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -20.0, 0.45)
				# Onda 31: pipa apontada no ceu do quintal,
				# varao do pebolim gira no estar superior,
				# prancha encostada apoia no quarto, pincel
				# escreve na tela do cavalete, cesta de
				# feira carrega pela alca, cesto de roupa
				# sai do banheiro e mangueira do compressor
				# lava na garagem (casa 30).
				"apontar_estrela_ceu":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "papel",
							randi() % 3), pos_som, -20.0, 0.45)
				"girar_roda_bicicleta":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -19.0, 0.35)
				"apoiar_parede_descanso":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "madeira",
							randi() % 3), pos_som, -20.0, 0.40)
				"escrever_caderno":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "papel",
							randi() % 3), pos_som, -20.0, 0.35)
				"carregar_sacola_mercado":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "tecido",
							randi() % 3), pos_som, -20.0, 0.40)
				"carregar_cesto_roupa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "tecido",
							randi() % 3), pos_som, -20.0, 0.45)
				"lavar_calcada_mangueira":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -19.0, 0.40)
				# Onda 32: rede da sacada balanca com o pe,
				# violino sai do estojo do quarto, tempero
				# prova na prateleira da cozinha, chave de
				# fenda procura na caixa da garagem, pescoco
				# alonga no tapete de ioga e caixa de som
				# sintoniza no estar superior (casa 31).
				# Pendurar no suporte do hall ja tinha som.
				"balancar_rede_varanda_pe":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -20.0, 0.45)
				"tirar_violao_suporte":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "madeira",
							randi() % 3), pos_som, -20.0, 0.40)
				"provar_tempero":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "vidro",
							randi() % 3), pos_som, -20.0, 0.40)
				"procurar_chave_fenda_caixa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -19.0, 0.35)
				"alongar_pescoco_mao":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -21.0, 0.45)
				"sintonizar_radio":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -20.0, 0.35)
				# Onda 33: recados leem no quadro da
				# cozinha, revista folheia no revisteiro da
				# sala, bicicleta empurra na garagem,
				# corrimao segura o equilibrio do skate no
				# hall, prateleira de trofeus limpa no
				# quarto superior e vaso da sacada rega
				# (casa 32). Apontar os avioezinhos ja
				# tinha som de contato.
				"examinar_quadro":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "papel",
							randi() % 3), pos_som, -20.0, 0.40)
				"folhear_livro":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "papel",
							randi() % 3), pos_som, -20.0, 0.35)
				"empurrar_bicicleta":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -19.0, 0.40)
				"segurar_corrimao":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "madeira",
							randi() % 3), pos_som, -20.0, 0.40)
				"limpar_mesa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -20.0, 0.40)
				"regar_vaso_varanda":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -20.0, 0.40)
				# Onda 34: cadeira de balanco range na
				# sacada, dardo mira no alvo da garagem,
				# cesta de piquenique carrega no quintal,
				# foto prende no varal do quarto, camera/
				# binoculo examina na estante, suco do
				# liquidificador abre na cozinha e mala
				# fecha sobre o guarda-roupa (casa 33).
				"balancar_cadeira_varanda":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "madeira",
							randi() % 3), pos_som, -20.0, 0.45)
				"mirar_arma":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -21.0, 0.40)
				"carregar_balde":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "tecido",
							randi() % 3), pos_som, -20.0, 0.40)
				"prender_prendedor_varal":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "papel",
							randi() % 3), pos_som, -21.0, 0.40)
				"examinar_objeto":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -21.0, 0.40)
				"abrir_garrafa_suco":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "vidro",
							randi() % 3), pos_som, -20.0, 0.40)
				"fechar_mala":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "tecido",
							randi() % 3), pos_som, -20.0, 0.45)
				# Onda 35: ventilador de pe ajusta no
				# estar superior, correio sai da caixa
				# da calcada, cafe passa na cafeteira/
				# bule da cozinha, caixa sai da
				# prateleira alta da garagem e pano
				# passa no chao do quarto 3, junto do
				# aspirador (casa 34). Olhar o ceu da
				# pintura ja tinha som de contato.
				"ajustar_ventilador_mesa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "plastico",
							randi() % 3), pos_som, -20.0, 0.40)
				"pegar_correio_caixa":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "papel",
							randi() % 3), pos_som, -21.0, 0.40)
				"passar_cafe":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "metal",
							randi() % 3), pos_som, -20.0, 0.40)
				"pegar_caixa_papelao":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("pegar", "papel",
							randi() % 3), pos_som, -20.0, 0.45)
				"passar_pano_chao":
					_som_no_contato(nome, anim,
						Audio.inspecao_som("girar", "tecido",
							randi() % 3), pos_som, -21.0, 0.45)
			return
	var gesto: String = String(ANIM_FALLBACK.get(anim, ""))
	if gesto != "":
		_gesto(nome, gesto, 2.4 if gesto == "celular" else 1.6)


## Som agendado na fase de contato da animacao (onda 18):
## le contato.fase/dur de info_animacao (cache do diretor);
## se outra animacao tomou o corpo antes do contato, o som
## nao toca — nunca clique de interruptor com a mao longe.
func _som_no_contato(nome: String, anim: String,
		stream: AudioStream, pos: Vector3, vol: float,
		fase_quadro: float = -1.0) -> void:
	var info: Dictionary = _info_anim_cache.get(anim, {})
	var contato: Dictionary = info.get("contato", {})
	# Onda 19: fase_quadro cobre animação antiga sem
	# contato nos metadados (fase lida dos quadros).
	var fase: float = fase_quadro if fase_quadro >= 0.0 \
		else float(contato.get("fase", -1.0))
	var dur: float = float(info.get("dur", 0.0))
	if fase < 0.0 or dur <= 0.0:
		_som_espacial(stream, pos, vol)
		_sons_contato18 += 1
		return
	_rota_agendar(fase * dur, func() -> void:
		var corpo_c: Node = _corpo_de(nome)
		if corpo_c != null and String(corpo_c.get(
				"animacao_atual")) == anim:
			_som_espacial(stream, pos, vol)
			_sons_contato18 += 1)


## Celular acompanha a mão direita de verdade: origem do pulso +
## direção dos dedos (osso medio_d) + normal da palma (indicador x
## mindinho). Na mesa, pousa de tela pra cima ao lado do prato, com
## transição curta da mão pra mesa (sem teleporte/caixa flutuando).
func _atualizar_celular(delta: float) -> void:
	if _celular == null or not _celular.visible:
		return
	_celular_brilho = maxf(0.0, _celular_brilho - delta * 1.4)
	# Perf (onda 12): emissao da tela escrita na taxa do
	# nivel (otimizacao fonte unica) — o brilho decai pelo
	# relogio real, so a escrita no material respira; o
	# valor final assentado escreve uma vez e para.
	_celular_brilho_t = maxf(0.0, _celular_brilho_t - delta)
	var brilho_alvo: float = 1.15 + _celular_brilho * 1.6
	if _celular_tela_mat != null \
			and not is_equal_approx(brilho_alvo,
				_celular_brilho_visto) \
			and (_celular_brilho_t <= 0.0
				or _celular_brilho <= 0.0):
		_celular_brilho_t = Otimizacao.intervalo_brilho_celular(
			Config.nivel_atual())
		_celular_brilho_visto = brilho_alvo
		_celular_tela_mat.emission_energy_multiplier = brilho_alvo
		_celular_brilho_escritas += 1
	# Perf (onda 10): transform na mao na taxa do nivel
	# (otimizacao fonte unica) — brilho/transicao pra
	# mesa seguem todo frame, so a leitura dos ossos
	# da mao respira na Baixa/Media.
	if _celular_modo == "mao":
		_celular_mao_t = maxf(0.0, _celular_mao_t - delta)
		if _celular_mao_t > 0.0:
			return
		_celular_mao_t = Otimizacao.intervalo_celular_mao(
			Config.nivel_atual())
	if _celular_modo == "mesa":
		var alvo := Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.35)), CELULAR_MESA_POS)
		if _celular_transicao < 1.0:
			_celular_mesa_assentado = false
			_celular_transicao = minf(1.0, _celular_transicao + delta / 0.45)
			var k: float = _celular_transicao
			k = k * k * (3.0 - 2.0 * k)
			_celular.global_transform = _celular_de.interpolate_with(alvo, k)
			_celular_escritas += 1
		elif not _celular_mesa_assentado:
			# Perf (onda 11): celular pousado na mesa nao
			# reescreve o transform todo frame do jantar.
			_celular_mesa_assentado = true
			_celular.global_transform = alvo
			_celular_escritas += 1
		return
	var corpo: Node = _corpo_de("marley")
	if corpo == null:
		return
	if _esqueleto_marley == null or not is_instance_valid(_esqueleto_marley) \
			or not _esqueleto_marley.is_inside_tree():
		_esqueleto_marley = null
		for no: Node in corpo.find_children("*", "Skeleton3D", true, false):
			_esqueleto_marley = no as Skeleton3D
			break
		if _esqueleto_marley == null:
			return
	var esc: Skeleton3D = _esqueleto_marley
	var i_pulso: int = esc.find_bone("pulso_d")
	var i_medio: int = esc.find_bone("medio_d")
	var i_ind: int = esc.find_bone("indicador_d")
	var i_min: int = esc.find_bone("mindinho_d")
	if i_pulso < 0 or i_medio < 0 or i_ind < 0 or i_min < 0:
		return
	var base: Transform3D = esc.global_transform
	var p_pulso: Vector3 = (base * esc.get_bone_global_pose(i_pulso)).origin
	var p_medio: Vector3 = (base * esc.get_bone_global_pose(i_medio)).origin
	var p_ind: Vector3 = (base * esc.get_bone_global_pose(i_ind)).origin
	var p_min: Vector3 = (base * esc.get_bone_global_pose(i_min)).origin
	var cima: Vector3 = (p_medio - p_pulso)
	if cima.length() < 0.01:
		return
	cima = cima.normalized()
	var lado: Vector3 = (p_ind - p_min)
	if lado.length() < 0.005:
		return
	var normal: Vector3 = lado.normalized().cross(cima).normalized()
	var eixo_x: Vector3 = cima.cross(normal).normalized()
	normal = eixo_x.cross(cima).normalized()
	_celular.global_transform = Transform3D(
		Basis(eixo_x, cima, normal),
		p_pulso + cima * 0.034 + normal * 0.011)
	_celular_escritas += 1


func _iniciar_prologo() -> void:
	_mundo.aplicar_era(true)
	if _otim != null:
		_otim.reavaliar()
	# Prólogo é cutscene longa: família/Marley em "perto" com foco em
	# quem fala (troca em _atualizar_falante) e pré-aquecimento dos
	# LODs de Marta/Kaick/contaminados espalhado pelos ~6min37.
	_definir_cutscene_otim(true, _corpo_marley)
	_agendar_preaquecimento_personagens()
	_marley.set_physics_process(false)
	_marley.position = Vector3(-2.6, SENTADO_Y, -9.3)
	_marley.rotation.y = 0.15
	# Encenação inicial sempre a mesma (replay/skip não vazam estado):
	# família à mesa, Marquise servindo em pé a oeste, celular na mão.
	(_atores["amaric"] as Node3D).position = Vector3(3.32, SENTADO_Y, -12.52)
	(_atores["amaric"] as Node3D).rotation = Vector3(0, -2.9, 0)
	(_atores["josias"] as Node3D).position = Vector3(2.35, SENTADO_Y, -14.01)  # onda35: cadeira sul encostada 0,24 m
	(_atores["josias"] as Node3D).rotation = Vector3(0, 0.72, 0)
	(_atores["marquise"] as Node3D).position = Vector3(1.82, 0, -12.85)
	(_atores["marquise"] as Node3D).rotation = Vector3(0, 1.98, 0)
	(_atores["marquise"] as Node3D).set("sentado", false)
	for nome_fam: String in ["amaric", "marquise", "josias"]:
		(_atores[nome_fam] as Node3D).visible = true
	_celular_modo = "mao"
	_celular_transicao = 1.0
	if _celular != null:
		_celular.visible = true
		_atualizar_celular(0.016)  # já nasce na mão, sem frame na origem
	_fade_atual = 1.0
	_fade_alvo = 1.0
	_corpo_marley.set("agachado", false)
	_cam_cut = Camera3D.new()
	_cam_cut.fov = 46.0
	_cam_cut.near = 0.08
	_cam_cut.far = 220.0
	add_child(_cam_cut)
	_cam_cut.current = true
	_hud.definir_letterbox(true)
	_definir_objetivo("")
	_hud.mostrar_interagir("Pular ▸")
	# Cidade viva lá fora, abafada pelas paredes, sob a TV.
	_audio_era_area(true, "casa", 0.45)
	if _ambiente_cidade != null:
		_ambiente_cidade.silenciar(false)
	# Tela preta com som de televisão ao fundo (roteiro), não vento.
	_som_ambiente.stream = Audio.tv_noticias()
	_som_ambiente.volume_db = -12.0
	_som_ambiente.play()
	_som_camada.stop()
	_gestos.clear()
	_agendadas.clear()
	# Primeiras falas pre-aquecidas no worker ja na abertura:
	# a primeira legenda nao paga sintese fria sincrona.
	var passos_pre: Array = Prologo.passos()
	for i_pre: int in mini(mini(3,
			_teto_preaquecer_voz(Config.nivel_atual())),
			passos_pre.size()):
		var passo_pre: Array = passos_pre[i_pre]
		_preaquecer_voz_boca(String(passo_pre[1]),
			Prologo.duracao_exibicao(passo_pre),
			_emocao_da_acao(String(passo_pre[4])))
	_fade_vel = 0.32
	_flash_espera = 0.0
	_tv_flicker_t = 0.0
	_passos = Prologo.passos()
	_passo_i = -1
	_proximo_passo()


func _proximo_passo() -> void:
	_passo_i += 1
	if _passo_i >= _passos.size():
		_terminar_prologo()
		return
	var passo: Array = _passos[_passo_i]
	_prologo_t = 0.0
	_em_intervalo_prologo = false
	_hud.mostrar_legenda(String(passo[1]))
	_atualizar_falante(String(passo[1]), String(passo[4]), passo[5])
	# Duração 0 = proporcional à legenda (ver prologo.gd). Depois da
	# exibição vem o intervalo sem legenda até a próxima fala.
	_duracao_atual = Prologo.duracao_exibicao(passo)
	# Voz provisória acompanha a legenda e termina antes dela sair
	# (nunca vaza pro intervalo); emoção vem do expr_* do passo.
	# Boca de quem fala segue o envelope dessa voz (Frente BQ).
	_tocar_voz_com_boca(String(passo[1]), _duracao_atual,
		_emocao_da_acao(String(passo[4])))
	var proxima_legenda: String = ""
	if _passo_i + 1 < _passos.size():
		proxima_legenda = String(_passos[_passo_i + 1][1])
	_intervalo_atual = Prologo.intervalo_entre(String(passo[1]), proxima_legenda)
	var opcoes: Dictionary = passo[6] if passo.size() > 6 else {}
	var corte: bool = bool(opcoes.get("corte", false)) or _passo_i == 0
	_cam_de = passo[2] if corte else _cam_para + _deriva_atual
	_cam_para = passo[2]
	_alvo_de = passo[3] if corte else _alvo_para + _alvo_deriva_atual
	_alvo_para = passo[3]
	_deriva_atual = opcoes.get("deriva", Vector3.ZERO)
	_alvo_deriva_atual = opcoes.get("alvo_deriva", Vector3.ZERO)
	_fov_para = float(opcoes.get("fov", 46.0))
	_fov_de = _fov_para if corte else _cam_cut.fov
	if corte:
		_cam_cut.global_position = _cam_para
		_cam_cut.fov = _fov_para
	_movimentos = []
	for mov: Array in passo[5]:
		var ator: Node3D = _atores.get(String(mov[0]))
		if ator == null:
			continue
		# Caminho com waypoints opcionais (pelo vão da divisória, nunca
		# atravessando parede): [ator, destino, rot_y, [via...], modo].
		var pontos: Array = [ator.position]
		if mov.size() > 3:
			for via: Vector3 in mov[3]:
				pontos.append(via)
		pontos.append(mov[1])
		var total: float = 0.0
		for j: int in range(1, pontos.size()):
			total += (pontos[j] as Vector3).distance_to(pontos[j - 1])
		var olhar_caminho: bool = mov.size() > 4 and String(mov[4]) == "olhar_caminho"
		_movimentos.append([ator, pontos, ator.rotation.y, float(mov[2]), olhar_caminho, total, String(mov[0])])
		# velocidade_visual mora no CORPO animado: no Marley o ator é o
		# player (physics desligado no prólogo) e setar nele não animava
		# perna nenhuma — ele deslizava pela casa.
		var corpo_mov: Node = _corpo_de(String(mov[0]))
		if corpo_mov != null:
			corpo_mov.set("velocidade_visual", clampf(total / maxf(_duracao_atual, 0.1), 0.9, 2.3) if total > 0.3 else 0.0)
	# Ação pode encadear várias com ";".
	for acao: String in String(passo[4]).split(";", false):
		_acao_prologo(acao)
	# Pré-sintetiza sons futuros em passos calmos (cache em
	# audio_sintetico.gd): nenhum engasgo de síntese na hora do uso.
	match _passo_i:
		8:
			Audio.risada_suave()
		30:
			Audio.ambiente_sala()
		55:
			Audio.tensao_baixa()
			Audio.tv_interferencia()
		75:
			Audio.passos_casa()
			Audio.aviao_distante()
		95:
			Audio.apagao_zumbido()
		110:
			Audio.radio_fragmento()
		125:
			Audio.violino_recomposicao()


## Quem fala gesticula/move a boca; risada liga o rindo de quem ri.
## Texto da legenda intacto — só leitura do prefixo do roteiro.
func _atualizar_falante(legenda: String, acao: String = "",
		movimentos_passo: Array = []) -> void:
	# Normaliza o início da legenda antes de identificar o falante:
	# uma indentação acidental não pode deixar a boca/LOD no ator errado.
	var texto: String = legenda.strip_edges()
	var texto_maiusculo: String = texto.to_upper()
	# Foco do orçamento de LOD acompanha quem fala no prólogo (no
	# intervalo sem legenda volta pro Marley, plano respirando).
	if _etapa == Etapa.PROLOGO and not _passos.is_empty():
		_definir_cutscene_otim(true, _foco_da_fala(texto))
	var falante: String = ""
	for nome: String in ["marley", "amaric", "marquise", "josias"]:
		if texto_maiusculo.begins_with(nome.to_upper() + ":"):
			falante = nome
	var todos_riem: bool = "todos riem" in texto_maiusculo
	for nome: String in ["marley", "amaric", "marquise", "josias"]:
		var corpo: Node = _corpo_de(nome)
		if corpo == null:
			continue
		corpo.set("falando", nome == falante)
		# Onda 16: conversa sentada Mixamo e de quem fala; troca
		# de falante/intervalo/risada coletiva param o clipe de
		# quem nao fala (boca "falando" nao vaza pro ouvinte) e
		# liberam o repertorio de ouvinte no mesmo passo.
		if nome != falante and String(corpo.get(
				"animacao_atual")) in [
				"sentado_conversando_mesa_mixamo",
				"sentado_conversando_sofa_mixamo"]:
			if corpo.has_method("parar_animacao"):
				corpo.parar_animacao()
			_anim_parar_em.erase(nome)
			corpo.set("animacao_atual", "")
		# Marley também gesticula falando — menos sentado no sofá com
		# o celular na mão (aí o gesto celular manda nos braços).
		var marley_sentado: bool = nome == "marley" and bool(corpo.get("sentado"))
		corpo.set("gesticulando", nome == falante and not marley_sentado)
		# Ouvinte não fica em pose morta entre as falas: uma reação
		# discreta de escuta é o padrão, mas nunca pisa numa ação
		# específica do roteiro nem num deslocamento em andamento.
		if falante != "" and nome != falante:
			var acao_explicita: bool = ("gesto:" + nome + ":") in acao \
				or ("anim:" + nome + ":") in acao
			var esta_movendo: bool = false
			for movimento: Array in movimentos_passo:
				if String(movimento[0]) == nome:
					esta_movendo = true
					break
			if not acao_explicita and not esta_movendo:
				# Escuta com repertorio (ondas 2-3): mao na
				# orelha, palmas juntas ou escuta classica,
				# deterministico pela fala (sem sorteio novo
				# a cada frame — _atualizar_falante roda 1x/passo).
				# Onda 7: ouvinte tambem pede um pouco,
				# chega mais e abaixa a cabeca ouvindo.
				# Onda 8: ouvinte tambem olha pra tras,
				# fica quieto, pede fala baixa e desvia
				# o olhar (gestos da onda 7).
				var escutas: Array = ["escuta", "escuta_so",
					"por_favor", "escuta_isso", "espera_um_pouco",
					"chega_mais", "abaixa_cabeca", "olha_atras",
					"fica_quieto", "fala_baixo", "nao_olha"]
				corpo.set("gesto_pedido", escutas[
					abs(hash(texto + nome)) % escutas.size()])
				# Ouvinte sentado sem animacao em curso ganha
				# corpo de mesa (onda 4): tamborila, apoia o
				# queixo ou espreguica — deterministico pela
				# fala, nunca pisa em comer/beber/rir.
				if bool(corpo.get("sentado")) \
						and String(corpo.get("animacao_atual")) == "":
					# Onda 7: sentado a mesa tambem mexe
					# o cafe na xicara (loop sentado).
					# Onda 8: sentado a mesa tambem descasca
					# fruta devagar (loop sentado da onda 7).
					var mesa: Array = ["tamborilar_mesa",
						"apoiar_queixo_mesa", "cruzar_pernas_sentado",
						"mexer_cafe_xicara", "espreguicar_sentado",
						"sentar_sofa_perna_cruzada",
						"descascar_fruta",
						# Onda 9: sentado a mesa tambem le a
						# carta na pinca (loop sentado onda 8).
						"ler_carta_sentado",
						# Onda 10: sentado a mesa tambem
						# come a sopa de colher (loop onda 9).
						"comer_sopa_sentado",
						# Onda 11: sentado a mesa tambem
						# come o bolo na pinca (loop onda 10).
					"comer_bolo_sentado",
						# Onda 12: sentado a mesa tambem bebe
						# agua do copo (corpo da onda 11).
						"beber_agua_criado_mudo",
						# Onda 14: sentado tambem balanca a
						# cadeira da varanda (loop onda 13).
						"balancar_cadeira_varanda",
						# Onda 15: sentado tambem gira a
						# cadeira e apoia o queixo pensando
						# (loop/segura da onda 14).
						"girar_cadeira_estudo",
						"apoiar_queixo_estudo",
						# Onda 18: ouvinte sentado tambem encolhe
						# os ombros ("nao sei") e ajeita a
						# camiseta ouvindo (corpo da onda 17).
						"encolher_ombros",
						"ajustar_camiseta",
						# Onda 19: coça a cabeça pensando e
						# alonga o pescoço com a mão ouvindo
						# (animações antigas sem chamador).
						"cocar_cabeca",
						"alongar_pescoco_mao"]
					if nome == "josias":
						# Josias limpa/coloca os oculos ouvindo
						# a conversa da mesa (onda 5); onda 8:
						# folheia e fecha o livro na pinca.
						mesa = ["limpar_oculos", "tamborilar_mesa",
							"colocar_oculos", "apoiar_queixo_mesa",
							"tirar_oculos", "folhear_livro",
							"fechar_livro",
							# Onda 9: Josias le a carta e
							# escreve no diario ouvindo.
							"ler_carta_sentado",
							"escrever_diario",
							# Onda 10: Josias le a receita e
							# anota a lista de compras ouvindo.
							"ler_receita_sentado",
							"anotar_lista_compras",
					# Onda 11: Josias le o jornal
					# sentado ouvindo (loop onda 10).
					"ler_jornal_sentado",
						# Onda 12: Josias guarda os oculos
							# ouvindo a conversa (onda 11).
							"guardar_oculos_criado_mudo",
							# Onda 14: Josias le a carta da
							# varanda ouvindo (segura onda 13).
							"ler_carta_varanda",
							# Onda 15: Josias le o livro de
							# estudo e anota no caderno
							# ouvindo (segura/loop onda 14).
							"ler_livro_estudo_mesa",
							"anotar_caderno_estudo",
							# Onda 19: Josias ajeita os óculos,
							# coça a cabeça e lê o livro sentado
						# (loop antigo; duas mãos a 0,31 m
						# depois da correção da onda 18).
						"ajeitar_oculos", "cocar_cabeca",
						"ler_livro"]
					_animacao(nome, String(mesa[
						abs(hash(nome + texto)) % mesa.size()]))
		# Marquise em pe ouvindo prende/solta o cabelo entre
		# falas (onda 5), deterministico e sem pisar em acao.
		if falante != "" and nome == "marquise" \
				and nome != falante \
				and not bool(corpo.get("sentado")) \
				and String(corpo.get("animacao_atual")) == "" \
				and ("anim:marquise:") not in acao:
			# Onda 8: em pe na cozinha ouvindo, as vezes
			# mexe a sopa na panela (loop da onda 7);
			# senao prende/solta o cabelo como antes.
			# Onda 9: em pe na cozinha tambem fatia o
			# bolo, enche a jarra e arruma a mesa (loops
			# da onda 8), deterministico pela fala.
			# Onda 10: em pe na cozinha tambem tira a
			# assadeira do forno, corta a cebola e
			# tempera a salada (loops da onda 9).
			if abs(hash(texto)) % 19 == 0:
				_animacao(nome, "fatiar_bolo")
			elif abs(hash(texto)) % 19 == 1:
				_animacao(nome, "encher_jarra_agua")
			elif abs(hash(texto)) % 19 == 2:
				_animacao(nome, "arrumar_mesa_jantar")
			elif abs(hash(texto)) % 19 == 3:
				_animacao(nome, "tirar_assadeira_forno")
			elif abs(hash(texto)) % 19 == 4:
				_animacao(nome, "cortar_cebola")
			elif abs(hash(texto)) % 19 == 5:
				_animacao(nome, "temperar_salada")
			# Onda 11: em pe na cozinha tambem lava a
			# xicara na pia, seca no pano e guarda no
			# armario alto (loops da onda 10).
			elif abs(hash(texto)) % 19 == 6:
				_animacao(nome, "lavar_xicara_pia")
			elif abs(hash(texto)) % 19 == 7:
				_animacao(nome, "secar_xicara_pano")
			elif abs(hash(texto)) % 19 == 8:
				_animacao(nome, "guardar_xicara_armario")
			# Onda 12: em pe ouvindo tambem ajusta o
			# ventilador de mesa, confere a hora e poe o
			# celular pra carregar (corpo da onda 11).
			elif abs(hash(texto)) % 19 == 9:
				_animacao(nome, "ajustar_ventilador_mesa")
			elif abs(hash(texto)) % 19 == 10:
				_animacao(nome, "conferir_hora_relogio")
			elif abs(hash(texto)) % 19 == 11:
				_animacao(nome, "carregar_celular_tomada")
			# Onda 13: em pe ouvindo tambem torce o pano
			# no balde, sacode o lencol e prende o
			# prendedor no varal (corpo da onda 12).
			elif abs(hash(texto)) % 19 == 12:
				_animacao(nome, "torcer_pano_balde")
			elif abs(hash(texto)) % 19 == 13:
				_animacao(nome, "sacudir_lencol_varal")
			elif abs(hash(texto)) % 19 == 14:
				_animacao(nome, "prender_prendedor_varal")
			# Onda 14: em pe ouvindo tambem rega o vaso,
			# limpa a mesa da varanda e acaricia o gato
			# (loops da onda 13; slots livres do % 19).
			elif abs(hash(texto)) % 19 == 15:
				_animacao(nome, "regar_vaso_varanda")
			elif abs(hash(texto)) % 19 == 16:
				_animacao(nome, "limpar_mesa_varanda_pano")
			elif abs(hash(texto)) % 19 == 17:
				_animacao(nome, "acariciar_gato_varanda")
			# Onda 15: ultimo slot livre do % 19, dividido
			# com o fallback — em pe ouvindo as vezes
			# arruma a mesa de estudo com o pano (loop da
			# onda 14); na outra metade a sopa/cabelo de
			# sempre continuam (regressoes 6/8 mediram).
			elif abs(hash(texto)) % 19 == 18 \
					and abs(hash(texto + "mesa_estudo")) % 2 == 0:
				_animacao(nome, "arrumar_mesa_estudo_pano")
			elif abs(hash(texto)) % 5 == 0:
				_animacao(nome, "mexer_sopa_panela")
			elif abs(hash(texto)) % 3 == 0:
				_animacao(nome, "prender_cabelo"
					if abs(hash(nome + texto)) % 2 == 0
					else "soltar_cabelo")
		corpo.set("rindo", todos_riem or (("RI]" in texto_maiusculo or "RI DA PRÓPRIA" in texto_maiusculo) and nome == "amaric"))
		# Risada coletiva sentado a mesa: loop Mixamo sentar_rindo
		# (nao pisa em comer/beber em curso); parar devolve a pose
		# sentada do diretor. Sem o clipe, so o rindo procedural.
		if todos_riem and bool(corpo.get("sentado")) \
				and String(corpo.get("animacao_atual")) not in \
				["comer", "beber", "sentar_rindo_mesa_mixamo"]:
			# Sem o clipe Mixamo, rir_mesa (onda 3) segura a
			# risada sentado em vez de nada acontecer.
			_animacao_mixamo(nome, "sentar_rindo_mesa_mixamo",
				"rir_mesa", 5.0)
		if nome == falante and falante != "":
			if ("expr_" not in acao or ("gesto:" + nome + ":expr_")
					not in acao):
				corpo.set("gesto_pedido",
					_expressao_da_fala(texto))
			var gesto_fala: String = _gesto_da_fala(texto)
			var explicito_fala: bool = ("gesto:" + nome + ":") in acao \
				or ("anim:" + nome + ":") in acao
			if gesto_fala != "" and not explicito_fala \
					and not bool(corpo.get("sentado")):
				if gesto_fala == "falar_celular_gesto":
					# Onda 16: fala de telefone vira o clipe
					# Mixamo falando no celular (38,8s loop,
					# parar devolve a pose; sem clipe, o
					# celular de uma mao de sempre).
					_animacao_mixamo(nome,
						"falando_celular_mixamo",
						"celular_uma_mao", 6.5)
				else:
					corpo.set("gesto_pedido", gesto_fala)
			# Onda 16: falante sentado conversa com o corpo
			# Mixamo (44s loop, boca falando) — mesa na janta,
			# sofa na sala. Nao pisa em anim explicita do
			# roteiro, comer/beber/deitar/digitar em curso nem
			# deslocamento; repertorio de ouvinte cede pra fala.
			# Mesmo falante na fala seguinte estende sem
			# reiniciar (_animacao_mixamo); troca para acima.
			var anim_falante: String = String(corpo.get(
				"animacao_atual"))
			var movendo_falante: bool = false
			for movimento_f: Array in movimentos_passo:
				if String(movimento_f[0]) == nome:
					movendo_falante = true
					break
			if bool(corpo.get("sentado")) and not todos_riem \
					and not movendo_falante \
					and ("anim:" + nome + ":") not in acao \
					and anim_falante in ["",
						"sentado_conversando_mesa_mixamo",
						"sentado_conversando_sofa_mixamo",
						"sentar_rindo_mesa_mixamo",
						"sentar_rindo_sofa_mixamo",
						"tamborilar_mesa", "apoiar_queixo_mesa",
						"cruzar_pernas_sentado",
						"mexer_cafe_xicara",
						"espreguicar_sentado",
						"sentar_sofa_perna_cruzada",
						"descascar_fruta", "ler_carta_sentado",
						"comer_sopa_sentado",
						"comer_bolo_sentado",
						"beber_agua_criado_mudo",
						"balancar_cadeira_varanda",
						"girar_cadeira_estudo",
						"apoiar_queixo_estudo",
						"limpar_oculos", "colocar_oculos",
						"tirar_oculos", "folhear_livro",
						"fechar_livro", "escrever_diario",
						"ler_receita_sentado",
						"anotar_lista_compras",
						"ler_jornal_sentado",
						"guardar_oculos_criado_mudo",
						"ler_carta_varanda",
						"ler_livro_estudo_mesa",
						"anotar_caderno_estudo",
						# Onda 18: encolher/ajustar de ouvinte cede
						# pra conversa Mixamo quando ele fala.
						"encolher_ombros",
						"ajustar_camiseta",
						# Onda 19: idem coçar/alongar/ajeitar
						# óculos/ler livro de ouvinte.
						"cocar_cabeca", "alongar_pescoco_mao",
						"ajeitar_oculos", "ler_livro"]:
				var contexto_assento: String = \
					_contexto_assento(nome)
				if contexto_assento == "mesa":
					_animacao_mixamo(nome,
						"sentado_conversando_mesa_mixamo",
						"", 6.5)
				elif contexto_assento == "sofa":
					_animacao_mixamo(nome,
						"sentado_conversando_sofa_mixamo",
						"", 6.5)
		corpo.set("gestos_idle", nome != "josias")
		# Olhos e cabeça miram a altura real do rosto do interlocutor,
		# não apenas o yaw do tronco. Isso evita que personagens sentados
		# olhem para o peito ou acima da cabeça de quem está em pé.
		var ator: Node3D = _marley if nome == "marley" else _atores.get(nome)
		var alvo_nome: String = falante
		if alvo_nome == "" or alvo_nome == nome:
			alvo_nome = "marley" if nome != "marley" else "amaric"
		var alvo: Node3D = _marley if alvo_nome == "marley" else _atores.get(alvo_nome)
		if ator != null and alvo != null and ator != alvo:
			var dir_alvo: Vector3 = alvo.global_position - ator.global_position
			var yaw_alvo: float = atan2(dir_alvo.x, dir_alvo.z)
			var desvio: float = clampf(wrapf(yaw_alvo - ator.rotation.y, -PI, PI), -0.55, 0.55)
			corpo.set("olhar_desvio", Vector2(desvio, 0.0))
			if corpo.has_method("olhar_para"):
				# A altura pertence ao corpo visual, não ao Player raiz
				# (Marley é CharacterBody3D e não expõe _altura).
				var corpo_alvo: Node = _corpo_de(alvo_nome)
				var altura_alvo: float = 1.7
				if corpo_alvo != null and corpo_alvo.get("_altura") != null:
					altura_alvo = float(corpo_alvo.get("_altura"))
				var ponto_olhos: Vector3 = alvo.global_position + Vector3.UP * altura_alvo * 0.93
				corpo.call("olhar_para", ponto_olhos)
		elif corpo.has_method("limpar_olhar"):
			corpo.call("limpar_olhar")

func _acao_prologo(acao: String) -> void:
	# Gestos e risadas têm sintaxe própria: "gesto:<ator>:<tipo>".
	if acao.begins_with("gesto:"):
		var partes: PackedStringArray = acao.split(":")
		if partes.size() == 3:
			_gesto(partes[1], partes[2])
		return
	if acao.begins_with("anim:"):
		var partes_anim: PackedStringArray = acao.split(":")
		if partes_anim.size() == 3:
			_animacao(partes_anim[1], partes_anim[2])
		return
	if acao.begins_with("risada:"):
		var quem: String = acao.trim_prefix("risada:")
		if quem == "todos":
			for nome: String in ["amaric", "marley", "josias", "marquise"]:
				_gesto(nome, "risada", 1.9)
			_tocar_extra(Audio.risada_suave(), -15.0)
		else:
			_gesto(quem, "risada", 1.7)
			_tocar_extra(Audio.risada_suave(), -19.0)
		return
	match acao:
		"abertura", "sentar_marley":
			# Família já posta: Amaric/Josias sentados à mesa nas
			# cadeiras deles, Marquise servindo em pé a oeste da mesa
			# (longe da geladeira), Marley no sofá. Fade lento.
			_sentar_ator("marley", true, "sofa")
			_sentar_ator("amaric", true, "mesa")
			_sentar_ator("josias", true, "mesa")
			_sentar_ator("marquise", false)
			_fade_vel = 0.32
			_fade_alvo = 0.0
			_som_ambiente.stream = Audio.tv_noticias()
			_som_ambiente.volume_db = -12.0
			_som_ambiente.play()
		"tv_baixa":
			_som_ambiente.volume_db = -17.0
		"levantar_marley":
			_sentar_ator("marley", false)
		"sentar_jantar":
			_som_ambiente.stream = Audio.jantar()
			_som_ambiente.volume_db = -9.0
			_som_ambiente.play()
			_sentar_ator("amaric", true, "mesa")
			_sentar_ator("josias", true, "mesa")
			# Marley senta ao chegar na cadeira, não andando agachado;
			# o celular pousa na mesa ao lado do prato no mesmo instante.
			_agendar(2.75, "anim_marley_sentar_mesa")
			_agendar(2.9, "sentar_marley_cadeira")
			_agendar(2.9, "celular_mesa")
		"anim_marley_sentar_mesa":
			# Onda 16: senta na cadeira da janta com o clipe
			# Mixamo (2,23s, raiz desce/recua pra cadeira;
			# parar devolve a pose sentada do diretor pra
			# conversa Mixamo assumir na fala seguinte).
			_animacao_mixamo("marley",
				"sentar_cadeira_mixamo", "sentar_mesa", 2.4)
		"sentar_marley_cadeira":
			_sentar_ator("marley", true, "mesa")
		"celular_mesa":
			if _celular != null:
				_celular_de = _celular.global_transform
			_celular_transicao = 0.0
			_celular_modo = "mesa"
		"marquise_senta_logo":
			_agendar(1.35, "marquise_sentar")
		"marquise_sentar":
			_animacao_mixamo("marquise",
				"sentar_cadeira_mixamo", "sentar_mesa", 2.4)
			_sentar_ator("marquise", true, "mesa")
		"marquise_levantar":
			# Onda 16: levanta da cadeira com o par Mixamo
			# invertido (mesma raiz, peso empurrando a mesa).
			_animacao_mixamo("marquise",
				"levantar_cadeira_mixamo",
				"levantar_mesa", 2.4)
			_sentar_ator("marquise", false)
		"amaric_senta_logo":
			_agendar(1.45, "amaric_sentar_sofa")
		"amaric_sentar_sofa":
			_animacao("amaric", "sentar_sofa")
			_sentar_ator("amaric", true, "sofa")
		"cena_sofa":
			# Corte com fade: Marley já deitado no sofá, TV qualquer +
			# ventilador + grilos. Família fica na cozinha (fora de quadro).
			_marley.position = Vector3(-2.6, SENTADO_Y, -9.3)
			_marley.rotation = Vector3(0.0, 0.15, 0.0)
			_sentar_ator("marley", true, "sofa")
			_celular_modo = "mao"
			_celular_transicao = 1.0
			_atualizar_celular(0.016)
			# Ajeita a almofada e so entao deita de lado
			# (onda 6) — deitar direto era pop de pose.
			_animacao("marley", "ajeitar_almofada")
			_agendar(1.9, "marley_deitar_sofa")
			_fade_vel = 0.7
			_fade_alvo = 0.0
			_som_ambiente.stream = Audio.ambiente_sala()
			_som_ambiente.volume_db = -11.0
			_som_ambiente.play()
		"marley_deitar_sofa":
			_animacao("marley", "deitar_sofa")
			# TV num programa qualquer (roteiro): pega o
			# controle ao lado e troca de canal (onda 6)
			# ate o celular vibrar e mandar na cena.
			_agendar(2.6, "marley_controle_tv")
		"marley_controle_tv":
			_animacao("marley", "pegar_controle_tv")
			_agendar(2.4, "marley_trocar_canal")
		"marley_trocar_canal":
			_animacao("marley", "trocar_canal_tv")
		"fade_meio":
			_fade_vel = 0.8
			_fade_alvo = 0.55
		"whats_recebe":
			_celular_brilho = 1.0
			_tocar_extra(Audio.celular_notificacao(), -15.0)
		"whats_envia":
			_tocar_extra(Audio.celular_tecla(), -18.0)
		"celular_vibra":
			_tocar_extra(Audio.celular_vibra(), -12.0)
		"celular":
			_celular_brilho = 1.0
			_tocar_extra(Audio.celular_notificacao(), -11.0)
		"tv_tensao":
			# TV volta ao noticiário, volume baixo; tensão discreta entra.
			_som_ambiente.stream = Audio.tv_noticias()
			_som_ambiente.volume_db = -16.0
			_som_ambiente.play()
			_tocar_camada(Audio.tensao_baixa(), -25.0)
		"tv_interferencia":
			_tocar_extra(Audio.tv_interferencia(), -13.0)
			_tv_flicker_t = 1.9
			_som_camada.volume_db = -20.0
		"amaric_porta":
			# Amaric vindo da área externa: entra pela porta da frente
			# enquanto a câmera está no Marley (posiciona fora de quadro).
			var amaric: Node3D = _atores["amaric"]
			amaric.position = Vector3(-0.95, 0, -7.55)
			amaric.rotation.y = PI
			amaric.set("agachado", false)
			_sentar_ator("amaric", false)
			_animacao_mixamo("amaric", "abrir_porta_mixamo",
				"abrir_porta", 5.25)
			# Entrou em casa: pendura a chave no gancho
			# (onda 6) antes de ir pra sala.
			_agendar(3.4, "amaric_chave")
			_som_camada.volume_db = -27.0
		"amaric_chave":
			_animacao("amaric", "pendurar_chave")
		"passos_casa":
			_tocar_extra(Audio.passos_casa(), -14.0)
		"levantar_todos":
			_sentar_ator("marley", false)
			_sentar_ator("amaric", false)
			_sentar_ator("josias", false)
			_sentar_ator("marquise", false)
		"tv":
			_fade_alvo = 0.0
		"preto":
			_fade_vel = 1.5
			_fade_alvo = 1.0
		"tempo2":
			_fade_vel = 0.5
			_fade_alvo = 1.0
		"aviao":
			# Avião grave e longe, crescendo na camada; sala quase some.
			_som_ambiente.stream = Audio.ambiente_sala()
			_som_ambiente.volume_db = -21.0
			_som_ambiente.play()
			_tocar_camada(Audio.aviao_distante(), -8.0)
		"sirene":
			_tocar_extra(Audio.sirene(), -14.0)
		"pre_explosao":
			# Antes de enviar: silêncio absoluto por um instante. O
			# clarão (e só depois o estrondo) vem agendado.
			_som_ambiente.stop()
			_som_camada.stop()
			_som_extra.stop()
			if _ambiente_cidade != null:
				_ambiente_cidade.silenciar(true)
			Audio.explosao()  # pré-sintetiza no silêncio, sem engasgo no clarão
			_agendar(1.35, "explosao")
		"explosao":
			_tempo_tremor = 0.0
			_flash_atual = 1.0
			_flash_espera = 0.45
			_tremor = 0.55
			_som_ambiente.stop()
			_som_camada.stop()
			# Sem duck (BE/BI): o passo está em legenda no estrondo e
			# o duck de diálogo (−6,9 dB) derrubava a explosão pra
			# RMS ≈ −25/pico ≈ 0,36; isenta, ela soa nos −1 dB
			# medidos (RMS −18,1/pico 0,79). Mix dos demais intacto.
			_tocar_extra(Audio.explosao(), -1.0, true)
		"onda":
			_tempo_tremor = 0.0
			_tremor = 1.0
			_fade_vel = 1.0
			_fade_alvo = 0.8
		"apagao":
			_fade_vel = 1.1
			_fade_alvo = 1.0
			_som_camada.stop()
			_som_ambiente.stream = Audio.apagao_zumbido()
			_som_ambiente.volume_db = -15.0
			_som_ambiente.play()
			# A bomba já caiu: mundo destruído por baixo do preto.
			_mundo.aplicar_era(false)
			if _otim != null:
				_otim.reavaliar()
			# Sob o preto: Marley ganha poeira de cinza (era depois) e
			# a cidade troca pra era depois — sem vazamento da viva.
			_corpo_marley.definir_era("depois")
			_audio_era_area(false, "casa", 0.5)
			if _ambiente_cidade != null:
				_ambiente_cidade.silenciar(false)
			_esconder_familia()
			_marley.position = _mundo.pos_spawn
			_marley.rotation = Vector3(0.0, PI * 0.5, 0.0)
			_corpo_marley.set("agachado", true)
		"zumbido":
			_som_ambiente.volume_db = -9.0
		"acordar":
			_fade_vel = 0.4
			_fade_alvo = 0.42
		"acordar2":
			_fade_vel = 0.3
			_fade_alvo = 0.12


func _tocar_camada(stream: AudioStream, volume_db: float) -> void:
	_camada_db = volume_db
	_som_camada.stream = stream
	_som_camada.volume_db = volume_db + linear_to_db(maxf(_duck_fator, 0.001))
	_som_camada.play()


func _agendar(segundos: float, acao: String) -> void:
	_agendadas.append([segundos, acao])


## Gesto corporal por passo, aplicado sobre a raiz do ator pelo diretor
## (não depende de API nova do personagem; se ele ganhar "gesto_pedido",
## recebe o pedido via set() e pode assumir a animação fina).
func _gesto(nome: String, tipo: String, duracao: float = 1.6) -> void:
	if tipo == "celular":
		duracao = maxf(duracao, 2.8)  # segura o celular a fala inteira
	var ator: Node3D = _marley if nome == "marley" \
		else (_kaick if nome == "kaick" else _atores.get(nome))
	if ator == null:
		return
	var corpo: Node = _corpo_marley if nome == "marley" else ator
	if corpo != null:
		corpo.set("gesto_pedido", tipo)
	for i: int in range(_gestos.size() - 1, -1, -1):
		if _gestos[i][0] == ator:
			ator.position -= _gestos[i][4]
			ator.rotation -= _gestos[i][5]
			_gestos.remove_at(i)
	_gestos.append([ator, tipo, 0.0, duracao, Vector3.ZERO, Vector3.ZERO])


func _gestos_remover() -> void:
	for gesto: Array in _gestos:
		var ator: Node3D = gesto[0]
		ator.position -= gesto[4]
		ator.rotation -= gesto[5]
		gesto[4] = Vector3.ZERO
		gesto[5] = Vector3.ZERO


func _gestos_aplicar(delta: float) -> void:
	for i: int in range(_gestos.size() - 1, -1, -1):
		var gesto: Array = _gestos[i]
		var ator: Node3D = gesto[0]
		gesto[2] = float(gesto[2]) + delta
		var t: float = float(gesto[2])
		var k: float = clampf(t / float(gesto[3]), 0.0, 1.0)
		# Envelope com entrada/saída de velocidade zero: evita o tranco
		# no primeiro e último frame dos gestos de raiz da cutscene.
		# O corpo esquelético continua fazendo a atuação fina por baixo.
		var env_entrada: float = smoothstep(0.0, 0.16, k)
		var env_saida: float = 1.0 - smoothstep(0.78, 1.0, k)
		var env: float = env_entrada * env_saida
		var frente := Vector3(sin(ator.rotation.y), 0.0, cos(ator.rotation.y))
		var pos := Vector3.ZERO
		var rot := Vector3.ZERO
		match String(gesto[1]):
			"risada":
				pos.y = 0.028 * absf(sin(t * 17.0)) * env
				rot.x = 0.07 * sin(t * 17.0) * env
				rot.z = 0.03 * sin(t * 13.0) * env
			"enfase":
				rot.x = 0.08 * sin(t * 9.0) * env
				pos.y = 0.012 * absf(sin(t * 9.0)) * env
			"suspiro":
				rot.x = 0.13 * env
				pos.y = -0.025 * env
			"olhar":
				# Varredura curta de cabeça, amortecida nas duas pontas.
				rot.y = 0.34 * sin(k * TAU) * env
			"servir":
				pos += frente * 0.2 * env
				rot.x = 0.16 * env
			"beijo":
				pos += frente * 0.42 * env
				pos.y -= 0.13 * env
				rot.x = 0.22 * env
			"beber":
				rot.x = -0.14 * env
				pos.y = 0.03 * env
			"celular":
				var segurar: float = clampf(minf(k / 0.18, (1.0 - k) / 0.18), 0.0, 1.0)
				rot.x = 0.2 * segurar
				pos.y = -0.02 * segurar
		# Remove o offset do frame anterior antes de aplicar o
		# novo: na exploracao _gestos_aplicar roda sem o
		# _gestos_remover do diretor e o gesto acumulava posicao/
		# rotacao frame a frame (desvio permanente, onda 3).
		ator.position += pos - gesto[4]
		ator.rotation += rot - gesto[5]
		gesto[4] = pos
		gesto[5] = rot
		if k >= 1.0:
			ator.position -= pos
			ator.rotation -= rot
			_gestos.remove_at(i)


## Interferência visual na TV: pisca a emissão da tela (material duplicado
## pra não sujar o cache do construtor) e restaura no fim.
func _processar_tv_flicker(delta: float) -> void:
	if _tv_flicker_t <= 0.0:
		return
	_tv_flicker_t -= delta
	if _tv_malha == null:
		var tela: Node = _mundo.get_node_or_null("TVLigada/TelaTV")
		if tela != null:
			# Onda 13: TelaTV E a malha (plano de imagem);
			# find_children nao inclui o proprio no e o
			# flicker nunca achava a tela pra piscar.
			if tela is MeshInstance3D:
				_tv_malha = tela as MeshInstance3D
			else:
				for no: Node in tela.find_children("*", "MeshInstance3D", true, false):
					_tv_malha = no as MeshInstance3D
					break
		if _tv_malha != null and _tv_malha.material_override != null:
			_tv_material_original = _tv_malha.material_override
			_tv_malha.material_override = _tv_material_original.duplicate()
	if _tv_malha == null or _tv_malha.material_override == null:
		_tv_flicker_t = 0.0
		return
	if _tv_flicker_t <= 0.0:
		_tv_malha.material_override = _tv_material_original
		return
	var mat := _tv_malha.material_override as StandardMaterial3D
	if mat != null:
		# Perf (onda 13): escrita do material do flicker
		# na taxa do nivel (otimizacao fonte unica) — o
		# tempo do flicker anda pelo relogio real, so a
		# escrita respira na Baixa/Media (20/40 Hz leem
		# como interferencia igual).
		_tv_flicker_escrita_t = maxf(0.0,
			_tv_flicker_escrita_t - delta)
		if _tv_flicker_escrita_t > 0.0:
			return
		_tv_flicker_escrita_t = Otimizacao.intervalo_flicker_tv(
			Config.nivel_atual())
		_tv_flicker_escritas += 1
		mat.emission_enabled = true
		mat.emission_energy_multiplier = randf_range(0.12, 2.3)
		mat.albedo_color = Color(0.25, 0.45, 0.7).lerp(Color(0.75, 0.78, 0.8), randf())


## Som extra (risada, celular, rádio, explosão...). Por padrão sob o
## duck de diálogo; `sem_duck` isenta só este som (impacto maior que
## corta a fala — hoje só a explosão do prólogo). O próximo extra
## sem o parâmetro volta ao duck normal, sem estado vazando.
func _tocar_extra(stream: AudioStream, volume_db: float,
		sem_duck: bool = false) -> void:
	_extra_db = volume_db
	_extra_sem_duck = sem_duck
	_som_extra.stream = stream
	_som_extra.volume_db = volume_db if sem_duck \
		else volume_db + linear_to_db(maxf(_duck_fator, 0.001))
	_som_extra.play()


func _esconder_familia() -> void:
	if _celular != null:
		_celular.visible = false
	for nome: String in ["amaric", "marquise", "josias", "vizinho"]:
		var ator: Node3D = _atores.get(nome)
		if ator != null:
			ator.visible = false
	_marta.visible = true
	_marta.set("agachado", true)
	_marta.position = _mundo.pos_marta + Vector3(0, 0.05, -0.4)
	_marta.rotation.y = 0.5


func _processar_prologo(delta: float) -> void:
	if _passo_i < 0 or _passo_i >= _passos.size():
		return
	# Ações agendadas (sentar ao chegar, explosão após o silêncio).
	# inspecao_* e da exploracao: o diretor nao decreta nem
	# executa (onda 3, filas cruzadas nao se comem).
	for i: int in range(_agendadas.size() - 1, -1, -1):
		if String(_agendadas[i][1]).begins_with("inspecao_"):
			continue
		_agendadas[i][0] = float(_agendadas[i][0]) - delta
		if float(_agendadas[i][0]) <= 0.0:
			var acao: String = String(_agendadas[i][1])
			_agendadas.remove_at(i)
			_acao_prologo(acao)
	_processar_tv_flicker(delta)
	var duracao: float = _duracao_atual
	_prologo_t += delta
	var k: float = clampf(_prologo_t / duracao, 0.0, 1.0)
	# Smootherstep (5ª ordem): velocidade e aceleração chegam a zero
	# nas duas pontas do plano, reduzindo a sensação de câmera robótica.
	var suave: float = k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
	# Câmera dirigida: desliza entre planos (ou fica no corte), com deriva
	# lenta dentro do plano, FOV interpolado e tremor na explosão.
	var pos: Vector3 = _cam_de.lerp(_cam_para, suave) + _deriva_atual * k
	_cam_cut.global_position = pos
	_cam_cut.fov = lerpf(_fov_de, _fov_para, suave)
	var alvo: Vector3 = _alvo_de.lerp(_alvo_para, suave) + _alvo_deriva_atual * k
	if pos.distance_squared_to(alvo) > 0.01:
		_cam_cut.look_at(alvo, Vector3.UP)
	# Respiracao de camera na mao (8mm, lenta) por cima do plano:
	# plano dirigido vivo sem deriva nova nem atravessar parede.
	# reduzir_tremor zera; explosao tem tremor proprio por cima.
	_respiro_cam_t += delta
	if not Config.reduzir_tremor and _tremor < 0.001:
		_cam_cut.global_position += Vector3(
			sin(_respiro_cam_t * TAU * 0.11) * 0.008,
			sin(_respiro_cam_t * TAU * 0.14 + 0.7) * 0.006,
			sin(_respiro_cam_t * TAU * 0.09 + 1.9) * 0.008)
	# Tremor cinematográfico contínuo: frequências sobrepostas e
	# decaimento suave. Aleatoriedade por frame parecia vibração digital
	# e mudava de direção a cada FPS; a fase contínua mantém coerência.
	if _tremor > 0.001:
		_tempo_tremor += delta
		var amp: float = _tremor
		var tt: float = _tempo_tremor
		_cam_cut.global_position += Vector3(
			(sin(tt * 31.0) * 0.62 + sin(tt * 47.0 + 0.8) * 0.38),
			(sin(tt * 27.0 + 1.4) * 0.65 + sin(tt * 39.0) * 0.35),
			(sin(tt * 23.0 + 2.1) * 0.55 + sin(tt * 43.0 + 0.4) * 0.45)
		) * (0.05 * amp)
		_tremor = maxf(0.0, _tremor - delta * 0.35)
	else:
		_tempo_tremor = 0.0
	# Gestos saem antes dos movimentos e voltam por cima deles.
	_gestos_remover()
	for mov: Array in _movimentos:
		var ator: Node3D = mov[0]
		var pontos: Array = mov[1]
		var total: float = float(mov[5])
		if total > 0.001:
			var resto: float = suave * total
			var j: int = 1
			while j < pontos.size() - 1 and resto > (pontos[j] as Vector3).distance_to(pontos[j - 1]):
				resto -= (pontos[j] as Vector3).distance_to(pontos[j - 1])
				j += 1
			var de: Vector3 = pontos[j - 1]
			var para: Vector3 = pontos[j]
			var trecho: float = de.distance_to(para)
			ator.position = de.lerp(para, clampf(resto / trecho, 0.0, 1.0) if trecho > 0.001 else 1.0)
			if bool(mov[4]) and k < 0.85 and trecho > 0.05:
				# Anda olhando pra onde vai; no fim assume a rotação final.
				var dir: Vector3 = para - de
				ator.rotation.y = lerp_angle(ator.rotation.y, atan2(dir.x, dir.z), clampf(delta * 5.0, 0.0, 1.0))
			else:
				ator.rotation.y = lerp_angle(float(mov[2]), float(mov[3]), suave)
		else:
			ator.position = pontos[pontos.size() - 1]
			ator.rotation.y = lerp_angle(float(mov[2]), float(mov[3]), suave)
		if k >= 1.0:
			var corpo_parado: Node = _corpo_de(String(mov[6])) if mov.size() > 6 else null
			if corpo_parado != null:
				corpo_parado.set("velocidade_visual", 0.0)
	_gestos_aplicar(delta)
	_atualizar_celular(delta)
	# Parar animacao/virar180 andam em _process (todos os
	# contextos), nao so aqui: loop da exploracao/inspecao/
	# capitulo nunca parava e o virar180 da inspecao travava.
	_gesto_celular_t -= delta
	# Renovação do digitar só em passo de RESPONDER (a ação do passo
	# declara anim:marley:digitar); no passo de "ler" (gesto celular)
	# renovar sobrepunha a alternância ler/digitar da encenação (AM).
	if _passo_i >= 0 and _passo_i < _passos.size() \
			and "anim:marley:digitar" in String(_passos[_passo_i][4]) \
			and _gesto_celular_t <= 0.0:
		_gesto_celular_t = 2.6
		_animacao("marley", "digitar")
	# Fim da exibição: a legenda sai (fade no HUD), a boca para e o
	# plano respira no silêncio pelo intervalo antes da próxima fala.
	if not _em_intervalo_prologo and _prologo_t >= duracao:
		_em_intervalo_prologo = true
		# Conta a partir do frame em que a legenda realmente sai,
		# pra o respiro nunca encolher num frame lento.
		_intervalo_prologo_restante = _intervalo_atual
		_hud.mostrar_legenda("")
		_desligar_boca()  # intervalo: boca fechada, amplitude -1
		_atualizar_falante("")
		var legenda_atual: String = String(_passos[_passo_i][1])
		var legenda_proxima: String = ""
		if _passo_i + 1 < _passos.size():
			legenda_proxima = String(_passos[_passo_i + 1][1])
			# Intervalo é o momento barato: sintetiza a próxima fala
			# agora (custo fora do frame em que a legenda entra).
			var passo_proximo: Array = _passos[_passo_i + 1]
			_preaquecer_voz_boca(legenda_proxima,
				Prologo.duracao_exibicao(passo_proximo),
				_emocao_da_acao(String(passo_proximo[4])))
			# E a seguinte tambem: fila async de 1 worker anda
			# durante exibicao+intervalo, nunca na main.
			if _passo_i + 2 < _passos.size() \
					and Config.nivel_atual() >= 1:
				var passo_seguinte: Array = _passos[_passo_i + 2]
				_preaquecer_voz_boca(String(passo_seguinte[1]),
					Prologo.duracao_exibicao(passo_seguinte),
					_emocao_da_acao(String(passo_seguinte[4])))
		# Saindo do celular: o painel desliza pra fora durante o
		# intervalo, não junto com a próxima fala.
		if Prologo.eh_whatsapp(legenda_atual) and not Prologo.eh_whatsapp(legenda_proxima):
			_hud.fechar_whatsapp()
	elif _em_intervalo_prologo:
		_intervalo_prologo_restante -= delta
		if _intervalo_prologo_restante <= 0.0:
			var legenda_feita: String = String(_passos[_passo_i][1])
			if not _exploracao_antes_feita and legenda_feita.begins_with("MARLEY: Meu Deus"):
				_exploracao_antes_feita = true
				_iniciar_exploracao(false)
			elif not _exploracao_pos_feita and "termina o jantar" in legenda_feita:
				_exploracao_pos_feita = true
				_iniciar_exploracao(true)
			else:
				_proximo_passo()



## --- Exploracao livre da casa (antes do jantar / pos-janta) ---
## Entrada sem corte seco: a camera do rig nasce na pose exata do
## plano dirigido e desliza pra pose aprovada (transicao_de_pose),
## o letterbox sai animado e o fade clareia (o fade_meio pos-janta
## deixava a exploracao meio preta). Saida idem ao contrario: fade
## curto + letterbox entrando escondem o reposicionamento que o
## roteiro pede, e o plano seguinte abre em fade-in.
func _iniciar_exploracao(pos_janta: bool) -> void:
	_explorando_casa = true
	_pos_janta = pos_janta
	_saida_exploracao_t = -1.0
	_andar_casa = -1
	_y_anterior_exploracao = _marley.global_position.y
	_escada_cafe_feita = false
	_escada_anim = ""
	_escada_parado_t = 0.0
	_escada_sentado = false
	_patamar_feito = false
	_escada_escuta_feita = false
	_escada_sentou_vezes = 0
	_escada_sentado_lateral = false
	_exploracao_parado_t = 0.0
	_exploracao_descanso_feito = false
	_andar_scan_t = 0.0
	_hud.mostrar_legenda("")
	_hud.definir_letterbox(false)
	_hud.mostrar_interagir("")
	_definir_cutscene_otim(false)
	_fade_vel = 0.45
	_fade_alvo = 0.0
	if pos_janta:
		# Levanta da mesa animado, nao pop de sentado pra em pe.
		# Onda 16: clipe Mixamo levantar da cadeira (fallback
		# procedural sem o JSON).
		_animacao_mixamo("marley",
			"levantar_cadeira_mixamo", "levantar_mesa", 2.4)
	_sentar_ator("marley", false)
	_marley.set_physics_process(true)
	_marley.set("controle_ativo", true)
	_marley.velocity = Vector3.ZERO
	if _corpo_marley != null:
		_corpo_marley.set("explorando", true)
		_corpo_marley.set("falando", false)
		_corpo_marley.set("gesticulando", false)
		_corpo_marley.set("gesto_pedido", "expr_neutro")
	# Pose do plano dirigido ANTES de trocar a camera atual.
	var pose_de_pos: Vector3 = Vector3.ZERO
	var pose_de_basis: Basis = Basis.IDENTITY
	var pose_de_fov: float = 46.0
	var tinha_pose: bool = _cam_cut != null
	if tinha_pose:
		pose_de_pos = _cam_cut.global_position
		pose_de_basis = _cam_cut.global_transform.basis
		pose_de_fov = _cam_cut.fov
	_rig.definir_yaw(_marley.rotation.y + PI)
	for no_cam: Node in _rig.find_children("*", "Camera3D", true, false):
		(no_cam as Camera3D).current = true
	if tinha_pose and _rig.has_method("transicao_de_pose"):
		_rig.transicao_de_pose(pose_de_pos, pose_de_basis,
			pose_de_fov, 1.15)
	_rig.definir_enquadramento_cinematografico(false)
	_rig.definir_foco_suave(Vector3.ZERO, 0.0)
	_rig.definir_postura("em_pe")
	_atualizar_andar_casa(true)
	if pos_janta:
		_definir_objetivo("Pega um cafe na cozinha e sobe pra ver a noite da janela.")
	else:
		_definir_objetivo("A comida ta na mesa. Explora a casa ou vai jantar.")


## Saida suave pra cutscene: fade curto com letterbox entrando;
## toque de novo assenta na hora (pulavel, nunca trava).
func _pedir_saida_exploracao() -> void:
	if _saida_exploracao_t > 0.0:
		_saida_exploracao_t = 0.01
		return
	_saida_exploracao_t = 0.55
	_marley.set("controle_ativo", false)
	_marley.velocity = Vector3.ZERO
	_hud.mostrar_interagir("")
	_hud.definir_letterbox(true)
	_fade_vel = 2.0
	_fade_alvo = 1.0


func _terminar_exploracao() -> void:
	_explorando_casa = false
	_saida_exploracao_t = -1.0
	_cafe_fase = ""
	_cafe_cutscene_t = 0.0
	_cafe_trilha_pendente = false
	if _trilha_noite != null:
		_trilha_noite.sair()  # fade de saida, sem corte
	_restaurar_objeto_inspecao()
	_apagar_luz_inspecao()
	for i_ag: int in range(_agendadas.size() - 1, -1, -1):
		if String(_agendadas[i_ag][1]).begins_with("inspecao_"):
			_agendadas.remove_at(i_ag)
	_inspecao_fase = ""
	_inspecao_t = 0.0
	_inspecao_no = null
	_rig.definir_inspecao(false)
	_rig.definir_janela(false)
	_rig.definir_enquadramento_cinematografico(false)
	_rig.definir_foco_suave(Vector3.ZERO, 0.0)
	_rig.definir_limites_pitch(INF, -INF)
	_rig.definir_limites_comodo(INF, -INF)
	_rig.definir_postura("em_pe")
	_hud.definir_inspecao("")
	if _corpo_marley != null:
		_corpo_marley.set("explorando", false)
		_corpo_marley.set("gesto_pedido", "expr_neutro")
	_marley.set_physics_process(false)
	_marley.set("controle_ativo", false)
	_marley.velocity = Vector3.ZERO
	_hud.mostrar_interagir("")
	_hud.mostrar_legenda("")
	_definir_objetivo("")
	_hud.definir_letterbox(true)
	if _cam_cut != null:
		_cam_cut.current = true
	_definir_cutscene_otim(true, _corpo_marley)
	if not _pos_janta:
		# Volta pro ponto exato de onde o roteiro continua (sob o
		# fade da saida, sem pop visivel).
		_marley.position = Vector3(0.15, 0, -10.15)
		_marley.rotation.y = 2.55
	# Fade-in do plano seguinte; a acao do passo sobrescreve se
	# tiver fade proprio (cena_sofa, abertura...).
	_fade_vel = 0.85
	_fade_alvo = 0.0
	_proximo_passo()


## Andar da casa pela altura do Marley, com teto/piso derivados da
## janela do 2o andar (no nomeado da frente casa — nenhuma
## coordenada nova): terreo, escada (pitch contido) e 2o andar,
## limites deslizando via definir_andar.
func _janela_casa() -> Node3D:
	if _janela_casa_no == null or not is_instance_valid(_janela_casa_no):
		_janela_casa_no = _mundo.find_child(
			"JanelaAmplaSegundoAndar", true, false) as Node3D
	return _janela_casa_no


func _atualizar_andar_casa(forcar: bool = false,
		delta: float = 0.0) -> void:
	# Perf (onda 7): no terreo/2o andar assentado, varrer o
	# andar todo frame era custo fixo da exploracao; na escada
	# (andar 1) e ao mudar de altura de verdade varre ja —
	# limite de pitch nunca atrasa na subida.
	_andar_scan_t = maxf(0.0, _andar_scan_t - delta)
	if not forcar and _andar_casa in [0, 2] \
			and _andar_scan_t > 0.0 \
			and absf(_marley.global_position.y
				- _y_anterior_exploracao) < 0.05:
		return
	_andar_scan_t = Otimizacao.intervalo_andar_casa(
		Config.nivel_atual())
	_andar_scans += 1
	var janela: Node3D = _janela_casa()
	var piso2: float = 3.1
	if janela != null:
		piso2 = janela.global_position.y - 1.6
	var y: float = _marley.global_position.y
	# Histerese nas soleiras: sem ela o andar piscava no degrau
	# da fronteira e os limites de pitch ligavam/desligavam.
	var andar: int = _andar_casa
	if y > piso2 - 0.35:
		andar = 2
	elif _andar_casa == 2 and y > piso2 - 0.65:
		andar = 2
	elif y > 0.55:
		andar = 1
	elif _andar_casa == 1 and y > 0.35:
		andar = 1
	else:
		andar = 0
	if andar == 1:
		# Escada: teto/piso acompanham a subida CONTINUAMENTE
		# (congelados na entrada, o teto empurrava a camera pra
		# baixo perto do topo e o piso soltava o pitch no degrau).
		_rig.definir_andar(y + 2.6, maxf(y - 0.4, 0.0))
	if andar == _andar_casa and not forcar:
		return
	_andar_casa = andar
	match andar:
		0:
			_rig.definir_andar(piso2 - 0.05, 0.0)
			_rig.definir_limites_pitch(INF, -INF)
		1:
			_rig.definir_limites_pitch(-0.45, 0.5)
		2:
			_rig.definir_andar(piso2 + 2.85, piso2)
			_rig.definir_limites_pitch(INF, -INF)


func _inspecionavel_perto(forcar: bool = false) -> Node3D:
	# Histerese: o objeto do prompt segura ate 1,9m (dois objetos
	# vizinhos nao alternam o botao a cada passo); objeto atras
	# da camera so entra colado (<0,75m), senao o prompt promete
	# examinar o que o jogador nem esta vendo.
	if _inspecionavel_atual != null \
			and is_instance_valid(_inspecionavel_atual) \
			and _inspecionavel_atual.is_visible_in_tree() \
			and _marley.global_position.distance_to(
				_inspecionavel_atual.global_position) < 1.9:
		return _inspecionavel_atual
	# Throttle do prompt: sem objeto segurado, varrer o grupo
	# todo frame era custo fixo da exploracao; 8x/s basta pro
	# botao aparecer (interagir forca a varredura na hora).
	# Moveu/virou de verdade desde o ultimo scan: varre ja
	# (prompt nao espera o throttle ao chegar num objeto).
	if not forcar and _inspecao_scan_t > 0.0 \
			and _marley.global_position.distance_squared_to(
				_inspecao_scan_pos) < 0.1225 \
			and absf(angle_difference(_marley.rotation.y,
				_inspecao_scan_yaw)) < 0.5:
		return null
	_inspecao_scan_t = Otimizacao.intervalo_scan_inspecao(
		Config.nivel_atual())
	_inspecao_scans += 1
	_inspecao_scan_pos = _marley.global_position
	_inspecao_scan_yaw = _marley.rotation.y
	var melhor: Node3D = null
	var melhor_d: float = 1.7
	var cam: Camera3D = get_viewport().get_camera_3d()
	var frente_cam: Vector3 = -cam.global_basis.z \
		if cam != null else _marley.global_basis.z
	frente_cam.y = 0.0
	frente_cam = frente_cam.normalized()
	# Perf (onda 8): grupo cacheado na primeira varredura —
	# get_nodes_in_group alocava array novo a cada scan do
	# prompt; curadoria/era so mudam visibilidade, que a
	# varredura ja confere no a no.
	if _grupo_inspecao_cache.is_empty():
		_grupo_inspecao_scans += 1
		_grupo_inspecao_cache = get_tree() \
			.get_nodes_in_group("inspecionaveis_casa")
	for no: Node in _grupo_inspecao_cache:
		var n3 := no as Node3D
		if n3 == null or not is_instance_valid(n3) \
				or not n3.is_visible_in_tree():
			continue
		# Porta abre por proximidade (frente casa); examinar porta
		# roubava o botao de quem so queria passar.
		if String(n3.get_meta("tipo_inspecao", "")) == "porta":
			continue
		var d: float = _marley.global_position.distance_to(
			n3.global_position)
		if d >= 0.75:
			var dir: Vector3 = n3.global_position \
				- _marley.global_position
			dir.y = 0.0
			if dir.length() > 0.05 \
					and frente_cam.dot(dir.normalized()) < -0.35:
				continue
		if d < melhor_d:
			melhor_d = d
			melhor = n3
	_inspecionavel_atual = melhor
	return melhor


## Ponto do cafe pela meta (xicara no terreo, se a frente casa a
## pousar na cozinha); xicara da sacada nao serve de pickup —
## fallback e o ponto da mesa de sempre, sem coordenada nova.
func _ponto_cafe() -> Vector3:
	# Cacheado: era chamado por frame na exploracao pos-janta
	# varrendo o grupo inteiro atras da xicara do terreo.
	if _ponto_cafe_cache != Vector3.INF:
		return _ponto_cafe_cache
	for no: Node in get_tree().get_nodes_in_group("inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 != null and n3.is_visible_in_tree() \
				and String(n3.get_meta("tipo_inspecao", "")) \
					== "xicara" \
				and n3.global_position.y < 2.0:
			_ponto_cafe_cache = n3.global_position
			return _ponto_cafe_cache
	_ponto_cafe_cache = Vector3(3.1, 0, -13.4)
	return _ponto_cafe_cache


func _processar_exploracao(delta: float) -> void:
	# Gestos de raiz: _process aplica (sem dobrar aqui).
	_inspecao_scan_t = maxf(0.0, _inspecao_scan_t - delta)
	# Onda 19: conchas do móbile (varanda leste, casa 18)
	# só perto e de vez em quando; longe, silêncio.
	_conchas_t -= delta
	if _conchas_t <= 0.0:
		_conchas_t = randf_range(13.0, 21.0)
		var pos_mobile := Vector3(3.55, 2.62, -6.55)
		if _marley.global_position.distance_to(pos_mobile) < 3.6:
			_som_espacial(Audio.conchas_mobile(randi() % 3),
				pos_mobile, -19.0)
			_conchas_ouvidas19 += 1
	# Onda 20: pendulo da sala (casa 19) tic-taca perto;
	# porta-chaves do hall tilinta raramente. Distancia
	# ao quadrado, sem sqrt por frame.
	_pendulo_t -= delta
	if _pendulo_t <= 0.0:
		_pendulo_t = randf_range(4.0, 7.0)
		var pos_pendulo := Vector3(-4.9, 1.95, -7.19)
		if _marley.global_position.distance_squared_to(
				pos_pendulo) < 17.64:
			_som_espacial(Audio.pendulo_relogio(randi() % 3),
				pos_pendulo, -20.0)
			_pendulo_ouvidos20 += 1
	_chaves_t -= delta
	if _chaves_t <= 0.0:
		_chaves_t = randf_range(17.0, 29.0)
		var pos_chaves := Vector3(4.68, 1.5, -8.15)
		if _marley.global_position.distance_squared_to(
				pos_chaves) < 4.84:
			_som_espacial(Audio.chaves_porta(randi() % 3),
				pos_chaves, -19.0)
			_chaves_ouvidas20 += 1
	# Onda 21: estalido do vinil na prateleira da sala
	# (casa 20) perto; catavento da grade da sacada gira
	# no vento quando o Marley esta nela. Distancia ao
	# quadrado, sem sqrt por frame.
	_vinil_t -= delta
	if _vinil_t <= 0.0:
		_vinil_t = randf_range(9.0, 16.0)
		var pos_vinil := Vector3(-4.5, 1.52, -11.28)
		if _marley.global_position.distance_squared_to(
				pos_vinil) < 10.24:
			_som_espacial(Audio.vinil_estalido(randi() % 3),
				pos_vinil, -21.0)
			_vinil_ouvidos21 += 1
	_catavento_t -= delta
	if _catavento_t <= 0.0:
		_catavento_t = randf_range(6.0, 11.0)
		var pos_catavento := Vector3(2.02, 4.48, -6.08)
		if _marley.global_position.distance_squared_to(
				pos_catavento) < 7.29:
			_som_espacial(Audio.catavento_giro(randi() % 3),
				pos_catavento, -20.0)
			_catavento_ouvidos21 += 1
	# Onda 22: bandeirinhas da grade da sacada (casa 21)
	# tremulam no vento perto; a torneira sob a mangueira
	# enrolada da garagem pinga de vez em quando. Distancia
	# ao quadrado, sem sqrt por frame.
	_bandeirinhas_t -= delta
	if _bandeirinhas_t <= 0.0:
		_bandeirinhas_t = randf_range(7.0, 13.0)
		var pos_band := Vector3(0.0, 4.22, -6.0)
		if _marley.global_position.distance_squared_to(
				pos_band) < 7.29:
			_som_espacial(Audio.bandeirinhas_vento(
				randi() % 3), pos_band, -20.0)
			_bandeirinhas_ouvidas22 += 1
	_torneira_t -= delta
	if _torneira_t <= 0.0:
		_torneira_t = randf_range(11.0, 19.0)
		var pos_torn := Vector3(4.68, 1.1, -16.4)
		if _marley.global_position.distance_squared_to(
				pos_torn) < 9.0:
			_som_espacial(Audio.torneira_pingo(
				randi() % 3), pos_torn, -19.0)
			_torneira_ouvida22 += 1
	# Onda 23: folhas da samambaia suspensa da varanda
	# (casa 22) rocam no vento perto; a tampa de metal da
	# caixa de correio do muro do quintal bate de vez em
	# quando. Distancia ao quadrado, sem sqrt por frame.
	_samambaia_t -= delta
	if _samambaia_t <= 0.0:
		_samambaia_t = randf_range(8.0, 15.0)
		var pos_sam := Vector3(-4.3, 2.62, -6.25)
		if _marley.global_position.distance_squared_to(
				pos_sam) < 7.29:
			_som_espacial(Audio.samambaia_folhas(
				randi() % 3), pos_sam, -20.0)
			_samambaia_ouvida23 += 1
	_correio_t -= delta
	if _correio_t <= 0.0:
		_correio_t = randf_range(13.0, 23.0)
		var pos_cor := Vector3(-5.9, 1.2, -2.78)
		if _marley.global_position.distance_squared_to(
				pos_cor) < 9.0:
			_som_espacial(Audio.correio_tampa(
				randi() % 3), pos_cor, -19.0)
			_correio_ouvido23 += 1
	# Onda 24: pendulo da parede sul da sala (casa 23,
	# sobre o aparador) tic-taca perto; as chaves do
	# chaveiro do hall de entrada tilintam raramente.
	# Distancia ao quadrado, sem sqrt por frame.
	_pendulo_sul_t -= delta
	if _pendulo_sul_t <= 0.0:
		_pendulo_sul_t = randf_range(4.0, 7.0)
		var pos_psul := Vector3(2.6, 2.02, -11.16)
		if _marley.global_position.distance_squared_to(
				pos_psul) < 12.96:
			_som_espacial(Audio.pendulo_parede_sul(
				randi() % 3), pos_psul, -20.0)
			_pendulo_sul_ouvido24 += 1
	_chaveiro_t -= delta
	if _chaveiro_t <= 0.0:
		_chaveiro_t = randf_range(15.0, 27.0)
		var pos_chav := Vector3(3.98, 1.64, -7.2)
		if _marley.global_position.distance_squared_to(
				pos_chav) < 4.84:
			_som_espacial(Audio.chaveiro_hall(
				randi() % 3), pos_chav, -19.0)
			_chaveiro_ouvido24 += 1
	# Onda 25: conchas do mobile da janela norte da sala
	# (casa 24) rocam na brisa perto; as panelas suspensas
	# sobre a mesa da cozinha tilintam raramente.
	# Distancia ao quadrado, sem sqrt por frame.
	_mobile_sala_t -= delta
	if _mobile_sala_t <= 0.0:
		_mobile_sala_t = randf_range(8.0, 15.0)
		var pos_mob := Vector3(-4.9, 2.62, -7.5)
		if _marley.global_position.distance_squared_to(
				pos_mob) < 10.24:
			_som_espacial(Audio.mobile_conchas_sala(
				randi() % 3), pos_mob, -20.0)
			_mobile_sala_ouvido25 += 1
	_panelas_t -= delta
	if _panelas_t <= 0.0:
		_panelas_t = randf_range(14.0, 25.0)
		var pos_pan := Vector3(3.1, 2.52, -13.4)
		if _marley.global_position.distance_squared_to(
				pos_pan) < 9.0:
			_som_espacial(Audio.panelas_suspensas(
				randi() % 3), pos_pan, -20.0)
			_panelas_ouvidas25 += 1
	# Onda 26: casa 25 soa perto — xicaras penduradas
	# tilintam no trilho da cozinha, catavento central
	# da sacada gira na brisa, planta pendente do quarto
	# superior roca e latas da prateleira alta da garagem
	# tilintam raro. Intervalos longos e raio curto pra
	# nao empilhar com os ambientes das ondas 19-25.
	# Distancia ao quadrado, sem sqrt por frame.
	_xicaras_pend_t -= delta
	if _xicaras_pend_t <= 0.0:
		_xicaras_pend_t = randf_range(16.0, 28.0)
		var pos_xic := Vector3(2.32, 2.22, -14.88)
		if _marley.global_position.distance_squared_to(
				pos_xic) < 7.29:
			_som_espacial(Audio.xicaras_penduradas(
				randi() % 3), pos_xic, -20.0)
			_xicaras_pend_ouvidas26 += 1
	_catavento_central_t -= delta
	if _catavento_central_t <= 0.0:
		_catavento_central_t = randf_range(9.0, 16.0)
		var pos_catc := Vector3(-1.6, 4.42, -6.14)
		if _marley.global_position.distance_squared_to(
				pos_catc) < 7.29:
			_som_espacial(Audio.catavento_central(
				randi() % 3), pos_catc, -20.0)
			_catavento_central_ouvido26 += 1
	_planta_pendente_t -= delta
	if _planta_pendente_t <= 0.0:
		_planta_pendente_t = randf_range(12.0, 21.0)
		var pos_pla := Vector3(-3.4, 4.62, -14.7)
		if _marley.global_position.distance_squared_to(
				pos_pla) < 6.25:
			_som_espacial(Audio.planta_pendente(
				randi() % 3), pos_pla, -20.0)
			_planta_pendente_ouvida26 += 1
	_latas_garagem_t -= delta
	if _latas_garagem_t <= 0.0:
		_latas_garagem_t = randf_range(20.0, 34.0)
		var pos_lat := Vector3(6.38, 2.12, -15.7)
		if _marley.global_position.distance_squared_to(
				pos_lat) < 7.29:
			_som_espacial(Audio.latas_prateleira_garagem(
				randi() % 3), pos_lat, -20.0)
			_latas_garagem_ouvidas26 += 1
	# Onda 27: casa 26 soa perto — sino de vento da
	# grade leste da sacada tilinta na brisa, pendente
	# sobre a mesinha da sala zumbe/balanca leve, pa e
	# enxada do muro do quintal tilintam raro e frascos
	# da prateleira de toalhas do banheiro tilintam.
	# Intervalos longos/raio curto, distancia ao quadrado.
	_sino_vento_t -= delta
	if _sino_vento_t <= 0.0:
		_sino_vento_t = randf_range(10.0, 18.0)
		var pos_sino := Vector3(1.95, 4.5, -6.15)
		if _marley.global_position.distance_squared_to(
				pos_sino) < 7.29:
			_som_espacial(Audio.sino_vento_sacada(
				randi() % 3), pos_sino, -19.0)
			_sino_vento_ouvido27 += 1
	_pendente_sala_t -= delta
	if _pendente_sala_t <= 0.0:
		_pendente_sala_t = randf_range(18.0, 30.0)
		var pos_pend := Vector3(0.9, 2.42, -8.5)
		if _marley.global_position.distance_squared_to(
				pos_pend) < 6.25:
			_som_espacial(Audio.pendente_mesinha_sala(
				randi() % 3), pos_pend, -21.0)
			_pendente_sala_ouvido27 += 1
	_ferramentas_muro_t -= delta
	if _ferramentas_muro_t <= 0.0:
		_ferramentas_muro_t = randf_range(20.0, 34.0)
		var pos_ferr := Vector3(-5.62, 1.12, -3.55)
		if _marley.global_position.distance_squared_to(
				pos_ferr) < 7.29:
			_som_espacial(Audio.ferramentas_muro_quintal(
				randi() % 3), pos_ferr, -20.0)
			_ferramentas_muro_ouvidas27 += 1
	_frascos_toalha_t -= delta
	if _frascos_toalha_t <= 0.0:
		_frascos_toalha_t = randf_range(16.0, 28.0)
		var pos_fras := Vector3(0.68, 1.95, -17.45)
		if _marley.global_position.distance_squared_to(
				pos_fras) < 6.25:
			_som_espacial(Audio.frascos_prateleira_toalha(
				randi() % 3), pos_fras, -20.0)
			_frascos_toalha_ouvidos27 += 1
	# Onda 28: casa 27 soa perto — passarinhos bicam a
	# bandeja do comedouro do quintal, a tigela da casinha
	# do cachorro tilinta na varanda, a chama do nicho do
	# corredor crepita e o mobile de origami farfalha no
	# quarto 3. Intervalos longos/raio curto, dist. ao quad.
	_comedouro_t -= delta
	if _comedouro_t <= 0.0:
		_comedouro_t = randf_range(12.0, 22.0)
		var pos_com := Vector3(-3.9, 1.9, -4.15)
		if _marley.global_position.distance_squared_to(
				pos_com) < 7.29:
			_som_espacial(Audio.comedouro_passaros(
				randi() % 3), pos_com, -20.0)
			_comedouro_ouvido28 += 1
	_casinha_cachorro_t -= delta
	if _casinha_cachorro_t <= 0.0:
		_casinha_cachorro_t = randf_range(18.0, 32.0)
		var pos_cas := Vector3(-2.6, 0.42, -6.2)
		if _marley.global_position.distance_squared_to(
				pos_cas) < 6.25:
			_som_espacial(Audio.casinha_cachorro_varanda(
				randi() % 3), pos_cas, -21.0)
			_casinha_cachorro_ouvida28 += 1
	_nicho_vela_t -= delta
	if _nicho_vela_t <= 0.0:
		_nicho_vela_t = randf_range(14.0, 26.0)
		var pos_nic := Vector3(-1.02, 2.2, -12.6)
		if _marley.global_position.distance_squared_to(
				pos_nic) < 4.84:
			_som_espacial(Audio.nicho_vela_corredor(
				randi() % 3), pos_nic, -22.0)
			_nicho_vela_ouvido28 += 1
	_mobile_origami_t -= delta
	if _mobile_origami_t <= 0.0:
		_mobile_origami_t = randf_range(11.0, 20.0)
		var pos_ori := Vector3(1.4, 2.66, -16.2)
		if _marley.global_position.distance_squared_to(
				pos_ori) < 6.25:
			_som_espacial(Audio.mobile_origami_quarto(
				randi() % 3), pos_ori, -21.0)
			_mobile_origami_ouvido28 += 1
	# Onda 29: casa 28 soa perto — agua da piscina
	# inflavel balanca no quintal leste, filtro do
	# aquario borbulha na cozinha, globo gira no eixo
	# no estar superior e chaves tilintam no hall.
	# Intervalos longos/raio curto, dist. ao quadrado.
	_piscina_t -= delta
	if _piscina_t <= 0.0:
		_piscina_t = randf_range(14.0, 24.0)
		var pos_pis := Vector3(5.02, 0.37, -5.65)
		if _marley.global_position.distance_squared_to(
				pos_pis) < 7.29:
			_som_espacial(Audio.piscina_inflavel_quintal(
				randi() % 3), pos_pis, -21.0)
			_piscina_ouvida29 += 1
	_aquario_t -= delta
	if _aquario_t <= 0.0:
		_aquario_t = randf_range(11.0, 19.0)
		var pos_aqu := Vector3(3.3, 2.06, -14.76)
		if _marley.global_position.distance_squared_to(
				pos_aqu) < 6.25:
			_som_espacial(Audio.aquario_cozinha(
				randi() % 3), pos_aqu, -21.0)
			_aquario_ouvido29 += 1
	_globo_t -= delta
	if _globo_t <= 0.0:
		_globo_t = randf_range(16.0, 28.0)
		var pos_glo := Vector3(3.3, 4.55, -7.32)
		if _marley.global_position.distance_squared_to(
				pos_glo) < 6.25:
			_som_espacial(Audio.globo_estar_superior(
				randi() % 3), pos_glo, -22.0)
			_globo_ouvido29 += 1
	_porta_chaves_t -= delta
	if _porta_chaves_t <= 0.0:
		_porta_chaves_t = randf_range(18.0, 30.0)
		var pos_pch := Vector3(4.34, 1.84, -9.85)
		if _marley.global_position.distance_squared_to(
				pos_pch) < 6.25:
			_som_espacial(Audio.porta_chaves_hall(
				randi() % 3), pos_pch, -21.0)
			_porta_chaves_ouvido29 += 1
	# Onda 30: casa 29 soa perto — telescopio varre o
	# ceu na sacada, telefone fixo toca curto na
	# cozinha, rede da cesta balanca no quintal e
	# rodas dos patins giram no hall. Intervalos
	# longos/raio curto, dist. ao quadrado.
	_telescopio_t -= delta
	if _telescopio_t <= 0.0:
		_telescopio_t = randf_range(16.0, 28.0)
		var pos_tel := Vector3(1.82, 4.12, -6.42)
		if _marley.global_position.distance_squared_to(
				pos_tel) < 6.25:
			_som_espacial(Audio.telescopio_sacada(
				randi() % 3), pos_tel, -22.0)
			_telescopio_ouvido30 += 1
	_telefone_fixo_t -= delta
	if _telefone_fixo_t <= 0.0:
		_telefone_fixo_t = randf_range(24.0, 40.0)
		var pos_tfx := Vector3(2.35, 1.62, -14.82)
		if _marley.global_position.distance_squared_to(
				pos_tfx) < 6.25:
			_som_espacial(Audio.telefone_fixo_cozinha(
				randi() % 3), pos_tfx, -21.0)
			_telefone_fixo_ouvido30 += 1
	_cesta_basquete_t -= delta
	if _cesta_basquete_t <= 0.0:
		_cesta_basquete_t = randf_range(15.0, 26.0)
		var pos_ces := Vector3(2.55, 2.72, -6.84)
		if _marley.global_position.distance_squared_to(
				pos_ces) < 7.29:
			_som_espacial(Audio.cesta_basquete_quintal(
				randi() % 3), pos_ces, -21.0)
			_cesta_basquete_ouvida30 += 1
	_patins_t -= delta
	if _patins_t <= 0.0:
		_patins_t = randf_range(18.0, 30.0)
		var pos_pat := Vector3(6.28, 0.16, -7.9)
		if _marley.global_position.distance_squared_to(
				pos_pat) < 6.25:
			_som_espacial(Audio.patins_hall(
				randi() % 3), pos_pat, -21.0)
			_patins_ouvidos30 += 1
	# Onda 31: casa 30 soa perto — rabiola da pipa
	# farfalha sobre o quintal leste (ponto no fio/
	# carretel, nao no losango alto), bola do pebolim
	# rola curta no estar superior, prancha range
	# encostada na parede do quarto e compressor da
	# garagem liga curto e raro. Intervalos longos/
	# raio curto, distancia ao quadrado.
	_pipa_t -= delta
	if _pipa_t <= 0.0:
		_pipa_t = randf_range(13.0, 23.0)
		var pos_pip := Vector3(3.6, 1.6, -4.35)
		if _marley.global_position.distance_squared_to(
				pos_pip) < 7.29:
			_som_espacial(Audio.pipa_quintal(
				randi() % 3), pos_pip, -21.0)
			_pipa_ouvida31 += 1
	_pebolim_t -= delta
	if _pebolim_t <= 0.0:
		_pebolim_t = randf_range(17.0, 29.0)
		var pos_peb := Vector3(2.45, 3.78, -11.85)
		if _marley.global_position.distance_squared_to(
				pos_peb) < 6.25:
			_som_espacial(Audio.pebolim_estar_superior(
				randi() % 3), pos_peb, -21.0)
			_pebolim_ouvido31 += 1
	_prancha_t -= delta
	if _prancha_t <= 0.0:
		_prancha_t = randf_range(19.0, 32.0)
		var pos_pra := Vector3(-0.74, 1.08, -10.72)
		if _marley.global_position.distance_squared_to(
				pos_pra) < 6.25:
			_som_espacial(Audio.prancha_surf_quarto(
				randi() % 3), pos_pra, -22.0)
			_prancha_ouvida31 += 1
	_compressor_t -= delta
	if _compressor_t <= 0.0:
		_compressor_t = randf_range(26.0, 42.0)
		var pos_com31 := Vector3(4.92, 0.36, -15.35)
		if _marley.global_position.distance_squared_to(
				pos_com31) < 6.25:
			_som_espacial(Audio.compressor_garagem(
				randi() % 3), pos_com31, -20.0)
			_compressor_ouvido31 += 1
	# Onda 32: casa 31 soa perto — corda da rede da
	# sacada oeste range no balanco, caixa de som do
	# estar superior chia curto em standby e gota cai
	# dos guarda-chuvas no suporte do hall. Intervalos
	# longos/raio curto, distancia ao quadrado.
	_rede_sacada_t -= delta
	if _rede_sacada_t <= 0.0:
		_rede_sacada_t = randf_range(15.0, 26.0)
		var pos_red32 := Vector3(-3.15, 4.12, -7.12)
		if _marley.global_position.distance_squared_to(
				pos_red32) < 6.25:
			_som_espacial(Audio.rede_sacada(
				randi() % 3), pos_red32, -21.0)
			_rede_sacada_ouvida32 += 1
	_caixa_som_t -= delta
	if _caixa_som_t <= 0.0:
		_caixa_som_t = randf_range(21.0, 35.0)
		var pos_cxs32 := Vector3(4.28, 3.42, -7.3)
		if _marley.global_position.distance_squared_to(
				pos_cxs32) < 6.25:
			_som_espacial(Audio.caixa_som_estar_superior(
				randi() % 3), pos_cxs32, -22.0)
			_caixa_som_ouvida32 += 1
	_guarda_chuvas_t -= delta
	if _guarda_chuvas_t <= 0.0:
		_guarda_chuvas_t = randf_range(17.0, 29.0)
		var pos_gch32 := Vector3(6.28, 0.28, -7.25)
		if _marley.global_position.distance_squared_to(
				pos_gch32) < 6.25:
			_som_espacial(Audio.guarda_chuvas_hall(
				randi() % 3), pos_gch32, -21.0)
			_guarda_chuvas_ouvidos32 += 1
	# Onda 33: casa 32 soa perto — mobile de
	# avioezinhos gira e tilinta leve no quarto do
	# Marley, corrente/aro da bicicleta pendurada
	# tilinta raro na garagem e folhas da planta
	# pendente mexem no vento da sacada. Intervalos
	# longos/raio curto, distancia ao quadrado.
	_mobile_avioes_t -= delta
	if _mobile_avioes_t <= 0.0:
		_mobile_avioes_t = randf_range(16.0, 27.0)
		var pos_mob33 := Vector3(-3.3, 2.32, -12.9)
		if _marley.global_position.distance_squared_to(
				pos_mob33) < 6.25:
			_som_espacial(Audio.mobile_avioes_quarto(
				randi() % 3), pos_mob33, -22.0)
			_mobile_avioes_ouvido33 += 1
	_bicicleta_garagem_t -= delta
	if _bicicleta_garagem_t <= 0.0:
		_bicicleta_garagem_t = randf_range(23.0, 38.0)
		var pos_bic33 := Vector3(6.3, 1.05, -14.9)
		if _marley.global_position.distance_squared_to(
				pos_bic33) < 6.25:
			_som_espacial(Audio.bicicleta_garagem(
				randi() % 3), pos_bic33, -21.0)
			_bicicleta_garagem_ouvida33 += 1
	_planta_sacada_t -= delta
	if _planta_sacada_t <= 0.0:
		_planta_sacada_t = randf_range(14.0, 24.0)
		var pos_pla33 := Vector3(-1.4, 4.32, -6.18)
		if _marley.global_position.distance_squared_to(
				pos_pla33) < 6.25:
			_som_espacial(Audio.planta_pendente_sacada(
				randi() % 3), pos_pla33, -21.0)
			_planta_sacada_ouvida33 += 1
	# Onda 34: casa 33 soa perto — cadeira de balanco
	# range devagar no centro-leste da sacada (ela ja
	# balanca no mundo) e as fotos do varal do quarto
	# do Marley mexem no vento. Intervalos longos/raio
	# curto, distancia ao quadrado.
	_balanco_sacada_t -= delta
	if _balanco_sacada_t <= 0.0:
		_balanco_sacada_t = randf_range(13.0, 22.0)
		var pos_bal34 := Vector3(0.75, 3.7, -6.75)
		if _marley.global_position.distance_squared_to(
				pos_bal34) < 6.25:
			_som_espacial(Audio.balanco_sacada(
				randi() % 3), pos_bal34, -21.0)
			_balanco_sacada_ouvido34 += 1
	_varal_fotos_t -= delta
	if _varal_fotos_t <= 0.0:
		_varal_fotos_t = randf_range(15.0, 26.0)
		var pos_var34 := Vector3(-1.9, 2.06, -11.5)
		if _marley.global_position.distance_squared_to(
				pos_var34) < 6.25:
			_som_espacial(Audio.varal_fotos_quarto(
				randi() % 3), pos_var34, -22.0)
			_varal_fotos_ouvido34 += 1
	# Onda 35: casa 34 soa perto — ventilador de pe
	# zumbe e oscila no trecho oeste do estar
	# superior (ele ja gira no mundo) e a cafeteira
	# borbulha baixo na mesa da cozinha. Intervalos
	# longos/raio curto, distancia ao quadrado.
	_ventilador_pe_t -= delta
	if _ventilador_pe_t <= 0.0:
		_ventilador_pe_t = randf_range(10.0, 17.0)
		var pos_ven35 := Vector3(-4.55, 4.2, -10.55)
		if _marley.global_position.distance_squared_to(
				pos_ven35) < 6.25:
			_som_espacial(Audio.ventilador_pe_estar(
				randi() % 3), pos_ven35, -21.0)
			_ventilador_pe_ouvido35 += 1
	_cafeteira_t -= delta
	if _cafeteira_t <= 0.0:
		_cafeteira_t = randf_range(14.0, 24.0)
		var pos_caf35 := Vector3(2.34, 1.05, -13.78)
		if _marley.global_position.distance_squared_to(
				pos_caf35) < 6.25:
			_som_espacial(Audio.cafeteira_cozinha(
				randi() % 3), pos_caf35, -22.0)
			_cafeteira_ouvida35 += 1
	# Onda 16: vida ambiente pre-janta — Marquise em pe na
	# cozinha falando no celular (clipe Mixamo) enquanto o
	# Marley explora longe; perto dele ela nao rouba a cena,
	# e o timer longo nao vira loop de ligacao eterna.
	if not _pos_janta and _inspecao_fase == "" \
			and _cafe_fase == "":
		_celular_ambiente_t -= delta
		if _celular_ambiente_t <= 0.0:
			_celular_ambiente_t = 45.0
			var corpo_mq: Node = _corpo_de("marquise")
			var ator_mq: Node3D = _atores.get("marquise")
			if corpo_mq != null and ator_mq != null \
					and ator_mq.visible \
					and not bool(corpo_mq.get("sentado")) \
					and String(corpo_mq.get(
						"animacao_atual")) == "" \
					and _marley.global_position.distance_to(
						ator_mq.global_position) > 4.0:
				_animacao_mixamo("marquise",
					"falando_celular_mixamo",
					"celular_uma_mao", 12.0)
				# Onda 18: ligacao ambiente tem comeco/fim no
				# bolso (corpo da onda 17) — guarda o celular
				# quando o clipe para e tira do bolso logo
				# antes do proximo ciclo, mesmos guardas de
				# longe/em pe/livre; perto do Marley nao rouba
				# a cena nem o timer vira loop eterno.
				_rota_agendar(12.4, func() -> void:
					if _explorando_casa and not _pos_janta \
							and _inspecao_fase == "" \
							and _cafe_fase == "":
						var corpo_g: Node = _corpo_de("marquise")
						if corpo_g != null \
								and not bool(corpo_g.get("sentado")) \
								and String(corpo_g.get(
									"animacao_atual")) in ["falando_celular_mixamo", ""]:
							_animacao("marquise",
									"guardar_celular_bolso"))
				_rota_agendar(43.6, func() -> void:
					if _explorando_casa and not _pos_janta \
							and _inspecao_fase == "" \
							and _cafe_fase == "":
						var corpo_t: Node = _corpo_de("marquise")
						var ator_t: Node3D = _atores.get("marquise")
						if corpo_t != null and ator_t != null \
								and ator_t.visible \
								and not bool(corpo_t.get("sentado")) \
								and String(corpo_t.get(
									"animacao_atual")) == "" \
								and _marley.global_position.distance_to(
									ator_t.global_position) > 4.0:
							_animacao("marquise",
									"tirar_celular_bolso"))
	if _virar_para_t > 0.0:
		_virar_para_t -= delta
		_marley.rotation.y = lerp_angle(_marley.rotation.y,
			_virar_para_yaw, clampf(delta * 7.0, 0.0, 1.0))
	if _saida_exploracao_t > 0.0:
		_saida_exploracao_t -= delta
		if _saida_exploracao_t <= 0.0:
			_terminar_exploracao()
		return
	if _cafe_fase != "":
		_processar_cafe(delta)
		return
	if _inspecao_fase != "":
		_processar_inspecao(delta)
		return
	_atualizar_andar_casa(false, delta)
	# Escada com a xicara na mao (onda 7): sobe/desce de
	# maos ocupadas olhando o degrau, sem travar o controle;
	# parado no degrau segura a xicara na janela do patamar.
	var y_agora: float = _marley.global_position.y
	var dy_cafe: float = y_agora - _y_anterior_exploracao
	if _pos_janta and _com_cafe and _andar_casa == 1 \
			and _corpo_marley != null:
		var anim_cafe: String = String(
			_corpo_marley.get("animacao_atual"))
		if dy_cafe > 0.002 and anim_cafe \
				!= "subir_escada_maos_ocupadas":
			_escada_parado_t = 0.0
			_escada_escuta_feita = false
			_animacao("marley",
				"subir_escada_maos_ocupadas")
		elif dy_cafe < -0.002 and anim_cafe \
				!= "descer_escada_maos_ocupadas":
			_escada_parado_t = 0.0
			_escada_escuta_feita = false
			_animacao("marley",
				"descer_escada_maos_ocupadas")
		elif absf(dy_cafe) <= 0.002:
			_escada_parado_t += delta
			if _escada_parado_t > 2.0 \
					and not _escada_escuta_feita \
					and anim_cafe in ["",
						"subir_escada_maos_ocupadas",
						"descer_escada_maos_ocupadas"]:
				_escada_escuta_feita = true
				_animacao("marley",
					"segurar_xicara_janela")
				# Parado no degrau olhando a noite:
				# contemplacao (onda 8), nao preocupacao.
				_corpo_marley.set("gesto_pedido",
					"expr_contemplacao")
	if y_agora < 0.4:
		_escada_cafe_feita = false
	var vel_xz: Vector3 = _marley.velocity
	vel_xz.y = 0.0
	# Parado de verdade na exploracao (onda 6): ombro na
	# parede descansando, uma vez por parada; andar rearma.
	# Na escada quem manda e a maquina do degrau, nao isto.
	if vel_xz.length() < 0.1 and _andar_casa != 1:
		_exploracao_parado_t += delta
		if _exploracao_parado_t > 8.0 \
				and not _exploracao_descanso_feito \
				and _corpo_marley != null \
				and String(_corpo_marley.get(
					"animacao_atual")) == "":
			_exploracao_descanso_feito = true
			_animacao("marley", "apoiar_parede_descanso")
			# Pos-janta o descanso e nostalgia da casa
			# (onda 8); antes, apreensao com a noite.
			_corpo_marley.set("gesto_pedido",
				"expr_nostalgia" if _pos_janta
				else "expr_apreensao")
			# Ombro assentou: descanso (onda 9) depois
			# da nostalgia/apreensao, guardado pela
			# exploracao e pela animacao em curso.
			_rota_agendar(3.6, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) \
							== "apoiar_parede_descanso":
					_corpo_marley.set("gesto_pedido",
						"expr_descanso"))
			# Ombro assentou de vez: aconchego da casa
			# (onda 10) depois do descanso, mesmo guarda.
			_rota_agendar(7.2, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) \
							== "apoiar_parede_descanso":
					_corpo_marley.set("gesto_pedido",
						"expr_aconchego"))
			# Ombro assentou de vez: sonolencia (onda 11)
			# depois do aconchego, mesmo guarda.
			_rota_agendar(10.8, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) \
							== "apoiar_parede_descanso":
					_corpo_marley.set("gesto_pedido",
						"expr_sonolencia"))
			# Ombro soltou de vez: relaxamento (onda 12)
			# depois da sonolencia, mesmo guarda.
			_rota_agendar(14.4, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) \
							== "apoiar_parede_descanso":
					_corpo_marley.set("gesto_pedido",
						"expr_relaxamento"))
			# Descanso vira descontracao (onda 13) com o
			# ombro solto na parede, mesmo guarda.
			_rota_agendar(18.0, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) \
							== "apoiar_parede_descanso":
					_corpo_marley.set("gesto_pedido",
						"expr_descontracao"))
			# Ombro solto de vez: alivio (onda 14) depois
			# da descontracao, mesmo guarda.
			_rota_agendar(21.6, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) \
							== "apoiar_parede_descanso":
					_corpo_marley.set("gesto_pedido",
						"expr_alivio_estudo"))
			# Parado tempo demais (onda 18): amarra o cadarco
			# e ajeita a camiseta ao levantar (corpo da onda
			# 17) — so parado de verdade, fora da escada/cafe/
			# inspecao; andar cancela pelo guarda de velocidade.
			_rota_agendar(25.2, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _andar_casa != 1 \
						and _marley.velocity.length() < 0.1 \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) in ["apoiar_parede_descanso", ""]:
					_animacao("marley", "amarrar_cadarco"))
			_rota_agendar(28.6, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _andar_casa != 1 \
						and _marley.velocity.length() < 0.1 \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) in ["amarrar_cadarco", ""]:
					_animacao("marley", "ajustar_camiseta"))
			# Parado tempo demais (onda 19): coça a cabeça
			# e alonga o pescoço — idle vivo pedido desde
			# o desenho dos personagens, mesmo guarda.
			_rota_agendar(31.4, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _andar_casa != 1 \
						and _marley.velocity.length() < 0.1 \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) in ["ajustar_camiseta", ""]:
					_animacao("marley", "cocar_cabeca"))
			_rota_agendar(34.2, func() -> void:
				if _explorando_casa and _cafe_fase == "" \
						and _inspecao_fase == "" \
						and _andar_casa != 1 \
						and _marley.velocity.length() < 0.1 \
						and _corpo_marley != null \
						and String(_corpo_marley.get(
							"animacao_atual")) in ["cocar_cabeca", ""]:
					_animacao("marley", "alongar_pescoco_mao"))
	elif vel_xz.length() >= 0.35:
		_exploracao_parado_t = 0.0
		_exploracao_descanso_feito = false
	_atualizar_escada_exploracao(delta,
		y_agora - _y_anterior_exploracao, vel_xz.length())
	_y_anterior_exploracao = y_agora
	if _pos_janta and not _com_cafe and y_agora > 2.4:
		_definir_objetivo("O cafe ta na cozinha. Pega uma xicara e sobe.")
	# Perf (onda 8): prompt recalculado na taxa do nivel
	# (otimizacao fonte unica); moveu de verdade, recalcula
	# ja — o botao nunca atrasa ao chegar num objeto.
	_prompt_casa_t = maxf(0.0, _prompt_casa_t - delta)
	if _prompt_casa_t > 0.0 and _marley.global_position \
			.distance_squared_to(_prompt_casa_pos) < 0.1225:
		return
	_prompt_casa_t = Otimizacao.intervalo_prompt_casa(
		Config.nivel_atual())
	_prompt_casa_pos = _marley.global_position
	_prompt_casa_scans += 1
	var perto: Node3D = _inspecionavel_perto()
	var pos: Vector3 = _marley.global_position
	if not _pos_janta and pos.distance_to(Vector3(2.3, 0, -12.55)) < 1.5:
		_hud.mostrar_interagir("Sentar pra jantar")
	elif _pos_janta and not _com_cafe \
			and pos.distance_to(_ponto_cafe()) < 1.8:
		_hud.mostrar_interagir("Pegar cafe")
	elif _pos_janta and _com_cafe and _perto_janela_ampla():
		_hud.mostrar_interagir("Ver a noite")
	elif perto != null:
		_hud.mostrar_interagir("Examinar " \
			+ String(perto.get_meta("nome_exibicao", "objeto")))
	else:
		_hud.mostrar_interagir("")


## Escada da casa com o corpo da onda 5: subir/descer apoiado
## (mao procura o corrimao, olhar no degrau), parar no patamar
## ao chegar no 2o andar, virar no patamar ao girar o corpo e
## sentar no degrau se ficar parado ali (levantar ao andar).
## Com xicara na mao manda subir_escada_xicara (existente).
func _atualizar_escada_exploracao(delta: float, dy: float,
		vel_xz: float) -> void:
	if _pos_janta and _com_cafe:
		return
	if _corpo_marley == null:
		return
	var anim_atual: String = String(
		_corpo_marley.get("animacao_atual"))
	if _escada_sentado:
		if vel_xz > 0.35:
			_escada_sentado = false
			_escada_parado_t = 0.0
			_escada_escuta_feita = false
			# Levanta do jeito que sentou (onda 6): de
			# lado empurra de lado, de frente como antes.
			_animacao("marley", "levantar_degrau_lateral"
				if _escada_sentado_lateral
				else "levantar_escada")
			_escada_sentado_lateral = false
		return
	if _andar_casa == 1:
		if absf(angle_difference(_marley.rotation.y,
				_escada_yaw)) > 1.2 and anim_atual == "" \
				and vel_xz < 0.35:
			_escada_yaw = _marley.rotation.y
			_animacao("marley", "virar_patamar")
			return
		_escada_yaw = _marley.rotation.y
		# Depois da janta a escada pesa (onda 6): tronco
		# dobra e a mao procura o corrimao cansado; antes
		# do jantar, apoiado como sempre.
		var anim_subir: String = "subir_escada_cansado" \
			if _pos_janta else "subir_escada_apoiado"
		var anim_descer: String = "descer_escada_cansado" \
			if _pos_janta else "descer_escada_apoiado"
		if dy > 0.002:
			_escada_parado_t = 0.0
			_escada_escuta_feita = false
			if _escada_anim != anim_subir:
				_escada_anim = anim_subir
				_animacao("marley", _escada_anim)
		elif dy < -0.002:
			_escada_parado_t = 0.0
			_escada_escuta_feita = false
			if _escada_anim != anim_descer:
				_escada_anim = anim_descer
				_animacao("marley", _escada_anim)
		else:
			_escada_parado_t += delta
			# Parou no degrau: escuta a casa (onda 6)
			# antes de decidir sentar; sentar tem
			# prioridade e cede a escuta em curso.
			if _escada_parado_t > 5.0 and anim_atual in [
					"", "parar_degrau_escuta"]:
				_escada_sentado = true
				_escada_anim = ""
				_escada_sentou_vezes += 1
				# Segunda sentada no degrau e de lado
				# (onda 6), nao a mesma pose de novo.
				_escada_sentado_lateral = \
					_escada_sentou_vezes >= 2
				_animacao("marley", "sentar_degrau_lateral"
					if _escada_sentado_lateral
					else "sentar_escada")
			elif _escada_parado_t > 1.8 \
					and not _escada_escuta_feita \
					and anim_atual == "":
				_escada_escuta_feita = true
				_escada_anim = ""
				_animacao("marley", "parar_degrau_escuta")
			elif _escada_anim != "" \
					and _escada_parado_t > 0.6:
				_escada_anim = ""
				_corpo_marley.parar_animacao()
				_anim_parar_em.erase("marley")
	elif _andar_casa == 2:
		if _escada_anim in ["subir_escada_apoiado",
				"subir_escada_cansado"] \
				and not _patamar_feito:
			_patamar_feito = true
			_escada_anim = ""
			_animacao("marley", "parar_patamar")
	elif _andar_casa == 0:
		_patamar_feito = false
		if _escada_anim in ["descer_escada_apoiado",
				"descer_escada_cansado"]:
			_escada_anim = ""
			_animacao("marley", "parar_patamar")


func _perto_janela_ampla() -> bool:
	var janela: Node3D = _janela_casa()
	if janela != null:
		return _marley.global_position.distance_to(
			janela.global_position) < 2.2
	return _marley.global_position.y > 2.4


func _interagir_exploracao() -> void:
	if _saida_exploracao_t > 0.0:
		_saida_exploracao_t = 0.01  # pulavel
		return
	if _cafe_fase != "":
		# Pular a cutscene do cafe = fade curto de saida, sem corte.
		_cafe_fase = ""
		_cafe_trilha_pendente = false
		if _trilha_noite != null:
			_trilha_noite.sair()
		_rig.definir_janela(false)
		_rig.definir_enquadramento_cinematografico(false)
		_pedir_saida_exploracao()
		return
	if _inspecao_fase != "":
		_devolver_inspecao()  # devolver/pular
		return
	var pos: Vector3 = _marley.global_position
	if not _pos_janta and pos.distance_to(Vector3(2.3, 0, -12.55)) < 1.5:
		_pedir_saida_exploracao()
		return
	if _pos_janta and not _com_cafe \
			and pos.distance_to(_ponto_cafe()) < 1.8:
		_com_cafe = true
		# Passa o cafe (onda 4: despeja em circulos no coador) e
		# so entao pega a xicara — antes ele pegava cafe pronto
		# do nada. Timer guardado: sair da exploracao cancela.
		_encarar_suave(_ponto_cafe())
		# Pega a xicara no armario (onda 6), passa o cafe
		# e so entao pega a xicara cheia — antes o cafe
		# nascia pronto na mao.
		# Onda 9: abre o armario da cozinha (corpo da
		# onda 8) antes de pegar a xicara; os timers
		# guardados pelo corpo livre nao atropelam.
		_animacao("marley", "abrir_armario_cozinha")
		_rota_agendar(1.6, func() -> void:
			if _explorando_casa and _com_cafe \
					and _cafe_fase == "" \
					and String(_corpo_marley.get(
						"animacao_atual")) == "":
				_animacao("marley", "pegar_copo_armario"))
		_rota_agendar(2.4, func() -> void:
			if _explorando_casa and _com_cafe \
					and _cafe_fase == "" \
					and String(_corpo_marley.get(
						"animacao_atual")) == "":
				_animacao("marley", "passar_cafe"))
		_rota_agendar(5.6, func() -> void:
			if _explorando_casa and _com_cafe \
					and _cafe_fase == "" \
					and String(_corpo_marley.get(
						"animacao_atual")) == "passar_cafe":
				_animacao("marley", "pegar_xicara")
				_tocar_extra(Audio.cafe_som("pegar",
					randi() % 3), -13.0))
		# Onda 18: pegou a xicara, serve o cafe da garrafa
		# nela (corpo da onda 17) antes de subir — so se
		# ainda estiver parado na cozinha; quem ja saiu
		# andando nao serve cafe no ar no meio da escada.
		_rota_agendar(7.4, func() -> void:
			if _explorando_casa and _com_cafe \
					and _cafe_fase == "" \
					and _inspecao_fase == "" \
					and _marley.velocity.length() < 0.1 \
					and String(_corpo_marley.get(
						"animacao_atual")) in ["pegar_xicara", ""]:
				_animacao("marley", "servir_cafe_garrafa"))
		_definir_objetivo("Sobe pro segundo andar, ate a janela.")
		return
	if _pos_janta and _com_cafe and _perto_janela_ampla():
		_iniciar_cafe_janela()
		return
	var perto: Node3D = _inspecionavel_perto(true)
	if perto != null:
		_iniciar_inspecao(perto)


## Marley encara um ponto (yaw da frente +Z do personagem).
func _encarar(ponto: Vector3) -> void:
	var dir: Vector3 = ponto - _marley.global_position
	dir.y = 0.0
	if dir.length() > 0.05:
		_marley.rotation.y = atan2(dir.x, dir.z)


## Encarar sem pop: o giro desliza em _processar_exploracao.
func _encarar_suave(ponto: Vector3) -> void:
	var dir: Vector3 = ponto - _marley.global_position
	dir.y = 0.0
	if dir.length() > 0.05:
		_virar_para_yaw = atan2(dir.x, dir.z)
		_virar_para_t = 0.6


## Cutscene do cafe na janela: so comeca aqui. Apoiar -> beber em
## sequencia (antes as duas animacoes disparavam juntas e uma
## apagava a outra), camera de janela com foco na noite la fora,
## trilha leve entrando em fade, letterbox e Pular visivel.
func _iniciar_cafe_janela() -> void:
	_cafe_fase = "apoiar"
	_cafe_cutscene_t = 2.6
	_marley.set("controle_ativo", false)
	_marley.velocity = Vector3.ZERO
	_hud.definir_letterbox(true)
	_hud.mostrar_interagir("Pular")
	_definir_objetivo("")
	var janela: Node3D = _janela_casa()
	var foco: Vector3 = _marley.global_position \
		+ _marley.global_basis.z * 25.0
	if janela != null:
		var jp: Vector3 = janela.global_position
		_encarar_suave(jp)
		var fora: Vector3 = jp - _marley.global_position
		fora.y = 0.0
		if fora.length() > 0.05:
			foco = jp + fora.normalized() * 25.0 \
				+ Vector3(0, -2.0, 0)
	_rig.definir_janela(true, foco, 1.0)
	_rig.definir_enquadramento_cinematografico(true, 1.0)
	_rig.definir_postura("em_pe")
	# Abre a cortina (onda 4) e apoia na janela em seguida —
	# a noite entra antes do primeiro gole.
	_animacao("marley", "abrir_cortina")
	_rota_agendar(1.9, func() -> void:
		if _cafe_fase == "apoiar":
			_animacao("marley", "janela_apoiar")
			if _corpo_marley != null:
				# A noite la fora: contemplacao (onda 8),
				# olhar alto macio no farol longe.
				_corpo_marley.set("gesto_pedido",
					"expr_contemplacao"))
	# Contemplacao vira devaneio (onda 10) com a noite
	# assentada (1,9s do apoiar + 2,2s), guardado pela fase.
	_rota_agendar(4.1, func() -> void:
		if _cafe_fase == "apoiar" \
				and _corpo_marley != null:
			_corpo_marley.set("gesto_pedido",
				"expr_devaneio"))
	# Devaneio assenta em quietude (onda 11) com a
	# noite parada la fora, guardado pela fase.
	_rota_agendar(6.3, func() -> void:
		if _cafe_fase == "apoiar" \
				and _corpo_marley != null:
			_corpo_marley.set("gesto_pedido",
				"expr_quietude"))
	# Quietude vaga: distracao (onda 12) com o olhar
	# perdido na rua, guardado pela fase.
	_rota_agendar(8.5, func() -> void:
		if _cafe_fase == "apoiar" \
				and _corpo_marley != null:
			_corpo_marley.set("gesto_pedido",
				"expr_distracao"))
	# Olhar na rua vira expectativa (onda 13): espera
	# a noite dizer alguma coisa, guardado pela fase.
	_rota_agendar(10.7, func() -> void:
		if _cafe_fase == "apoiar" \
				and _corpo_marley != null:
			_corpo_marley.set("gesto_pedido",
				"expr_expectativa"))
	# A rua prende o olhar: interesse (onda 14) depois
	# da expectativa, guardado pela fase.
	_rota_agendar(12.9, func() -> void:
		if _cafe_fase == "apoiar" \
				and _corpo_marley != null:
			_corpo_marley.set("gesto_pedido",
				"expr_interesse"))
	if _corpo_marley != null:
		_corpo_marley.set("gesto_pedido", "expr_neutro")
		_corpo_marley.set("olhar_desvio", Vector2.ZERO)
	_tocar_extra(Audio.cafe_som("pousar", randi() % 3), -16.0)
	# Trilha por camadas pre-aquecidas (async no carregamento):
	# violao manda no apoiar, piano assume no beber. Se ainda
	# nao estiver pronta, entra quando ficar (nunca sintese
	# fria sincrona no frame da cutscene).
	if _trilha_noite != null and Audio.trilha_pronta():
		_trilha_noite.entrar(0.35)
		_cafe_trilha_pendente = false
	else:
		_cafe_trilha_pendente = true
		Audio.preaquecer_trilha_async()


func _processar_cafe(delta: float) -> void:
	if _cafe_trilha_pendente and _trilha_noite != null \
			and Audio.trilha_pronta():
		_cafe_trilha_pendente = false
		# Peso da fase ATUAL: trilha que so ficou pronta no
		# beber entra com piano na frente, nao no meio-termo.
		if _cafe_fase == "beber":
			_trilha_noite.entrar(0.75)
		elif _cafe_fase == "apoiar":
			_trilha_noite.entrar(0.35)
	_cafe_cutscene_t -= delta
	if _cafe_cutscene_t > 0.0:
		return
	match _cafe_fase:
		"apoiar":
			_cafe_fase = "beber"
			_cafe_cutscene_t = 5.6
			if _trilha_noite != null:
				_trilha_noite.definir_peso_piano(0.75)
			_animacao_mixamo("marley", "beber_cafe_mixamo",
				"beber_cafe_paisagem", 5.6)
			if _corpo_marley != null:
				# Gole na janela: satisfacao calma (onda 8).
				_corpo_marley.set("gesto_pedido", "expr_satisfacao")
			# Gole assentou: relaxamento (onda 12)
			# depois da satisfacao, guardado pela fase.
			_rota_agendar(3.0, func() -> void:
				if _cafe_fase == "beber" \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_relaxamento"))
			# Cafe na janela: contentamento (onda 13)
			# depois do relaxamento, guardado pela fase.
			_rota_agendar(4.6, func() -> void:
				if _cafe_fase == "beber" \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_contentamento"))
			# Gole assentou a noite: compreensao (onda 14)
			# depois do contentamento, guardado pela fase.
			_rota_agendar(5.4, func() -> void:
				if _cafe_fase == "beber" \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_compreensao"))
			_tocar_extra(Audio.cafe_som("colher", randi() % 3),
				-18.0)
		"beber":
			# Apoia a xicara no peitoril (onda 7) antes
			# do frio: a mao livre esfrega o braco depois.
			_animacao("marley", "apoiar_xicara_peitoril")
			if _corpo_marley != null:
				# Peitoril: nostalgia da noite (onda 8).
				_corpo_marley.set("gesto_pedido",
					"expr_nostalgia")
			_cafe_fase = "peitoril"
			_cafe_cutscene_t = 1.8
		"peitoril":
			# Vento da noite na janela: esfrega os bracos de
			# frio (onda 4) antes de sair da contemplacao.
			_animacao("marley", "esfregar_bracos_frio")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido", "expr_frio")
			_cafe_fase = "frio"
			_cafe_cutscene_t = 2.2
		"frio":
			# Veste o casaco contra o vento da janela
			# (onda 5) antes do bocejo de saida.
			_animacao("marley", "vestir_casaco")
			if _corpo_marley != null:
				# Casaco da casa: pertencimento (onda 9).
				_corpo_marley.set("gesto_pedido",
					"expr_pertencimento")
			# Casaco assentou: aconchego (onda 10)
			# depois do pertencimento, guardado pela fase.
			_rota_agendar(1.6, func() -> void:
				if _cafe_fase == "casaco" \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_aconchego"))
			# Casaco fechado: abrigo (onda 11)
			# depois do aconchego, guardado pela fase.
			_rota_agendar(2.2, func() -> void:
				if _cafe_fase == "casaco" \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_abrigo"))
			_cafe_fase = "casaco"

			_cafe_cutscene_t = 2.4
		"casaco":
			# Fecha a persiana (onda 7) com resignacao:
			# a noite fica la fora, ele volta pra dentro.
			_animacao("marley", "fechar_persiana")
			if _corpo_marley != null:
				# Persiana: arrependimento de sair da
				# janela (onda 8), nao so resignacao.
				_corpo_marley.set("gesto_pedido",
					"expr_arrependimento")
			_cafe_fase = "persiana"
			_cafe_cutscene_t = 1.8
		"persiana":
			# Noite longa: bocejo com sono antes de sair.
			_animacao("marley", "bocejar")
			_cafe_fase = "sair"
			_cafe_cutscene_t = 0.9
			if _trilha_noite != null:
				_trilha_noite.sair()
			_rig.definir_janela(false)
			_rig.definir_enquadramento_cinematografico(false)
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido", "expr_sono")
		_:
			_cafe_fase = ""
			_pedir_saida_exploracao()


## Centro/raio reais da peca pelas malhas filhas (foco e distancia
## da camera pelo tamanho, sem coordenada chutada por objeto).
func _centro_e_raio(no: Node3D) -> Array:
	var caixa: AABB
	var tem: bool = false
	for filho: Node in no.find_children("*", "MeshInstance3D",
			true, false):
		var mi := filho as MeshInstance3D
		if mi == null or not mi.is_visible_in_tree():
			continue
		var aabb: AABB = mi.global_transform * mi.get_aabb()
		caixa = aabb if not tem else caixa.merge(aabb)
		tem = true
	if not tem:
		return [no.global_position + Vector3(0, 0.25, 0), 0.18]
	return [caixa.get_center(),
		clampf(caixa.size.length() * 0.5, 0.05, 1.1)]


func _material_inspecao(tipo: String) -> String:
	match tipo:
		"foto":
			return "foto"
		"quadro", "mural":
			return "quadro"
		"xicara", "adega":
			return "ceramica" if tipo == "xicara" else "vidro"
		"janela":
			return "vidro"
		"vitrola", "ventilador", "relogio":
			return "metal"
		"planta", "rede", "animal", "gato":
			return "tecido"
		"caderno", "desenho":
			return "papel"
		_:
			return "madeira"


func _expressao_inspecao(tipo: String) -> String:
	match tipo:
		# Onda 9: foto da familia e janela a noite sao
		# nostalgia (onda 8), nao melancolia generica.
		"foto", "janela":
			return "expr_nostalgia"
		"gato", "casinha":
			return "expr_ternura"
		"instrumento":
			# Violao da sala: encanto (onda 8).
			return "expr_encanto"
		"animal":
			# Papagaio: encanto de quem aproxima devagar.
			return "expr_encanto"
		"xicara":
			# Gole na sacada: satisfacao calma (onda 8).
			return "expr_satisfacao"
		"planta", "rede":
			return "expr_serenidade"
		"caderno", "desenho":
			# Desenho dele: contemplacao (onda 8).
			return "expr_contemplacao"
		"mural":
			# O que ficou no mural: nostalgia (onda 8).
			return "expr_nostalgia"
		"relogio":
			# Cuco bate: incredulidade leve (onda 8).
			return "expr_incredulidade"
		"caixinha":
			# Carta guardada: arrependimento (onda 8).
			return "expr_arrependimento"
		"mobile", "sino", "vitrola", "ventilador", "adega", "mesa", "churrasqueira":
			return "expr_curiosidade"
		"bancada":
			# Garagem do pai: apreensao (onda 8).
			return "expr_apreensao"
		_:
			return "expr_neutro"


## Animacao da fase examinar por tipo (ondas 2-3): a peca pede
## um corpo — folhear o caderno, abrir a caixinha, alimentar o
## papagaio, espiar a janela. "" = mantem a animacao do pegar.
func _anim_examinar_inspecao(tipo: String) -> String:
	match tipo:
		"caderno", "desenho":
			# Segunda visita nao folheia de novo: escreve nele
			# (onda 4). _inspecao_vistos ja contou esta visita.
			var nome_visto: String = String(
				_inspecao_no.get_meta("nome_exibicao", "")) \
				if _inspecao_no != null else ""
			if int(_inspecao_vistos.get(nome_visto, 1)) > 9:
				# Decima visita: anota no caderno de
				# estudo (loop onda 14), nao a carta.
				return "anotar_caderno_estudo"
			if int(_inspecao_vistos.get(nome_visto, 1)) > 8:
				# Nona visita: le a carta da varanda
				# (segura onda 13), nao o lencol de novo.
				return "ler_carta_varanda"
			if int(_inspecao_vistos.get(nome_visto, 1)) > 7:
				# Oitava visita: dobra o lencol da
				# lavanderia (loop onda 12), nao a
				# hora de novo.
				return "dobrar_lencol_lavanderia"
			if int(_inspecao_vistos.get(nome_visto, 1)) > 6:
				# Setima visita: confere a hora no
				# relogio (segura onda 11), nao o
				# jornal de novo.
				return "conferir_hora_relogio"
			if int(_inspecao_vistos.get(nome_visto, 1)) > 4:
				# Quinta visita: le o jornal sentado
				# (loop onda 10), nao a receita de novo.
				return "ler_jornal_sentado"
			if int(_inspecao_vistos.get(nome_visto, 1)) > 2:
				# Terceira visita: le a receita sentado
				# (loop onda 9), nao o diario de novo.
				return "ler_receita_sentado"
			if int(_inspecao_vistos.get(nome_visto, 1)) > 1:
				# Segunda visita: escreve no diario
				# sentado (loop onda 8).
				return "escrever_diario"
			return "folhear_caderno"
		"xicara":
			# Xicara da sacada: segura na janela (onda 7).
			return "segurar_xicara_janela"
		"caixinha":
			return "abrir_caixinha"
		"animal":
			# Pinca oferece a semente (onda 7).
			return "oferecer_semente_papagaio"
		"janela":
			return "olhar_janela_noite"
		"instrumento":
			# Dedilha sentado/em pe (loop onda 7).
			return "dedilhar_violao"
		"foto":
			# Onda 18: segura a foto com as duas maos no
			# peito (loop onda 17, maos a 0,27 m) em vez do
			# olhar_fotografia de maos a 0,75 m.
			return "segurar_fotografia"
		"quadro", "mural":
			return "pendurar_quadro"
		_:
			return ""


## Micro-cutscene de inspecao. Tipo vem da meta REAL da frente
## casa (instrumento/animal/foto/quadro/xicara/janela/...): antes
## o match esperava "violao"/"papagaio" e os dois caiam no
## generico. pode_pegar=false (quadro, papagaio, janela) examina
## no lugar, com orbita de camera; pode_pegar=true a peca desliza
## ate a mao (frente do peito) na fase pegar e volta exata ao
## lugar na fase devolver.
## Pegar da inspecao pelo clipe Mixamo conforme a altura real da
## peca: baixa (<0,55 m do piso do Marley) dobra ate o chao
## (pegar_chao), media pega em frente (pegar_objeto). Peca fixa
## (pode_pegar=false) mantem o gesto procedural de examinar.
func _pegar_inspecao_mixamo(centro: Vector3, fallback: String) -> void:
	if not _inspecao_pode_pegar:
		_animacao("marley", fallback)
		return
	var altura_rel: float = centro.y - _marley.global_position.y
	if altura_rel < 0.55:
		_animacao_mixamo("marley", "pegar_chao_mixamo", fallback, 4.8)
	else:
		_animacao_mixamo("marley", "pegar_objeto_mixamo", fallback, 3.45)


func _apagar_luz_inspecao() -> void:
	if _inspecao_luz != null and is_instance_valid(_inspecao_luz):
		_inspecao_luz.queue_free()
	_inspecao_luz = null


func _iniciar_inspecao(no: Node3D) -> void:
	# Agendada de inspecao anterior nao dispara nesta.
	for i_ag: int in range(_agendadas.size() - 1, -1, -1):
		if String(_agendadas[i_ag][1]).begins_with("inspecao_"):
			_agendadas.remove_at(i_ag)
	_inspecao_no = no
	_inspecao_fase = "pegar"
	_inspecao_t = 0.65
	_inspecao_tipo = String(no.get_meta("tipo_inspecao", "objeto"))
	_inspecao_pode_pegar = bool(no.get_meta("pode_pegar", false)) \
		and _inspecao_tipo not in ["janela", "animal", "gato"]
	_inspecao_giro_alvo = 0.0
	_inspecao_giros = 0
	_marley.set("controle_ativo", false)
	_marley.velocity = Vector3.ZERO
	_hud.mostrar_interagir("")
	_hud.definir_letterbox(true)
	var nome: String = String(no.get_meta("nome_exibicao", "Objeto"))
	var vezes: int = int(_inspecao_vistos.get(nome, 0))
	_inspecao_vistos[nome] = vezes + 1
	# Objeto atras (>150 graus): vira com o clipe Mixamo e o perfil
	# giro aplicado ao no; senao encara direto como antes.
	var dir_obj: Vector3 = no.global_position - _marley.global_position
	var yaw_obj: float = atan2(dir_obj.x, dir_obj.z)
	var diff_yaw: float = wrapf(yaw_obj - _marley.rotation.y, -PI, PI)
	if absf(diff_yaw) > deg_to_rad(150.0) and _corpo_marley != null \
			and _corpo_marley.has_method("info_animacao"):
		var info180: Dictionary = _corpo_marley.info_animacao(
			"virar_180_mixamo")
		if not info180.is_empty() and _animacao_mixamo("marley",
				"virar_180_mixamo", "", 1.05):
			_virar180_t = 0.0
			_virar180_yaw0 = _marley.rotation.y
			_virar180_sinal = signf(diff_yaw)
			_virar180_giro = info180.get("giro", [])
	# Sem _encarar instantaneo: o giro desliza na fase pegar
	# (_processar_inspecao ja interpola o yaw pro objeto).
	var centro_raio: Array = _centro_e_raio(no)
	var centro: Vector3 = centro_raio[0]
	_inspecao_centro_offset = centro - no.global_position
	_inspecao_de = no.global_transform
	_inspecao_para = _inspecao_de
	_inspecao_centro_local = _inspecao_de.affine_inverse() * centro
	_inspecao_giro_atual = 0.0
	_inspecao_som_variacao = vezes % 3
	if _inspecao_pode_pegar:
		# Ponto da mao: frente do peito DEPOIS do giro (yaw_obj),
		# nao a frente atual — com objeto atras (>150 graus) a
		# peca pousava atras das costas enquanto ele virava.
		# Centro local na base nova: offset cru girava errado
		# em peca com rotacao propria.
		var frente := Vector3(sin(yaw_obj), 0.0, cos(yaw_obj))
		var ponto_mao: Vector3 = _marley.global_position \
			+ frente * 0.42 + Vector3(0, 1.28, 0)
		_inspecao_centro_alvo = ponto_mao
		var basis_mao := Basis(Vector3.UP, yaw_obj + PI)
		_inspecao_para = Transform3D(basis_mao,
			ponto_mao - basis_mao * _inspecao_centro_local)
	_rig.definir_inspecao(true, centro)
	_rig.definir_inspecao_tamanho(float(centro_raio[1]))
	# Luz de destaque quente na peca (existia no visual.gd sem
	# ninguem ligar): close-up legivel na noite azulada da casa,
	# sem sombra, some ao devolver. Baixa acende mais fraca.
	_apagar_luz_inspecao()
	# Energia/alcance/atenuacao por nivel vem do visual.gd
	# (onda 6) — sem override solto aqui dessincronizando.
	_inspecao_luz = Visual.luz_destaque(self,
		centro + Vector3(0.0, 0.4, 0.0))
	_hud.definir_inspecao(nome, false)  # girar so em examinar
	if _corpo_marley != null:
		_corpo_marley.set("gesto_pedido",
			_expressao_inspecao(_inspecao_tipo))
		if _corpo_marley.has_method("olhar_para"):
			_corpo_marley.call("olhar_para", centro)
	match _inspecao_tipo:
		"caderno", "desenho":
			_animacao("marley", "pegar_caderno")
			_agendar(0.55, "inspecao_som_pegar")
		"caixinha":
			_animacao("marley", "pegar_caixinha")
			_agendar(0.55, "inspecao_som_pegar")
		"relogio":
			# Fixo na parede: mao no queixo olhando o cuco.
			_animacao("marley", "examinar_relogio")
		"bancada":
			# Peso nas duas maos na bancada da garagem.
			_animacao("marley", "apoiar_bancada")
		"foto":
			_animacao("marley", "pegar_retrato")
			_agendar(0.55, "inspecao_som_pegar")
		"instrumento":
			_animacao("marley", "pegar_violao")
			_agendar(0.55, "inspecao_som_pegar")
			# Arpejo quando a mao ja pegou (fim da fase pegar).
			_agendar(0.7, "inspecao_violao")
		"animal":
			_animacao("marley", "papagaio_mao")
			_tocar_extra(Audio.papagaio_reagir(
				"aproximar" if vezes == 0 else "assobio",
				vezes % 3), -12.0)
		"gato":
			_animacao("marley", "papagaio_mao")
			_tocar_extra(Audio.inspecao_som("pegar", "tecido",
				vezes % 3), -16.0)
		"quadro", "mural":
			_pegar_inspecao_mixamo(centro, "examinar_quadro")
			_agendar(0.55, "inspecao_som_pegar")
		"xicara":
			_pegar_inspecao_mixamo(centro, "pegar_xicara")
			_agendar(0.55, "inspecao_som_pegar")
		"janela":
			_animacao("marley", "abrir_janela")
			_tocar_extra(Audio.inspecao_som("pegar", "vidro",
				vezes % 3), -18.0)
		_:
			_pegar_inspecao_mixamo(centro, "inspecionar_objeto")
			_agendar(0.55, "inspecao_som_pegar")
	var texto: String = String(no.get_meta("texto_exame", ""))
	if texto != "":
		_hud.mostrar_legenda(texto)


func _processar_inspecao(delta: float) -> void:
	if _inspecao_no == null or not is_instance_valid(_inspecao_no):
		_encerrar_inspecao(true)
		return
	# Acoes agendadas da inspecao (arpejo do violao) nao dependem
	# do diretor do prologo, que esta pausado na exploracao.
	for i: int in range(_agendadas.size() - 1, -1, -1):
		# So as da inspecao: decrementar/expirar as do prologo
		# aqui comia sentar/explosao agendados (onda 3).
		if not String(_agendadas[i][1]).begins_with("inspecao_"):
			continue
		_agendadas[i][0] = float(_agendadas[i][0]) - delta
		if float(_agendadas[i][0]) <= 0.0:
			var acao: String = String(_agendadas[i][1])
			_agendadas.remove_at(i)
			if acao == "inspecao_violao" \
					and _inspecao_fase == "examinar":
				_tocar_extra(Audio.tocar_violao("arpejo", "Am",
					randi() % 3), -12.0)
			elif acao == "inspecao_som_pegar" \
					and _inspecao_fase in ["pegar", "examinar"]:
				# Contato mao-peca, nao o clique do prompt.
				if _inspecao_tipo == "xicara":
					_tocar_extra(Audio.cafe_som("pegar",
						_inspecao_som_variacao), -14.0)
				else:
					_tocar_extra(Audio.inspecao_som("pegar",
						_material_inspecao(_inspecao_tipo),
						_inspecao_som_variacao), -16.0)
	# Encarar suave durante pegar/devolver (sem giro seco do corpo).
	if _inspecao_fase != "examinar" and _virar180_t < 0.0:
		var dir: Vector3 = _inspecao_no.global_position \
			- _marley.global_position
		dir.y = 0.0
		if dir.length() > 0.05:
			_marley.rotation.y = lerp_angle(_marley.rotation.y,
				atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0))
	# Luz de destaque acompanha o centro real da peca.
	# Perf (onda 9): na taxa do nivel (otimizacao fonte
	# unica) — foco da camera continua todo frame, so a
	# escrita da luz respira na Baixa/Media.
	_luz_inspecao_t = maxf(0.0, _luz_inspecao_t - delta)
	if _inspecao_luz != null and is_instance_valid(_inspecao_luz) \
			and _luz_inspecao_t <= 0.0:
		_luz_inspecao_t = Otimizacao.intervalo_luz_inspecao(
			Config.nivel_atual())
		var centro_luz: Vector3 = _inspecao_no.global_transform \
			* _inspecao_centro_local
		_inspecao_luz.global_position = centro_luz \
			+ Vector3(0.0, 0.4, 0.0)
		_luz_inspecao_escritas += 1
	_inspecao_t -= delta
	match _inspecao_fase:
		"pegar":
			var k: float = clampf(1.0 - _inspecao_t / 0.65, 0.0, 1.0)
			var suave: float = k * k * (3.0 - 2.0 * k)
			if _inspecao_pode_pegar:
				_inspecao_no.global_transform = _inspecao_de \
					.interpolate_with(_inspecao_para, suave)
				_rig.atualizar_foco_inspecao(
					_inspecao_no.global_transform
					* _inspecao_centro_local)
			if _inspecao_t <= 0.0:
				_inspecao_fase = "examinar"
				# Segunda fase, segundo corpo (ondas 2-3):
				# folhear/abrir/alimentar/espiar/endireitar.
				var anim_examinar: String = \
					_anim_examinar_inspecao(_inspecao_tipo)
				if anim_examinar != "":
					_animacao("marley", anim_examinar)
				# Onda 18: ofereceu a semente, acaricia o
				# papagaio devagar (loop onda 17) se ainda
				# estiver examinando o animal — devolver
				# antes cancela pelo guarda de fase/tipo.
				if _inspecao_tipo == "animal":
					_rota_agendar(3.6, func() -> void:
						if _inspecao_fase == "examinar" \
								and _inspecao_tipo == "animal" \
								and String(_corpo_marley.get(
									"animacao_atual")) in ["oferecer_semente_papagaio", ""]:
							_animacao("marley",
									"acariciar_papagaio"))
				_hud.definir_inspecao(String(
					_inspecao_no.get_meta("nome_exibicao", "")),
					true)
				# Tempo de leitura do texto (repetido le mais
				# rapido); girar renova. Devolver a qualquer hora.
				var texto: String = String(
					_inspecao_no.get_meta("texto_exame", ""))
				var nome: String = String(_inspecao_no.get_meta(
					"nome_exibicao", ""))
				var repetido: bool = int(
					_inspecao_vistos.get(nome, 1)) > 1
				_inspecao_t = clampf(2.2 + texto.length() * 0.045,
					4.0, 9.0) * (0.6 if repetido else 1.0)
		"examinar":
			# Giro da peca em torno do CENTRO dela (girar pelo
			# rotation.y orbitava a peca em volta da origem do
			# no — foto/caderno balancavam na mao).
			if _inspecao_pode_pegar and not is_equal_approx(
					_inspecao_giro_atual, _inspecao_giro_alvo):
				_inspecao_giro_atual = lerp_angle(
					_inspecao_giro_atual, _inspecao_giro_alvo,
					clampf(delta * 7.0, 0.0, 1.0))
				if absf(angle_difference(_inspecao_giro_atual,
						_inspecao_giro_alvo)) < 0.001:
					_inspecao_giro_atual = _inspecao_giro_alvo
				var basis_giro: Basis = Basis(Vector3.UP,
					_inspecao_giro_atual) * _inspecao_para.basis
				_inspecao_no.global_transform = Transform3D(
					basis_giro, _inspecao_centro_alvo
					- basis_giro * _inspecao_centro_local)
			if _inspecao_t <= 0.0:
				_devolver_inspecao()
		"devolver":
			var k2: float = clampf(1.0 - _inspecao_t / 0.55,
				0.0, 1.0)
			var suave2: float = k2 * k2 * (3.0 - 2.0 * k2)
			if _inspecao_pode_pegar:
				_inspecao_no.global_transform = _inspecao_para \
					.interpolate_with(_inspecao_de, suave2)
				_rig.atualizar_foco_inspecao(
					_inspecao_no.global_transform
					* _inspecao_centro_local)
			if _inspecao_t <= 0.0:
				_encerrar_inspecao()


## Botao Girar (HUD): peca na mao gira; peca fixa orbita a camera
## e inclina de leve. Som do material e respiro de leitura.
func _girar_inspecao(sentido: float) -> void:
	if _inspecao_fase != "examinar" or _inspecao_no == null:
		return
	_inspecao_t = maxf(_inspecao_t, 4.0)
	_inspecao_giros += 1
	# Girar nao e so camera/peca: o corpo faz a segunda acao do
	# objeto (onda 4) — cortina abre/fecha, vidro limpa, caderno
	# escreve, mural anota, bancada esfrega, caixinha rosqueia.
	match _inspecao_tipo:
		"instrumento":
			var ciclo_violao: Array = ["dedilhar_violao",
				"afinar_violao",
				# Terceiro giro: bate palma no ritmo
				# sentado (loop onda 8).
				"bater_palma_musica",
				# Quarto giro: brinde a musica (onda 9).
				"brindar_copo",
				# Quinto giro: anota o recado (onda 10).
				"anotar_recado_geladeira",
				# Sexto giro: pendura a mochila no
				# cabide do quarto (onda 11).
				"pendurar_mochila_cabide_quarto",
				# Limpa as maos no pano (onda 12).
				"limpar_maos_pano_garagem",
				# Arruma a cadeira da varanda (onda 13).
				"arrumar_cadeira_varanda",
				# Poe o fone pra ouvir (onda 14).
				"por_fone_ouvido_estudo",
				# Onda 20: toca o violao de verdade
				# (orfao do catalogo).
				"tocar_violao",
				# Onda 21: senta/levanta pra ouvir o vinil
				# da prateleira da sala (casa 20).
				"sentar_banco", "levantar_banco",
				# Onda 22: sala do aparador (casa 21) —
				# poltrona, antena da TV e almofada no chao.
				"sentar_poltrona", "levantar_poltrona",
				"ajustar_antena_tv", "pegar_almofada_chao",
				# Onda 23: cesto de revistas do estar
				# superior (casa 22) — cesto pega/pousa e
				# banqueta senta/levanta pra folhear.
				"pegar_cesto_roupa", "pousar_cesto_roupa",
				"sentar_banqueta", "levantar_banqueta",
				# Onda 24: banco com almofadas da varanda
				# leste (casa 23) senta/levanta e a parede
				# sul do pendulo apoia/solta as costas.
				"sentar_banco_quintal",
				"levantar_banco_quintal",
				"encostar_parede", "sair_parede",
				# Onda 25: mobile de conchas na janela norte
				# da sala (casa 24) — tranca da janela abre,
				# luz do quintal apaga e pernas/manga soltam.
				"abrir_tranca_janela", "apagar_luz_quintal",
				"descruzar_pernas", "desenrolar_manga",
				# Onda 28: prateleira de plantas do
				# estar superior (casa 27) — planta rega.
				"regar_planta",
				# Onda 29: teclado musical do quarto
				# superior (casa 28) — dedos nas teclas.
				"digitar_notebook_mesa",
				# Onda 30: bateria do quarto do Marley
				# (casa 29) — baquetas tamborilam.
				"tamborilar_mesa",
				# Onda 31: pebolim do estar superior
				# (casa 30) — varao gira na mao.
				"girar_roda_bicicleta",
				# Onda 32: estojo de violino do quarto do
				# Marley (casa 31) — instrumento sai do
				# suporte/estojo na mao.
				"tirar_violao_suporte"]
			_animacao("marley", String(ciclo_violao[
				(_inspecao_giros - 1) % ciclo_violao.size()]))
		"xicara":
			# Apoia no peitoril e volta a segurar (onda 7).
			var ciclo_xicara: Array = [
				"apoiar_xicara_peitoril",
				"segurar_xicara_janela",
				# Sopra o quente e brinda (onda 9).
				"soprar_sopa_quente", "brindar_copo",
				# Sopra o cafe e lava a xicara (onda 10).
				"soprar_cafe_xicara", "lavar_xicara_pia",
				# Bebe a agua e poe o copo (onda 11).
				"beber_agua_criado_mudo",
				"por_copo_criado_mudo",
				# Torce o pano no balde (onda 12).
				"torcer_pano_balde",
				# Limpa a mesa da varanda (onda 13).
				"limpar_mesa_varanda_pano",
				# Bebe agua da garrafa (onda 14).
				"beber_agua_garrafa_estudo",
				# Onda 18: pousa a xicara na mesa, serve o
				# cafe da garrafa e enche o copo na
				# torneira (onda 17).
				"pousar_xicara_mesa",
				"servir_cafe_garrafa",
				"encher_copo_torneira",
				# Onda 20: serve o cafe e enche o copo.
				"servir_cafe", "encher_copo",
				# Onda 22: canecas penduradas da cozinha
				# (casa 21) — copo no armario, jarra na
				# mesa e forno abre/fecha.
				"guardar_copo_armario", "por_jarra_mesa",
				"abrir_forno", "fechar_forno",
				# Onda 23: cozinha do jantar — alho amassa,
				# bolo parte na mao, assadeira entra no
				# forno e leite sai da geladeira.
				"amassar_alho", "partir_bolo_mao",
				"por_assadeira_forno",
				"tirar_leite_geladeira",
				# Onda 24: prateleira de temperos da
				# divisoria sul da cozinha (casa 23) —
				# leite volta, garrafa bebe, lata come e
				# cadeira da mesa puxa.
				"por_leite_geladeira", "beber_garrafa",
				"comer_lata", "puxar_cadeira_mesa",
				# Onda 25: panelas suspensas sobre a mesa da
				# cozinha (casa 24) — cadeira senta/levanta/
				# empurra e sacola do mercado pousa.
				"sentar_cadeira_cozinha", "levantar_cadeira_cozinha",
				"empurrar_cadeira_mesa", "pousar_sacola_mercado",
				# Onda 29: aquario da cozinha (casa 28)
				# — racao pros peixinhos na prateleira.
				"alimentar_papagaio",
				# Onda 30: telefone fixo da cozinha
				# (casa 29) — monofone no ouvido.
				"atender_celular",
				# Onda 31: cesta de feira da cozinha
				# (casa 30) — carrega pela alca.
				"carregar_sacola_mercado",
				# Onda 32: prateleira de temperos da
				# cozinha (casa 31) — prova o tempero.
				"provar_tempero",
				# Onda 34: liquidificador na mesa da
				# cozinha (casa 33) — suco abre.
				"abrir_garrafa_suco",
				# Onda 35: cafeteira e bule na mesa da
				# cozinha (casa 34) — cafe passa.
				"passar_cafe"]
			_animacao("marley", String(ciclo_xicara[
				(_inspecao_giros - 1) % ciclo_xicara.size()]))
		"janela":
			var ciclo_janela: Array = ["abrir_cortina",
				"fechar_persiana", "limpar_janela",
				"olhar_janela_noite",
				# Planta do peitoril borrifada (onda 9).
				"borrifar_agua_planta",
				# Luz do quintal e estrela (onda 10).
				"acender_luz_quintal",
				"apontar_estrela_ceu",
				# Olha a rua e fecha a tranca (onda 11).
				"olhar_rua_janela",
				"fechar_tranca_janela",
				# Lencol do varal sacode/prende (onda 12).
				"sacudir_lencol_varal",
				"prender_prendedor_varal",
				# Mureta da varanda: olha a rua e apoia
				# os cotovelos (segura onda 13).
				"olhar_rua_mureta",
				"apoiar_cotovelos_mureta",
				# Luminaria da mesa acende/apaga (onda 14).
				"acender_luminaria_mesa",
				"apagar_luminaria_mesa",
				# Onda 18: apaga a luz no interruptor e
				# encolhe os ombros pra noite (onda 17).
				"apagar_luz_interruptor",
				"encolher_ombros",
				# Onda 20: luminaria e planta do estar
				# superior (casa 19).
				"acender_abajur", "apagar_abajur",
				"regar_planta", "podar_planta",
				# Onda 21: catavento na grade da sacada
				# (casa 20) — acena/chama quem passa na rua.
				"acenar_vizinho_rua", "acenar_rua",
				"chamar_vizinho_portao",
				# Onda 22: bandeirinhas na grade da sacada
				# (casa 21) — varal da sacada prende,
				# recolhe e sacode a roupa no vento.
				"pendurar_camisa_varal",
				"recolher_camisa_varal",
				"sacudir_roupa_varal",
				"pendurar_toalha_varal",
				# Onda 23: varanda da samambaia suspensa
				# (casa 22) — luz acende/apaga e a rede
				# balanca/deita no vento da noite.
				"acender_luz_varanda",
				"apagar_luz_varanda", "balancar_rede",
				"deitar_rede",
				# Onda 24: varanda leste do banco com
				# almofadas (casa 23) — rede pendura/
				# desamarra e ventilador de teto liga/
				# desliga na noite.
				"pendurar_rede_varanda",
				"desamarrar_rede_varanda",
				"ligar_ventilador_teto",
				"desligar_ventilador_teto",
				# Onda 25: cantinho de jardinagem da varanda
				# (casa 24) — torneira do jardim abre/fecha,
				# regador enche e horta rega.
				"abrir_torneira_jardim_frente", "fechar_torneira_jardim_frente",
				"encher_regador_torneira_frente", "regar_horta",
				# Onda 28: cabideiro de chapeus da
				# varanda leste (casa 27) — chapeu pendura.
				"pendurar_casaco_cabide",
				# Onda 30: telescopio da sacada
				# (casa 29) — olho no ceu da noite.
				"olhar_ceu_noite",
				# Onda 32: rede de descanso da sacada oeste
				# (casa 31) — balanca com o pe.
				"balancar_rede_varanda_pe",
				# Onda 33: planta pendente na grade da
				# sacada (casa 32) — vaso rega na mao.
				"regar_vaso_varanda",
				# Onda 34: cadeira de balanco no
				# centro-leste da sacada (casa 33).
				"balancar_cadeira_varanda",
				# Onda 35: ventilador de pe no trecho
				# oeste do estar superior (casa 34) —
				# cabeca ajusta na oscilacao.
				"ajustar_ventilador_mesa"]
			_animacao("marley", String(ciclo_janela[
				(_inspecao_giros - 1) % ciclo_janela.size()]))
		"caderno", "desenho":
			# Escreve e dobra a carta (onda 7), em ciclo.
			var ciclo_caderno: Array = ["escrever_caderno",
				"dobrar_carta",
				# Terceiro giro: diario sentado (onda 8).
				"escrever_diario",
				# Lista de compras: anota, confere e
				# guarda no bolso (onda 9).
				"anotar_lista_compras",
				"conferir_lista_compras",
				"guardar_lista_bolso",
				# Recado anotado no caderno (onda 10).
				"anotar_recado_geladeira",
				# Procura a lanterna na gaveta (onda 11).
				"procurar_lanterna_gaveta",
				# Procura a chave de fenda (onda 12).
				"procurar_chave_fenda_caixa",
				# Abre o envelope na pinca (onda 13).
				"abrir_envelope_varanda",
				# Pagina vira e borracha apaga (onda 14).
				"virar_pagina_caderno_estudo",
				"apagar_borracha_caderno",
				# Onda 19: examina a peça com as duas
				# mãos (0,33 m na onda 18; prateleira
				# do quarto da casa 18 ao fundo).
				"examinar_objeto",
				# Onda 20: livros do estar superior e da
				# prateleira do quarto (casas 18-19).
				"pegar_livro", "abrir_livro_estudo_mesa",
				"marcar_pagina_livro_estudo",
				"fechar_livro_estudo_mesa",
				"empilhar_livros_mesa",
				# Onda 22: prateleira de trofeus do quarto
				# (casa 21), estudo ao fundo — caderno abre,
				# sublinha, aponta o lapis e guarda no estojo.
				"abrir_caderno_estudo",
				"sublinhar_caderno_estudo",
				"apontar_lapis_caderno",
				"guardar_lapis_estojo",
				# Onda 23: prateleira de miniaturas do
				# quarto 3 (casa 22), estudo ao fundo —
				# caneta sai do estojo e caderno entra/sai
				# da mochila com ziper fechado.
				"pegar_caneta_estojo",
				"guardar_caderno_mochila_estudo",
				"tirar_caderno_mochila_estudo",
				"fechar_ziper_mochila_estudo",
				# Onda 24: canto do skate/bola/tenis do
				# quarto 3 (casa 23), estudo ao fundo —
				# gaveta abre/fecha e mochila pousa no
				# chao e sai do cabide.
				"abrir_gaveta", "fechar_gaveta",
				"colocar_mochila_chao",
				"tirar_mochila_cabide_quarto",
				# Onda 25: varal de fotos do quarto superior
				# (casa 24), estudo ao fundo — rota no mapa,
				# escada sobe pesado/desce de lado e degrau.
				"seguir_rota_mapa_estudo", "subir_escada_pesado",
				"descer_escada_lado", "levantar_degrau",
				# Onda 27: prateleira alta do quarto 2
				# (casa 26) — livro volta pra prateleira.
				"guardar_livro_estante",
				# Onda 28: mobile de origami do quarto 3
				# (casa 27) — papel dobra na mao.
				"dobrar_carta_bolso",
				# Onda 33: revisteiro ao lado da estante
				# da sala (casa 32) — revista folheia.
				"folhear_livro",
				# Onda 35: caixa de correio na calcada
				# em frente ao muro (casa 34) — carta/
				# jornal sai da caixa.
				"pegar_correio_caixa"]
			_animacao("marley", String(ciclo_caderno[
				(_inspecao_giros - 1) % ciclo_caderno.size()]))
		"mural":
			# Anota, endireita e dobra o recado (onda 7).
			var ciclo_mural: Array = ["escrever_caderno",
				"ajustar_quadro_parede", "dobrar_carta",
				# Recado do mural lido sentado (onda 8).
				"ler_carta_sentado",
				# Receita do mural + lista (onda 9).
				"ler_receita_sentado",
				"anotar_lista_compras",
				# Recado e jornal do mural (onda 10).
				"anotar_recado_geladeira",
				"ler_jornal_sentado",
				# Confere a hora junto ao mural (onda 11).
				"conferir_hora_relogio",
				# Tira o prendedor do varal (onda 12).
				"tirar_prendedor_varal",
				# Pendura a lanterna da varanda (onda 13).
				"pendurar_lanterna_varanda",
				# Post-it cola e mapa aponta (onda 14).
				"colar_postit_parede_estudo",
				"apontar_mapa_parede_estudo",
				# Onda 20: geladeira da cozinha (temperos
				# da casa 19 na parede ao lado).
				"abrir_geladeira", "fechar_geladeira",
				# Onda 21: cozinha do papel-toalha (casa
				# 20) — panela, prova, escorre e fogao.
				"mexer_panela", "provar_comida",
				"escorrer_macarrao", "acender_fogao",
				# Onda 23: quadro de cortica do escritorio
				# superior (casa 22) — post-it sai da
				# cortica e o notebook trabalha ao lado.
				"tirar_postit_parede_estudo",
				"digitar_notebook_mesa",
				"clicar_mouse_mesa", "usar_mouse_mesa",
				# Onda 24: divisoria dos temperos da
				# cozinha (casa 23) ao fundo — vela
				# acende/apaga no sopro, porta escuta
				# e bate.
				"acender_vela", "apagar_vela_sopro",
				"escutar_porta", "bater_porta",
				# Onda 25: cozinha das panelas suspensas
				# (casa 24) ao fundo — chao esfrega, camisa
				# borrifa na tabua e maquina de lavar recebe.
				"esfregar_chao", "borrifar_agua_camisa_tabua",
				"por_roupa_maquina_lavar", "por_sabao_maquina_lavar",
				# Onda 28: nicho com vela e foto do
				# corredor (casa 27) — foto olha de perto.
				"olhar_fotografia",
				# Onda 30: maquina de escrever do estar
				# superior (casa 29) — teclas anotam.
				"anotar_caderno_estudo",
				# Onda 32: caixa de som portatil do estar
				# superior (casa 31) — sintoniza na mao.
				"sintonizar_radio",
				# Onda 33: quadro de recados na divisoria
				# da cozinha (casa 32) — recados leem.
				"examinar_quadro"]
			_animacao("marley", String(ciclo_mural[
				(_inspecao_giros - 1) % ciclo_mural.size()]))
		"bancada":
			# Bancada da garagem: esfrega, revira a gaveta,
			# confere o oleo e abre/fecha o capo do carro
			# (onda 7), em ciclo.
			var ciclo_bancada: Array = ["limpar_janela",
				"procurar_gaveta", "verificar_oleo_carro",
				"abrir_capo_carro", "fechar_capo_carro",
				"trocar_lampada", "passar_pano_chao",
				# Gaveta da bancada: abre e escolhe a
				# ferramenta na pinca (onda 8).
				"abrir_gaveta_talheres",
				"pegar_talher_gaveta",
				# Pote de tempero e casaco no cabide
				# da garagem (onda 9).
				"abrir_pote_tempero",
				"fechar_pote_tempero",
				"pendurar_casaco_cabide",
				"tirar_casaco_cabide",
				# Portao da garagem empurra/puxa (onda 10).
				"empurrar_portao_garagem",
				"puxar_portao_garagem",
				# Tenis da prateleira pega/poe (onda 11).
				"pegar_tenis_prateleira",
				"por_tenis_prateleira",
				# Bancada da garagem (onda 12): caixa de
				# ferramentas, parafuso, prego, serra, lixa.
				"pegar_caixa_ferramentas_bancada",
				"apertar_parafuso_bancada",
				"martelar_prego_bancada",
				"serrar_madeira_bancada",
				"lixar_madeira_bancada",
				# Portao de pedestre tranca/destranca e
				# calcada varre (onda 13).
				"trancar_portao_pedestre",
				"destrancar_portao_pedestre",
				"varrer_calcada_frente",
				# Gaveta de estudo abre/fecha e a
				# calculadora trabalha (onda 14).
				"abrir_gaveta_mesa_estudo",
				"fechar_gaveta_mesa_estudo",
				"usar_calculadora_mesa",
				# Onda 18: amarra o cadarco na bancada/
				# sapateira da garagem (onda 17).
				"amarrar_cadarco",
				# Onda 19: pega a chave do painel de
				# ferramentas (casa 18) e limpa a
				# bancada do pai com o pano.
				"pegar_chave", "limpar_mesa",
				# Onda 20: prateleira alta da garagem
				# (casa 19) pede escada e caixa pousada.
				"pousar_caixa_ferramentas_bancada",
				"pegar_escada_garagem",
				"apoiar_escada_parede",
				# Onda 21: escada de mao, baldes e vassoura
				# do fundo da garagem (casa 20).
				"varrer_garagem_vassoura", "carregar_balde",
				"despejar_balde", "juntar_po_pa_lixo",
				"subir_escada", "descer_escada",
				# Onda 22: mangueira enrolada na parede da
				# garagem (casa 21) — guarda no suporte,
				# torneira abre/fecha e o carro ganha pano.
				"guardar_mangueira_suporte",
				"abrir_torneira_quintal",
				"fechar_torneira_quintal",
				"limpar_parabrisa_carro",
				"passar_cera_carro_pano",
				# Onda 23: caixa de correio no muro do
				# quintal (casa 22) — saco de lixo amarra
				# e vai pro portao, folhas juntam e o
				# quintal varre.
				"amarrar_saco_lixo_calcada",
				"por_saco_lixo_portao",
				"juntar_folhas_calcada", "varrer_quintal",
				# Onda 24: prateleira alta da garagem
				# (casa 23) — luz acende/apaga e a
				# bicicleta do hall enche o pneu e
				# gira a roda.
				"acender_luz_garagem",
				"apagar_luz_garagem",
				"encher_pneu_bicicleta",
				"girar_roda_bicicleta",
				# Onda 25: painel de ferramentas da garagem
				# (casa 24) — espelho/retrovisor ajustam,
				# volante segura e chave de ignicao gira.
				"ajustar_espelho_carro", "olhar_retrovisor",
				"segurar_volante", "girar_chave_ignicao",
				# Onda 29: varas de pesca da garagem
				# (casa 28) — linha/isca amarra na mao.
				"amarrar_sacola",
				# Onda 31: compressor de ar da garagem
				# (casa 30) — mangueira na mao.
				"lavar_calcada_mangueira",
				# Onda 32: caixa de ferramentas e capacete
				# da garagem (casa 31) — procura a chave
				# de fenda na caixa.
				"procurar_chave_fenda_caixa",
				# Onda 33: bicicleta pendurada na parede
				# leste da garagem (casa 32) — sai do
				# gancho e empurra.
				"empurrar_bicicleta",
				# Onda 34: alvo de dardos na parede
				# norte da garagem (casa 33) — mira.
				"mirar_arma",
				# Onda 35: prateleira alta na parede
				# oeste da garagem (casa 34) — caixa
				# etiquetada sai da prateleira.
				"pegar_caixa_papelao"]
			_animacao("marley", String(ciclo_bancada[
				(_inspecao_giros - 1) % ciclo_bancada.size()]))
		"caixinha":
			# Carta guardada na caixinha: abre o envelope
			# na pinca (onda 7), em ciclo.
			var ciclo_caixa: Array = ["abrir_envelope",
				"fechar_garrafa", "procurar_gaveta",
				# Carta da caixinha lida sentado (onda 8).
				"ler_carta_sentado",
				# Caixa de papelao abre/fecha (onda 9).
				"abrir_caixa_papelao",
				"fechar_caixa_papelao",
				# Toalha dobrada junto a caixa (onda 10).
				"dobrar_toalha_mesa",
				# Pijama dobrado na cama (onda 11).
				"dobrar_pijama_cama",
				# Caixa de ferramentas abre/fecha (onda 12).
				"abrir_caixa_ferramentas",
				"fechar_caixa_ferramentas",
				# Carta dobra pro bolso e correio sai da
				# caixa (onda 13).
				"dobrar_carta_bolso",
				"pegar_correio_caixa",
				# Procura na gaveta e tira a
				# calculadora na pinca (onda 14).
				"procurar_gaveta_mesa_estudo",
				"pegar_calculadora_gaveta",
				# Onda 18: celular sai/volta pro bolso
				# junto a caixinha (onda 17).
				"tirar_celular_bolso",
				"guardar_celular_bolso",
				# Onda 19: examina a lembrança com as
				# duas mãos (0,33 m na onda 18).
				"examinar_objeto",
				# Onda 20: tapete/chinelos e cama do
				# quarto (casa 19).
				"sacudir_tapete", "ajeitar_travesseiro",
				"arrumar_cama",
				# Onda 21: bau de cobertores do quarto dos
				# pais (casa 20) — cobertor, roupa e lencol.
				"por_cobertor_cama", "dobrar_roupa",
				"sacudir_travesseiro_cama", "puxar_lencol",
				# Onda 22: penteadeira do quarto dos pais
				# (casa 21) — gola no espelho, pomada,
				# oculos e gaveta do criado-mudo.
				"ajeitar_gola_espelho", "aplicar_pomada",
				"pegar_oculos_criado_mudo",
				"abrir_gaveta_criado_mudo",
				# Onda 23: prateleira suspensa do quarto
				# superior (casa 22) — guarda-roupa
				# abre/fecha e roupa pendura/recolhe.
				"abrir_guarda_roupa", "fechar_guarda_roupa",
				"pendurar_roupa", "recolher_roupa",
				# Onda 24: cadeira com roupa do quarto
				# dos pais (casa 23) — gaveta do criado-
				# mudo fecha e a cama senta/levanta/rola.
				"fechar_gaveta_criado_mudo",
				"sentar_cama_beira",
				"levantar_cama_beira", "rolar_cama",
				# Onda 25: varal de fotos do quarto superior
				# (casa 24) ao fundo — cobertor cobre, degrau
				# senta e escada/garagem descem ao fundo.
				"cobrir_outro_cobertor", "sentar_degrau",
				"descer_escada_garagem_apoiado", "despejar_po_lixo_garagem",
				# Onda 27: cesto de mantas do estar
				# superior (casa 26) — manta dobra.
				"dobrar_cobertor",
				# Onda 29: maquina de costura do quarto
				# dos pais (casa 28) — tecido costura.
				"costurar",
				# Onda 34: mala sobre o guarda-roupa
				# do quarto superior (casa 33) — fecha.
				"fechar_mala",
				# Onda 35: aspirador de po no canto
				# noroeste do quarto 3 (casa 34) —
				# chao limpa junto do aspirador.
				"passar_pano_chao"]
			_animacao("marley", String(ciclo_caixa[
				(_inspecao_giros - 1) % ciclo_caixa.size()]))
		"foto":
			# Enxuga o rosto, olha a foto e endireita o
			# retrato na parede (ondas 6-7), em ciclo.
			var ciclo_foto: Array = ["enxugar_rosto",
				"olhar_fotografia", "ajustar_quadro_parede",
				# Flor junto ao retrato (onda 9).
				"cheirar_flor",
				# Ceu da noite junto ao retrato (onda 10).
				"olhar_ceu_noite",
				# Penteia o cabelo no espelho (onda 11).
				"pentear_cabelo_espelho",
				# Camisa no cabide da lavanderia (onda 12).
				"pendurar_camisa_cabide_lavanderia",
				# Le a carta da varanda (segura onda 13).
				"ler_carta_varanda",
				# Pendura o mapa na parede (onda 14).
				"pendurar_mapa_parede_estudo",
				# Onda 18: segura a foto, esfrega o rosto de
				# cansaco e ajeita a camiseta (onda 17).
				"segurar_fotografia",
				"esfregar_rosto_cansaco",
				"ajustar_camiseta",
				# Onda 20: pega a foto; frascos do
				# banheiro (casa 19) no espelho.
				"pegar_fotografia", "escovar_dentes",
				"lavar_rosto",
				# Onda 21: toalheiro do banheiro (casa 20).
				"pendurar_toalha_banheiro",
				"secar_rosto_toalha_banheiro",
				"enxugar_cabelo_toalha", "lavar_maos",
				# Onda 22: roupao pendurado do banheiro
				# (casa 21) — chuveiro abre/fecha, cabelo
				# lava e maos secam.
				"abrir_chuveiro", "fechar_chuveiro",
				"lavar_cabelo", "secar_maos",
				# Onda 23: pia do banheiro do roupao
				# (casa 21) — torneira abre/fecha, pasta
				# vai pra escova e barba apara no espelho.
				"abrir_torneira_pia_banheiro",
				"fechar_torneira_pia_banheiro",
				"por_pasta_escova_dentes", "aparar_barba",
				# Onda 24: espelho do hall de entrada
				# (casa 23) ao fundo — luz do banheiro
				# acende/apaga e torneira do tanque
				# abre/fecha na lavanderia.
				"acender_luz_banheiro",
				"apagar_luz_banheiro",
				"abrir_torneira_tanque",
				"fechar_torneira_tanque",
				# Onda 25: prateleira de toalhas do banheiro
				# (casa 24) — toalha recolhe do varal, roupa
				# torce no tanque e maquina fecha/esvazia.
				"recolher_toalha_varal", "torcer_roupa_tanque",
				"fechar_tampa_maquina_lavar", "tirar_roupa_maquina_lavar",
				# Onda 27: prateleira de toalhas do
				# banheiro (casa 26) — mao seca na toalha.
				"secar_maos_toalha",
				# Onda 31: prancha de surf do quarto do
				# Marley (casa 30) — apoia encostada.
				"apoiar_parede_descanso",
				# Onda 33: prateleira de trofeus do quarto
				# superior (casa 32) — prateleira limpa.
				"limpar_mesa",
				# Onda 34: varal de fotos na divisoria
				# sul do quarto do Marley (casa 33).
				"prender_prendedor_varal"]
			_animacao("marley", String(ciclo_foto[
				(_inspecao_giros - 1) % ciclo_foto.size()]))
		"quadro":
			# Onda 19: quadro era o único giro de uma
			# ação só repetida — endireita, olha a foto
			# (mãos a 0,28 m na onda 18) e examina.
			var ciclo_quadro: Array = ["ajustar_quadro_parede",
				"olhar_fotografia", "examinar_objeto",
				# Onda 21: quadro do farol sobre a
				# cabeceira (casa 20) examinado e pendurado.
				"examinar_quadro", "pendurar_quadro",
				# Onda 26: mapa emoldurado da parede
				# leste da sala (casa 25) — o ciclo do
				# quadro era o unico parado desde a onda
				# 21 (5 gestos contra 28-57 dos outros):
				# rota segue, pino aponta, mapa pendura,
				# post-it cola/sai ao lado, costas apoiam
				# na parede e a moldura sai na mao.
				"seguir_rota_mapa_estudo",
				"apontar_mapa_parede_estudo",
				"pendurar_mapa_parede_estudo",
				"colar_postit_parede_estudo",
				"tirar_postit_parede_estudo",
				"encostar_parede", "sair_parede",
				"pegar_foto_moldura",
				# Onda 27: pendente sobre a mesinha da
				# sala (casa 26) — lampada troca no giro
				# do quadro (ciclo mais curto, 13).
				"trocar_lampada",
				# Onda 28: quadro de formatura da sala
				# (casa 27) — vidro limpa no giro.
				"limpar_janela",
				# Onda 29: globo terrestre do estar
				# superior (casa 28) — globo gira no eixo.
				"girar_antena_radio",
				# Onda 30: xadrez da mesa do quintal
				# (casa 29) — peca aponta no tabuleiro.
				"apontar_lapis_caderno",
				# Onda 31: cavalete de pintura do quarto
				# superior (casa 30) — pincel na tela.
				"escrever_caderno",
				# Onda 32: tapete de ioga do quarto superior
				# (casa 31) — alonga o pescoco com a mao.
				"alongar_pescoco_mao",
				# Onda 33: mobile de avioezinhos sobre a
				# cabeceira do quarto do Marley (casa 32)
				# — aponta os avioezinhos girando.
				"apontar_estrela_ceu",
				# Onda 34: camera e binoculo no topo
				# da estante da sala (casa 33).
				"examinar_objeto",
				# Onda 35: pintura da Farolandia na
				# parede leste da sala (casa 34) —
				# farol, lua e mar da pintura olham.
				"olhar_ceu_noite"]
			_animacao("marley", String(ciclo_quadro[
				(_inspecao_giros - 1) % ciclo_quadro.size()]))
		"animal":
			# Fruta e semente pro papagaio (ondas 6-7).
			var ciclo_papagaio: Array = ["colher_fruta",
				"oferecer_semente_papagaio",
				# Terceiro giro: assobia pro papagaio
				# (segura onda 8).
				"assobiar_papagaio",
				# Lava a fruta pro papagaio (onda 9).
				"lavar_fruta_torneira",
				# Chama o bicho batendo na coxa (onda 10).
				"chamar_cachorro_quintal",
				# Acena da janela pra rua (onda 11).
				"acenar_janela_rua",
				# Enche o balde no tanque (onda 12).
				"encher_balde_tanque",
				# Chama e acaricia o gato (onda 13).
				"chamar_gato_varanda",
				"acariciar_gato_varanda",
				# Ajeita o fone no ouvido (onda 14).
				"ajustar_fone_ouvido_estudo",
				# Onda 18: acaricia o papagaio e acena de
				# despedida pra ele (onda 17).
				"acariciar_papagaio", "acenar_despedida",
				# Onda 19: chama o papagaio batendo
				# palma — as mãos se encontram desde
				# a correção da onda 18 (0,31 m).
				"bater_palmas",
				# Onda 20: gato da calcada come e bebe.
				"alimentar_gato_calcada",
				"por_agua_gato_tigela",
				# Onda 23: samambaia suspensa da varanda
				# (casa 22) — regador carrega, agua do
				# vaso troca, vaso muda de lugar e folha
				# caida cata do chao.
				"carregar_regador_varanda",
				"trocar_agua_vaso", "trocar_vaso_lugar",
				"catar_folhas_chao",
				# Onda 24: quintal da varanda do banco
				# (casa 23) — racao e agua do cachorro,
				# milho da galinha e limao colhido do pe.
				"por_racao_cachorro",
				"trocar_agua_cachorro",
				"por_milho_galinha", "colher_limao_pe",
				# Onda 25: jardinagem da varanda (casa 24) —
				# galho poda, folhas juntam/despejam no saco
				# e bicicleta empurra pelo quintal.
				"podar_galho_arvore", "juntar_folhas",
				"despejar_folhas_saco", "empurrar_bicicleta",
				# Onda 27: mangueira e ferramentas no
				# muro do quintal (casa 26) — mangueira
				# enrola e pa junta o po.
				"enrolar_mangueira", "juntar_po_pa_lixo",
				# Onda 28: comedouro de passaros do
				# quintal e casinha do cachorro da
				# varanda (casa 27) — agua borrifa na
				# bandeja e o cachorro acaricia.
				"borrifar_agua_planta",
				"acariciar_cachorro",
				# Onda 29: piscina inflavel do quintal
				# leste (casa 28) — mangueira enche.
				"regar_planta_mangueira",
				# Onda 30: cesta de basquete do quintal
				# (casa 29) — mira no aro antes do lance.
				"apontar_longe",
				# Onda 31: pipa empinada sobre o quintal
				# leste (casa 30) — aponta no ceu.
				"apontar_estrela_ceu",
				# Onda 34: cesta de piquenique ao lado
				# da mesa plastica do quintal (casa 33).
				"carregar_balde"]
			_animacao("marley", String(ciclo_papagaio[
				(_inspecao_giros - 1)
				% ciclo_papagaio.size()]))
		"relogio":
			# Cuco alto: alcanca como quem troca a
			# lampada e endireita o relogio (onda 6).
			var ciclo_relogio: Array = ["trocar_lampada",
				"ajustar_quadro_parede",
				# Cuco da cozinha: fecha o armario
				# conferindo o fecho (onda 8).
				"fechar_armario_cozinha",
				# Prato do armario da cozinha (onda 9).
				"pegar_prato_armario",
				"guardar_prato_armario",
				# Xicara do armario da cozinha (onda 10).
				"pegar_xicara_armario",
				"guardar_xicara_armario",
				# Despertador poe/desliga (onda 11).
				"por_despertador_criado_mudo",
				"desligar_despertador_criado_mudo",
				# Maquina de lavar liga/desliga (onda 12).
				"ligar_maquina_lavar",
				"desligar_maquina_lavar",
				# Lanterna da varanda acende/apaga
				# (onda 13).
				"acender_lanterna_varanda",
				"apagar_lanterna_varanda",
				# Luminaria ajusta e cadeira
				# espreguica (onda 14).
				"ajustar_luminaria_mesa",
				"espreguicar_cadeira_estudo",
				# Onda 18: lava as maos na pia da cozinha
				# e seca na toalha (onda 17).
				"lavar_maos_pia", "secar_maos_toalha",
				# Onda 20: porta-chaves do hall (casa 19)
				# destranca/tranca a porta.
				"destrancar_porta", "trancar_porta",
				# Onda 23: cabideiro com chapeus do hall
				# da escada (casa 22) — casaco tira,
				# mochila veste e luz do corredor
				# acende/apaga.
				"tirar_casaco", "vestir_mochila",
				"acender_luz_corredor",
				"apagar_luz_corredor",
				# Onda 24: pendulo da parede sul da sala
				# e chaveiro do hall (casa 23) — porta
				# pesada empurra e celular atende/guarda
				# e sai da tomada.
				"empurrar_porta_pesada",
				"atender_celular", "guardar_celular",
				"tirar_celular_tomada",
				# Onda 25: guarda-chuveiro do hall de entrada
				# (casa 24) — guarda-chuva abre/fecha e o
				# carro da garagem buzina/troca marcha.
				"abrir_guarda_chuva", "fechar_guarda_chuva",
				"buzinar_volante_garagem", "trocar_marcha",
				# Onda 29: porta-chaves do hall (casa 28)
				# — chave pendura no gancho.
				"pendurar_chave",
				# Onda 30: patins do hall (casa 29)
				# — cadarco amarra antes de sair.
				"amarrar_cadarco",
				# Onda 31: cesto de roupa e balanca do
				# banheiro (casa 30) — cesto sai no braco.
				"carregar_cesto_roupa",
				# Onda 32: suporte de guarda-chuvas do hall
				# (casa 31) — pendura no suporte.
				"pendurar_casaco_cabide",
				# Onda 33: skate encostado na parede leste
				# do hall (casa 32) — corrimao segura o
				# equilibrio.
				"segurar_corrimao"]
			_animacao("marley", String(ciclo_relogio[
				(_inspecao_giros - 1)
				% ciclo_relogio.size()]))
	if _inspecao_pode_pegar:
		_inspecao_giro_alvo = wrapf(
			_inspecao_giro_alvo + sentido * 0.65, -PI, PI)
	else:
		_rig.girar_inspecao(sentido * 0.55)
		_rig.girar_inspecao_vertical(sentido * 0.08)
	if _inspecao_tipo == "animal":
		_tocar_extra(Audio.papagaio_reagir("falar", randi() % 3),
			-13.0)
	elif _inspecao_tipo == "instrumento":
		_tocar_extra(Audio.tocar_violao("acorde", "C",
			randi() % 3), -13.0)
	else:
		_tocar_extra(Audio.inspecao_som("girar",
			_material_inspecao(_inspecao_tipo), randi() % 3),
			-17.0)


## Botao Devolver / toque / fim do tempo: fase devolver curta;
## chamar de novo assenta ja (pulavel sem travar).
func _devolver_inspecao() -> void:
	if _inspecao_fase == "":
		return
	if _inspecao_fase == "devolver":
		_encerrar_inspecao()
		return
	_inspecao_fase = "devolver"
	_inspecao_t = 0.55
	# Devolver com o corpo: estende e solta abrindo os dedos;
	# janela fecha com o pulso na trava (ondas 2-3).
	if _inspecao_tipo == "janela":
		_animacao("marley", "fechar_janela")
	elif _inspecao_tipo == "instrumento":
		# Pousa o violao com cuidado (onda 7).
		_animacao("marley", "pousar_violao")
	elif _inspecao_tipo == "foto":
		# Guarda a fotografia de volta (onda 7).
		_animacao("marley", "guardar_fotografia")
	elif _inspecao_tipo in ["caderno", "desenho"]:
		# Caderno volta pra prateleira alcancando alto.
		_animacao("marley", "guardar_livro_estante")
	elif _inspecao_tipo == "xicara":
		# Onda 18: pousa a xicara na mesa soltando os
		# dedos no contato (onda 17), com o som da
		# ceramica na fase do contato, nao no clique.
		_animacao("marley", "pousar_xicara_mesa")
	elif _inspecao_tipo == "animal":
		# Despedida do papagaio: assobio (onda 8).
		_animacao("marley", "assobiar_papagaio")
	elif _inspecao_tipo == "relogio":
		# Cuco conferido: fecha o armario da cozinha.
		_animacao("marley", "fechar_armario_cozinha")
	elif _inspecao_tipo == "caixinha":
		# Fecha as abas da caixa com as palmas (onda 9).
		_animacao("marley", "fechar_caixa_papelao")
	elif _inspecao_tipo in ["quadro", "mural"]:
		# Retrato/quadro volta pra parede endireitado
		# com as duas maos (onda 6).
		_animacao("marley", "ajustar_quadro_parede")
	elif _inspecao_pode_pegar:
		_animacao("marley", "devolver_objeto")
	# Parte de onde a peca esta (giro incluido) pro lugar exato.
	if _inspecao_no != null and _inspecao_pode_pegar:
		_inspecao_para = _inspecao_no.global_transform
	_hud.definir_inspecao("")
	_hud.mostrar_legenda("")
	_tocar_extra(Audio.inspecao_som("devolver",
		_material_inspecao(_inspecao_tipo), randi() % 3), -17.0)


## Objeto volta ao transform original da meta, exato — mesmo se a
## inspecao for interrompida (saida, era, objeto liberado).
func _restaurar_objeto_inspecao() -> void:
	if _inspecao_no != null and is_instance_valid(_inspecao_no) \
			and _inspecao_pode_pegar:
		_inspecao_no.global_transform = _inspecao_de


func _encerrar_inspecao(forcar: bool = false) -> void:
	# Agendada da inspecao nao vaza pro diretor do prologo.
	for i: int in range(_agendadas.size() - 1, -1, -1):
		if String(_agendadas[i][1]).begins_with("inspecao_"):
			_agendadas.remove_at(i)
	_restaurar_objeto_inspecao()
	_apagar_luz_inspecao()
	_inspecao_fase = ""
	_inspecao_t = 0.0
	_inspecao_no = null
	_rig.definir_inspecao(false)
	_hud.definir_inspecao("")
	_hud.mostrar_legenda("")
	_hud.definir_letterbox(false)
	if _corpo_marley != null:
		_corpo_marley.set("gesto_pedido", "expr_neutro")
		if _corpo_marley.has_method("limpar_olhar"):
			_corpo_marley.call("limpar_olhar")
		# Loop/segura da inspecao (folhear, apoiar, espiar...)
		# para aqui; devolver_objeto curto termina sozinho.
		if String(_corpo_marley.get("animacao_atual")) in [
				"folhear_caderno", "abrir_caixinha",
				"examinar_relogio", "apoiar_bancada",
				"espiar_janela", "alimentar_papagaio",
				"pendurar_quadro", "papagaio_mao",
				"pegar_violao", "janela_apoiar",
				"escrever_caderno", "beber_cafe_paisagem",
				"abrir_cortina", "fechar_cortina",
				"limpar_janela", "fechar_garrafa",
				"enxugar_rosto", "procurar_gaveta",
				"trocar_lampada", "varrer_lanterna",
				"passar_pano_chao", "encher_cantil",
				"limpar_oculos", "ajustar_quadro_parede",
				"colher_fruta", "trocar_pilha_radio",
				"parar_degrau_escuta",
				"apoiar_parede_descanso",
				"dedilhar_violao", "olhar_fotografia",
				"segurar_xicara_janela",
				"olhar_janela_noite",
				"oferecer_semente_papagaio",
				"apoiar_xicara_peitoril",
				"tirar_violao_suporte", "pousar_violao",
				"guardar_fotografia", "pegar_foto_moldura",
				"fechar_persiana", "abrir_envelope",
				"dobrar_carta", "verificar_oleo_carro",
				"abrir_capo_carro", "fechar_capo_carro",
				"subir_escada_maos_ocupadas",
				"descer_escada_maos_ocupadas",
				# Loops/segura da onda 8 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"bater_palma_musica", "ler_carta_sentado",
				"escrever_diario", "assobiar_papagaio",
				"olhar_espelho", "fatiar_bolo",
				"encher_jarra_agua", "arrumar_mesa_jantar",
				"tirar_mesa_jantar", "dobrar_cobertor",
				"guardar_roupa_gaveta", "dancar_devagar",
				"girar_par_danca", "encher_regador",
				"carregar_regador", "varrer_varanda",
				"acariciar_cachorro",
				"subir_escada_bandeja",
				"descer_escada_bandeja",
				"carregar_cesto_roupa",
				# Loops/segura da onda 9 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"mexer_arroz_panela", "temperar_salada",
				"lavar_fruta_torneira", "cortar_cebola",
				"descascar_alho", "servir_sopa_tigela",
				"comer_sopa_sentado", "carregar_caixa_papelao",
				"subir_escada_caixa", "descer_escada_caixa",
				"dobrar_camisa_mesa", "passar_ferro_roupa",
				"borrifar_agua_planta", "arranjar_flores_vaso",
				"ler_receita_sentado", "anotar_lista_compras",
				"soprar_sopa_quente", "cheirar_flor",
				"conferir_lista_compras",
				# Loops/segura da onda 10 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"regar_planta_mangueira", "enrolar_mangueira",
				"lavar_roupa_tanque", "carregar_sacola_mercado",
				"subir_escada_sacola", "descer_escada_sacola",
				"guardar_compras_geladeira",
				"esquentar_leite_fogao", "coar_cafe_pano",
				"comer_bolo_sentado", "lavar_xicara_pia",
				"dobrar_toalha_mesa", "ler_jornal_sentado",
				"olhar_ceu_noite", "soprar_cafe_xicara",
				# Loops/segura da onda 11 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"dobrar_pijama_cama", "estender_lencol_cama",
				"ajustar_ventilador_mesa",
				"procurar_lanterna_gaveta",
				"molhar_rosto_pia", "enxaguar_escova_dentes",
				"pentear_cabelo_espelho", "olhar_rua_janela",
				"conferir_hora_relogio",
				# Loops/segura da onda 12 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"limpar_maos_pano_garagem", "torcer_pano_balde",
				"dobrar_lencol_lavanderia",
				"procurar_chave_fenda_caixa",
				"apertar_parafuso_bancada",
				"martelar_prego_bancada",
				"serrar_madeira_bancada",
				"lixar_madeira_bancada", "sacudir_lencol_varal",
				"olhar_espelho_retrovisor_garagem",
				# Loops/segura da onda 13 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"regar_vaso_varanda", "podar_folha_vaso",
				"varrer_calcada_frente",
				"lavar_calcada_mangueira",
				"acariciar_gato_varanda",
				"balancar_rede_varanda_pe",
				"limpar_mesa_varanda_pano",
				"apoiar_cotovelos_mureta",
				"olhar_rua_mureta", "ler_carta_varanda",
				"balancar_cadeira_varanda",
				# Loops/segura da onda 14 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"girar_cadeira_estudo",
				"apoiar_queixo_estudo",
				"ler_livro_estudo_mesa",
				"anotar_caderno_estudo",
				"apagar_borracha_caderno",
				"procurar_gaveta_mesa_estudo",
				"usar_calculadora_mesa",
				"arrumar_mesa_estudo_pano",
				# Loops/curtas da onda 17 nao vazam pra
				# exploracao ao encerrar a inspecao (onda
				# 18); pousar_xicara_mesa fica fora de
				# proposito: e o devolver, termina sozinha
				# como o devolver_objeto de sempre.
				"segurar_fotografia", "acariciar_papagaio",
				"lavar_maos_pia", "secar_maos_toalha",
				"encher_copo_torneira",
				"apagar_luz_interruptor", "acenar_despedida",
				"encolher_ombros", "esfregar_rosto_cansaco",
				"ajustar_camiseta", "amarrar_cadarco",
				"servir_cafe_garrafa",
				"tirar_celular_bolso",
				"guardar_celular_bolso",
				# Loops/segura da onda 19 nao vazam pra
				# exploracao ao encerrar a inspecao.
				"examinar_objeto", "pegar_chave",
				"limpar_mesa", "bater_palmas",
				"cocar_cabeca", "alongar_pescoco_mao",
				# Onda 20: loops/segura novos nao vazam.
				"tocar_violao", "servir_cafe",
				"encher_copo", "acender_abajur",
				"apagar_abajur", "regar_planta",
				"podar_planta", "pegar_livro",
				"abrir_livro_estudo_mesa",
				"marcar_pagina_livro_estudo",
				"fechar_livro_estudo_mesa",
				"empilhar_livros_mesa", "abrir_geladeira",
				"fechar_geladeira",
				"pousar_caixa_ferramentas_bancada",
				"pegar_escada_garagem",
				"apoiar_escada_parede", "sacudir_tapete",
				"ajeitar_travesseiro", "arrumar_cama",
				"pegar_fotografia", "escovar_dentes",
				"lavar_rosto", "alimentar_gato_calcada",
				"por_agua_gato_tigela",
				"destrancar_porta", "trancar_porta",
				# Onda 21: loops/segura novos nao vazam.
				"sentar_banco", "levantar_banco",
				"acenar_vizinho_rua", "acenar_rua",
				"chamar_vizinho_portao", "mexer_panela",
				"provar_comida", "escorrer_macarrao",
				"acender_fogao", "varrer_garagem_vassoura",
				"carregar_balde", "despejar_balde",
				"juntar_po_pa_lixo", "subir_escada",
				"descer_escada", "por_cobertor_cama",
				"dobrar_roupa", "sacudir_travesseiro_cama",
				"puxar_lencol", "pendurar_toalha_banheiro",
				"secar_rosto_toalha_banheiro",
				"enxugar_cabelo_toalha", "lavar_maos",
				"examinar_quadro", "pendurar_quadro",
				# Onda 22: loops/segura novos nao vazam.
				"sentar_poltrona", "levantar_poltrona",
				"ajustar_antena_tv", "pegar_almofada_chao",
				"guardar_copo_armario", "por_jarra_mesa",
				"abrir_forno", "fechar_forno",
				"pendurar_camisa_varal",
				"recolher_camisa_varal",
				"sacudir_roupa_varal",
				"pendurar_toalha_varal",
				"abrir_caderno_estudo",
				"sublinhar_caderno_estudo",
				"apontar_lapis_caderno",
				"guardar_lapis_estojo",
				"guardar_mangueira_suporte",
				"abrir_torneira_quintal",
				"fechar_torneira_quintal",
				"limpar_parabrisa_carro",
				"passar_cera_carro_pano",
				"ajeitar_gola_espelho", "aplicar_pomada",
				"pegar_oculos_criado_mudo",
				"abrir_gaveta_criado_mudo",
				"abrir_chuveiro", "fechar_chuveiro",
				"lavar_cabelo", "secar_maos",
				# Onda 23: loops/segura novos nao vazam.
				"pegar_cesto_roupa", "pousar_cesto_roupa",
				"sentar_banqueta", "levantar_banqueta",
				"amassar_alho", "partir_bolo_mao",
				"por_assadeira_forno",
				"tirar_leite_geladeira",
				"acender_luz_varanda",
				"apagar_luz_varanda", "balancar_rede",
				"deitar_rede", "pegar_caneta_estojo",
				"guardar_caderno_mochila_estudo",
				"tirar_caderno_mochila_estudo",
				"fechar_ziper_mochila_estudo",
				"tirar_postit_parede_estudo",
				"digitar_notebook_mesa",
				"clicar_mouse_mesa", "usar_mouse_mesa",
				"amarrar_saco_lixo_calcada",
				"por_saco_lixo_portao",
				"juntar_folhas_calcada", "varrer_quintal",
				"abrir_guarda_roupa", "fechar_guarda_roupa",
				"pendurar_roupa", "recolher_roupa",
				"abrir_torneira_pia_banheiro",
				"fechar_torneira_pia_banheiro",
				"por_pasta_escova_dentes", "aparar_barba",
				"carregar_regador_varanda",
				"trocar_agua_vaso", "trocar_vaso_lugar",
				"catar_folhas_chao", "tirar_casaco",
				"vestir_mochila", "acender_luz_corredor",
				"apagar_luz_corredor",
				# Onda 24: loops/segura novos nao vazam.
				"sentar_banco_quintal",
				"levantar_banco_quintal",
				"encostar_parede", "sair_parede",
				"por_leite_geladeira", "beber_garrafa",
				"comer_lata", "puxar_cadeira_mesa",
				"pendurar_rede_varanda",
				"desamarrar_rede_varanda",
				"ligar_ventilador_teto",
				"desligar_ventilador_teto",
				"abrir_gaveta", "fechar_gaveta",
				"colocar_mochila_chao",
				"tirar_mochila_cabide_quarto",
				"acender_vela", "apagar_vela_sopro",
				"escutar_porta", "bater_porta",
				"acender_luz_garagem",
				"apagar_luz_garagem",
				"encher_pneu_bicicleta",
				"girar_roda_bicicleta",
				"fechar_gaveta_criado_mudo",
				"sentar_cama_beira",
				"levantar_cama_beira", "rolar_cama",
				"acender_luz_banheiro",
				"apagar_luz_banheiro",
				"abrir_torneira_tanque",
				"fechar_torneira_tanque",
				"por_racao_cachorro",
				"trocar_agua_cachorro",
				"por_milho_galinha", "colher_limao_pe",
				"empurrar_porta_pesada",
				"atender_celular", "guardar_celular",
				"tirar_celular_tomada",
				# Onda 25: loops/segura novos nao vazam.
				"abrir_tranca_janela", "apagar_luz_quintal",
				"descruzar_pernas", "desenrolar_manga",
				"sentar_cadeira_cozinha", "levantar_cadeira_cozinha",
				"empurrar_cadeira_mesa", "pousar_sacola_mercado",
				"abrir_torneira_jardim_frente", "fechar_torneira_jardim_frente",
				"encher_regador_torneira_frente", "regar_horta",
				"seguir_rota_mapa_estudo", "subir_escada_pesado",
				"descer_escada_lado", "levantar_degrau",
				"esfregar_chao", "borrifar_agua_camisa_tabua",
				"por_roupa_maquina_lavar", "por_sabao_maquina_lavar",
				"ajustar_espelho_carro", "olhar_retrovisor",
				"segurar_volante", "girar_chave_ignicao",
				"cobrir_outro_cobertor", "sentar_degrau",
				"descer_escada_garagem_apoiado", "despejar_po_lixo_garagem",
				"recolher_toalha_varal", "torcer_roupa_tanque",
				"fechar_tampa_maquina_lavar", "tirar_roupa_maquina_lavar",
				"podar_galho_arvore", "juntar_folhas",
				"despejar_folhas_saco", "empurrar_bicicleta",
				"abrir_guarda_chuva", "fechar_guarda_chuva",
				"buzinar_volante_garagem", "trocar_marcha",
				# Onda 26: gestos do quadro/mapa nao vazam.
				"apontar_mapa_parede_estudo",
				"pendurar_mapa_parede_estudo",
				"colar_postit_parede_estudo",
				"tirar_postit_parede_estudo",
				"encostar_parede", "sair_parede",
				"pegar_foto_moldura",
				# Onda 27: gestos da casa 26 nao vazam
				# (dobrar/enrolar sao loop no catalogo).
				"trocar_lampada", "guardar_livro_estante",
				"secar_maos_toalha", "dobrar_cobertor",
				"enrolar_mangueira", "juntar_po_pa_lixo",
				# Onda 28: gestos da casa 27 nao vazam
				# (acariciar/regar sao loop no catalogo).
				"limpar_janela", "olhar_fotografia",
				"borrifar_agua_planta",
				"acariciar_cachorro",
				"pendurar_casaco_cabide", "regar_planta",
				"dobrar_carta_bolso",
				# Onda 29: gestos da casa 28 nao vazam
				# (costurar e loop no catalogo; digitar_notebook/
				# regar mangueira/alimentar ja estavam).
				"girar_antena_radio",
				"amarrar_sacola", "pendurar_chave",
				"costurar",
				# Onda 30: gestos da casa 29 nao vazam
				# (olhar ceu/anotar/amarrar/atender ja
				# estavam na lista).
				"tamborilar_mesa", "apontar_longe",
				"apontar_lapis_caderno",
				# Onda 31: apontar a pipa no ceu nao vaza
				# pra exploracao (os outros 6 gestos da
				# casa 30 ja estavam na lista).
				"apontar_estrela_ceu",
				# Onda 32: provar tempero e sintonizar a
				# caixa de som nao vazam (os outros 5
				# gestos da casa 31 ja estavam na lista).
				"provar_tempero", "sintonizar_radio",
				# Onda 33: folhear a revista e segurar o
				# corrimao nao vazam (os outros 5 gestos
				# da casa 32 ja estavam na lista).
				"folhear_livro", "segurar_corrimao",
				# Onda 34: gestos da casa 33 nao vazam
				# (balancar a cadeira, carregar o balde/
				# cesta e examinar o objeto ja estavam na
				# lista; prender o prendedor ja vazava do
				# ciclo da janela).
				"mirar_arma",
				"prender_prendedor_varal",
				"abrir_garrafa_suco", "fechar_mala",
				# Onda 35: gestos da casa 34 nao vazam
				# (ajustar o ventilador, passar o pano
				# e olhar o ceu ja estavam na lista).
				"pegar_correio_caixa", "passar_cafe",
				"pegar_caixa_papelao"]:
			_corpo_marley.parar_animacao()
			_anim_parar_em.erase("marley")
	if _explorando_casa and _saida_exploracao_t < 0.0:
		_marley.set("controle_ativo", true)


## Pós-prólogo compartilhado (fim natural, Pular ou restauração de
## checkpoint): limpa filas/sons da era antes — nenhum som do antes
## (TV, jantar, camada) vaza pro depois —, troca a era, liga capítulo
## + sistemas e devolve câmera/controle. Posição/etapa/fala de entrada
## são de quem chama.
func _preparar_pos_prologo(dados_capitulo: Dictionary = {},
		dados_jogador: Dictionary = {}) -> void:
	_passos = []
	_passo_i = -1
	_em_intervalo_prologo = false
	_intervalo_atual = 0.0
	# A fila do gameplay começa limpa (o respiro final do prólogo já
	# passou; no Pular, a troca imediata é a intenção do jogador).
	_falas.clear()
	_fala_ativa = false
	_em_intervalo_fala = false
	_intervalo_fala_restante = 0.0
	_ultima_fala_texto = ""
	_gestos_remover()
	_gestos.clear()
	_agendadas.clear()
	# Pular no meio de uma animação cíclica (digitar/comer) não pode
	# deixar a pose presa no gameplay.
	_anim_parar_em.clear()
	for nome_anim: String in ["marley", "amaric", "marquise", "josias"]:
		var corpo_anim: Node = _corpo_de(nome_anim)
		if corpo_anim != null and corpo_anim.has_method("parar_animacao"):
			corpo_anim.parar_animacao()
	_parar_voz()
	_cafe_trilha_pendente = false
	if _trilha_noite != null:
		_trilha_noite.sair()
	_som_camada.stop()
	_som_extra.stop()
	_som_ambiente.stop()
	if _sons_espaciais != null:
		_sons_espaciais.parar_todos()
	_tv_flicker_t = 0.0
	if _tv_malha != null and _tv_material_original != null:
		_tv_malha.material_override = _tv_material_original
	_fade_vel = 0.55
	_flash_espera = 0.0
	_mundo.aplicar_era(false)
	_aplicar_grading_depois()
	if _otim != null:
		_otim.reavaliar()
	# Voltou pro gameplay (fim/Pular/checkpoint): política agressiva
	# de LOD de novo; diálogo novo religa via _dizer.
	_definir_cutscene_otim(false)
	# Pickups do pós-bomba aparecem (no prólogo ficam ocultos).
	for id_pickup: String in _pickups.keys():
		var pickup: Dictionary = _pickups[id_pickup]
		(pickup["no"] as Node3D).visible = not bool(pickup["pego"])
	_esconder_familia()
	# Pós-bomba: quem manda no ambiente é a cidade viva (era depois,
	# vento/estalos/silêncio) — sem loop de vento duplicado por cima.
	# No Pular, a troca de era e a sujeira do Marley acontecem aqui.
	_corpo_marley.definir_era("depois")
	_audio_era_area(false, "casa", 0.55)
	if _ambiente_cidade != null:
		_ambiente_cidade.silenciar(false)
	Audio.preaquecer_integracao()
	# Capítulo 1 + sistemas do jogador ligados de verdade: o capítulo
	# recebe os marcos, os sistemas rodam no loop (saúde/radiação/
	# inventário/interação/ruído) e o HUD reage por sinais.
	_capitulo1 = Capitulo1.new()
	if dados_capitulo.is_empty():
		_capitulo1.iniciar({})
	else:
		_capitulo1.carregar_estado(dados_capitulo)
	_jog = _capitulo1.sistemas_jogador()
	if not dados_jogador.is_empty():
		_jog.carregar(dados_jogador)
	_ligar_sistemas()
	_marley.set_physics_process(true)
	_marley.set("controle_ativo", true)
	_fade_alvo = 0.0
	_flash_atual = 0.0
	_hud.definir_letterbox(false)
	_hud.mostrar_legenda("")
	_hud.mostrar_interagir("")
	_rig.definir_yaw(_marley.rotation.y + PI)
	_rig.definir_inspecao(false)
	_rig.definir_janela(false)
	_rig.definir_enquadramento_cinematografico(false)
	_rig.definir_foco_suave(Vector3.ZERO, 0.0)
	_rig.definir_limites_pitch(INF, -INF)
	_rig.definir_limites_comodo(INF, -INF)
	_rig.definir_postura("em_pe")
	_dialogo_cine = false
	_explorando_casa = false
	_restaurar_objeto_inspecao()
	_inspecao_fase = ""
	_cafe_fase = ""
	_saida_exploracao_t = -1.0
	# Câmera de gameplay volta a ser a atual (enquadramento aprovado).
	for no: Node in _rig.find_children("*", "Camera3D", true, false):
		(no as Camera3D).current = true
	if _cam_cut != null:
		_cam_cut.queue_free()
		_cam_cut = null
	_atualizar_falante("")
	_sentar_ator("marley", false)
	# Por último: _atualizar_falante acima ainda enxerga etapa
	# PROLOGO na restauração (FSM troca depois) e religaria o modo.
	_definir_cutscene_otim(false)


## Grading do pós-bomba: quem manda é o perfil único
## visual.aplicar_atmosfera (Frente Z, ligado no mundo pela AK —
## saturação 0,87/contraste 1,05/glow contido por qualidade).
## Esvaziado de propósito: sobrescrever aqui com valores próprios
## desfazia o perfil logo depois do aplicar_era.
func _aplicar_grading_depois() -> void:
	pass


func _terminar_prologo() -> void:
	_preparar_pos_prologo()
	_marley.position = _mundo.pos_spawn
	_marley.rotation = Vector3(0.0, PI * 0.5, 0.0)
	_marley.velocity = Vector3.ZERO
	_corpo_marley.set("agachado", true)
	_marley.position.y = 0.0
	_ir_etapa(Etapa.ESCOMBROS)
	_definir_objetivo("Sai dos escombros.")
	_dizer([["MARLEY: (tossindo) ...Mãe? Pai? ...Alguém?", 4.0]])
	_salvar_checkpoint()


# ---------------------------------------------------------------- diálogos
func _dizer(falas: Array, cutscene: bool = false) -> void:
	# Toda fala entra no fim da fila: nada apaga nem encurta a fala
	# que está na tela (nem cutscene nova, nem fala enfileirada no
	# meio). O relógio da fala atual não é resetado aqui.
	var ja_na_fila: int = _falas.size()
	_falas.append_array(falas)
	# Fila inteira pre-aquecida no worker ja no enfileirar:
	# a primeira fala pode ainda cair no sincrono se tocar no
	# mesmo frame, as seguintes chegam prontas (onda 3).
	# Onda 17: a janela do teto conta da FRENTE da fila
	# total — dialogo enfileirado atras de cutscene longa
	# nao fura o teto nem rouba o worker das proximas falas.
	var teto_pre: int = _teto_preaquecer_voz(Config.nivel_atual())
	var janela_pre: int = clampi(teto_pre - ja_na_fila,
		0, falas.size())
	for i_pre2: int in janela_pre:
		var fala_pre: Array = falas[i_pre2]
		_preaquecer_voz_boca(String(fala_pre[0]),
			maxf(float(fala_pre[1]),
				Prologo.duracao_legenda(String(fala_pre[0]))),
			"neutro")
	# Diálogo (cutscene ou exploração) pede LOD de conversa: foco em
	# quem fala; _processar_falas troca o foco e desliga ao esvaziar.
	if not falas.is_empty():
		_definir_cutscene_otim(true, _foco_da_fala(String(falas[0][0])))
	if cutscene:
		_em_cutscene = true
		_marley.set("controle_ativo", false)
		_hud.mostrar_interagir("Pular ▸")
		# Cutscene de dialogo sem corte seco de apresentacao:
		# letterbox entra animado, enquadramento terços e foco
		# suave em quem fala; saida desfaz tudo animado tambem.
		_dialogo_cine = true
		_hud.definir_letterbox(true)
		_rig.definir_enquadramento_cinematografico(true, 1.0)
	if not falas.is_empty():
		_foco_dialogo(String(falas[0][0]))


## Foco/enquadramento do dialogo: olhar mistura pra quem fala
## (peso contido, sem roubar arraste) e o lado dos tercos alterna
## Marley x interlocutor, como plano/contraplano suave.
func _foco_dialogo(legenda: String) -> void:
	var foco: Node3D = _foco_da_fala(legenda)
	if foco == null:
		return
	var ponto: Vector3 = foco.global_position + Vector3(0, 1.45, 0)
	_rig.definir_foco_suave(ponto, 0.5 if _dialogo_cine else 0.35)
	# Acessibilidade (onda 9): direcao de quem fala na
	# tela (esquerda/frente/direita) lida da camera atual
	# — o rotulo do HUD existia sem ninguem chamar.
	if _hud != null:
		var cam_atual: Camera3D = get_viewport() \
			.get_camera_3d() if is_inside_tree() else null
		if cam_atual != null:
			var para_foco: Vector3 = foco.global_position \
				- cam_atual.global_position
			para_foco.y = 0.0
			if para_foco.length() > 0.05:
				_hud.definir_direcao_fala(clampf(
					cam_atual.global_basis.x.normalized().dot(
						para_foco.normalized()), -1.0, 1.0))
	if _dialogo_cine:
		_rig.definir_enquadramento_cinematografico(true,
			1.0 if foco == _corpo_marley else -1.0)
	# Expressao de quem fala lida da propria fala (texto intacto):
	# rubrica/pontuacao mandam; padrao neutro nao congela o rosto.
	var corpo_foco: Node = foco
	if corpo_foco == _marley:
		corpo_foco = _corpo_marley
	if corpo_foco != null:
		corpo_foco.set("gesto_pedido",
			_expressao_da_fala(legenda))
		# Gesto do conteudo (ondas 2-3) por cima da expressao:
		# a expressao persiste no rosto, o gesto move o corpo.
		# Sentado a mesa nao gesticula em pe (mao no prato manda).
		var gesto_dialogo: String = _gesto_da_fala(legenda)
		if gesto_dialogo != "" \
				and not bool(corpo_foco.get("sentado")):
			corpo_foco.set("gesto_pedido", gesto_dialogo)


func _expressao_da_fala(legenda: String) -> String:
	# Perf (onda 8): leitura pura da legenda cacheada por
	# texto exato (teto 64, despeja metade) — pre-aquecer,
	# falante e envelope nao revarrem a rubrica.
	if _cache_expr_fala.has(legenda):
		_cache_expr_fala_hits += 1
		# Perf (onda 10): hit promove pra cauda (LRU).
		var guardada_expr: String = String(_cache_expr_fala[legenda])
		_cache_expr_fala.erase(legenda)
		_cache_expr_fala[legenda] = guardada_expr
		return guardada_expr
	var resultado: String = _expressao_da_fala_sem_cache(legenda)
	if _cache_expr_fala.size() >= 64:
		for chave: String in _cache_expr_fala.keys().slice(0, 32):
			_cache_expr_fala.erase(chave)
	_cache_expr_fala[legenda] = resultado
	return resultado


func _expressao_da_fala_sem_cache(legenda: String) -> String:
	# So a rubrica (parenteses/colchetes) manda no rosto: a
	# palavra "medo" dentro da fala ("nao tenho medo") nao e a
	# emocao de quem fala. Repertorio das ondas 2-3 incluido.
	var t: String = ""
	var dentro: int = 0
	for i: int in legenda.length():
		var c: int = legenda.unicode_at(i)
		if c == 40 or c == 91:
			dentro += 1
		elif c == 41 or c == 93:
			dentro = maxi(dentro - 1, 0)
		elif dentro > 0:
			t += String.chr(c).to_lower()
	if "pânico" in t or "panico" in t:
		return "expr_panico"
	if "soluçando" in t or "solucando" in t or "de luto" in t:
		return "expr_luto"
	if "ansioso" in t or "ansiosa" in t or "nervoso" in t \
			or "nervosa" in t:
		return "expr_ansiedade"
	if "grato" in t or "grata" in t or "agradec" in t:
		return "expr_gratidao"
	# Rubricas da onda 14 (onda 15), antes dos genericos
	# que roubariam a frase ("determinado a estudar" nao
	# e a determinacao generica, "aliviado do estudo" nao
	# e o desafogo, "com foco" nao e alerta).
	if "determinado a estudar" in t \
			or "determinada a estudar" in t \
			or "determinação no estudo" in t \
			or "determinacao no estudo" in t:
		return "expr_determinacao_estudo"
	if "alívio do estudo" in t or "alivio do estudo" in t \
			or "aliviado do estudo" in t \
			or "aliviada do estudo" in t:
		return "expr_alivio_estudo"
	if "focado no estudo" in t or "focada no estudo" in t \
			or "concentrado" in t or "concentrada" in t \
			or "com foco" in t:
		return "expr_foco_estudo"
	if "interessado" in t or "interessada" in t \
			or "com interesse" in t:
		return "expr_interesse"
	if "compreendendo" in t or "entendendo agora" in t \
			or "com compreensão" in t or "com compreensao" in t:
		return "expr_compreensao"
	if "confuso com" in t or "confusa com" in t \
			or "com confusão" in t or "com confusao" in t:
		return "expr_confusao_estudo"
	if "esforço mental" in t or "esforco mental" in t \
			or "pensando forte" in t:
		return "expr_esforco_mental"
	if "espantado" in t or "espantada" in t \
			or "com espanto" in t:
		return "expr_espanto_estudo"
	if "determinado" in t or "determinada" in t or "decidido" in t:
		return "expr_determinacao"
	if "esperanç" in t or "esperanc" in t:
		return "expr_esperanca"
	if "culpado" in t or "culpada" in t or "envergonhado" in t:
		return "expr_culpa"
	if "frustrado" in t or "frustrada" in t:
		return "expr_frustracao"
	if "irritado" in t or "irritada" in t:
		return "expr_irritacao"
	if "curioso" in t or "curiosa" in t or "intrigado" in t:
		return "expr_curiosidade"
	if "nojo" in t:
		return "expr_nojo"
	if "orgulhoso" in t or "orgulhosa" in t:
		return "expr_orgulho"
	if "ternura" in t or "carinhoso" in t or "carinhosa" in t:
		return "expr_ternura"
	if "sereno" in t or "serena" in t or "calmo" in t \
			or "calma)" in t:
		return "expr_serenidade"
	if "com saudade" in t or "saudoso" in t or "saudosa" in t:
		return "expr_saudade"
	if "desamparado" in t or "desamparada" in t:
		return "expr_desamparo"
	if "teimoso" in t or "teimosa" in t:
		return "expr_teimosia"
	if "impaciente" in t:
		return "expr_impaciencia"
	if "em dúvida" in t or "em duvida" in t or "hesitando" in t:
		return "expr_duvida"
	if "confiante" in t:
		return "expr_confianca"
	if "com sono" in t or "sonolento" in t or "sonolenta" in t \
			or "bocejando" in t:
		return "expr_sono"
	if "com frio" in t or "tremendo de frio" in t:
		return "expr_frio"
	# Rubricas da onda 5 (onda 6).
	if "desesperado" in t or "desesperada" in t:
		return "expr_desespero"
	if "com coragem" in t or "corajoso" in t or "corajosa" in t:
		return "expr_coragem"
	if "com carinho" in t:
		return "expr_carinho"
	if "em alerta" in t or "atento" in t or "atenta" in t:
		return "expr_alerta"
	if "com calor" in t:
		return "expr_calor"
	if "com fome" in t:
		return "expr_fome"
	if "com sede" in t:
		return "expr_sede"
	# Rubricas da onda 6 (onda 7). Dor contida antes do
	# sofrimento generico de ferido/gemendo abaixo.
	if "admirado" in t or "admirada" in t \
			or "com admiração" in t or "com admiracao" in t:
		return "expr_admiracao"
	if "desapontado" in t or "desapontada" in t:
		return "expr_desapontamento"
	if "empolgado" in t or "empolgada" in t:
		return "expr_empolgacao"
	if "constrangido" in t or "constrangida" in t \
			or "sem graça" in t or "sem graca" in t:
		return "expr_constrangimento"
	if "enjoado" in t or "enjoada" in t or "com enjoo" in t:
		return "expr_enjoo"
	if "com pressa" in t or "apressado" in t \
			or "apressada" in t:
		return "expr_pressa"
	if "com dor" in t or "segurando a dor" in t \
			or "dor contida" in t:
		return "expr_dor_contida"
	if "de vigília" in t or "de vigilia" in t \
			or "vigiando" in t:
		return "expr_vigilia"
	# Rubricas da onda 7 (onda 8).
	if "melancólico" in t or "melancolico" in t \
			or "melancólica" in t or "com melancolia" in t:
		return "expr_melancolia"
	if "eufórico" in t or "euforica" in t \
			or "eufórica" in t or "em euforia" in t:
		return "expr_euforia"
	# Intimidade (onda 11) antes da timidez: "intimidade"
	# contem "timida" como substring.
	if "com intimidade" in t or "íntimo" in t or "intimo" in t \
			or "íntima" in t:
		return "expr_intimidade"
	if "tímido" in t or "timida" in t or "tímida" in t \
			or "com timidez" in t:
		return "expr_timidez"
	if "preocupado" in t or "preocupada" in t \
			or "com preocupação" in t:
		return "expr_preocupacao"
	if "assombrado" in t or "assombrada" in t \
			or "com assombro" in t:
		return "expr_assombro"
	if "resignado" in t or "resignada" in t \
			or "com resignação" in t:
		return "expr_resignacao"
	if "satisfeito" in t or "satisfeita" in t \
			or "de barriga cheia" in t:
		return "expr_saciedade"
	if "com desdém" in t or "com desdem" in t \
			or "desdenhoso" in t or "desdenhosa" in t:
		return "expr_desdem"
	# Rubricas da onda 8 (onda 9). Apreensao antes do
	# medo generico de sussurrando abaixo; satisfacao
	# antes da saciedade ja lida acima (satisfeito).
	if "nostálgico" in t or "nostalgico" in t \
			or "nostálgica" in t or "com nostalgia" in t:
		return "expr_nostalgia"
	if "encantado" in t or "encantada" in t \
			or "com encanto" in t:
		return "expr_encanto"
	if "apreensivo" in t or "apreensiva" in t \
			or "com apreensão" in t or "com apreensao" in t:
		return "expr_apreensao"
	if "contemplando" in t or "contemplativo" in t \
			or "em contemplação" in t:
		return "expr_contemplacao"
	if "arrependido" in t or "arrependida" in t \
			or "com arrependimento" in t:
		return "expr_arrependimento"
	if "incrédulo" in t or "incredulo" in t \
			or "incrédula" in t or "com incredulidade" in t:
		return "expr_incredulidade"
	if "satisfeito consigo" in t or "com satisfação" in t \
			or "com satisfacao" in t:
		return "expr_satisfacao"
	if "acolhedor" in t or "acolhedora" in t \
			or "com acolhimento" in t:
		return "expr_acolhimento"
	# Rubricas da onda 9 (onda 10). Hesitacao antes da
	# duvida ja lida acima (hesitando); descanso antes
	# do sono generico de bocejando abaixo.
	if "entusiasmado" in t or "entusiasmada" in t \
			or "com entusiasmo" in t:
		return "expr_entusiasmo"
	if "hesitante" in t or "com hesitação" in t \
			or "com hesitacao" in t:
		return "expr_hesitacao"
	if "protetor" in t or "protetora" in t \
			or "protegendo" in t:
		return "expr_protecao"
	if "se despedindo" in t or "de despedida" in t \
			or "com despedida" in t:
		return "expr_despedida"
	if "de reencontro" in t or "reencontrando" in t \
			or "com reencontro" in t:
		return "expr_reencontro"
	if "com apetite" in t or "apetitoso" in t \
			or "apetitosa" in t:
		return "expr_apetite"
	if "descansado" in t or "descansada" in t \
			or "em descanso" in t:
		return "expr_descanso"
	if "pertencente" in t or "com pertencimento" in t \
			or "em casa" in t:
		return "expr_pertencimento"
	# Rubricas da onda 10 (onda 11). Aperto no peito antes
	# do sofrimento generico; leveza antes da alegria.
	if "aconchegado" in t or "aconchegada" in t \
			or "com aconchego" in t:
		return "expr_aconchego"
	if "inquieto" in t or "inquieta" in t \
			or "com inquietação" in t or "com inquietacao" in t:
		return "expr_inquietacao"
	if "devaneando" in t or "em devaneio" in t \
			or "com devaneio" in t:
		return "expr_devaneio"
	if "cúmplice" in t or "cumplice" in t \
			or "com cumplicidade" in t:
		return "expr_cumplicidade"
	if "estranhando" in t or "com estranheza" in t:
		return "expr_estranheza"
	if "manso" in t or "mansa" in t \
			or "com mansidão" in t or "com mansidao" in t:
		return "expr_mansidao"
	if "aperto no peito" in t or "peito apertado" in t:
		return "expr_aperto_peito"
	if "com leveza" in t or t.strip_edges() == "leve":
		return "expr_leveza"
	# Rubricas da onda 11 (onda 12). Sonolencia com termo
	# proprio (sonolento continua sono, lido acima);
	# abrigo sem "abrigado" (que e obrigado).
	if "em abrigo" in t or "procurando abrigo" in t \
			or "se abrigando" in t:
		return "expr_abrigo"
	if "sobressalto" in t or "com sobressalto" in t:
		return "expr_sobressalto"
	if "com sonolência" in t or "com sonolencia" in t \
			or "olhos pesados" in t:
		return "expr_sonolencia"
	if "com pudor" in t or t.strip_edges() == "pudor":
		return "expr_pudor"
	if "com desvelo" in t or "desvelado" in t \
			or "desvelada" in t:
		return "expr_desvelo"
	if "em quietude" in t or "com quietude" in t:
		return "expr_quietude"
	if "em aguardo" in t or "aguardando" in t:
		return "expr_aguardo"
	# Rubricas da onda 12 (onda 13).
	if "realizado" in t or "realizada" in t \
			or "com realização" in t or "com realizacao" in t:
		return "expr_realizacao"
	if "desafogo" in t or "aliviado" in t or "aliviada" in t \
			or "com alívio" in t or "com alivio" in t:
		return "expr_desafogo"
	if "empenhado" in t or "empenhada" in t \
			or "com empenho" in t:
		return "expr_empenho"
	if "distraído" in t or "distraido" in t \
			or "distraída" in t or "com distração" in t \
			or "com distracao" in t:
		return "expr_distracao"
	if "perplexo" in t or "perplexa" in t \
			or "com perplexidade" in t:
		return "expr_perplexidade"
	if "zeloso" in t or "zelosa" in t or "com zelo" in t:
		return "expr_zelo"
	if "afobado" in t or "afobada" in t \
			or "com afobação" in t or "com afobacao" in t:
		return "expr_afobacao"
	if "relaxado" in t or "relaxada" in t \
			or "em relaxamento" in t:
		return "expr_relaxamento"
	# Rubricas da onda 13 (onda 14). Atencao com termo
	# proprio ("com atencao"): "atento" continua alerta,
	# lido acima.
	if "contente" in t or "com contentamento" in t \
			or "contentamento" in t:
		return "expr_contentamento"
	if "sossegado" in t or "sossegada" in t \
			or "em sossego" in t or "com sossego" in t:
		return "expr_sossego"
	if "na expectativa" in t or "com expectativa" in t \
			or "expectativa" in t:
		return "expr_expectativa"
	if "cordial" in t or "com cordialidade" in t:
		return "expr_cordialidade"
	if "com atenção" in t or "com atencao" in t \
			or "prestando atenção" in t:
		return "expr_atencao"
	if "com receio" in t or "receoso" in t \
			or "receosa" in t:
		return "expr_receio"
	if "descontraído" in t or "descontraido" in t \
			or "descontraída" in t \
			or "com descontração" in t:
		return "expr_descontracao"
	if "com apreço" in t or "com apreco" in t \
			or "apreço" in t:
		return "expr_apreco"
	if "entediado" in t or "entediada" in t:
		return "expr_tedio"
	if "tossindo" in t or "chorando" in t or "gemendo" in t \
			or "ferido" in t:
		return "expr_sofrimento"
	if "rindo" in t or "todos riem" in t or t.strip_edges() == "ri":
		return "expr_alegria"
	if "gritando" in t or "assustado" in t or "?!" in legenda \
			or legenda.count("!") >= 2:
		return "expr_surpresa"
	if "sussurrando" in t or "medo" in t:
		return "expr_medo"
	if "..." in legenda and legenda.count("...") >= 2:
		return "expr_tristeza"
	return "expr_neutro"


## Gesto do diretor lido do conteudo da fala (ondas 2-3): so
## quando a encenacao nao declarou gesto/animacao pro falante.
## Texto intacto — o gesto interpreta, nao edita a fala.
func _gesto_da_fala(legenda: String) -> String:
	# Perf (onda 8): mesmo cache da expressao — gesto e
	# funcao pura do conteudo da legenda.
	if _cache_gesto_fala.has(legenda):
		_cache_gesto_fala_hits += 1
		# Perf (onda 10): hit promove pra cauda (LRU).
		var guardado_gesto: String = String(_cache_gesto_fala[legenda])
		_cache_gesto_fala.erase(legenda)
		_cache_gesto_fala[legenda] = guardado_gesto
		return guardado_gesto
	var resultado: String = _gesto_da_fala_sem_cache(legenda)
	if _cache_gesto_fala.size() >= 64:
		for chave: String in _cache_gesto_fala.keys().slice(0, 32):
			_cache_gesto_fala.erase(chave)
	_cache_gesto_fala[legenda] = resultado
	return resultado


func _gesto_da_fala_sem_cache(legenda: String) -> String:
	var fala: String = Audio.texto_da_fala(legenda).to_lower()
	if fala == "":
		return ""
	# Onda 16: fala de telefone (nao carregar o celular, que
	# segue poe_celular_carregar abaixo) vira o clipe Mixamo
	# falando no celular no falante em pe.
	if "me liga" in fala or "liga pra mim" in fala \
			or "ligando pra" in fala or "no telefone" in fala \
			or "falar no celular" in fala \
			or "falando no celular" in fala \
			or "atende o celular" in fala:
		return "falar_celular_gesto"
	# Gestos da onda 14 lidos do conteudo (onda 15), antes
	# dos genericos que roubariam a frase ("vem pra mesa
	# de estudo" nao e o senta_mesa, "senta pra estudar"
	# nao e o senta_ai, "mostra o notebook" nao e o
	# mostra_isso, "acende a luminaria" nao e acende_luz).
	if "vem pra mesa de estudo" in fala \
			or "vem para a mesa de estudo" in fala:
		return "vem_mesa_estudo"
	if "vem estudar" in fala or "vem pro estudo" in fala \
			or "vem para o estudo" in fala:
		return "vem_estudo"
	if "senta pra estudar" in fala \
			or "senta para estudar" in fala:
		return "senta_estudo"
	if "olha o mapa" in fala or "olha esse mapa" in fala:
		return "olha_mapa"
	if "traz o caderno" in fala or "pega o caderno" in fala:
		return "traz_caderno"
	if "acende a luminária" in fala \
			or "acende a luminaria" in fala \
			or "liga a luminária" in fala:
		return "acende_luminaria_gesto"
	if "põe o fone" in fala or "poe o fone" in fala \
			or "coloca o fone" in fala:
		return "poe_fone_gesto"
	if "mostra o notebook" in fala \
			or "mostra esse notebook" in fala:
		return "mostra_notebook"
	# Gestos da onda 13 lidos do conteudo (onda 14), antes
	# dos genericos que roubariam a frase ("vem pra
	# calcada" nao e o vem_ca, "senta na cadeira" nao e
	# o senta_ai, "acende a lanterna" nao e o
	# traz_lanterna; vem_varanda ja existia da onda 8).
	if "vem pra calçada" in fala \
			or "vem para a calçada" in fala \
			or "vem pra calcada" in fala:
		return "vem_calcada"
	if "traz a carta" in fala or "pega a carta" in fala \
			or "traz o correio" in fala:
		return "traz_carta"
	if "olha o portão" in fala or "olha o portao" in fala \
			or "olha pro portão" in fala:
		return "olha_portao"
	if "chama o gato" in fala or "chama esse gato" in fala:
		return "chama_gato_gesto"
	if "senta na cadeira" in fala \
			or "senta aqui na cadeira" in fala:
		return "senta_cadeira_gesto"
	if "rega o vaso" in fala or "rega a planta" in fala \
			or "rega as plantas" in fala:
		return "rega_vaso_gesto"
	if "acende a lanterna" in fala \
			or "liga a lanterna" in fala:
		return "acende_lanterna_gesto"
	# Gestos da onda 12 lidos do conteudo (onda 13), antes
	# dos genericos que roubariam a frase ("vem pra
	# garagem/lavanderia" nao e o vem_ca, "fecha a
	# garagem" nao e o fecha_porta_gesto).
	if "vem pra garagem" in fala \
			or "vem para a garagem" in fala:
		return "vem_garagem"
	if "traz a ferramenta" in fala \
			or "pega a ferramenta" in fala \
			or "traz a chave de fenda" in fala:
		return "traz_ferramenta"
	if "segura a escada" in fala \
			or "segura essa escada" in fala:
		return "segura_escada"
	if "olha o pneu" in fala or "olha esse pneu" in fala:
		return "olha_pneu"
	if "fecha a garagem" in fala \
			or "fecha o portão da garagem" in fala \
			or "fecha o portao da garagem" in fala:
		return "fecha_garagem_gesto"
	if "vem pra lavanderia" in fala \
			or "vem para a lavanderia" in fala:
		return "vem_lavanderia"
	if "estende a roupa" in fala \
			or "pendura a roupa no varal" in fala \
			or "estende o lençol" in fala \
			or "estende o lencol" in fala:
		return "estende_roupa_gesto"
	if "desliga a máquina" in fala \
			or "desliga a maquina" in fala:
		return "desliga_maquina_gesto"
	# Gestos da onda 11 lidos do conteudo (onda 12), antes
	# dos genericos que roubariam a frase ("vem pro
	# quarto/banheiro" nao e o vem_ca, "senta no peitoril"
	# nao e o senta_ai, "fecha a janela" nao e o
	# fecha_porta_gesto).
	if "vem pro quarto" in fala or "vem para o quarto" in fala:
		return "vem_quarto"
	if "olha a rua" in fala or "olha pra rua" in fala \
			or "olha para a rua" in fala:
		return "olha_rua"
	if "traz a lanterna" in fala or "pega a lanterna" in fala:
		return "traz_lanterna"
	if "põe o celular pra carregar" in fala \
			or "poe o celular pra carregar" in fala \
			or "carrega o celular" in fala:
		return "poe_celular_carregar"
	if "senta no peitoril" in fala \
			or "senta aqui no peitoril" in fala:
		return "senta_peitoril"
	if "fecha a janela" in fala or "tranca a janela" in fala:
		return "fecha_janela_gesto"
	if "acende a luz" in fala or "liga a luz" in fala:
		return "acende_luz_gesto"
	if "vem pro banheiro" in fala \
			or "vem para o banheiro" in fala:
		return "vem_banheiro"
	# Gestos da onda 10 lidos do conteudo (onda 11), antes
	# dos genericos que roubariam a frase ("senta no
	# banco" nao e o senta_ai, "guarda as compras" nao e
	# o guarda_isso, "olha o ceu" nao e o olha_cima).
	if "vem pro banco" in fala or "vem para o banco" in fala \
			or "banco do quintal" in fala:
		return "vem_banco_quintal"
	if "olha o céu" in fala or "olha o ceu" in fala \
			or "olha pro céu" in fala or "olha pro ceu" in fala:
		return "olha_ceu"
	if "traz a sacola" in fala or "traz as sacolas" in fala \
			or "pega a sacola" in fala:
		return "traz_sacola"
	if "guarda as compras" in fala or "guarda a compra" in fala:
		return "guarda_compras"
	if "faz um café" in fala or "faz um cafe" in fala \
			or "faz o café" in fala or "faz o cafe" in fala:
		return "faz_cafe"
	if "senta no banco" in fala or "senta aqui no banco" in fala:
		return "senta_banco"
	if "chama o cachorro" in fala or "chama ele aqui" in fala:
		return "chama_cachorro"
	if "fecha o portão" in fala or "fecha o portao" in fala \
			or "tranca o portão" in fala:
		return "fecha_portao_gesto"
	# Gestos da onda 9 lidos do conteudo (onda 10), antes
	# dos genericos que roubariam a frase ("vem pra
	# cozinha/quintal" nao e o vem_ca, "guarda a caixa"
	# nao e o guarda_isso, "senta na cozinha" nao e o
	# senta_ai).
	if "vem pra cozinha" in fala or "vem para a cozinha" in fala \
			or "vem cá pra cozinha" in fala:
		return "vem_cozinha"
	if "prova isso" in fala or "prova aqui" in fala \
			or "experimenta isso" in fala:
		return "prova_isso"
	if "serve a sopa" in fala or "serve sopa" in fala \
			or "põe a sopa" in fala:
		return "serve_sopa"
	if "brinda comigo" in fala or "um brinde" in fala \
			or "brinde comigo" in fala:
		return "brinda_comigo"
	if "senta na cozinha" in fala \
			or "senta aqui na cozinha" in fala:
		return "senta_cozinha"
	if "guarda a caixa" in fala or "guarda essa caixa" in fala \
			or "fecha a caixa" in fala:
		return "guarda_caixa"
	if "vem pro quintal" in fala or "vem para o quintal" in fala \
			or "vem pra fora" in fala:
		return "vem_quintal"
	if "olha a receita" in fala or "vê a receita" in fala \
			or "le a receita" in fala:
		return "olha_receita"
	# Gestos da onda 8 lidos do conteudo (onda 9), antes
	# dos genericos que roubariam a frase ("escuta o
	# radio" nao e o escuta_so, "vem pra varanda" nao e
	# o vem_ca, "senta na mesa" nao e o senta_ai).
	if "vem jantar" in fala or " tá na mesa" in fala \
			or " ta na mesa" in fala \
			or "jantar tá pronto" in fala:
		return "chama_jantar"
	if "senta na mesa" in fala or "senta pra jantar" in fala:
		return "senta_mesa"
	if "passa isso" in fala or "me passa" in fala \
			or "passa pra cá" in fala:
		return "passa_isso"
	if "olha a foto" in fala or "olha esse retrato" in fala:
		return "olha_foto"
	if "escuta o rádio" in fala or "escuta o radio" in fala \
			or "ouve o rádio" in fala:
		return "escuta_radio"
	if "fecha a porta" in fala or "tranca a porta" in fala:
		return "fecha_porta_gesto"
	if "vem pra varanda" in fala or "vem para a varanda" in fala:
		return "vem_varanda"
	if "cuida do papagaio" in fala \
			or "alimenta o papagaio" in fala:
		return "cuida_papagaio"
	# Gestos da onda 7 lidos do conteudo (onda 8), antes
	# dos genericos que roubariam a frase ("nao olha" nao
	# e o olha_ali, "fala baixo" nao e o silencio_dedo,
	# "vem por aqui" nao e o vem_ca).
	if "olha pra trás" in fala or "olha pra tras" in fala \
			or "olha para trás" in fala:
		return "olha_atras"
	if "fica quieto" in fala or "fica quieta" in fala \
			or "fica calado" in fala:
		return "fica_quieto"
	if "anda logo" in fala or "anda, logo" in fala:
		return "anda_logo"
	if "mostra as mãos" in fala or "mostra as maos" in fala \
			or "mãos pra cima" in fala:
		return "mostra_maos"
	if "senta aí" in fala or "senta ai" in fala \
			or "senta aqui" in fala:
		return "senta_ai"
	if "vem por aqui" in fala or "por aqui, vem" in fala:
		return "vem_por_aqui"
	if "fala baixo" in fala or "fala mais baixo" in fala:
		return "fala_baixo"
	if "não olha" in fala or "nao olha" in fala:
		return "nao_olha"
	# Gestos da onda 6 lidos do conteudo (onda 7), antes
	# dos genericos que roubariam a frase ("espera um
	# pouco" nao e o segura_ai, "abaixa a cabeca" nao e
	# o abaixa_ai de se proteger).
	if "olha pra cima" in fala or "olha para cima" in fala:
		return "olha_cima"
	if "abaixa a cabeça" in fala or "abaixa a cabeca" in fala:
		return "abaixa_cabeca"
	if "chega mais" in fala or "chega perto" in fala:
		return "chega_mais"
	if "espera um pouco" in fala or "espera um minuto" in fala:
		return "espera_um_pouco"
	if "mostra isso" in fala or "me mostra" in fala:
		return "mostra_isso"
	if "esconde isso" in fala:
		return "esconde_isso"
	if "segura firme" in fala:
		return "segura_firme"
	if "solta devagar" in fala or "solta aos poucos" in fala:
		return "solta_devagar"
	if "shhh" in fala or "shh" in fala or "faz silêncio" in fala \
			or "faz silencio" in fala:
		return "silencio_dedo"
	if "espera aí" in fala or "espera ai" in fala \
			or fala.begins_with("espera") or "segura aí" in fala \
			or "segura ai" in fala:
		return "segura_ai"
	if "olha ali" in fala or "olha lá" in fala or "olha la" in fala \
			or "tá vendo" in fala or "ta vendo" in fala:
		return "olha_ali"
	if "por favor" in fala:
		return "por_favor"
	if "desculpa" in fala or "perdão" in fala or "perdao" in fala \
			or "me perdoa" in fala:
		return "desculpa_maos"
	if "calma" in fala and ("respira" in fala or "devagar" in fala):
		return "acalmar_palma"
	if "respira" in fala:
		return "respira_fundo"
	if "prometo" in fala or "juro" in fala:
		return "mao_peito"
	if "tanto faz" in fala:
		return "tanto_faz"
	if "primeiro" in fala and ("depois" in fala or "segundo" in fala):
		return "contar_dedos"
	if "escuta isso" in fala or "ouve isso" in fala:
		return "escuta_isso"
	if "escuta" in fala or "ouve" in fala:
		return "escuta_so"
	# Gestos da onda 5 lidos do conteudo (onda 6).
	if "vem devagar" in fala or "devagar, vem" in fala:
		return "vem_devagar"
	if "para aí" in fala or "para ai" in fala \
			or fala.begins_with("para "):
		return "para_ai"
	if "olha pro chão" in fala or "olha pro chao" in fala \
			or "olha o chão" in fala or "olha o chao" in fala:
		return "olha_chao"
	if "pega isso" in fala:
		return "pega_isso"
	if "guarda isso" in fala:
		return "guarda_isso"
	if "fica perto" in fala or "fica junto" in fala:
		return "fica_perto"
	if "vai na frente" in fala or "vai primeiro" in fala:
		return "vai_na_frente"
	if "vem comigo" in fala or "vem junto" in fala \
			or "me segue" in fala:
		return "vem_comigo"
	if "fica aqui" in fala or "fica aí" in fala \
			or "fica ai" in fala or "não sai daí" in fala \
			or "nao sai dai" in fala:
		return "fica_aqui"
	if "abaixa" in fala or "se abaixa" in fala:
		return "abaixa_ai"
	if "levanta aí" in fala or "levanta ai" in fala \
			or fala.begins_with("levanta"):
		return "levanta_ai"
	if "olha pra mim" in fala or "olha para mim" in fala:
		return "olha_pra_mim"
	if "deixa comigo" in fala or "eu resolvo" in fala:
		return "deixa_comigo"
	if "confia em mim" in fala or fala.begins_with("confia"):
		return "confia_em_mim"
	if "sai da frente" in fala:
		return "sai_da_frente"
	if "vem cá" in fala or "vem ca" in fala:
		return "vem_ca"
	if fala.ends_with("?") and fala.length() < 60:
		return "pergunta_palmas"
	return ""


## Fim/skip de dialogo: cine e foco saem animados (peso do rig),
## letterbox so fecha se foi o dialogo que abriu.
func _limpar_dialogo_cine() -> void:
	_rig.definir_foco_suave(Vector3.ZERO, 0.0)
	_rig.definir_enquadramento_cinematografico(false)
	if _dialogo_cine:
		_dialogo_cine = false
		_hud.definir_letterbox(false)


func _processar_falas(delta: float) -> void:
	# Fase de intervalo: tela sem legenda pelo respiro definido em
	# Prologo.intervalo_entre antes da próxima fala (ou do fim).
	if _em_intervalo_fala:
		_intervalo_fala_restante -= delta
		if _intervalo_fala_restante > 0.0:
			return
		_em_intervalo_fala = false
		if _falas.is_empty():
			_hud.mostrar_interagir("")
			# Diálogo acabou: volta a política de gameplay antes do
			# encadeamento (que pode abrir diálogo novo e religar).
			_definir_cutscene_otim(false)
			_limpar_dialogo_cine()
			if _em_cutscene:
				_em_cutscene = false
				_ao_terminar_cutscene()
			return
	if _falas.is_empty():
		return
	var atual: Array = _falas[0]
	if not _fala_ativa:
		_fala_ativa = true
		_fala_tempo = 0.0
		_hud.mostrar_legenda(String(atual[0]))
		_definir_cutscene_otim(true, _foco_da_fala(String(atual[0])))
		_foco_dialogo(String(atual[0]))
		# Mesma regra do prólogo: voz dentro da legenda, sem vazar
		# pro intervalo; rubrica/WhatsApp/TV não vocalizam nem
		# mexem boca. Quem fala (Marley/Kaick/Marta) ganha a boca
		# sincronizada no envelope da voz (Frente BQ).
		_tocar_voz_com_boca(String(atual[0]),
			maxf(float(atual[1]),
				Prologo.duracao_legenda(String(atual[0]))))
	_fala_tempo += delta
	# Exibição: o tempo do roteiro, nunca menos que o tempo de
	# leitura proporcional ao tamanho da fala (rubrica pura vale o
	# tempo dado — ver _exibicao_fala, Frente BX).
	var exibicao: float = _exibicao_fala(String(atual[0]),
		float(atual[1]))
	if _fala_tempo >= exibicao:
		_ultima_fala_texto = String(atual[0])
		_falas.pop_front()
		_fala_ativa = false
		_fala_tempo = 0.0
		_hud.mostrar_legenda("")
		_desligar_boca()  # intervalo: boca fechada, amplitude -1
		var proxima_texto: String = String(_falas[0][0]) if not _falas.is_empty() else ""
		if Prologo.eh_whatsapp(_ultima_fala_texto) and not Prologo.eh_whatsapp(proxima_texto):
			_hud.fechar_whatsapp()
		# Intervalo mesmo com a fila vazia: se outra fala chegar logo
		# em seguida, ela espera o respiro restante em vez de entrar
		# em cima da anterior; o fim da cutscene também respira.
		_em_intervalo_fala = true
		_intervalo_fala_restante = Prologo.intervalo_entre(_ultima_fala_texto, proxima_texto)
		# Pré-aquece a próxima fala no respiro (síntese fora do frame
		# em que a legenda entra; cache acerta na hora de tocar).
		if not _falas.is_empty():
			_preaquecer_voz_boca(proxima_texto,
				maxf(float(_falas[0][1]),
					Prologo.duracao_legenda(proxima_texto)),
				"neutro")


func _ao_terminar_cutscene() -> void:
	# Pular/fim da fala da morte não avança a história: o reload pro
	# checkpoint já está agendado em _ao_marley_morrer (QA Q).
	if _morte_tratada:
		return
	# Cutscene que termina devolve o controle por padrão; quem
	# encadeia outra cutscene (rádio -> recomposição) desliga de
	# novo no _dizer. Sem isto o encontro com o Kaick (FAROL) nunca
	# devolvia o controle e SUPRIMENTOS nascia em soft-lock (QA Q).
	_marley.set("controle_ativo", true)
	match _etapa:
		Etapa.RADIO:
			_chiado.stop()
			_iniciar_recompor()
		Etapa.RECOMPOR:
			_ir_etapa(Etapa.PORTA)
			_corpo_marley.set("agachado", false)  # levantou (vale no Pular)
			# Pular nao deixa sentado de perna cruzada andando.
			_corpo_marley.set("sentado", false)
			if String(_corpo_marley.get("animacao_atual")) \
					== "sentar_chao_cruzado":
				_corpo_marley.parar_animacao()
				_anim_parar_em.erase("marley")
			_marley.set("controle_ativo", true)
			_definir_objetivo("Sai pra rua. Segue em direção ao farol — e depois, a Barra.")
			_salvar_checkpoint()
		Etapa.RESGATE:
			# Vizinha de pé: checkpoint ANTES da escolha moral (Cena 4).
			_marta.set("agachado", false)
			# De pe, gratidao; Marley levanta do ajoelhado (onda
			# 4) e segura a mao dela (onda 3).
			_marta.set("gesto_pedido", "expr_gratidao")
			_animacao("marley", "levantar_ajoelhado")
			_rota_agendar(1.6, func() -> void:
				if _etapa == Etapa.ESCOLHA:
					_animacao("marley", "segurar_mao"))
			_marley.set("ferido", false)
			_marley.set("controle_ativo", true)
			# Pular a cutscene não pode pular evento: rangeu antes de puxar.
			if _capitulo1.proximo_evento() == "estrutura_rangeu":
				_cap_evento("estrutura_rangeu")
			_cap_evento("vizinha_puxada")
			_ir_etapa(Etapa.ESCOLHA)
			_definir_objetivo("Ela precisa de água, comida e remédio.")
			_salvar_checkpoint()
			_mostrar_escolha_vizinha()
		Etapa.FIM:
			_marley.set("controle_ativo", true)
			_salvar_checkpoint()


func _iniciar_radio() -> void:
	# Rádio no meio dos escombros: Amaric fragmentado, corte definitivo.
	_ir_etapa(Etapa.RADIO)
	_chiado.play()
	_tocar_extra(Audio.radio_fragmento(), -7.0)
	_dizer([
		["[rádio, chiado] AMARIC: Marley*]€\'&/@38: s...corro$2'elaksj...", 4.2],
		["MARLEY: Pai?! Pai, sou eu! Tô aqui, tô vivo!", 3.6],
		["[rádio] AMARIC: ...estou na Barr2&3&&3... tua mãe... o vô...", 4.2],
		["MARLEY: Barra? Barra dos Coqueiros? Fala de novo, tá cortando!", 3.8],
		["[rádio] AMARIC: ...não volta pra— [chiado] ...Kaick... farol...", 4.2],
		["[o rádio morre de vez. Só o chiado, depois nem isso.]", 3.6],
		["MARLEY: Pai? ...Pai!", 3.2],
	], true)
	# Sintoniza o radio com a pinca (onda 4, loop) enquanto a
	# voz fragmenta; duvida no rosto. Quando o radio morre,
	# enxuga o rosto antes da recomposicao. Timers guardados
	# pela etapa: pular a cutscene nao vaza animacao.
	_animacao("marley", "sintonizar_radio")
	if _corpo_marley != null:
		# Apreensao (onda 8) sintonizando o pai.
		_corpo_marley.set("gesto_pedido", "expr_apreensao")
	# Gira a antena escutando (onda 6) entre as
	# sintonias; quando o chiado aperta, troca a pilha
	# na pinca antes de o radio morrer de vez.
	_rota_agendar(7.0, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene:
			_animacao("marley", "girar_antena_radio"))
	_rota_agendar(10.5, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene \
				and _corpo_marley != null:
			# Entre sintonias: hesitacao (onda 9).
			_corpo_marley.set("gesto_pedido",
				"expr_hesitacao"))
	_rota_agendar(12.5, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene \
				and _corpo_marley != null:
			# Chiado nao volta: inquietacao (onda 10)
			# depois da hesitacao entre sintonias.
			_corpo_marley.set("gesto_pedido",
				"expr_inquietacao"))
	_rota_agendar(16.0, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene \
				and _corpo_marley != null:
			# Espera a voz voltar: aguardo (onda 11)
			# depois da inquietacao, antes do radio
			# morrer de vez.
			_corpo_marley.set("gesto_pedido",
				"expr_aguardo"))
	_rota_agendar(21.0, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene \
				and _corpo_marley != null:
			# Chiado sem resposta: perplexidade
			# (onda 12) depois do aguardo, antes da
			# nostalgia do radio morto.
			_corpo_marley.set("gesto_pedido",
				"expr_perplexidade"))
	_rota_agendar(22.5, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene \
				and _corpo_marley != null:
			# Ainda espera a voz voltar: expectativa
			# (onda 13) depois da perplexidade.
			_corpo_marley.set("gesto_pedido",
				"expr_expectativa"))
	_rota_agendar(23.5, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene \
				and _corpo_marley != null:
			# Forca o ouvido no chiado: esforco mental
			# (onda 14) depois da expectativa, antes
			# da nostalgia do radio morto.
			_corpo_marley.set("gesto_pedido",
				"expr_esforco_mental"))
	_rota_agendar(14.0, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene:
			_animacao("marley", "sintonizar_radio"))
	_rota_agendar(19.5, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene:
			_animacao("marley", "trocar_pilha_radio"))
	_rota_agendar(24.0, func() -> void:
		if _etapa == Etapa.RADIO and _em_cutscene:
			# Onda 18: esfrega o rosto de cansaco (onda 17)
			# depois do radio morto, nao so enxuga.
			_animacao("marley", "esfregar_rosto_cansaco")
			if _corpo_marley != null:
				# Radio morto: nostalgia (onda 8).
				_corpo_marley.set("gesto_pedido",
					"expr_nostalgia"))


func _iniciar_recompor() -> void:
	# Marley associa as peças: senta, respira, monta o plano.
	_ir_etapa(Etapa.RECOMPOR)
	_tocar_extra(Audio.violino_recomposicao(), -15.0)
	_corpo_marley.set("agachado", true)
	# Corpo da recomposicao (ondas 2-3): senta de perna cruzada
	# no chao, respira fundo, determinacao no rosto — nao e so
	# agachado generico esperando a fila de falas acabar.
	_animacao("marley", "sentar_chao_cruzado")
	var falas_rec: Array = [
		["MARLEY: Tá. Tá bom. Respira, Marley. Pensa.", 3.8],
		["MARLEY: Eles saíram. Mãe, pai, vô... saíram achando que eu tinha morrido.", 4.6],
		["MARLEY: 'Estou na Barra'. Barra dos Coqueiros. É pra lá que eles foram.", 4.4],
		["MARLEY: E o Kaick... 'farol'. Foi o que deu pra ouvir.", 4.4],
		["MARLEY: Primeiro o Kaick. Depois a Barra. Um passo de cada vez.", 4.2],
		["[ele se levanta devagar, com a foto da família no bolso.]", 3.8],
	]
	_dizer(falas_rec, true)
	if _corpo_marley != null:
		_corpo_marley.set("gesto_pedido", "expr_determinacao")
		_corpo_marley.set("gesto_pedido", "respira_fundo")
	# Corpo entre as falas (onda 4): assoa o nariz depois do
	# choro do radio e aquece as maos no sopro antes de montar
	# o plano. Guardado pela etapa/cutscene (pular nao vaza).
	_rota_agendar(7.0, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene:
			_animacao("marley", "assoar_nariz")
			if _corpo_marley != null:
				# Depois do choro: arrependimento (onda 8).
				_corpo_marley.set("gesto_pedido",
					"expr_arrependimento"))
	# Sentado no chao, troca o curativo (onda 6; a
	# animacao nasce sentada, aqui ele esta sentado).
	_rota_agendar(10.5, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene:
			_animacao("marley", "trocar_curativo")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_dor_contida"))
	_rota_agendar(16.5, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene \
				and _corpo_marley != null:
			# Respiro assentado: descanso (onda 9)
			# antes de montar o plano de pe.
			_corpo_marley.set("gesto_pedido",
				"expr_descanso"))
	_rota_agendar(18.5, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene \
				and _corpo_marley != null:
			# Plano assentou: mansidao (onda 10)
			# depois do descanso, antes de levantar.
			_corpo_marley.set("gesto_pedido",
				"expr_mansidao"))
	_rota_agendar(20.5, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene \
				and _corpo_marley != null:
			# Plano fechado: quietude (onda 11)
			# depois da mansidao, antes de levantar.
			_corpo_marley.set("gesto_pedido",
				"expr_quietude"))
	_rota_agendar(21.5, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene \
				and _corpo_marley != null:
			# Plano montado por ele: realizacao
			# (onda 12) depois da quietude.
			_corpo_marley.set("gesto_pedido",
				"expr_realizacao"))
	_rota_agendar(22.5, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene \
				and _corpo_marley != null:
			# Plano na cabeca: contentamento (onda 13)
			# depois da realizacao, antes de levantar.
			_corpo_marley.set("gesto_pedido",
				"expr_contentamento"))
	_rota_agendar(23.5, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene \
				and _corpo_marley != null:
			# Plano vira rumo: determinacao de estudo
			# (onda 14) depois do contentamento.
			_corpo_marley.set("gesto_pedido",
				"expr_determinacao_estudo"))
	_rota_agendar(14.0, func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene:
			_animacao("marley", "aquecer_maos_sopro")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_frio"))
	# Levanta na rubrica final pelo tempo REAL da fila (exibicao
	# + intervalos), nao num 17s fixo que dessincronizava da
	# legenda quando a formula de leitura mudava.
	var tempo_rec: float = 0.0
	for i_rec: int in falas_rec.size() - 1:
		tempo_rec += _exibicao_fala(String(falas_rec[i_rec][0]),
			float(falas_rec[i_rec][1]))
		tempo_rec += Prologo.intervalo_entre(
			String(falas_rec[i_rec][0]),
			String(falas_rec[i_rec + 1][0]))
	# Aperta o cadarco sentado antes de levantar pra rota
	# (onda 5; levantar_chao limpa o sentado do ajuste).
	_rota_agendar(maxf(tempo_rec - 3.2, 1.0), func() -> void:
		if _etapa == Etapa.RECOMPOR and _em_cutscene:
			_animacao("marley", "ajustar_tenis"))
	var tween: Tween = create_tween()
	tween.tween_interval(maxf(tempo_rec, 1.0))
	tween.tween_callback(func() -> void:
		_corpo_marley.set("agachado", false)
		_animacao("marley", "levantar_chao")
		# Levanta com coragem (onda 5): plano montado.
		_corpo_marley.set("gesto_pedido", "expr_coragem"))


# ---------------------------------------------------------------- interação
func _distancia_de(pos: Vector3) -> float:
	var a: Vector3 = _marley.global_position
	return Vector2(a.x - pos.x, a.z - pos.z).length()


func _atualizar_interacao(forcar: bool = false) -> void:
	if _em_cutscene:
		_interacao_atual = ""
		return
	if _etapa == Etapa.PROLOGO:
		# Prompt do prologo/exploracao e do diretor (Pular,
		# Examinar, Sentar pra jantar, Pegar cafe, Ver a noite):
		# este loop apagava o botao no frame seguinte ao de
		# mostrar, e a exploracao ficava sem como interagir.
		return
	# Throttle por nivel (onda 5): varrer pickups/suprimentos/
	# contaminados/escalada todo frame era custo fixo do
	# capitulo. Baixa ~6x/s, Media ~12x/s, Alta todo frame;
	# mover >0,35m, trocar etapa/evento do capitulo ou forcar
	# (toque no botao) varre na hora — o prompt nao atrasa ao
	# chegar, ao puzzle avancar parado, nem a acao ao tocar.
	var chave_scan: String = str(_etapa)
	if _capitulo1 != null and _etapa in [Etapa.ROTA, Etapa.FAROL,
			Etapa.SUPRIMENTOS, Etapa.COOPERATIVO]:
		chave_scan += ":" + _capitulo1.proximo_evento()
	if not forcar and _interacao_scan_t > 0.0 \
			and chave_scan == _interacao_scan_chave \
			and _marley.global_position.distance_squared_to(
				_interacao_scan_pos) < 0.1225:
		return
	_interacao_scan_t = Otimizacao.intervalo_scan_interacao(
		Config.nivel_atual())
	_interacao_scan_pos = _marley.global_position
	_interacao_scan_chave = chave_scan
	_interacao_scans += 1
	_interacao_atual = ""
	var texto: String = ""
	match _etapa:
		Etapa.ESCOMBROS:
			if _distancia_de(_mundo.pos_spawn) < 2.2:
				_interacao_atual = "escombros"
				texto = "Empurrar os escombros"
		Etapa.PERTENCES:
			# Sistema de interação escolhe o item (distância/frente);
			# item já pego sai do registro em _pegar_item.
			if _jog != null:
				var frente: Vector3 = _marley.global_basis.z
				# Prefixo "item:": escombros/porta/marta (prioridade
				# maior, outras etapas) não roubam o candidato dos
				# pertences — faca/garrafa decidem entre si por
				# distância/olhar/histerese (sistemas/interacao.gd).
				var cand: Dictionary = _jog.interacao.melhor_candidato(
					_marley.global_position, frente, "item:")
				var cand_id: String = String(cand.get("id", ""))
				if cand_id.begins_with("item:"):
					_interacao_atual = cand_id
					texto = String(cand["texto"])
				else:
					# Pertence colado (<1,7m) não some do botão só
					# por estar de costas pro Marley (faca/garrafa a
					# <1m uma da outra): o mais perto não pego entra.
					var melhor_item: float = 1.7
					for id_item: String in ["mochila", "faca",
							"garrafa"]:
						if _pertences.has(id_item) \
								or not _mundo.itens.has(id_item):
							continue
						var dist_item: float = _distancia_de(
							(_mundo.itens[id_item] as Node3D)
								.global_position)
						if dist_item < melhor_item:
							melhor_item = dist_item
							_interacao_atual = "item:" + id_item
							texto = {"mochila": "Pegar a mochila",
								"faca": "Pegar a faca",
								"garrafa": "Pegar a garrafa"}.get(
								id_item, "Pegar")
		Etapa.RADIO:
			# Foto opcional continua coletável até o rádio disparar.
			if not _pertences.has("foto") and _distancia_de((_mundo.itens["foto"] as Node3D).global_position) < 1.7:
				_interacao_atual = "item:foto"
				texto = "Pegar a foto"
		Etapa.PORTA:
			if not _carregando_porta and _distancia_de(_mundo.porta.global_position) < 2.0:
				_interacao_atual = "porta"
				texto = "Pegar a porta de madeira"
			elif _carregando_porta and _marley.global_position.x > 10.6 and _marley.global_position.x < 13.2 and absf(_marley.global_position.z - 6.0) < 4.6:
				_interacao_atual = "ponte"
				texto = "Apoiar a porta sobre o vão"
		Etapa.VOZ:
			if _distancia_de(_mundo.pos_marta) < 2.6:
				_interacao_atual = "marta"
				texto = "Ajudar a vizinha"
		Etapa.ROTA:
			var prox: String = _capitulo1.proximo_evento() \
				if _capitulo1 != null else ""
			if prox in ["viga_pegada", "viga_posicionada"] \
					and _distancia_de(Vector3(58.2, 0, 15.6)) < 3.2:
				_interacao_atual = "rota_viga"
				texto = "Escorar a viga" if prox == "viga_pegada" \
					else "Firmar a viga e passar por baixo"
			elif prox == "carro_arrastado" \
					and _distancia_de(Vector3(59.6, 0, 20.8)) < 3.4:
				_interacao_atual = "rota_carro"
				texto = "Empurrar o carro"
			elif prox == "corda_alcancada" \
					and _distancia_de(Vector3(56.4, 0, 23.4)) < 3.2:
				_interacao_atual = "rota_corda"
				texto = "Segurar na corda"
			elif prox == "madeira_movida" \
					and _distancia_de(Vector3(59.0, 0, 31.4)) < 3.2:
				_interacao_atual = "rota_madeira"
				texto = "Mover a madeira"
		Etapa.FAROL:
			if _capitulo1 != null and _capitulo1.proximo_evento() \
					== "abrigado_atras_do_carro" \
					and _distancia_de(Vector3(59.9, 0, 36.6)) < 3.0:
				_interacao_atual = "rota_abrigo"
				texto = "Se abrigar atrás do carro"
		Etapa.SUPRIMENTOS:
			var melhor_sup: float = 2.2
			for id_sup: String in _suprimentos.keys():
				var sup: Dictionary = _suprimentos[id_sup]
				var dist_sup: float = _distancia_de(
					(sup["no"] as Node3D).global_position)
				if not bool(sup["pego"]) and dist_sup < melhor_sup:
					melhor_sup = dist_sup
					_interacao_atual = "suprimento:" + id_sup
					texto = String(sup["texto"])
			if _interacao_atual == "" and _suprimentos_pegos >= 3 \
					and _distancia_de(Vector3(66.8, 0, 33.0)) < 3.2:
				_interacao_atual = "rota_saida"
				texto = "Mover a estrutura da saída"
		Etapa.COOPERATIVO:
			# Ajudar vale perto da estrutura OU perto do Kaick (se o
			# Marley saiu da zona e voltou por outro ângulo, a ajuda
			# continua alcançável — sem soft-lock de zona).
			if _capitulo1 != null and _capitulo1.proximo_evento() \
					== "ajudou_kaick_atravessar" \
					and (_distancia_de(Vector3(66.8, 0, 33.0)) < 3.6
						or (_kaick != null and _distancia_de(
							_kaick.global_position) < 3.0)):
				_interacao_atual = "rota_ajudar_kaick"
				texto = "Ajudar o Kaick a atravessar"
	# Pickup do mundo (pistola/máscara/kit): depois da interação da
	# etapa (sequência manda), antes do combate — pegar a pistola
	# com contaminado perto não pode virar tiro sem querer.
	if _interacao_atual == "" and _etapa != Etapa.PROLOGO \
			and _jog != null:
		var melhor_pickup: float = 2.0
		for id_pickup: String in _pickups.keys():
			var pickup: Dictionary = _pickups[id_pickup]
			if bool(pickup["pego"]):
				continue
			# Loot da casa (álcool a 1,2m da garrafa) não rouba o botão
			# dos pertences/escombros: sequência da casa manda primeiro,
			# o loot continua lá pra pegar no rádio/porta.
			if pickup.has("item") and _etapa in [Etapa.ESCOMBROS,
					Etapa.PERTENCES]:
				continue
			var dist_pickup: float = _distancia_de(
				(pickup["no"] as Node3D).global_position)
			if dist_pickup < melhor_pickup:
				melhor_pickup = dist_pickup
				_interacao_atual = "pickup:" + id_pickup
				texto = String(pickup["texto"])
	# Combate: contaminado perto + arma equipada, o mesmo botão vira
	# golpe (faca silenciosa; tiro chama o bairro pelo ruído).
	if _interacao_atual == "" and _contaminado_ativo and _jog != null \
			and _jog.inventario.arma_equipada() != "":
		for no: Node in _contaminados:
			if no.visible and no.process_mode != Node.PROCESS_MODE_DISABLED \
					and _distancia_de((no as Node3D).global_position) < 2.1:
				_interacao_atual = "atacar"
				texto = "Golpear com a faca" \
					if _jog.inventario.arma_equipada() == "faca" \
					else "Atirar"
				break
	# Escalada contextual (estilo TLOU): sem interação de etapa na
	# frente, obstáculo escalável oferece Subir/Passar por cima.
	if _interacao_atual == "" and _marley.has_method("detectar_escalada") \
			and bool(_marley.get("controle_ativo")):
		var det: Dictionary = _marley.detectar_escalada()
		if bool(det.get("possivel", false)):
			_interacao_atual = "escalar"
			texto = "Passar por cima" if str(det.get("tipo", "")) == "pequeno" \
				else "Subir"
	# Borda vermelha quando o botão vira golpear/atirar (HUD Frente K).
	_hud.definir_interacao(texto, _interacao_atual == "atacar")


func _interagir() -> void:
	if _etapa == Etapa.PROLOGO and _explorando_casa:
		_interagir_exploracao()
		return
	if _etapa == Etapa.PROLOGO:
		_terminar_prologo()
		return
	if _em_cutscene:
		# Pular: limpa fila e intervalo pendente de uma vez.
		# Onda 17: quem falava nao continua conversando/
		# gesticulando no gameplay, o WhatsApp da fala
		# pulada fecha e a ultima fala registra p/ o
		# intervalo da proxima nao nascer errado.
		if _fala_ativa and not _falas.is_empty():
			_ultima_fala_texto = String(_falas[0][0])
		_parar_voz()
		_atualizar_falante("")
		_hud.fechar_whatsapp()
		_falas.clear()
		_fala_ativa = false
		_em_intervalo_fala = false
		_intervalo_fala_restante = 0.0
		_hud.mostrar_legenda("")
		_hud.mostrar_interagir("")
		_em_cutscene = false
		_definir_cutscene_otim(false)
		_limpar_dialogo_cine()
		_ao_terminar_cutscene()
		return
	# Toque varre agora (onda 5): com scan em throttle a
	# interacao guardada pode ser a anterior (corda no lugar da
	# madeira da fenda — playthrough pegou); a acao e a do
	# ponto onde o jogador esta, nao a do ultimo tick.
	_atualizar_interacao(true)
	match _interacao_atual:
		"atacar":
			_golpear()
		"escombros":
			_animacao("marley", "empurrar")
			# Poeira dos escombros: espirro e tosse no cotovelo.
			_rota_agendar(2.0, func() -> void:
				_animacao("marley", "espirrar"))
			_rota_agendar(4.2, func() -> void:
				if _etapa == Etapa.PERTENCES:
					_animacao("marley", "tossir_cotovelo"))
			# Dois dias embaixo disso: dor contida e um
			# descanso de ombro na parede (onda 6).
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_dor_contida")
			_rota_agendar(7.0, func() -> void:
				if _etapa == Etapa.PERTENCES \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley",
						"apoiar_parede_descanso"))
			_som_espacial(Audio.interagir_empurrar(),
				_marley.global_position, -10.0)
			if _jog != null:
				_jog.emitir_ruido(_marley.global_position,
					"queda_objeto")
			if _capitulo1 != null:
				_capitulo1.registrar_evento("escombros_afastados")
				_capitulo1.registrar_evento("controle_assumido")
			_mundo.escombros_spawn.visible = false
			_corpo_marley.set("agachado", false)
			_ir_etapa(Etapa.PERTENCES)
			_definir_objetivo("Pega o que der pra aproveitar na casa. Mochila, alguma coisa pra se defender, água.")
			_dizer([["MARLEY: Ai... dois dias. Dois dias embaixo disso.", 3.4]])
		"porta":
			# Peso da porta acomoda nos bracos (onda 3).
			_animacao("marley", "segurar_caixa")
			_carregando_porta = true
			_marley.set("carregando_porta", true)
			_som_espacial(Audio.porta_madeira(),
				_marley.global_position, -12.0)
			if _jog != null:
				_jog.emitir_ruido(_marley.global_position, "porta")
			_definir_objetivo("Leva a porta até o vão na rua e apoia ela atravessada.")
		"ponte":
			_apoiar_ponte()
		"marta":
			_iniciar_resgate()
		"rota_viga", "rota_carro", "rota_corda", "rota_madeira", \
				"rota_abrigo", "rota_saida", "rota_ajudar_kaick":
			_interagir_rota(_interacao_atual)
		"escalar":
			if _marley.has_method("iniciar_escalada"):
				_marley.iniciar_escalada()
		_:
			if _interacao_atual.begins_with("item:"):
				_pegar_item(_interacao_atual.trim_prefix("item:"))
			elif _interacao_atual.begins_with("suprimento:"):
				_pegar_suprimento(
					_interacao_atual.trim_prefix("suprimento:"))
			elif _interacao_atual.begins_with("pickup:"):
				_pegar_pickup(_interacao_atual.trim_prefix("pickup:"))


func _pegar_item(id: String) -> void:
	# Já pego não pega de novo: no restore o registro de interagíveis
	# nasce completo e a mochila duplicava comida/kit (QA Q).
	if _pertences.has(id):
		return
	_pertences[id] = true
	_som_espacial(Audio.interagir_pegar(), _marley.global_position, -14.0)
	if _jog != null:
		_jog.interacao.remover("item:" + id)
		# Inventário de verdade: faca equipa, garrafa vira água.
		if id == "faca":
			_jog.inventario.adicionar("faca", 1)
		elif id == "garrafa":
			_jog.inventario.adicionar("agua", 1)
	if _capitulo1 != null and id == "garrafa":
		_capitulo1.adicionar_item("agua", 1)
	var item: Node3D = _mundo.itens[id]
	item.visible = false
	# Cada pertence pede um corpo (ondas 2-3).
	match id:
		"mochila":
			_animacao("marley", "pegar_mochila_chao")
			# Abre no ziper, confere o que sobrou dentro e
			# fecha (onda 5), guardado pela etapa.
			_rota_agendar(3.0, func() -> void:
				if _etapa in [Etapa.PERTENCES, Etapa.RADIO] \
						and not _em_cutscene:
					_animacao("marley", "abrir_mochila"))
			_rota_agendar(6.2, func() -> void:
				if _etapa in [Etapa.PERTENCES, Etapa.RADIO] \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "fechar_mochila"))
		"foto":
			_animacao("marley", "pegar_retrato")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido", "expr_carinho")
		"garrafa":
			_animacao("marley", "pegar_garrafa")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido", "expr_sede")
			# Enxagua a boca de cinza (onda 6) depois
			# de pegar a garrafa.
			_rota_agendar(3.2, func() -> void:
				if _etapa in [Etapa.PERTENCES, Etapa.RADIO] \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "enxaguar_boca"))
		"faca":
			_animacao("marley", "pegar_objeto")
			if _corpo_marley != null:
				# A faca do pai: admiracao (onda 6).
				_corpo_marley.set("gesto_pedido",
					"expr_admiracao")
		_:
			_animacao("marley", "pegar_objeto")
	if id == "mochila":
		# Dentro da mochila: comida + kit médico — é o que a escolha
		# moral da Cena 4 pode entregar (sem isso ela não pesa).
		if _capitulo1 != null:
			_capitulo1.adicionar_item("comida", 1)
			_capitulo1.adicionar_item("kit_medico", 1)
		if _jog != null:
			_jog.inventario.adicionar("comida", 1)
			_jog.inventario.adicionar("kit_medico", 1)
		# Mochila presa ao tronco do Marley (reage ao corpo/escalada).
		var corpo_m: Node = _corpo_marley
		if corpo_m != null and corpo_m.has_method("anexar_mochila"):
			corpo_m.anexar_mochila()
		_dizer([["MARLEY: Minha mochila. Tá... tá inteira, pelo menos.", 3.2]])
	elif id == "faca":
		_dizer([["MARLEY: A faca do pai. Melhor que nada.", 3.0]])
	elif id == "garrafa":
		_dizer([["MARLEY: Água. Não sei há quanto tempo, mas é água.", 3.2]])
	elif id == "foto":
		_dizer([["MARLEY: ...A gente vai se ver de novo. Vai.", 3.6]])
	var faltam: Array = []
	for necessario: String in ["mochila", "faca", "garrafa"]:
		if not _pertences.has(necessario):
			faltam.append(necessario)
	if faltam.is_empty() and _etapa == Etapa.PERTENCES:
		_cap_evento("celular_examinado")  # Cena 1 fecha; placa é a Cena 2
		_ir_etapa(Etapa.RADIO)
		_definir_objetivo("Tem um chiado vindo dos escombros da sala...")
		_dizer([["MARLEY: Que barulho é esse? ...É o rádio do pai.", 3.6]])


func _apoiar_ponte() -> void:
	_animacao("marley", "colocar_caixa_chao")
	_carregando_porta = false
	_marley.set("carregando_porta", false)
	_ponte_pronta = true
	_som_espacial(Audio.porta_madeira(), _marley.global_position, -10.0)
	if _jog != null:
		_jog.emitir_ruido(_marley.global_position, "porta")
	_colocar_ponte(clampf(_marley.global_position.z, 2.6, 9.4))
	_ir_etapa(Etapa.ATRAVESSAR)
	_definir_objetivo("Atravessa com calma. Ela aguenta... eu acho.")
	_dizer([["MARLEY: Se isso quebrar no meio, eu juro que— tá. Vai.", 3.4]])


func _colocar_ponte(z: float) -> void:
	var porta: Node3D = _mundo.porta
	# Porta deitada atravessando o vão, com colisão do tamanho dela.
	porta.global_transform = Transform3D(
		Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
		Vector3(12.7, 0.02, z))  # folha (2,6m) cobre o vão de 13 a 15 com apoio dos dois lados
	var corpo := StaticBody3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.05, 2.6, 0.09)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = Vector3(0, 1.3, 0)
	corpo.add_child(cs)
	porta.add_child(corpo)


func _iniciar_resgate() -> void:
	_ir_etapa(Etapa.RESGATE)
	_marley.look_at(Vector3(_mundo.pos_marta.x, _marley.global_position.y, _mundo.pos_marta.z), Vector3.UP)
	_marley.rotate_y(PI)  # frente do personagem é +Z
	# Falas transcritas da Cena 4 (lacuna marcada no capitulo1.gd:
	# diálogo completo está no chat de 2026-12-16, não inventado aqui).
	_cap_evento("localizou_vizinha")
	_cap_evento("destrocos_retirados")
	_tocar_dialogo_cap("cena4_resgate", true)
	_tocar_dialogo_cap("cena4_pos_resgate")
	# Corpo do resgate (ondas 3-4): ela desamparada sob a viga,
	# ele ajoelha do lado, verifica o pulso, enxuga a lagrima
	# dela, oferece a mao e puxa com o peso do corpo — sequencia
	# encenada, nao dois bonecos esperando a fila de falas.
	# Depois do _dizer: o foco da primeira fala nao apaga a
	# expressao da cena. Timers guardados: pular nao vaza.
	_animacao("marta", "chorar_contido")
	# Sob a viga e dor contida (onda 6); o desespero
	# vem quando ela percebe que nao sai sozinha.
	_marta.set("gesto_pedido", "expr_dor_contida")
	_rota_agendar(3.5, func() -> void:
		if _etapa == Etapa.RESGATE and _em_cutscene:
			_marta.set("gesto_pedido", "expr_desespero"))
	_animacao("marley", "ajoelhar")
	var tempo_resgate: float = _tempo_dialogo_cap(
		"cena4_resgate") + _tempo_dialogo_cap("cena4_pos_resgate")
	_rota_agendar(6.0, func() -> void:
		if _etapa == Etapa.RESGATE and _em_cutscene:
			_animacao("marley", "verificar_pulso"))
	_rota_agendar(9.0, func() -> void:
		if _etapa == Etapa.RESGATE and _em_cutscene:
			_animacao("marley", "verificar_febre"))
	_rota_agendar(12.0, func() -> void:
		if _etapa == Etapa.RESGATE and _em_cutscene:
			_animacao("marley", "enxugar_lagrima_outro")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_carinho"))
	_rota_agendar(maxf(tempo_resgate - 7.0, 13.0), func() -> void:
		if _etapa == Etapa.RESGATE and _em_cutscene:
			_animacao("marley", "oferecer_mao_ajuda"))
	_rota_agendar(maxf(tempo_resgate - 3.5, 14.0), func() -> void:
		if _etapa == Etapa.RESGATE and _em_cutscene:
			_animacao("marley", "puxar_pessoa_chao"))
	_rota_agendar(6.0, func() -> void: _cap_evento("estrutura_rangeu"))
	# Escombros saem do caminho durante a conversa.
	var tween: Tween = create_tween()
	tween.tween_interval(9.0)
	tween.tween_property(_mundo.escombros_marta, "position:y", -1.4, 1.6)
	tween.tween_callback(func() -> void: _mundo.escombros_marta.visible = false)


# ---------------------------------------------------------------- pausa
func _montar_pausa() -> void:
	var camada := CanvasLayer.new()
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	_pausa = PanelContainer.new()
	_pausa.set_anchors_preset(Control.PRESET_CENTER)
	# Tamanho da Frente AC (acessibilidade na pausa): 480x648.
	_pausa.position = Vector2(-240, -324)
	_pausa.custom_minimum_size = Vector2(480, 648)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(28.0)
	_pausa.add_theme_stylebox_override("panel", fundo)
	_pausa.visible = false
	camada.add_child(_pausa)
	# Lista rolável (mesmo desenho das Opções da Frente AL): com
	# acessibilidade + sobrevivência o conteúdo passa de 648 e rola
	# dentro do painel, sem estourar a tela nem encolher toque.
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(424, 592)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pausa.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 16)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista)
	var titulo := Label.new()
	titulo.text = "Pausa"
	titulo.add_theme_font_size_override("font_size", 36)
	lista.add_child(titulo)
	var continuar := Button.new()
	continuar.text = "Continuar"
	continuar.custom_minimum_size = Vector2(400, 64)
	continuar.add_theme_font_size_override("font_size", 28)
	continuar.pressed.connect(_alternar_pausa)
	lista.add_child(continuar)
	var salvar := Button.new()
	salvar.text = "Salvar checkpoint"
	salvar.custom_minimum_size = Vector2(400, 64)
	salvar.add_theme_font_size_override("font_size", 28)
	salvar.pressed.connect(func() -> void: _salvar_checkpoint(true))
	lista.add_child(salvar)
	# Resultado do salvar (salvo/recusado e por quê): sem isto, tocar
	# no prólogo parecia botão quebrado. Nasce vazio, sem ocupar a
	# leitura dos botões; autowrap pra caber no painel estreito.
	_pausa_aviso = Label.new()
	_pausa_aviso.name = "AvisoSalvar"
	_pausa_aviso.text = ""
	_pausa_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pausa_aviso.custom_minimum_size = Vector2(400, 0)
	_pausa_aviso.add_theme_font_size_override("font_size", 23)
	_pausa_aviso.add_theme_color_override("font_color",
		Color(0.9, 0.88, 0.82))
	lista.add_child(_pausa_aviso)
	# Acessibilidade (Frente AC + bônus BT/BU): dificuldade com
	# runtime ligado em _ligar_sistemas — a nota diz "Vale já e fica
	# salvo." — e legenda/vibração também na pausa (segundo arg true):
	# a lista já é rolável, então o custo é só altura de rolagem.
	lista.add_child(_hud.criar_painel_acessibilidade(true, true, true))
	# Sobrevivência (Frente BT/BU): painel legível da HUD no lugar da
	# grade própria — barras do corpo + cartões com motivo. A HUD só
	# apresenta; toque volta por sinal pra _ao_botao_sobrevivencia.
	lista.add_child(_hud.criar_painel_sobrevivencia())
	if not _hud.sobrevivencia_pressionado.is_connected(
			_ao_botao_sobrevivencia):
		_hud.sobrevivencia_pressionado.connect(_ao_botao_sobrevivencia)
	_atualizar_pausa_sobrevivencia()
	var reiniciar := Button.new()
	reiniciar.text = "Reiniciar do zero"
	reiniciar.custom_minimum_size = Vector2(400, 64)
	reiniciar.add_theme_font_size_override("font_size", 28)
	reiniciar.pressed.connect(func() -> void:
		Salvamento.apagar(CAMINHO_SAVE)
		get_tree().paused = false
		get_tree().reload_current_scene())
	lista.add_child(reiniciar)
	var menu := Button.new()
	menu.text = "Voltar ao menu"
	menu.custom_minimum_size = Vector2(400, 64)
	menu.add_theme_font_size_override("font_size", 28)
	menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	lista.add_child(menu)


## Sobrevivência na pausa (Frentes AF+AN, painel BT ligado na BU):
## usos graduais (kit/comida/água/bandagem agem ao longo do tempo) e
## crafting (pano+álcool, kit_incompleto+álcool) nos cartões da HUD.
## O jogo pausa, então usar/fabricar é decisão calma; o efeito gradual
## corre no gameplay, vulnerável, como a AF desenhou. Atualiza só por
## evento (abrir a pausa, usar, fabricar) — nunca por frame; repetido
## idêntico é no-op dentro da HUD.
func _atualizar_pausa_sobrevivencia() -> void:
	if _hud == null:
		return
	if _jog == null:
		# Prólogo: sem sistemas ainda — motivo escrito no cartão, não
		# só depois do toque (BT). Barras omitidas: corpo desconhecido
		# mostra "—", não um 100 inventado.
		var itens_prologo: Dictionary = {}
		for id: String in ["kit_medico", "bandagem", "comida", "agua",
				"fabricar_bandagem", "fabricar_kit"]:
			itens_prologo[id] = {"quantidade": 0, "disponivel": false,
				"motivo": "Disponível depois do prólogo."}
		_hud.atualizar_painel_sobrevivencia({"itens": itens_prologo,
			"aviso": _pausa_aviso_sobrevivencia})
		return
	var itens: Dictionary = {}
	for id: String in ["kit_medico", "bandagem", "comida", "agua"]:
		var qtd: int = _jog.inventario.quantidade(id)
		var disponivel: bool = qtd > 0
		var motivo_uso: String = "" if disponivel else "Nada na mochila."
		# Bandagem em corpo inteiro e sem sangrar é recusada pelo
		# sistema (anti-desperdício): o cartão já diz isso, em vez de
		# deixar tocar pra descobrir.
		if id == "bandagem" and disponivel \
				and not _jog.saude.sangrando() \
				and _jog.saude.hp() >= _jog.saude.hp_max:
			disponivel = false
			motivo_uso = "Sem ferimento pra tratar."
		itens[id] = {"quantidade": qtd, "disponivel": disponivel,
			"motivo": motivo_uso}
	# Crafting: disponivel/motivo da receita real (falta exata, ex.
	# "Falta pano ×1 e álcool ×1.") via receitas() + motivo_falta().
	var receitas_por_id: Dictionary = {}
	for receita: Dictionary in _jog.inventario.receitas():
		receitas_por_id[String(receita.get("id", ""))] = receita
	for par: Array in [["fabricar_bandagem", "bandagem"],
			["fabricar_kit", "kit_medico"]]:
		var receita: Dictionary = receitas_por_id.get(par[1], {})
		var pode: bool = bool(receita.get("pode_fabricar", false))
		var motivo: String = ""
		if not pode:
			motivo = _hud.motivo_falta(receita.get("falta", {}))
			if motivo == "":
				motivo = "Faltam ingredientes."
		itens[par[0]] = {"quantidade": _jog.inventario.quantidade(par[1]),
			"disponivel": pode, "motivo": motivo}
	_hud.atualizar_painel_sobrevivencia({
		"saude": _jog.saude.fracao() * 100.0,
		"fome": _jog.fome(), "sede": _jog.sede(),
		"contaminacao": _jog.radiacao.nivel(),
		"itens": itens, "aviso": _pausa_aviso_sobrevivencia})


func _ao_botao_sobrevivencia(id: String) -> void:
	if _jog == null:
		_pausa_aviso_sobrevivencia = "Disponível depois do prólogo."
		_atualizar_pausa_sobrevivencia()
		return
	var r: Dictionary = {}
	var texto_ok: String = ""
	match id:
		"kit_medico":
			r = _jog.usar_kit_medico_gradual()
			texto_ok = "Kit aplicado — cura e limpa ao longo de 12s."
		"comida":
			r = _jog.comer_gradual()
			texto_ok = "Comendo — o efeito vem aos poucos (45s)."
		"agua":
			r = _jog.beber_agua_gradual()
			texto_ok = "Bebendo água — hidrata aos poucos (20s)."
		"bandagem":
			r = _jog.usar_bandagem()
			texto_ok = "Bandagem aplicada — estanca e cura aos poucos."
		"fabricar_bandagem":
			r = _jog.fabricar("bandagem")
			texto_ok = "Pano + álcool viraram 2 bandagens."
		"fabricar_kit":
			r = _jog.fabricar("kit_medico")
			texto_ok = "Kit completado com o álcool."
	if bool(r.get("aceito", false)):
		_pausa_aviso_sobrevivencia = texto_ok
		# Espelho narrativo do capítulo (escolha moral) acompanha:
		# usar kit/comida/água debita, fabricar kit credita.
		if _capitulo1 != null:
			if id in ["kit_medico", "comida", "agua"] and int(
					_capitulo1.inventario().get(id, 0)) > 0:
				_capitulo1.adicionar_item(id, -1)
			elif id == "fabricar_kit":
				_capitulo1.adicionar_item("kit_medico", 1)
		if id.begins_with("fabricar"):
			_tocar_extra(Audio.interagir_pegar(), -16.0)
			# Fabricar mora no corpo ao sair da pausa (a arvore
			# pausada segura animacao e parar juntos): bandagem
			# costura o pano, kit monta o curativo (onda 4).
			if _corpo_marley != null and String(
					_corpo_marley.get("animacao_atual")) == "":
				# Tira o material da mochila e so entao
				# costura/monta (onda 5; timers da rota andam
				# ao sair da pausa, junto com o corpo).
				_animacao("marley", "tirar_item_mochila")
				_rota_agendar(2.8, func() -> void:
					if _etapa != Etapa.PROLOGO \
							and not _em_cutscene \
							and String(_corpo_marley.get(
								"animacao_atual")) == "":
						_animacao("marley", "costurar"
							if id == "fabricar_bandagem"
							else "fazer_curativo"))
	else:
		# Falta exata quando o sistema a devolve; senão o motivo dele.
		var motivo: String = _hud.motivo_falta(r.get("falta", {}))
		if motivo == "":
			motivo = String(r.get("motivo", "não deu")).capitalize() + "."
		_pausa_aviso_sobrevivencia = motivo
	_atualizar_pausa_sobrevivencia()


func _alternar_pausa() -> void:
	var pausar: bool = not get_tree().paused
	get_tree().paused = pausar
	_pausa.visible = pausar
	# Pausa é tela parada: teto de 30 FPS economiza bateria/calor
	# no iPhone; ao fechar volta ao teto normal (50b).
	if Config.has_method("definir_economia_tela"):
		Config.definir_economia_tela(pausar)
	if pausar and _pausa_aviso != null:
		_pausa_aviso.text = ""  # resultado velho não finge ser novo
	if pausar:
		# Barras/cartões com o estado de agora; aviso de uso anterior
		# não finge ser novo (fome/sede agora têm barra própria).
		_pausa_aviso_sobrevivencia = ""
		_atualizar_pausa_sobrevivencia()


## Fade cinematografico: smootherstep entre o valor atual e o
## alvo (velocidade zero nas pontas). O linear antigo comecava e
## parava com estalo de velocidade — fade "seco" nas bordas.
## Alvo/velocidade novos no meio recomecam do valor de agora.
func _processar_fade(delta: float) -> void:
	if not is_equal_approx(_fade_alvo, _fade_alvo_visto) \
			or not is_equal_approx(_fade_vel, _fade_vel_vista) \
			or (_fade_dur <= 0.0
				and not is_equal_approx(_fade_atual, _fade_alvo)):
		_fade_alvo_visto = _fade_alvo
		_fade_vel_vista = _fade_vel
		_fade_de = _fade_atual
		_fade_dur = absf(_fade_alvo - _fade_de) \
			/ maxf(_fade_vel, 0.01)
		_fade_t = 0.0
	if _fade_dur <= 0.0:
		_fade_atual = _fade_alvo
		return
	_fade_t = minf(_fade_t + delta, _fade_dur)
	var k: float = _fade_t / _fade_dur
	var suave: float = k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
	_fade_atual = lerpf(_fade_de, _fade_alvo, suave)
	if _fade_t >= _fade_dur:
		_fade_atual = _fade_alvo
		_fade_dur = 0.0


# ---------------------------------------------------------------- loop
## Relogio das animacoes nomeadas agendadas (parar_animacao) e
## do virar_180 da inspecao. Roda em TODO contexto (prologo,
## exploracao, cafe, inspecao, dialogo, capitulo): antes so o
## diretor do prologo decrementava, entao loop/segura iniciado
## fora dele (folhear, apoiar, janela, abraco) nunca parava e
## o virar180 da inspecao ficava preso no meio do giro.
func _processar_anim_agendadas(delta: float) -> void:
	for nome_anim: String in _anim_parar_em.keys():
		_anim_parar_em[nome_anim] = float(_anim_parar_em[nome_anim]) - delta
		if float(_anim_parar_em[nome_anim]) <= 0.0:
			_anim_parar_em.erase(nome_anim)
			var corpo_anim: Node = _corpo_de(nome_anim)
			if corpo_anim != null \
					and corpo_anim.has_method("parar_animacao"):
				corpo_anim.parar_animacao()
	if _virar180_t >= 0.0:
		_virar180_t += delta
		var fase180: float = clampf(_virar180_t / 1.0, 0.0, 1.0)
		var graus180: float = 180.0 * fase180
		for par180: Array in _virar180_giro:
			if float(par180[0]) <= fase180:
				graus180 = float(par180[1])
		_marley.rotation.y = _virar180_yaw0 \
			+ _virar180_sinal * deg_to_rad(graus180)
		if fase180 >= 1.0:
			_virar180_t = -1.0


func _process(delta: float) -> void:
	# Relógio de cena (prólogo + falas) com teto por frame: um hitch
	# (rebuild de LOD num corte, síntese de som) não pode comer o
	# tempo de exibição da fala que acabou de entrar nem esticar o
	# respiro anterior — a legenda fica o tempo do roteiro na tela.
	# 0,05s = piso de 20fps; acima disso o delta passa intacto.
	var delta_cena: float = minf(delta, 0.05 * Engine.time_scale)
	if _etapa == Etapa.PROLOGO and _explorando_casa:
		_processar_exploracao(delta)
	elif _etapa == Etapa.PROLOGO:
		_processar_prologo(delta_cena)
	# Animacoes agendadas e gestos de raiz andam fora do diretor
	# tambem (exploracao/capitulo); no diretor o _processar_prologo
	# ja aplica gestos entre remover/movimentos, sem dobrar.
	_processar_anim_agendadas(delta_cena \
		if _etapa == Etapa.PROLOGO and not _explorando_casa else delta)
	if _etapa != Etapa.PROLOGO or _explorando_casa:
		_gestos_aplicar(delta)
	_processar_fade(delta)
	_hud.definir_fade(_fade_atual)
	if _flash_espera > 0.0:
		_flash_espera -= delta
	else:
		_flash_atual = maxf(0.0, _flash_atual - delta * 1.4)
	_hud.definir_flash(_flash_atual)
	_processar_falas(delta_cena)
	_atualizar_boca(delta)  # envelope da voz no falante (BQ)
	_interacao_scan_t = maxf(0.0, _interacao_scan_t - delta)
	_atualizar_interacao()
	# Porta carregada acompanha a frente do Marley.
	if _carregando_porta:
		var frente: Vector3 = _marley.global_basis.z
		frente.y = 0.0
		frente = frente.normalized()
		var porta_pos: Vector3 = _marley.global_position \
			+ frente * 0.62 + Vector3(0, -0.12, 0)
		# Perf (onda 10): porta assentada (parado
		# segurando) nao reescreve o transform.
		if porta_pos != _porta_pos_vista \
				or _marley.rotation.y != _porta_yaw_visto:
			_porta_pos_vista = porta_pos
			_porta_yaw_visto = _marley.rotation.y
			_mundo.porta.global_position = porta_pos
			_mundo.porta.rotation = Vector3(-0.12,
				_marley.rotation.y, 0.0)
			_porta_escritas += 1
	# Ducking do ambiente sob diálogo: fala na tela abaixa a cidade,
	# intervalo respira com ela de volta.
	var dialogo_agora: bool = _fala_ativa or \
			(_etapa == Etapa.PROLOGO and not _em_intervalo_prologo)
	if dialogo_agora != _dialogo_audio:
		_dialogo_audio = dialogo_agora
		if _ambiente_cidade != null:
			_ambiente_cidade.definir_dialogo(dialogo_agora)
		if _trilha_noite != null:
			_trilha_noite.definir_dialogo(dialogo_agora)
	# Ducking também no extra/camada (risada, avião, tensão): ataque
	# rápido sob a fala, volta lenta no intervalo — mesmo desenho do
	# ambiente da cidade, sem pisar na legenda.
	var duck_alvo: float = 0.45 if dialogo_agora else 1.0
	var taxa_duck: float = 5.0 if duck_alvo < _duck_fator else 1.6
	_duck_fator = move_toward(_duck_fator, duck_alvo, taxa_duck * delta)
	# Perf (onda 9): duck assentado nao recalcula o dB
	# todo frame (linear_to_db so quando o fator muda).
	if not is_equal_approx(_duck_fator, _duck_fator_cache):
		_duck_fator_cache = _duck_fator
		_duck_db_cache = linear_to_db(maxf(_duck_fator, 0.001))
	var duck_db: float = _duck_db_cache
	# Perf (onda 7): volume_db assentado nao reescreve o
	# player todo frame (duck parado = escrita zero).
	if _som_extra.playing:
		# Explosão isenta (BI): mantém os −1 dB mesmo com a legenda
		# na tela; todo o resto segue duckado como sempre.
		var vol_extra: float = _extra_db if _extra_sem_duck \
			else _extra_db + duck_db
		if absf(_som_extra.volume_db - vol_extra) > 0.05:
			_som_extra.volume_db = vol_extra
			_escritas_volume += 1
	elif _extra_sem_duck:
		_extra_sem_duck = false  # estrondo acabou: isenção não vaza
	if _som_camada.playing and _etapa == Etapa.PROLOGO:
		var vol_camada: float = _camada_db + duck_db
		if absf(_som_camada.volume_db - vol_camada) > 0.05:
			_som_camada.volume_db = vol_camada
			_escritas_volume += 1
	# Gatilhos da sequência.
	var pos: Vector3 = _marley.global_position
	# Área do ambiente segue o Marley no pós-bomba (casa/rua/mercado/
	# canal); crossfade só em mudança de área.
	if _etapa != Etapa.PROLOGO:
		var area: String = "rua"
		if pos.x > -5.5 and pos.x < 5.5 and pos.z < -6.0 and pos.z > -16.0:
			area = "casa"
		elif pos.x > 50.0 and pos.z > 12.0:
			area = "canal"  # avenida/praça do farol: vento e mar
		elif pos.x > 28.0:
			area = "mercado"
		elif pos.z > 16.0 or pos.z < -18.0:
			area = "canal"
		_audio_era_area(false, area, 0.55 if area == "casa" else 1.0)
		_atualizar_sistemas(delta, area)
	if _etapa == Etapa.RADIO and not _em_cutscene and _mundo.radio != null and _distancia_de(_mundo.radio.global_position) < 1.9:
		_iniciar_radio()
	if _etapa == Etapa.ATRAVESSAR and pos.x > 16.2:
		_ir_etapa(Etapa.VOZ)
		_definir_objetivo("Tem alguém chamando entre os escombros. Segue a voz.")
		_cap_evento("chegou_ao_bloqueio")
		_cap_evento("ouviu_toc_toc")
		_tocar_dialogo_cap("cena4_voz")
	if _etapa == Etapa.MERCADO and not _contaminado_ativo and pos.x > 27.0:
		_ativar_contaminados()
	_processar_rota(delta, pos)
	# Caiu na vala: objetivo ajuda sem punir (rampa de entulho no canto sul).
	if pos.y < -1.2 and _etapa in [Etapa.PORTA, Etapa.ATRAVESSAR]:
		_definir_objetivo("Sobe pela rampa de entulho no canto da vala.")


## Loop dos sistemas + IA + luz no pós-bomba. Saúde/inventário pelo
## fachada; radiação pelo capítulo (que delega pra radiacao.gd e
## mantém o nível do capítulo em sincronia — sem contar em dobro).
## Área comercial irradia (0,6/s do roteiro); fora dela, ar limpo.
func _atualizar_sistemas(delta: float, area: String) -> void:
	if _jog == null:
		return
	# Arma na mão sobrevive a rebuild de LOD/era do corpo: confere
	# 1x/s (barato) e recria o anexo se a raiz antiga foi liberada.
	_arma_mao_t -= delta
	if _arma_mao_t <= 0.0:
		_arma_mao_t = Otimizacao.intervalo_arma_mao(
			Config.nivel_atual())
		_sincronizar_arma_mao()
	# Sistemas lentos (onda 5): saude gradual/contaminacao/
	# necessidades acumulam o delta e rodam na taxa do nivel
	# com o total exato — mesmo efeito, menos chamadas/frame.
	# Inventario (efeitos com relogio proprio) segue por frame.
	_jog.inventario.atualizar(delta)
	_sistemas_lentos_t += delta
	var intervalo_lento: float = \
		Otimizacao.intervalo_sistemas_lentos(Config.nivel_atual())
	if _sistemas_lentos_t >= intervalo_lento:
		var delta_lento: float = _sistemas_lentos_t
		_sistemas_lentos_t = 0.0
		_sistemas_lentos_rodadas += 1
		_jog.saude.atualizar(delta_lento)
		if _capitulo1 != null:
			_capitulo1.atualizar_contaminacao(delta_lento,
				area == "mercado", false)
		_jog.atualizar_necessidades(delta_lento)
	# Luz de preenchimento do rosto: interior pede mais, rua menos —
	# transição suave (olho adaptando), nunca rosto apagado.
	var alvo_luz: float = 0.30
	match area:
		"casa": alvo_luz = 0.55
		"mercado": alvo_luz = 0.45
		"canal": alvo_luz = 0.22
	# Perf (onda 7): energia assentada nao reescreve a luz.
	# Perf (onda 14): na transicao, a escrita da energia
	# anda na taxa do nivel (otimizacao fonte unica) com
	# o delta acumulado — o olho adapta igual, a luz so
	# respira na Baixa/Media.
	_luz_rosto_escrita_t += delta
	var intervalo_luz: float = Otimizacao.intervalo_luz_rosto(
		Config.nivel_atual())
	if _luz_rosto_escrita_t >= intervalo_luz:
		var energia_luz: float = move_toward(
			_luz_rosto.light_energy, alvo_luz,
			_luz_rosto_escrita_t * 0.8)
		_luz_rosto_escrita_t = 0.0
		if absf(energia_luz - _luz_rosto.light_energy) > 0.001:
			_luz_rosto.light_energy = energia_luz
			_luz_rosto_escritas += 1
	# Necessidades decaem nos sistemas lentos acima (onda 5).
	# Multiplicadores sintomas x carga x necessidades -> player
	# (Frentes AF+AN), 5x/s (a transição suave é do player). O
	# ferimento NÃO entra: player.ferido já cobra 0,72 + trava a
	# corrida — dividir fora saude.velocidade/mira evita cobrar duas
	# vezes (decisão AN, docs/controle.md); tremor é só o de sintomas.
	_mult_sistemas_t -= delta
	if _mult_sistemas_t <= 0.0:
		_mult_sistemas_t = Otimizacao.intervalo_mult_sistemas(
			Config.nivel_atual())
		var mult: Dictionary = _jog.multiplicadores()
		_marley.definir_multiplicadores_sistemas(
			float(mult["velocidade"]) / _jog.saude.velocidade_mult(),
			float(mult["mira"]) / _jog.saude.mira_mult(),
			_jog.radiacao.tremor())
		# Fome/sede no fundo avisam uma vez (rearma ao repor).
		if _jog.fome() < 25.0 and not _fome_avisada:
			_fome_avisada = true
			if _corpo_marley != null and not _em_cutscene:
				_corpo_marley.set("gesto_pedido", "expr_fome")
			_hud.mostrar_aviso(
				"Fome apertando — comer ajuda (pausa).", 3.4, false)
		elif _jog.fome() >= 30.0:
			_fome_avisada = false
		if _jog.sede() < 25.0 and not _sede_avisada:
			_sede_avisada = true
			if _corpo_marley != null and not _em_cutscene:
				_corpo_marley.set("gesto_pedido", "expr_sede")
			_hud.mostrar_aviso(
				"Sede apertando — beber água ajuda (pausa).", 3.4, false)
		elif _jog.sede() >= 30.0:
			_sede_avisada = false
	if not _contaminado_ativo:
		return
	if _grupo_alerta != null:
		_grupo_alerta.atualizar(delta)
	# Ambiente que a IA enxerga: luz da área + lanterna no peito.
	var luz_ambiente: float = 0.55
	match area:
		"casa": luz_ambiente = 0.25
		"mercado": luz_ambiente = 0.45
		"canal": luz_ambiente = 0.4
	_luz_ambiente_ia = luz_ambiente
	var iluminado: float = 1.0 if _lanterna_acesa else 0.0
	var perseguindo: bool = false
	for i: int in _contaminados.size():
		var no: CharacterBody3D = _contaminados[i]
		if no.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		no.definir_ambiente(luz_ambiente, iluminado)
		var corpo: Node = _corpos_contaminados[i]
		var vel: Vector3 = no.velocity
		vel.y = 0.0
		corpo.set("velocidade_visual", vel.length())
		# Sentado só enquanto a IA está em repouso sentado (Cena 7).
		if bool(CONTAMINADOS_AREA[i]["sentado"]):
			corpo.set("sentado", no.estado_nome() == "repouso")
		if no.estado_nome() in ["perseguir", "atacar", "buscar"]:
			perseguindo = true
	# Camada de tensão sob perseguição (pós-bomba; no prólogo a camada
	# é do diretor). Entra/sai por volume, sem corte.
	var tensao_alvo: float = -19.0 if perseguindo else -60.0
	if perseguindo and not _som_camada.playing:
		_som_camada.stream = Audio.tensao_baixa()
		_som_camada.volume_db = -60.0
		_som_camada.play()
	_tensao_db = move_toward(_tensao_db, tensao_alvo, delta * 14.0)
	if _som_camada.playing:
		# Perf (onda 9): tensao assentada nao reescreve
		# o volume todo frame (mesma guarda do extra).
		var vol_tensao: float = _tensao_db + _duck_db_cache
		if absf(_som_camada.volume_db - vol_tensao) > 0.05:
			_som_camada.volume_db = vol_tensao
			_escritas_volume += 1
		if _tensao_db <= -59.0 and not perseguindo:
			_som_camada.stop()


## Contexto de percepção pro contaminado (ver _montar_contaminados):
## mesmo desenho do nó — raycast olho->peito, sondas de obstáculo,
## velocidade/agachado do Marley — com o exclude do raio correto.
func _contexto_contaminado(no: CharacterBody3D) -> Dictionary:
	var ctx: Dictionary = {"alvo_presente": true,
		"pos_alvo": _marley.global_position,
		"luz_ambiente": _luz_ambiente_ia,
		"alvo_iluminado": 1.0 if _lanterna_acesa else 0.0,
		"cobertura": 0.0, "obstaculos": []}
	var vel: Vector3 = _marley.velocity
	vel.y = 0.0
	ctx["alvo_velocidade"] = vel.length()
	# Predição e lanterna-no-rosto precisas (Frente AE): velocidade
	# vetorial observada, frente real do Marley (de costas a lanterna
	# não ofusca) e esconderijos da área comercial pra busca.
	ctx["vel_alvo"] = vel
	ctx["frente_alvo"] = _marley.global_transform.basis.z
	ctx["esconderijos"] = ESCONDERIJOS_COMERCIAL
	ctx["alvo_agachado"] = bool(_marley.get("agachado_forcado")) \
		or bool(_corpo_marley.get("agachado"))
	var espaco: PhysicsDirectSpaceState3D = \
		no.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		no.global_position + Vector3.UP * 1.55,
		_marley.global_position + Vector3.UP * 1.1)
	query.exclude = [no.get_rid(), _marley.get_rid()]
	ctx["linha_visao_livre"] = espaco.intersect_ray(query).is_empty()
	var obstaculos: Array = []
	var frente: Vector3 = no.ia.frente()
	var origem: Vector3 = no.global_position + Vector3.UP * 0.9
	for angulo_graus: float in [0.0, -35.0, 35.0]:
		var dir: Vector3 = frente.rotated(Vector3.UP,
			deg_to_rad(angulo_graus))
		var sonda := PhysicsRayQueryParameters3D.create(
			origem, origem + dir * 2.2)
		sonda.exclude = [no.get_rid(), _marley.get_rid()]
		var r: Dictionary = espaco.intersect_ray(sonda)
		if not r.is_empty():
			obstaculos.append({"pos": r["position"], "raio": 0.55})
	ctx["obstaculos"] = obstaculos
	return ctx


# ------------------------------------------------- rota do Farol (Frente I)
## capitulo1.gd manda: aqui só alimentamos eventos físicos, tocamos as
## falas transcritas do roteiro (lacunas marcadas NÃO são preenchidas)
## e executamos efeitos (objetivo, lanterna, checkpoint, Kaick, tela).

func _cap_evento(evento: String, dados: Dictionary = {}) -> Dictionary:
	if _capitulo1 == null:
		return {}
	var r: Dictionary = _capitulo1.registrar_evento(evento, dados)
	if not bool(r.get("aceito", false)):
		return r
	for efeito: String in r.get("efeitos", []):
		if efeito == "lanterna_peito:acender":
			_definir_lanterna(true)
		elif efeito.begins_with("checkpoint:"):
			_salvar_checkpoint()
		elif efeito.begins_with("objetivo:"):
			# Só quando a etapa MUDA o objetivo (placa: CHEGAR AO
			# FAROL). Antes todo evento reaplicava o objetivo geral
			# e apagava a orientação específica da etapa (ex.: o
			# primeiro contaminado levantar trocava o objetivo do
			# confronto por "CHEGAR AO FAROL" no meio da briga).
			_definir_objetivo(efeito.trim_prefix("objetivo:"))
	return r


## Toca um diálogo do capitulo1.gd pela fila existente (intervalos
## entre falas vigentes). Rubrica/som viram legenda entre colchetes;
## objetivo/tela são tratados fora. Resumo de lacuna nunca vira fala.
##
## Ritmo (Frente BX, medido): a fórmula antiga (2,4 + len*0,055,
## piso 2,6s) segurava cada linha curta/rubrica ~2x o padrão do
## prólogo — cena4_voz levava 28,0s pra uma travessia de ~10-14s e
## a fila empilhava legenda velha dentro do resgate travado. Agora
## fala segue a leitura proporcional do prólogo com respiro de
## atuação, e rubrica/som (direção de cena, não fala) passa rápido:
## cena4_voz 15,1s, placa 21,2->10,5s, encontro 31,4->17,9s.
## Nenhuma fala cortada/inventada; intervalos reais intactos.
func _linhas_dialogo_cap(dialogo_id: String) -> Array:
	var linhas: Array = []
	for fala: Array in Capitulo1.falas(dialogo_id):
		var falante: String = String(fala[0])
		var texto: String = String(fala[1])
		var tipo: String = String(fala[2])
		if tipo in ["objetivo", "tela"]:
			continue
		var linha: String = (falante + ": " + texto) if falante != "" \
			else ("[" + texto + "]")
		var duracao: float = clampf(0.8 + texto.length() / 18.0,
			1.3, 3.8) if tipo == "fala" else clampf(
			0.9 + texto.length() / 50.0, 1.1, 2.2)
		linhas.append([linha, duracao])
	return linhas


## Tempo total que um diálogo do capítulo ocupa na fila (exibição +
## intervalo entre falas, mesma conta de _processar_falas). Timers
## de encenação (abraço, tiros, tela) agendam por este tempo em vez
## de número fixo: se as falas completas das lacunas entrarem, o
## respiro acompanha sem atropelar a última fala.
func _tempo_dialogo_cap(dialogo_id: String) -> float:
	var linhas: Array = _linhas_dialogo_cap(dialogo_id)
	var total: float = 0.0
	for i: int in linhas.size():
		var texto: String = String(linhas[i][0])
		var proxima: String = String(linhas[i + 1][0]) \
			if i + 1 < linhas.size() else ""
		total += _exibicao_fala(texto, float(linhas[i][1])) \
			+ Prologo.intervalo_entre(texto, proxima)
	return total


## Exibição de uma linha da fila: tempo dado, nunca menos que a
## leitura proporcional — exceto rubrica pura entre colchetes
## (direção de cena do roteiro): ela vale o tempo dado, sem o piso
## de legenda que a segurava até 2,8s. "[rádio] AMARIC: ..." tem
## falante e mantém o piso.
func _exibicao_fala(texto: String, duracao: float) -> float:
	if texto.begins_with("["):
		var fecha: int = texto.find("] ")
		if fecha < 0 or not (":" in texto.substr(fecha + 2)):
			return duracao
	return maxf(duracao, Prologo.duracao_legenda(texto))


func _tocar_dialogo_cap(dialogo_id: String, cutscene: bool = false) -> void:
	var linhas: Array = _linhas_dialogo_cap(dialogo_id)
	if not linhas.is_empty():
		_dizer(linhas, cutscene)


func _rota_agendar(segundos: float, acao: Callable) -> void:
	_rota_timers.append([segundos, acao])


func _montar_rota_farol() -> void:
	# Kaick ator (escondido até a Cena 8, na praça do Farol).
	_kaick = PersonagemScript.new()
	_kaick.name = "Kaick"
	_kaick.position = Vector3(65.5, 0.0, 36.5)
	_kaick.rotation.y = -2.2
	add_child(_kaick)
	_kaick.montar(_opcoes_kaick())
	_kaick.visible = false
	# Carro de cobertura pros tiros (Cena 8), na entrada da praça.
	var cobertura: Node3D = C.modelo_carro(Color(0.42, 0.44, 0.46),
		false, 0.45, 881, true)
	cobertura.name = "CarroCoberturaFarol"
	cobertura.position = Vector3(59.9, 0.0, 36.6)
	cobertura.rotation_degrees = Vector3(0, 45, 0)
	add_child(cobertura)
	# Suprimentos da Cena 9 ao redor da praça/base do farol.
	var defs: Array = [
		["comida", Vector3(60.5, 0.35, 38.3), "Pegar comida", Color(0.55, 0.4, 0.22)],
		["kit_medico", Vector3(65.2, 0.35, 35.6), "Pegar kit médico", Color(0.75, 0.75, 0.72)],
		["agua", Vector3(57.2, 0.35, 38.6), "Pegar água", Color(0.3, 0.45, 0.55)],
		["municao", Vector3(63.2, 0.3, 35.9), "Pegar munição", Color(0.35, 0.32, 0.2)],
		["foto", Vector3(63.8, 0.12, 38.4), "Olhar a foto caída", Color(0.85, 0.82, 0.75)],
	]
	for def: Array in defs:
		var caixa: Node3D = C.caixa(self, "Suprimento_" + String(def[0]),
			def[1], Vector3(0.7, 0.7, 0.7) if String(def[0]) != "foto"
			else Vector3(0.4, 0.06, 0.3), def[3], true)
		_suprimentos[String(def[0])] = {"no": caixa, "item": String(def[0]),
			"texto": String(def[2]), "pego": false}
	# Estrutura pesada fechando a saída leste da praça (Puzzle 7).
	_estrutura_saida = C.caixa(self, "EstruturaSaidaFarol",
		Vector3(66.8, 1.05, 33.0), Vector3(0.7, 2.1, 3.4),
		Color(0.44, 0.42, 0.4), true, Vector3(0, 0, 4), 0.95, 0.0, 0.0,
		0.0, "concreto")
	# Concreto que cai atrás na passagem estreita (sem volta físico).
	_concreto_sem_volta = C.caixa(self, "ConcretoSemVolta",
		Vector3(59.0, 1.15, 32.5), Vector3(1.5, 2.3, 0.9),
		Color(0.46, 0.43, 0.39), true, Vector3(3, 6, -2), 0.95, 0.0,
		0.0, 0.0, "concreto")
	_concreto_sem_volta.visible = false
	_definir_colisao(_concreto_sem_volta, false)
	_montar_escolha_ui()
	_montar_tela_fim()


func _definir_colisao(raiz: Node, ligada: bool) -> void:
	for no: Node in raiz.find_children("*", "CollisionShape3D", true, false):
		(no as CollisionShape3D).disabled = not ligada


func _mostrar_concreto_sem_volta() -> void:
	if _concreto_sem_volta == null:
		return
	_concreto_sem_volta.visible = true
	_definir_colisao(_concreto_sem_volta, true)


func _montar_escolha_ui() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	_escolha_ui = PanelContainer.new()
	_escolha_ui.set_anchors_preset(Control.PRESET_CENTER)
	_escolha_ui.position = Vector2(-260, -150)
	_escolha_ui.custom_minimum_size = Vector2(520, 300)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(28.0)
	_escolha_ui.add_theme_stylebox_override("panel", fundo)
	_escolha_ui.visible = false
	camada.add_child(_escolha_ui)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 16)
	_escolha_ui.add_child(lista)
	var opcoes: Dictionary = Capitulo1.ESCOLHA_VIZINHA["opcoes"]
	for opcao: String in ["ajudar", "recusar"]:
		var botao := Button.new()
		botao.text = String(opcoes[opcao]["rotulo"])
		botao.custom_minimum_size = Vector2(440, 72)
		botao.add_theme_font_size_override("font_size", 28)
		botao.pressed.connect(_escolher_vizinha_ui.bind(opcao))
		lista.add_child(botao)


func _mostrar_escolha_vizinha() -> void:
	# Modal de verdade: sem travar o controle dava pra andar até a
	# praça do Farol com a UI aberta, escolher lá e cair em MERCADO
	# longe dos contaminados sem o confronto nunca fechar (QA Q).
	_marley.set("controle_ativo", false)
	if _escolha_ui != null:
		_escolha_ui.visible = true


## Escolha moral (Cena 4): custo/flags no capitulo1, inventário real
## sincronizado, fala transcrita do ramo, segue pra área comercial.
func _escolher_vizinha_ui(opcao: String) -> void:
	if _capitulo1 == null:
		return
	var r: Dictionary = _capitulo1.escolher_vizinha(opcao)
	if not bool(r.get("aceito", false)):
		# Recusada (ex.: toque duplo): UI continua aberta e modal —
		# esconder aqui deixava ESCOLHA sem saída (QA Q).
		_mostrar_escolha_vizinha()
		return
	if _escolha_ui != null:
		_escolha_ui.visible = false
	_marley.set("controle_ativo", true)
	for dialogo_id: String in r.get("dialogos_escolha", []):
		_tocar_dialogo_cap(dialogo_id)
	# A escolha mora no corpo (ondas 2-4): ajudar faz o
	# curativo com o kit entregue e ela agradece; recusar cruza
	# os bracos com teimosia/culpa e ela fica desamparada.
	if opcao == "ajudar":
		_animacao("marley", "fazer_curativo")
		_marta.set("gesto_pedido", "expr_gratidao")
		_rota_agendar(4.5, func() -> void:
			if _etapa == Etapa.MERCADO:
				_animacao("marley", "consolar"))
		# Confere a febre dela com a mao na testa
		# (onda 6) antes de seguir pra avenida.
		_rota_agendar(8.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene:
				_animacao("marley",
					"medir_temperatura_outro")
				# Cuidada: acolhimento (onda 8), nao so
				# timidez de pedir ajuda.
				_marta.set("gesto_pedido", "expr_acolhimento"))
		_rota_agendar(11.0, func() -> void:
			if _etapa == Etapa.MERCADO and not _em_cutscene:
				# Fica com a vizinhanca: pertencimento
				# (onda 9) depois do acolhimento.
				_marta.set("gesto_pedido",
					"expr_pertencimento"))
		_rota_agendar(14.0, func() -> void:
			if _etapa == Etapa.MERCADO and not _em_cutscene:
				# Segredo dividido: cumplicidade
				# (onda 10) depois do pertencimento.
				_marta.set("gesto_pedido",
					"expr_cumplicidade"))
		_rota_agendar(17.0, func() -> void:
			if _etapa == Etapa.MERCADO and not _em_cutscene:
				# Cuidada de verdade: desvelo (onda 11)
				# depois da cumplicidade.
				_marta.set("gesto_pedido",
					"expr_desvelo"))
		_rota_agendar(20.0, func() -> void:
			if _etapa == Etapa.MERCADO and not _em_cutscene:
				# Guardada com zelo (onda 12) depois
				# do desvelo.
				_marta.set("gesto_pedido",
					"expr_zelo"))
		_rota_agendar(23.0, func() -> void:
			if _etapa == Etapa.MERCADO and not _em_cutscene:
				# Apreco por quem ficou (onda 13)
				# depois do zelo.
				_marta.set("gesto_pedido",
					"expr_apreco"))
		_rota_agendar(26.0, func() -> void:
			if _etapa == Etapa.MERCADO and not _em_cutscene:
				# Olha pra quem ficou: interesse (onda 14)
				# depois do apreco.
				_marta.set("gesto_pedido",
					"expr_interesse"))
	else:
		_animacao("marley", "cruzar_bracos")
		if _corpo_marley != null:
			_corpo_marley.set("gesto_pedido", "expr_teimosia")
		# A teimosia nao segura: desdem (onda 7)
		# quando ele vira as costas pra ela.
		_rota_agendar(2.8, func() -> void:
			if _etapa == Etapa.MERCADO \
					and _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_desdem"))
		# O desdem nao segura: arrependimento (onda 8)
		# quando o choro dela fica pra tras.
		_rota_agendar(6.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene \
					and _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_arrependimento"))
		_rota_agendar(9.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene \
					and _corpo_marley != null:
				# Despedida sem volta (onda 9).
				_corpo_marley.set("gesto_pedido",
					"expr_despedida"))
		_rota_agendar(12.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene \
					and _corpo_marley != null:
				# Despedida aperta: aperto no peito
				# (onda 10) depois da despedida.
				_corpo_marley.set("gesto_pedido",
					"expr_aperto_peito"))
		_rota_agendar(15.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene \
					and _corpo_marley != null:
				# Vergonha de ter virado as costas:
				# pudor (onda 11) depois do aperto.
				_corpo_marley.set("gesto_pedido",
					"expr_pudor"))
		_rota_agendar(18.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene \
					and _corpo_marley != null:
				# Sai afobado pra nao olhar pra tras:
				# afobacao (onda 12) depois do pudor.
				_corpo_marley.set("gesto_pedido",
					"expr_afobacao"))
		_rota_agendar(21.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene \
					and _corpo_marley != null:
				# Receio do que deixou pra tras
				# (onda 13) depois da afobacao.
				_corpo_marley.set("gesto_pedido",
					"expr_receio"))
		_rota_agendar(24.0, func() -> void:
			if _etapa == Etapa.MERCADO \
					and not _em_cutscene \
					and _corpo_marley != null:
				# Nao sabe se fez certo: confusao de
				# estudo (onda 14) depois do receio.
				_corpo_marley.set("gesto_pedido",
					"expr_confusao_estudo"))
		_animacao("marta", "solucar")
		_marta.set("gesto_pedido", "expr_desespero")
	_ir_etapa(Etapa.MERCADO)
	_definir_objetivo("Segue pela avenida em direção ao farol. Com cuidado.")
	_salvar_checkpoint()


func _montar_tela_fim() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 6
	add_child(camada)
	_tela_fim = PanelContainer.new()
	_tela_fim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.02, 0.02, 0.03, 0.97)
	_tela_fim.add_theme_stylebox_override("panel", fundo)
	_tela_fim.visible = false
	camada.add_child(_tela_fim)
	var lista := VBoxContainer.new()
	lista.alignment = BoxContainer.ALIGNMENT_CENTER
	lista.add_theme_constant_override("separation", 18)
	_tela_fim.add_child(lista)
	for linha: Array in [["CAPÍTULO 1 CONCLUÍDO", 44], ["O FAROL", 32],
			["CAPÍTULO 2", 36], ["ATALAIA", 36]]:
		var rotulo := Label.new()
		rotulo.text = String(linha[0])
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rotulo.add_theme_font_size_override("font_size", int(linha[1]))
		lista.add_child(rotulo)
	var botao := Button.new()
	botao.text = "Continuar"
	botao.custom_minimum_size = Vector2(320, 68)
	botao.add_theme_font_size_override("font_size", 28)
	botao.pressed.connect(_confirmar_tela_fim)
	lista.add_child(botao)


func _confirmar_tela_fim() -> void:
	if _etapa != Etapa.DESPEDIDA:
		return  # toque duplo não reconfirma nem ressalva (QA Q)
	if _tela_fim != null:
		_tela_fim.visible = false
	# Restore antes da câmera subir: fecha o evento pendente antes
	# da tela, senão "tela_confirmada" era rejeitado e o capítulo
	# ficava não-concluído com a etapa já em FIM.
	if _capitulo1 != null and _capitulo1.proximo_evento() == "camera_subiu":
		_cap_evento("camera_subiu")
	_cap_evento("tela_confirmada")  # desbloqueia Capítulo 2 — Atalaia
	_ir_etapa(Etapa.FIM)
	_definir_objetivo("Capítulo 2 — Atalaia. Continua na próxima rodada.")
	_salvar_checkpoint()


func _interagir_rota(id: String) -> void:
	match id:
		"rota_viga":
			# Agacha e levanta a viga com as pernas (onda 5).
			_animacao("marley", "carregar_cadeira")
			if _capitulo1.proximo_evento() == "viga_pegada":
				_cap_evento("viga_pegada")
				_cap_evento("viga_escorregou")  # escorrega na 1ª vez
				_tocar_dialogo_cap("cena3_viga")
				_som_espacial(Audio.interagir_empurrar(),
					Vector3(58.2, 1.2, 17.0), -9.0)
			else:
				_cap_evento("viga_posicionada")
				_definir_objetivo("Passa por baixo da viga.")
		"rota_carro":
			_animacao("marley", "empurrar")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_irritacao")
			# Empurrou: abre o capo com peso, confere
			# o oleo e fecha (onda 7) antes de subir —
			# timers guardados pela etapa/corpo livre.
			_rota_agendar(4.5, func() -> void:
				if _etapa == Etapa.ROTA \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "abrir_capo_carro"))
			_rota_agendar(8.5, func() -> void:
				if _etapa == Etapa.ROTA \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley",
						"verificar_oleo_carro"))
			_rota_agendar(12.0, func() -> void:
				if _etapa == Etapa.ROTA \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "fechar_capo_carro"))
			_cap_evento("carro_arrastado")
			_tocar_dialogo_cap("cena3_carro")
			_som_espacial(Audio.interagir_empurrar(),
				Vector3(59.6, 0.8, 20.8), -9.0)
			_definir_objetivo("Sobe no capô e atravessa.")
		"rota_corda":
			# Mao desliza na corda como no corrimao
			# (onda 2); a corda morde a palma: dor
			# contida e vigilia no canal (onda 6).
			_animacao("marley", "segurar_corrimao")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_dor_contida")
				_corpo_marley.set("gesto_pedido",
					"segura_firme")
			_cap_evento("corda_alcancada")
			_tocar_dialogo_cap("cena5_corda")
			_definir_objetivo("Atravessa o canal pela corda.")
		"rota_madeira":
			# Segura e puxa a madeira com o corpo (onda 5).
			_animacao("marley", "arrastar_mesa")
			_cap_evento("madeira_movida")
			_tocar_dialogo_cap("cena5_estreita")
			_som_espacial(Audio.porta_madeira(),
				Vector3(59.0, 1.0, 32.5), -10.0)
			_definir_objetivo("Passa pela fenda. De lado, com calma.")
		"rota_abrigo":
			# Atras do carro: ajoelha (onda 4) e cobre o rosto
			# sob os tiros, nessa ordem.
			_animacao("marley", "ajoelhar")
			_rota_agendar(2.4, func() -> void:
				if _etapa == Etapa.FAROL:
					_animacao("marley", "proteger_rosto"))
			if _corpo_marley != null:
				# Assombro do susto, depois vigilia
				# atras do carro (ondas 6-7).
				_corpo_marley.set("gesto_pedido", "expr_assombro")
			_rota_agendar(5.0, func() -> void:
				if _etapa == Etapa.FAROL \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_vigilia"))
			_cap_evento("abrigado_atras_do_carro")
			_iniciar_encontro_kaick()
		"rota_saida":
			# Guarda anti-repetição: toque duplo/interação velha não
			# repete diálogo, timer nem empurrão da estrutura.
			if _etapa != Etapa.SUPRIMENTOS or _coop_estado != "" \
					or _capitulo1 == null \
					or _capitulo1.proximo_evento() \
						!= "suprimentos_encerrados":
				return
			if not bool(_cap_evento("suprimentos_encerrados").get(
					"aceito", false)):
				return
			_ir_etapa(Etapa.COOPERATIVO)
			# A estrutura da saida e o portao: puxa e
			# recua abrindo caminho (onda 6).
			_animacao("marley", "abrir_portao")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_coragem")
			_cap_evento("marley_moveu_estrutura")
			_coop_estado = "indo_sustentar"
			_coop_tempo = 0.0
			_tocar_dialogo_cap("cena10_cooperativo")
			_definir_objetivo("O Kaick sustenta. Atravessa.")
			# A estrutura abre quando o Kaick CHEGA e sustenta (ver
			# _atualizar_kaick), com teto de tempo anti-soft-lock —
			# não mais num timer cego com ele longe/atravessando parede.
		"rota_ajudar_kaick":
			if _etapa != Etapa.COOPERATIVO or _capitulo1 == null \
					or _coop_estado == "atravessando":
				return
			# Interação velha (Marley já do outro lado mas o evento
			# de travessia ainda não caiu): fecha na ordem certa.
			if _capitulo1.proximo_evento() == "marley_atravessou":
				_cap_evento("marley_atravessou")
			if _capitulo1.proximo_evento() != "ajudou_kaick_atravessar":
				return
			if not bool(_cap_evento("ajudou_kaick_atravessar").get(
					"aceito", false)):
				return
			_ir_etapa(Etapa.DESPEDIDA)
			# Chama o Kaick pra atravessar (gesto onda 4) e
			# aperto de mao da despedida + aceno dele depois.
			if _corpo_marley != null:
				# Atravessa devagar pela estrutura (onda 5).
				_corpo_marley.set("gesto_pedido", "vem_devagar")
			# Onda 18: aperto de mao com sacudida dupla e
			# aceno de cabeca (onda 17) pros dois lados.
			_animacao("marley", "cumprimentar_mao")
			_animacao("kaick", "cumprimentar_mao")
			_kaick.set("gesto_pedido", "expr_gratidao")
			_rota_agendar(3.2, func() -> void:
				_animacao("kaick", "acenar_despedida"))
			# Fecha o portao da saida atras deles
			# (onda 6): nada segue os dois pela praca.
			_rota_agendar(7.0, func() -> void:
				if _etapa == Etapa.DESPEDIDA \
						and not _em_cutscene \
						and String(_corpo_marley.get(
							"animacao_atual")) == "":
					_animacao("marley", "fechar_portao"))
			_coop_estado = "atravessando"
			# Kaick atravessa de verdade, contornando a estrutura
			# aberta pelo lado do Marley (waypoints + steering),
			# em vez de seguir em linha reta por dentro dela.
			var z_lado: float = 30.0 \
				if _marley.global_position.z <= 33.0 else 36.0
			# Primeiro sai pro lado ainda a oeste, depois cruza
			# com folga da estrutura aberta (diagonal cortava o
			# canto e o steering ficava preso nele).
			# Pelo vão do portão (z=33, entre os muros da saída)
			# antes de contornar a estrutura aberta pelo lado:
			# diagonal direta pro waypoint lateral cruza o muro.
			_kaick_waypoints = [Vector3(66.1, 0, 33.0),
				Vector3(67.9, 0, 33.0), Vector3(67.9, 0, z_lado)]
			if _kaick != null and _kaick.global_position.x > 67.15:
				_kaick_waypoints = []  # já estava do lado de lá
			_tocar_extra(Audio.violino_recomposicao(), -14.0)
			_tocar_dialogo_cap("cena10_despedida")
			_definir_objetivo("")
			# Tela só depois da despedida sair da legenda
			# (Frente BX): o fixo de 9s cobria "Tem que ter,
			# mano." e a rubrica final (fila de 19,0s na fórmula
			# antiga, 10,2s na nova). +0,5s de violino sozinho
			# antes do fade pra tela.
			_rota_agendar(maxf(9.0,
				_tempo_dialogo_cap("cena10_despedida") + 0.5),
				func() -> void:
					if _capitulo1 != null \
							and _capitulo1.proximo_evento() == "camera_subiu":
						_cap_evento("camera_subiu")
					if _tela_fim != null:
						_tela_fim.visible = true)


func _pegar_suprimento(id: String) -> void:
	if not _suprimentos.has(id):
		return
	var sup: Dictionary = _suprimentos[id]
	if bool(sup["pego"]):
		return
	sup["pego"] = true
	(sup["no"] as Node3D).visible = false
	_som_espacial(Audio.interagir_pegar(), _marley.global_position, -14.0)
	if id == "foto":
		_animacao("marley", "pegar_retrato")
		if _corpo_marley != null:
			# Foto da familia na praca: nostalgia (onda 8).
			_corpo_marley.set("gesto_pedido",
				"expr_nostalgia")
		# Segura a foto com as duas maos (onda 18, corpo
		# da onda 17) — maos juntas no peito na praca.
		_rota_agendar(3.0, func() -> void:
			if _etapa == Etapa.SUPRIMENTOS \
					and not _em_cutscene \
					and String(_corpo_marley.get(
						"animacao_atual")) == "":
				_animacao("marley", "segurar_fotografia"))
	elif id == "agua":
		_animacao("marley", "pegar_garrafa")
	else:
		_animacao("marley", "pegar_caixa_chao")
		if id == "comida" and _corpo_marley != null:
			# Comida na caixa: apetite (onda 9).
			_corpo_marley.set("gesto_pedido",
				"expr_apetite")
			# Comida dividida com o Kaick: cumplicidade
			# (onda 10) depois do apetite, guardada.
			_rota_agendar(3.5, func() -> void:
				if _etapa == Etapa.SUPRIMENTOS \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_cumplicidade"))
			# Comida guardada com cuidado: desvelo
			# (onda 11) depois da cumplicidade.
			_rota_agendar(9.4, func() -> void:
				if _etapa == Etapa.SUPRIMENTOS \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_desvelo"))
			# Comida garantida por ele: realizacao
			# (onda 12) depois do desvelo.
			_rota_agendar(15.4, func() -> void:
				if _etapa == Etapa.SUPRIMENTOS \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_realizacao"))
			# Comida pra dividir: apreco (onda 13)
			# depois da realizacao, guardado.
			_rota_agendar(21.4, func() -> void:
				if _etapa == Etapa.SUPRIMENTOS \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_apreco"))
			# Entende o peso da comida: compreensao
			# (onda 14) depois do apreco, guardado.
			_rota_agendar(27.4, func() -> void:
				if _etapa == Etapa.SUPRIMENTOS \
						and not _em_cutscene \
						and _corpo_marley != null:
					_corpo_marley.set("gesto_pedido",
						"expr_compreensao"))
	if id != "foto":
		# Suprimento entra na mochila e o ziper fecha; agua
		# enche o cantil agachado (onda 5), guardado pela etapa.
		_rota_agendar(3.0, func() -> void:
			if _etapa == Etapa.SUPRIMENTOS \
					and not _em_cutscene \
					and String(_corpo_marley.get(
						"animacao_atual")) == "":
				_animacao("marley", "encher_cantil"
					if id == "agua" else "guardar_item_mochila"))
	if id == "comida":
		# Amarra a sacola da comida (onda 6) depois de
		# guardar, pra nao espalhar na mochila.
		_rota_agendar(6.4, func() -> void:
			if _etapa == Etapa.SUPRIMENTOS \
					and not _em_cutscene \
					and String(_corpo_marley.get(
						"animacao_atual")) == "":
				_animacao("marley", "amarrar_sacola")
				# Comida garantida: satisfacao (onda 8).
				_corpo_marley.set("gesto_pedido",
					"expr_satisfacao"))
	if id == "foto":
		_tentar_dialogo_dinamico("foto_caida")
		return
	_suprimentos_pegos += 1
	if _capitulo1 != null:
		_capitulo1.adicionar_item(id, 1)
	if _jog != null:
		# "municao" do roteiro é 9mm no inventário (senão o HUD/reserva
		# da pistola nunca viam o suprimento); recarrega na hora se a
		# pistola está equipada — não há botão de recarregar.
		if id == "municao":
			_jog.inventario.adicionar("municao_9mm",
				Dificuldade.quantidade_recurso(6, _dificuldade_atual()))
			if _jog.inventario.arma_equipada() == "pistola":
				_jog.inventario.recarregar()
		else:
			_jog.inventario.adicionar(id, 1)
	if id == "comida":
		_tentar_dialogo_dinamico("comida_encontrada")
	if _suprimentos_pegos >= 3:
		_definir_objetivo("Já dá pra seguir. Saída a leste da praça.")


func _tentar_dialogo_dinamico(gatilho: String) -> void:
	if _capitulo1 == null or _capitulo1.dialogo_dinamico_usado(gatilho):
		return
	# Fala principal ativa/na fila/no intervalo entre falas (ou
	# cutscene): o opcional ESPERA numa fila própria em vez de
	# atropelar — e em vez de se perder pra sempre, como antes
	# (o gatilho só dispara na coleta, que não se repete).
	if _fala_ativa or not _falas.is_empty() or _em_intervalo_fala \
			or _em_cutscene:
		if gatilho not in _dinamico_pendente:
			_dinamico_pendente.append(gatilho)
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	var r: Dictionary = _capitulo1.dialogo_dinamico_disponivel(
		gatilho, false, agora)
	if bool(r.get("disponivel", false)):
		_capitulo1.registrar_dialogo_dinamico(gatilho, agora)
		_tocar_dialogo_cap(String(r["dialogo"]))
	elif gatilho not in _dinamico_pendente:
		# Cooldown: tenta de novo quando a fila liberar.
		_dinamico_pendente.append(gatilho)


## Drena o diálogo opcional pendente só com a fila principal livre,
## fora do intervalo entre falas e com o Kaick por perto (ele é quem
## fala). Fora da exploração de suprimentos, descarta sem tocar.
func _processar_dinamico_pendente() -> void:
	if _dinamico_pendente.is_empty() or _capitulo1 == null:
		return
	if _etapa not in [Etapa.SUPRIMENTOS, Etapa.FAROL]:
		_dinamico_pendente.clear()
		return
	if _fala_ativa or not _falas.is_empty() or _em_intervalo_fala \
			or _em_cutscene:
		return
	if _kaick != null and _kaick_ativo and _distancia_de(
			_kaick.global_position) > 11.0:
		return  # Kaick longe: a fala espera ele chegar perto
	var gatilho: String = String(_dinamico_pendente[0])
	if _capitulo1.dialogo_dinamico_usado(gatilho):
		_dinamico_pendente.pop_front()
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	var r: Dictionary = _capitulo1.dialogo_dinamico_disponivel(
		gatilho, false, agora)
	if bool(r.get("disponivel", false)):
		_dinamico_pendente.pop_front()
		_capitulo1.registrar_dialogo_dinamico(gatilho, agora)
		_tocar_dialogo_cap(String(r["dialogo"]))


## Cena 8: reconhecimento por voz, armas abaixadas, abraço (lacuna do
## diálogo completo marcada no capitulo1.gd — só falas transcritas).
func _iniciar_encontro_kaick() -> void:
	# Guarda: abrigo repetido/restore duplicado não empilha timers
	# nem repete o reconhecimento (a fala do KAIQUE toca uma vez).
	if _encontro_passo > 0:
		return
	_encontro_passo = 1
	_kaick.visible = true
	_kaick_ativo = true
	# Retomada coerente (restore no meio do encontro): continua do
	# próximo evento esperado em vez de replayar a cena inteira.
	var prox: String = _capitulo1.proximo_evento() \
		if _capitulo1 != null else "reconhecimento"
	if prox == "suprimentos_encerrados":
		_encontro_passo = 3
		_ir_etapa(Etapa.SUPRIMENTOS)
		_definir_objetivo("Procura suprimentos na praça, com o Kaick.")
		return
	if prox == "dialogo_encontro_fim":
		_rota_agendar(1.5, func() -> void: _fechar_encontro_kaick())
		return
	if prox == "abraco":
		_tocar_dialogo_cap("cena8_abraco", true)
		_iniciar_abraco_kaick()
		_rota_agendar(_tempo_dialogo_cap("cena8_abraco") + 0.8,
			func() -> void: _fechar_encontro_kaick())
		return
	# Timers pelo tempo real da fila (Frente BX): o fixo de 16s
	# disparava o abraço com o reconhecimento ainda na tela
	# (31,4s na fórmula antiga; 17,9s na nova) e fechava o
	# encontro 1,5s antes da última fala do abraço sair — o
	# objetivo de suprimentos atropelava o respiro do reencontro.
	# Reconhecimento com o corpo: Kaick aponta/identifica,
	# Marley mao no peito — armas abaixadas antes da fala.
	_animacao("kaick", "apontar_longe")
	_animacao("marley", "mao_no_peito")
	if _corpo_marley != null:
		# Reconhecimento: incredulidade antes da
		# certeza (onda 8) — e ele mesmo ali.
		_corpo_marley.set("gesto_pedido", "expr_incredulidade")
	if _kaick != null:
		# Empolgacao de reconhecer (onda 6) antes do
		# fica_perto segurar os dois no lugar.
		# Reconhecimento: euforia (onda 7), nao so empolgacao.
		_kaick.set("gesto_pedido", "expr_euforia")
		_kaick.set("gesto_pedido", "fica_perto")
	_rota_agendar(3.0, func() -> void:
		if _etapa == Etapa.FAROL and _corpo_marley != null:
			# Certeza assentou: reencontro (onda 9),
			# nao so incredulidade.
			_corpo_marley.set("gesto_pedido",
				"expr_reencontro"))
	_rota_agendar(6.0, func() -> void:
		if _etapa == Etapa.FAROL and _corpo_marley != null:
			# Reencontro solta o peito: leveza
			# (onda 10) depois do reencontro.
			_corpo_marley.set("gesto_pedido",
				"expr_leveza"))
	_rota_agendar(9.0, func() -> void:
		if _etapa == Etapa.FAROL and _corpo_marley != null:
			# Amizade de volta: intimidade (onda 11)
			# depois da leveza do reencontro.
			_corpo_marley.set("gesto_pedido",
				"expr_intimidade"))
	_rota_agendar(12.0, func() -> void:
		if _etapa == Etapa.FAROL and _corpo_marley != null:
			# Ar solta de vez: desafogo (onda 12)
			# depois da intimidade do reencontro.
			_corpo_marley.set("gesto_pedido",
				"expr_desafogo"))
	_rota_agendar(15.0, func() -> void:
		if _etapa == Etapa.FAROL and _corpo_marley != null:
			# Amizade de volta: cordialidade (onda 13)
			# depois do desafogo do reencontro.
			_corpo_marley.set("gesto_pedido",
				"expr_cordialidade"))
	_rota_agendar(18.0, func() -> void:
		if _etapa == Etapa.FAROL and _corpo_marley != null:
			# Achou o Kaick: alivio de estudo (onda 14)
			# depois da cordialidade do reencontro.
			_corpo_marley.set("gesto_pedido",
				"expr_alivio_estudo"))
	_tocar_dialogo_cap("cena8_reconhecimento", true)
	_rota_agendar(_tempo_dialogo_cap("cena8_reconhecimento"),
		func() -> void:
			_cap_evento("reconhecimento")
			_cap_evento("abraco")
			_tocar_dialogo_cap("cena8_abraco", true)
			_iniciar_abraco_kaick()
			_rota_agendar(_tempo_dialogo_cap("cena8_abraco") + 0.8,
				func() -> void: _fechar_encontro_kaick()))


## Abraco do reencontro (ondas 2-3): os dois no abraco forte,
## gratidao/alegria no rosto, soltar agendado — nao um gesto
## generico de um lado so enquanto a fala toca.
func _iniciar_abraco_kaick() -> void:
	_animacao("marley", "abracar")
	_animacao("kaick", "abracar")
	if _corpo_marley != null:
		# Abraco de quem achou que o outro tinha morrido:
		# carinho nele, coragem no Kaick (onda 5).
		_corpo_marley.set("gesto_pedido", "expr_carinho")
	if _kaick != null:
		_kaick.set("gesto_pedido", "expr_coragem")
	_rota_agendar(4.6, func() -> void:
		# Guardado pela etapa: soltar nao vaza pra outra cena
		# se o jogador avancou/pulou (onda 6).
		if _etapa not in [Etapa.FAROL, Etapa.SUPRIMENTOS]:
			return
		_animacao("marley", "soltar_abraco")
		_animacao("kaick", "soltar_abraco")
		if _corpo_marley != null:
			# Soltou o abraco: satisfacao (onda 8),
			# o plano volta a andar.
			_corpo_marley.set("gesto_pedido",
				"expr_satisfacao")
		if _kaick != null:
			_kaick.set("gesto_pedido", "confia_em_mim"))


func _fechar_encontro_kaick() -> void:
	if _encontro_passo >= 3:
		return
	_encontro_passo = 3
	if _capitulo1 != null \
			and _capitulo1.proximo_evento() == "dialogo_encontro_fim":
		_cap_evento("dialogo_encontro_fim")
	if _etapa == Etapa.FAROL:
		_ir_etapa(Etapa.SUPRIMENTOS)
		_definir_objetivo("Procura suprimentos na praça, com o Kaick.")
		_salvar_checkpoint()


## Loop da rota: placa, contaminados, puzzles por zona, tiros, Kaick.
func _processar_rota(delta: float, pos: Vector3) -> void:
	# Timers da rota (sequências sem travar o controle). Onda 5:
	# vencidos no mesmo frame disparam na ordem em que venceram
	# (mais atrasado primeiro) — a ordem reversa antiga invertia
	# sequencias encenadas num hitch (enxugar antes de sintonizar,
	# oferecer a mao depois de puxar).
	var vencidos: Array = []
	for i: int in range(_rota_timers.size() - 1, -1, -1):
		_rota_timers[i][0] = float(_rota_timers[i][0]) - delta
		if float(_rota_timers[i][0]) <= 0.0:
			vencidos.append(_rota_timers[i])
			_rota_timers.remove_at(i)
	vencidos.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) < float(b[0]))
	for vencido: Array in vencidos:
		(vencido[1] as Callable).call()
	if _capitulo1 == null or _etapa == Etapa.PROLOGO:
		return
	# Cena 2: placa caída da Farolândia define o objetivo + lanterna.
	if not _placa_feita and _capitulo1.etapa_id() == "placa_farolandia" \
			and _distancia_de(Vector3(8.6, 0, 0.9)) < 3.8:
		_placa_feita = true
		# Procura no bolso/mochila, a lanterna acende no
		# evento e ele aponta pro farol longe (ondas 2-3).
		_animacao("marley", "procurar_bolso")
		_rota_agendar(5.6, func() -> void:
			if not _em_cutscene and String(_corpo_marley.get(
					"animacao_atual")) == "":
				_animacao("marley", "fechar_mochila"))
		_rota_agendar(2.8, func() -> void:
			_animacao("marley", "apontar_longe")
			if _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_determinacao")
				# O farol e alto: olha pra cima
				# (onda 6) depois de apontar.
				_corpo_marley.set("gesto_pedido",
					"olha_cima"))
		_cap_evento("placa_examinada")
		_cap_evento("mochila_ajeitada")  # lanterna no peito acende
		_tocar_dialogo_cap("cena2_placa")
		_definir_objetivo("CHEGAR AO FAROL")
		_salvar_checkpoint()
	# Cena 7: primeiro a perseguir levanta; confronto fecha por
	# neutralização/fuga ou escapando pelo limite leste.
	if _etapa == Etapa.MERCADO and _contaminado_ativo:
		if not _primeiro_levantou:
			for no: Node in _contaminados:
				if no.estado_nome() in ["perseguir", "atacar"]:
					_primeiro_levantou = true
					_cap_evento("primeiro_contaminado_levantou")
					_tocar_dialogo_cap("cena7_confronto")
					if _corpo_marley != null:
						_corpo_marley.set("gesto_pedido", "expr_alerta")
						_corpo_marley.set("gesto_pedido", "para_ai")
					break
		if not _confronto_fechado:
			var restantes: int = 0
			var neutralizados: int = 0
			for no2: Node in _contaminados:
				if no2.process_mode == Node.PROCESS_MODE_DISABLED:
					neutralizados += 1
				elif no2.visible and no2.estado_nome() in ["perseguir",
						"atacar", "buscar", "investigar", "suspeita"]:
					restantes += 1
			var escapou: bool = pos.x > 48.5
			# Fuga ou neutralização total fecha mesmo se o "primeiro
			# levantou" não foi visto nesta sessão (restore no meio
			# do confronto, faca silenciosa em todos): sem isto o
			# MERCADO nunca virava ROTA. Restantes==0 sozinho NÃO
			# fecha antes do primeiro levantar (é o estado inicial).
			if escapou or neutralizados >= _contaminados.size() \
					or (_primeiro_levantou and restantes == 0):
				if not _primeiro_levantou:
					_primeiro_levantou = true
					_cap_evento("primeiro_contaminado_levantou")
				_confronto_fechado = true
				if _corpo_marley != null:
					# O cheiro dos contaminados fica:
					# enjoo (onda 6) ao fechar o confronto.
					_corpo_marley.set("gesto_pedido",
						"expr_enjoo")
				_cap_evento("confronto_resolvido",
					{"restantes": restantes, "escapou": escapou})
				_tocar_dialogo_cap("cena7_pos")
				_definir_objetivo("Segue pra avenida do farol, a leste.")
		if _confronto_fechado and pos.x > 49.5:
			_cap_evento("seguiu_pro_farol")
			_ir_etapa(Etapa.ROTA)
			_definir_objetivo("CHEGAR AO FAROL")
			_salvar_checkpoint()
	# Puzzles da avenida do farol por zona (ordem do capitulo1 manda).
	if _etapa == Etapa.ROTA:
		match _capitulo1.proximo_evento():
			"atravessou_viga":
				if pos.z > 18.4:
					_cap_evento("atravessou_viga")
					_definir_objetivo("O carro atravessado bloqueia a avenida.")
			"subiu_no_capo":
				if pos.z > 21.4 or (pos.y > 0.7
						and _distancia_de(Vector3(59.6, 0, 20.8)) < 3.0):
					_cap_evento("subiu_no_capo")
			"entrou_pela_janela":
				if pos.z > 22.3:
					_cap_evento("entrou_pela_janela")
			"sala_examinada":
				if pos.z > 23.1:
					_cap_evento("sala_examinada")
					_definir_objetivo("O Canal 4. A corda sobre as tábuas.")
			"subiu_pela_corda":
				if pos.z > 28.8:
					_cap_evento("subiu_pela_corda")
					_definir_objetivo("O alambrado tombado, logo ali.")
			"atravessou_estrutura":
				if pos.z > 30.6:
					_cap_evento("atravessou_estrutura")
			"chegou_plataforma":
				if pos.z > 31.3:
					_cap_evento("chegou_plataforma")
					_definir_objetivo("A fenda no prédio desabado.")
			"atravessou_estreito":
				if pos.z > 34.3:
					_cap_evento("atravessou_estreito")
					_rota_agendar(0.8, func() -> void:
						_cap_evento("concreto_caiu_atras")
						_mostrar_concreto_sem_volta()
						_som_espacial(Audio.interagir_empurrar(),
							Vector3(59.0, 1.0, 32.5), -6.0)
						_tocar_dialogo_cap("cena6_farol")
						# Tiros só depois da vista do Farol respirar
						# (Frente BX): o fixo de 5s atirava com "Tomara
						# que tenha alguém…" ainda na tela e trocava o
						# objetivo no meio da fala. Agora espera a fila
						# da cena6 acabar (o tempo inclui o intervalo
						# final; -0,2s entra no respiro, não na fala).
						_rota_agendar(maxf(5.0,
							_tempo_dialogo_cap("cena6_farol") - 0.2),
							func() -> void:
								_cap_evento("viu_farol")
								_ir_etapa(Etapa.FAROL)
								_iniciar_tiros_farol()))
	# Cooperativo: Marley atravessou a estrutura.
	# Limiar a leste da estrutura original (67,15): o aterro do
	# perímetro (x>=67,4) torna x>67,6 inalcançável andando.
	if _etapa == Etapa.COOPERATIVO and _capitulo1.proximo_evento() \
			== "marley_atravessou" and pos.x > 67.15:
		_cap_evento("marley_atravessou")
		if _coop_estado in ["indo_sustentar", "sustentando"]:
			_coop_estado = "aguardando"
		_definir_objetivo("Ajuda o Kaick a atravessar.")
	_processar_dinamico_pendente()
	_atualizar_kaick(delta, pos)


func _iniciar_tiros_farol() -> void:
	_cap_evento("tiros_ouvidos")
	_tocar_dialogo_cap("cena8_tiros")
	if _corpo_marley != null:
		# Assombro no susto, vigilia varrendo o escuro
		# da praca depois (ondas 6-7).
		_corpo_marley.set("gesto_pedido", "expr_assombro")
		_rota_agendar(3.0, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				# Susto assentou: apreensao varrendo a
				# praca (onda 8) antes da vigilia.
				_corpo_marley.set("gesto_pedido",
					"expr_apreensao"))
		_rota_agendar(4.5, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				# Corpo protege atras do carro
				# (onda 9) antes da vigilia.
				_corpo_marley.set("gesto_pedido",
					"expr_protecao"))
		_rota_agendar(5.2, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				# Protegido mas inquieto (onda 10)
				# entre a protecao e a vigilia.
				_corpo_marley.set("gesto_pedido",
					"expr_inquietacao"))
		_rota_agendar(6.0, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				_corpo_marley.set("gesto_pedido",
					"expr_vigilia"))
		_rota_agendar(7.5, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				# Eco longe dos tiros: sobressalto
				# (onda 11) depois da vigilia.
				_corpo_marley.set("gesto_pedido",
					"expr_sobressalto"))
		_rota_agendar(9.0, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				# Foco pra sair dali: empenho (onda 12)
				# depois do sobressalto.
				_corpo_marley.set("gesto_pedido",
					"expr_empenho"))
		_rota_agendar(10.5, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				# Ouvido no eco: atencao (onda 13)
				# depois do empenho, atras do carro.
				_corpo_marley.set("gesto_pedido",
					"expr_atencao"))
		_rota_agendar(12.0, func() -> void:
			if _etapa == Etapa.FAROL \
					and _corpo_marley != null:
				# Foco na saida: foco de estudo (onda 14)
				# depois da atencao, atras do carro.
				_corpo_marley.set("gesto_pedido",
					"expr_foco_estudo"))
		# Corpo abaixa no susto dos tiros (gesto da onda 4).
		_corpo_marley.set("gesto_pedido", "abaixa_ai")
	_definir_objetivo("Tiros! Se abriga atrás do carro.")
	for atraso: float in [0.4, 1.1]:
		_rota_agendar(atraso, func() -> void:
			_som_espacial(Audio.tiro_pistola(),
				Vector3(65.5, 1.4, 36.5), -5.0))
	_kaick.visible = false  # escondido até o reconhecimento
	_encontro_passo = 0
	_coop_estado = ""


## Kaick acompanhando (Frente Y): steering com sondas físicas, sem
## navmesh pesado. Decisão (seguir/esperar/explorar/correr/catch-up)
## é do capitulo1.gd; aqui ficam corpo, desvio de obstáculos,
## separação do Marley, velocidade casada com a dele, espera em
## passagem estreita, olhar ao esperar e os estados cooperativos.
## O Kaick não tem corpo físico próprio: cada passo é validado por
## cast de cápsula no espaço físico (mesmos colisores que o Marley
## respeita) — não atravessa parede/carro/escombro/estrutura.

var _kaick_lado_desvio: float = 0.0  # compromisso de lado no leque
var _kaick_rota: Array = []  # waypoints da rota local (grade)
var _kaick_alvo_final: Vector3 = Vector3.ZERO
var _kaick_progresso_t: float = 0.0
var _kaick_melhor_dist_alvo: float = 1.0e9
var _kaick_forma: CapsuleShape3D
var _kaick_forma_menor: CapsuleShape3D
var _kaick_vel_visual: float = 0.0


func _atualizar_kaick(delta: float, pos: Vector3) -> void:
	if not _kaick_ativo or _kaick == null or not _kaick.visible:
		return
	if _etapa not in [Etapa.SUPRIMENTOS, Etapa.COOPERATIVO,
			Etapa.DESPEDIDA, Etapa.FAROL]:
		return
	var vel_marley: Vector3 = _marley.velocity
	vel_marley.y = 0.0
	_marley_parado_t = _marley_parado_t + delta \
		if vel_marley.length() < 0.25 else 0.0
	# Subpassos: delta grande (hitch/QA com passo manual de 0,5s)
	# nunca vira um salto que atravessa obstáculo.
	var total: float = clampf(delta, 0.0, 0.5)
	# Subpasso por nivel (onda 5): cada passo sonda a capsula;
	# Baixa 0,05s, Media 0,04s, Alta 0,033s de sempre.
	var n: int = maxi(1, int(ceil(total
		/ Otimizacao.subpasso_kaick(Config.nivel_atual()))))
	_kaick_subpassos_ultimo = n
	for i: int in n:
		_kaick_passo(total / float(n), pos)
	# Onda 16: corpo Mixamo do Kaick acompanhando — parar de
	# andar ao chegar no slot, juntar/levantar suprimento ao
	# explorar a caixa. Fora de cutscene e com o corpo livre;
	# voltar a seguir solta o gesto (nunca agacha deslizando).
	_kaick_juntar_cd = maxf(0.0, _kaick_juntar_cd - delta)
	var anim_kaick: String = String(_kaick.get("animacao_atual"))
	if _kaick_modo in ["seguindo", "correndo"] and anim_kaick in [
			"juntar_objetos_mixamo", "levantar_objeto_mixamo",
			"parar_andar_mixamo"]:
		_kaick.parar_animacao()
		_anim_parar_em.erase("kaick")
		_kaick.set("animacao_atual", "")
		anim_kaick = ""
	if not _em_cutscene and anim_kaick == "":
		if _kaick_modo == "esperando" \
				and _kaick_modo_anterior in ["seguindo",
					"correndo"] \
				and _kaick_vel_anterior > 0.8:
			# Chegou e parou: o clipe freia com o peso (raiz
			# no lugar, balanco pra frente e volta) em vez
			# da locomocao procedural cortando pra idle.
			_animacao_mixamo("kaick", "parar_andar_mixamo",
				"", 3.05)
		elif _kaick_modo == "explorando" \
				and _kaick_juntar_cd <= 0.0 \
				and _kaick_vel.length() < 0.25 \
				and _kaick.global_position.distance_to(
					_kaick_alvo_final) < 0.7:
			# Chegou na caixa: junta os objetos do chao; na
			# proxima, levanta o objeto pesado com as duas
			# maos (parar quando ja esta de pe, fase ~0,85).
			_kaick_juntar_cd = 14.0
			_kaick_juntar_vezes += 1
			if _kaick_juntar_vezes % 2 == 1:
				_animacao_mixamo("kaick",
					"juntar_objetos_mixamo", "", 6.1)
			else:
				_animacao_mixamo("kaick",
					"levantar_objeto_mixamo", "", 10.0)
	_kaick_modo_anterior = _kaick_modo
	_kaick_vel_anterior = _kaick_vel_visual


func _kaick_passo(dt: float, pos: Vector3) -> void:
	var kp: Vector3 = _kaick.global_position
	var dist_marley: float = Vector2(kp.x - pos.x, kp.z - pos.z).length()
	_kaick_metricas["dist_min_marley"] = minf(
		float(_kaick_metricas["dist_min_marley"]), dist_marley)
	var vel_marley_v: Vector3 = _marley.velocity
	vel_marley_v.y = 0.0
	var vel_marley: float = vel_marley_v.length()
	var alvo: Vector3 = _kaick_alvo_seguir(pos)
	var vel_max: float = 1.6
	var parar: float = 0.34
	var olhar: Vector3 = pos
	_kaick_olhar_t += dt
	if _kaick_desvio_t > 0.0:
		_kaick_desvio_t -= dt

	match _etapa:
		Etapa.FAROL:
			# Encontro: parado, olhando pro Marley (cutscene manda).
			_kaick_modo = "encontro"
			alvo = kp
			vel_max = 0.0
		Etapa.COOPERATIVO:
			_coop_tempo += dt
			match _coop_estado:
				"indo_sustentar":
					_kaick_modo = "indo_sustentar"
					alvo = KAICK_PONTO_SUSTENTAR
					olhar = Vector3(ESTRUTURA_X_FECHADA, 0, 33.0)
					parar = 0.38
					vel_max = 3.65 if kp.distance_to(alvo) > 4.0 else 2.3
					var chegou: bool = Vector2(kp.x - alvo.x,
						kp.z - alvo.z).length() < 0.62
					if (chegou and _coop_tempo >= 0.6) \
							or _coop_tempo >= 2.4:
						# Teto anti-soft-lock: se ele ficou preso
						# longe E fora de vista, entra discreto no
						# ponto; visível, a estrutura abre e ele
						# termina de chegar correndo (sem teleporte).
						if not chegou and not _kaick_visivel_camera() \
								and _kaick_livre(KAICK_PONTO_SUSTENTAR):
							_kaick.global_position = KAICK_PONTO_SUSTENTAR
							_kaick_vel = Vector3.ZERO
							_kaick_metricas["reposicionamentos"] = \
								int(_kaick_metricas["reposicionamentos"]) + 1
						_abrir_estrutura_coop()
				"sustentando":
					_kaick_modo = "sustentando"
					alvo = KAICK_PONTO_SUSTENTAR
					olhar = Vector3(ESTRUTURA_X_FECHADA, 0, 33.0)
					parar = 0.3
					vel_max = 1.7
				"aguardando":
					# Marley atravessou (ou saiu da zona): Kaick fica
					# na boca da passagem olhando pra ele até a ajuda.
					_kaick_modo = "aguardando_ajuda"
					alvo = KAICK_PONTO_BOCA
					olhar = pos
					parar = 0.36
					vel_max = 1.8
				_:
					_kaick_modo = "cooperativo"
					vel_max = 2.0
		Etapa.DESPEDIDA:
			if _coop_estado == "atravessando" \
					and not _kaick_waypoints.is_empty():
				_kaick_modo = "atravessando"
				alvo = _kaick_waypoints[0]
				olhar = alvo
				parar = 0.45
				vel_max = 2.5
				if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.55:
					_kaick_waypoints.pop_front()
					if _kaick_waypoints.is_empty():
						_coop_estado = "concluido"
			elif _kaick_preso_t >= 2.5 and dist_marley >= 10.0 \
					and not _kaick_visivel_camera() \
					and _kaick_reposicionar_discreto(pos):
				_kaick_modo = "reposicionado"
				return
			else:
				_kaick_modo = "despedida"
				vel_max = _kaick_vel_casada(vel_marley, kp, alvo, false)
				olhar = pos
		Etapa.SUPRIMENTOS:
			var decisao: Dictionary = _capitulo1.decidir_kaick(
				dist_marley, _marley_parado_t, true,
				_kaick_visivel_camera(), _kaick_preso_t)
			var acao: String = String(decisao.get("acao", "manter"))
			# Passagem estreita da saída: Marley dentro da fenda da
			# estrutura, Kaick espera na boca oeste e retoma depois
			# (não entra junto, não empurra, não trava a passagem).
			var marley_na_fenda: bool = pos.x > 65.9 and pos.x < 68.3 \
				and pos.z > 31.2 and pos.z < 34.8
			if marley_na_fenda and kp.x < 66.4:
				_kaick_modo = "esperando_estreito"
				alvo = Vector3(64.7, 0, 33.0)
				olhar = pos
				parar = 0.4
				vel_max = 1.8
			elif acao == "reposicionar_discreto" \
					and _kaick_reposicionar_discreto(pos):
				_kaick_modo = "reposicionado"
				return
			elif acao in ["seguir", "correr_pra_alcancar",
					"reposicionar_discreto"]:
				_kaick_modo = "correndo" \
					if acao == "correr_pra_alcancar" else "seguindo"
				vel_max = _kaick_vel_casada(vel_marley, kp, alvo,
					acao == "correr_pra_alcancar"
						or acao == "reposicionar_discreto"
						or dist_marley > 3.2)
				olhar = pos
			elif acao == "explorar_perto":
				var exp: Dictionary = _kaick_alvo_explorar(pos)
				if exp.is_empty():
					_kaick_modo = "esperando"
					olhar = _kaick_objetivo_olhar()
					vel_max = 1.2
				else:
					_kaick_modo = "explorando"
					alvo = exp["alvo"]
					olhar = exp["olhar"]
					parar = 0.5
					vel_max = 1.15
			else:  # esperar / parar_nao_empurrar / manter
				_kaick_modo = "esperando"
				olhar = pos if dist_marley < 4.5 \
					else _kaick_objetivo_olhar()
				vel_max = 1.25
				if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.6:
					alvo = kp  # já no slot: fica e olha em volta
					vel_max = 0.0

	_kaick_alvo_final = alvo
	# Rota local planejada (grade) tem prioridade sobre o alvo de
	# acompanhamento; some quando o Marley volta a andar longe.
	if not _kaick_rota.is_empty() and _kaick_modo in ["seguindo",
			"correndo", "explorando", "despedida"]:
		alvo = _kaick_rota[0]
		parar = 0.42
		vel_max = maxf(vel_max, 2.0)
		if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.5:
			_kaick_rota.pop_front()
	elif _kaick_desvio_t > 0.0 and _kaick_modo in ["seguindo", "correndo",
			"explorando", "atravessando", "despedida"]:
		alvo = _kaick_desvio_alvo
		parar = 0.42
		vel_max = maxf(vel_max, 1.9)
		if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.5:
			_kaick_desvio_t = 0.0

	_kaick_mover(dt, pos, alvo, vel_max, parar, olhar)


## Velocidade casada com o Marley: a dele + aproximação proporcional
## ao atraso até o slot, com teto de andar/correr do capitulo1.
func _kaick_vel_casada(vel_marley: float, kp: Vector3, alvo: Vector3,
		correndo: bool) -> float:
	var atraso: float = Vector2(kp.x - alvo.x, kp.z - alvo.z).length()
	var teto: float = float(Capitulo1.KAICK["velocidade_correr_max"]) \
		if correndo else float(Capitulo1.KAICK["velocidade_andar_max"])
	if vel_marley < 0.25:
		# Marley parado: aproxima andando (correndo só se longe).
		return teto if correndo else minf(1.6, 0.8 + atraso * 0.35)
	return clampf(vel_marley + atraso * 0.5, 0.9, teto)


## Slot de conversa: atrás e ao lado do Marley (não em cima dele).
## Se o lado atual está bloqueado e o outro está livre, troca.
func _kaick_slot(pos: Vector3) -> Vector3:
	var frente: Vector3 = _marley.velocity
	frente.y = 0.0
	if frente.length() < 0.5:
		frente = _marley.global_basis.z
		frente.y = 0.0
	if frente.length() < 0.01:
		frente = Vector3(0, 0, 1)
	frente = frente.normalized()
	var direita := Vector3(-frente.z, 0, frente.x)
	var slot: Vector3 = pos - frente * 1.95 \
		+ direita * 0.8 * _kaick_lado
	slot.y = _kaick.global_position.y
	if not _kaick_livre(slot):
		var outro: Vector3 = pos - frente * 1.95 \
			- direita * 0.8 * _kaick_lado
		outro.y = slot.y
		if _kaick_livre(outro):
			_kaick_lado = -_kaick_lado
			slot = outro
	return slot


## Alvo de acompanhamento: slot de conversa; se o slot está
## dentro de parede/prédio (Marley encostado), cai pra um ponto
## alcançável do lado onde o Kaick já está — sem ficar empurrando
## a parede tentando entrar no slot impossível.
func _kaick_alvo_seguir(pos: Vector3) -> Vector3:
	var slot: Vector3 = _kaick_slot(pos)
	if _kaick_livre(slot):
		return slot
	var kp: Vector3 = _kaick.global_position
	var dir: Vector3 = kp - pos
	dir.y = 0.0
	if dir.length() > 0.05:
		var candidato: Vector3 = pos + dir.normalized() * 2.3
		candidato.y = kp.y
		if _kaick_livre(candidato):
			return candidato
	# Slot e candidato dentro de geometria (Marley encostado em
	# prédio/parede): ponto livre do anel ao redor dele mais
	# próximo do slot — nunca devolver alvo dentro do obstáculo,
	# senão o Kaick empurra a face sem nunca assentar.
	var melhor: Vector3 = slot
	var melhor_nota: float = 1.0e9
	for raio: float in [2.1, 2.6, 1.7, 3.1]:
		for i: int in 16:
			var dir_anel := Vector3(sin(TAU * float(i) / 16.0), 0.0,
				cos(TAU * float(i) / 16.0))
			var ponto: Vector3 = pos + dir_anel * raio
			ponto.y = kp.y
			if not _kaick_livre(ponto):
				continue
			var nota: float = Vector2(ponto.x - slot.x,
				ponto.z - slot.z).length() + raio * 0.15
			if nota < melhor_nota:
				melhor_nota = nota
				melhor = ponto
	return melhor


func _kaick_alvo_explorar(pos: Vector3) -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_dist: float = 9.5
	for id_sup: String in _suprimentos.keys():
		var sup: Dictionary = _suprimentos[id_sup]
		if bool(sup["pego"]):
			continue
		var sp: Vector3 = (sup["no"] as Node3D).global_position
		var d: float = Vector2(sp.x - pos.x, sp.z - pos.z).length()
		if d < melhor_dist:
			melhor_dist = d
			var dir: Vector3 = _kaick.global_position - sp
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.05 \
				else Vector3(-1, 0, 0)
			var alvo: Vector3 = sp + dir * 1.3
			alvo.y = _kaick.global_position.y
			# Suprimento encostado em parede/aterro: alvo recua
			# até um ponto livre (não fica empurrando a parede).
			var recuo: float = 1.3
			while not _kaick_livre(alvo) and recuo < 3.1:
				recuo += 0.45
				alvo = sp + dir * recuo
				alvo.y = _kaick.global_position.y
			melhor = {"alvo": alvo, "olhar": sp}
	return melhor


func _kaick_objetivo_olhar() -> Vector3:
	if _suprimentos_pegos >= 3 or _etapa == Etapa.COOPERATIVO:
		return Vector3(ESTRUTURA_X_FECHADA, 0, 33.0)
	return Vector3(63.0, 0, 33.0)  # o farol


# ------------------------------------------------- sondas físicas
func _kaick_excluir() -> Array[RID]:
	var ex: Array[RID] = []
	if _marley != null:
		ex.append(_marley.get_rid())
	return ex


func _kaick_forma_capsula() -> CapsuleShape3D:
	if _kaick_forma == null:
		_kaick_forma = CapsuleShape3D.new()
		_kaick_forma.radius = KAICK_RAIO
		_kaick_forma.height = 1.7
	return _kaick_forma


func _kaick_params(pos: Vector3) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _kaick_forma_capsula()
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = _kaick_excluir()
	q.margin = 0.01
	return q


## Ponto livre pra cápsula do Kaick (mesmos colisores do Marley).
func _kaick_livre(pos: Vector3) -> bool:
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	return espaco.intersect_shape(_kaick_params(pos), 1).is_empty()


## Livre pra cápsula reduzida: contato com a face não conta, só
## estar DENTRO do obstáculo (garantia final do passo).
func _kaick_livre_menor(pos: Vector3) -> bool:
	if _kaick_forma_menor == null:
		_kaick_forma_menor = CapsuleShape3D.new()
		_kaick_forma_menor.radius = 0.30
		_kaick_forma_menor.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _kaick_forma_menor
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = _kaick_excluir()
	q.margin = 0.0
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	return espaco.intersect_shape(q, 1).is_empty()


var _kaick_formas_raio: Dictionary = {}


func _kaick_livre_raio(pos: Vector3, raio: float) -> bool:
	if not _kaick_formas_raio.has(raio):
		var forma := CapsuleShape3D.new()
		forma.radius = raio
		forma.height = 1.7
		_kaick_formas_raio[raio] = forma
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _kaick_formas_raio[raio]
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = _kaick_excluir()
	q.margin = 0.0
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	return espaco.intersect_shape(q, 1).is_empty()


## 0 = livre; 1..4 = contato cada vez mais fundo no obstáculo.
func _kaick_classe_penetracao(pos: Vector3) -> int:
	var classe: int = 0
	for raio: float in [0.30, 0.26, 0.22, 0.18]:
		if not _kaick_livre_raio(pos, raio):
			classe += 1
		else:
			break
	return classe


## Fração segura do passo (cast de cápsula): 1 = livre inteiro.
func _kaick_fracao_passo(de: Vector3, passo: Vector3) -> float:
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var q: PhysicsShapeQueryParameters3D = _kaick_params(de)
	q.motion = passo
	var r: PackedFloat32Array = espaco.cast_motion(q)
	return r[0] if r.size() > 0 else 0.0


## Distância livre numa direção (raycast em duas alturas: caixa
## baixa e carro/parede). Limitada a "alcance".
func _kaick_alcance_livre(origem: Vector3, dir: Vector3,
		alcance: float) -> float:
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var livre: float = alcance
	for altura: float in [0.55, 1.15]:
		var de: Vector3 = origem + Vector3(0, altura, 0)
		var q := PhysicsRayQueryParameters3D.create(
			de, de + dir * alcance, 1, _kaick_excluir())
		var r: Dictionary = espaco.intersect_ray(q)
		if not r.is_empty():
			livre = minf(livre, de.distance_to(r["position"]))
	return livre


## Visibilidade real: dentro do frustum da câmera E sem parede/
## carro/estrutura entre a câmera e o Kaick. Sem câmera (headless
## de bancada), distância grande conta como fora de vista.
func _kaick_visivel_camera() -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var kp: Vector3 = _kaick.global_position + Vector3(0, 1.2, 0)
	if cam == null:
		return kp.distance_to(_marley.global_position) < 14.0
	if not cam.is_position_in_frustum(kp):
		return false
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		cam.global_position, kp, 1, _kaick_excluir())
	var r: Dictionary = espaco.intersect_ray(q)
	if r.is_empty():
		return true
	# Batida colada no Kaick (encostado em parede) ainda é visível.
	return (r["position"] as Vector3).distance_to(kp) < 0.7


## Catch-up discreto: só chamado fora de vista; destino atrás da
## câmera (fora do frustum) e validado livre — nunca pop visível,
## nunca dentro de parede. Sem destino válido, não teleporta.
func _kaick_reposicionar_discreto(pos: Vector3) -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var atras := Vector3(0, 0, 1)
	if cam != null:
		atras = pos - cam.global_position
		atras.y = 0.0
		# Da câmera pro Marley é a direção do olhar; atrás da
		# câmera (fora de vista) é o oposto a partir do Marley.
		atras = -atras.normalized() if atras.length() > 0.05 \
			else Vector3(0, 0, 1)
	for raio: float in [4.6, 5.4, 3.8]:
		for graus: float in [0.0, -35.0, 35.0, -70.0, 70.0, -110.0, 110.0]:
			var dir: Vector3 = atras.rotated(Vector3.UP, deg_to_rad(graus))
			var destino: Vector3 = pos + dir * raio
			destino.y = _kaick.global_position.y
			if cam != null and cam.is_position_in_frustum(
					destino + Vector3(0, 1.2, 0)):
				continue
			if not _kaick_livre(destino):
				continue
			_kaick.global_position = destino
			_kaick_vel = Vector3.ZERO
			_kaick_preso_t = 0.0
			_kaick_desvio_t = 0.0
			_kaick_metricas["reposicionamentos"] = \
				int(_kaick_metricas["reposicionamentos"]) + 1
			return true
	return false


# ------------------------------------------------- movimento/steering
func _kaick_mover(dt: float, pos: Vector3, alvo: Vector3,
		vel_max: float, parar: float, olhar: Vector3) -> void:
	var kp: Vector3 = _kaick.global_position
	var para_alvo: Vector3 = alvo - kp
	para_alvo.y = 0.0
	var dist_alvo: float = para_alvo.length()
	var dist_marley: float = Vector2(kp.x - pos.x, kp.z - pos.z).length()
	# Separação: nunca cola/atravessa o Marley. Nos pontos
	# roteirizados do cooperativo ele passa mais perto (fenda).
	# Modos roteirizados do cooperativo: Marley fica perto por
	# desenho (boca/ponto) — separação empurraria o Kaick pra
	# fora do ponto. Atravessando mantém folga reduzida.
	var separacao: float = 0.0 if _kaick_modo in ["sustentando",
		"aguardando_ajuda", "indo_sustentar"] else \
		(0.8 if _kaick_modo == "atravessando" else KAICK_SEPARACAO)
	var desejada := Vector3.ZERO
	if vel_max > 0.0 and dist_alvo > parar:
		var dir_alvo: Vector3 = para_alvo / dist_alvo
		# Chegada suave: desacelera perto do alvo, sem orbitar.
		var piso: float = 0.55
		if _kaick_modo in ["seguindo", "correndo", "despedida"]:
			var vm: Vector3 = _marley.velocity
			vm.y = 0.0
			if vm.length() > 0.25:
				piso = maxf(piso, minf(vm.length(), vel_max))
		var velocidade: float = minf(vel_max,
			maxf(piso, dist_alvo * 1.5))
		var dir: Vector3 = _kaick_dir_desvio(kp, dir_alvo, velocidade)
		desejada = dir * velocidade
	if dist_marley < separacao + 0.45 and dist_marley > 0.01:
		var afastar: Vector3 = (kp - pos)
		afastar.y = 0.0
		afastar = afastar.normalized()
		var forca: float = (separacao + 0.45 - dist_marley) * 3.2
		desejada += afastar * forca
		if dist_marley < separacao:
			# Dentro do raio: sair é prioridade sobre seguir.
			desejada = afastar * maxf(desejada.length(), 1.5)
	# Em contato com obstáculo: empurrão pra fora ao longo da
	# normal, pra deslizar pela face (inclusive inclinada) sem
	# aprofundar nem congelar encostado nela.
	if desejada.length() > 0.1 and _kaick_classe_penetracao(kp) >= 1:
		var espaco_contato: PhysicsDirectSpaceState3D = \
			get_world_3d().direct_space_state
		var info_contato: Dictionary = espaco_contato.get_rest_info(
			_kaick_params(kp))
		if not info_contato.is_empty():
			var normal_contato: Vector3 = info_contato["normal"]
			normal_contato.y = 0.0
			if normal_contato.length() > 0.01:
				desejada += normal_contato.normalized() * 1.15
	# Onda 16: juntando/levantando suprimento ele fica no
	# lugar (o steering nao arrasta o corpo agachado); quem
	# solta e a troca de modo pra seguir, no _atualizar_kaick.
	if String(_kaick.get("animacao_atual")) in [
			"juntar_objetos_mixamo",
			"levantar_objeto_mixamo"] \
			and _kaick_modo in ["explorando", "esperando"]:
		desejada = Vector3.ZERO
	# Inércia: acelera/freia com teto (peso, sem corte seco).
	var accel: float = 10.0 if _kaick_vel.dot(desejada) < 0.0 else 7.0
	_kaick_vel = _kaick_vel.move_toward(desejada, accel * dt)
	_kaick_vel.y = 0.0
	var passo: Vector3 = _kaick_vel * dt
	var deslocado := Vector3.ZERO
	if passo.length() > 0.0005:
		var fracao: float = _kaick_fracao_passo(kp, passo)
		var seguro: Vector3 = passo * clampf(fracao, 0.0, 1.0)
		deslocado = seguro
		if fracao < 0.02 and _kaick_classe_penetracao(kp) <= 2:
			# Cast a partir de contato (ou de dentro, se nasceu/
			# foi empurrado pra dentro) retorna 0 e congelava o
			# deslize e a saída; a validação de classe abaixo
			# continua impedindo aprofundar — só sai/desliza.
			deslocado = passo
			fracao = 1.0
		if fracao < 0.98:
			# Desliza ao longo do obstáculo com o resto do passo.
			var resto: Vector3 = passo * (1.0 - clampf(fracao, 0.0, 1.0))
			var espaco: PhysicsDirectSpaceState3D = \
				get_world_3d().direct_space_state
			var info: Dictionary = espaco.get_rest_info(
				_kaick_params(kp + seguro + resto.normalized() * 0.05))
			if not info.is_empty():
				var normal: Vector3 = info["normal"]
				normal.y = 0.0
				if normal.length() > 0.01:
					normal = normal.normalized()
					var tangente: Vector3 = resto \
						- normal * resto.dot(normal)
					if tangente.length() > 0.002:
						var f2: float = _kaick_fracao_passo(
							kp + seguro, tangente)
						deslocado += tangente * clampf(f2, 0.0, 1.0)
			# Bateu: mata a componente pra dentro (sem acumular).
			if deslocado.length() < passo.length() * 0.35:
				_kaick_vel *= 0.35
		# Garantia final: o passo nunca APROFUNDA dentro de
		# obstáculo (o deslize tangencial em corredor estreito
		# podia empurrar pra dentro), mas deslizar encostado na
		# face continua valendo. Classe = profundidade do contato.
		if deslocado.length() > 0.0005:
			# Classe 1 é só contato com a face (deslizar vale);
			# além disso, nunca aprofunda.
			var limite_classe: int = maxi(
				_kaick_classe_penetracao(kp), 1)
			if _kaick_classe_penetracao(kp + deslocado) > limite_classe:
				var achou: bool = false
				for fracao_recuo: float in [0.6, 0.35, 0.15]:
					if _kaick_classe_penetracao(
							kp + deslocado * fracao_recuo) <= limite_classe:
						deslocado *= fracao_recuo
						achou = true
						break
				if not achou:
					deslocado = Vector3.ZERO
					_kaick_vel *= 0.3
		_kaick.global_position = kp + deslocado
	# Chão: acompanha o piso/degrau baixo sem flutuar nem afundar.
	_kaick_ajustar_chao(dt)
	# Progresso/preso: querendo andar e não saindo do lugar.
	var vel_real: float = deslocado.length() / maxf(dt, 0.001)
	var quer_andar: bool = vel_max > 0.0 and dist_alvo > parar + 0.25
	if quer_andar and vel_real < 0.18:
		_kaick_preso_t += dt
		_kaick_metricas["preso_max_s"] = maxf(
			float(_kaick_metricas["preso_max_s"]), _kaick_preso_t)
		if _kaick_preso_t > 0.4 and _kaick_desvio_t <= 0.0 \
				and (_kaick_rota.is_empty() or _kaick_preso_t > 1.2) \
				and _kaick_modo in ["seguindo", "correndo",
					"explorando", "atravessando", "despedida",
					"indo_sustentar"]:
			_kaick_rota.clear()
			if not _kaick_planejar_rota(kp, _kaick_alvo_final):
				_kaick_escolher_desvio(kp, para_alvo)
	else:
		_kaick_preso_t = maxf(0.0, _kaick_preso_t - dt * 1.2)
	# Sem progresso até o alvo (oscilando na face do obstáculo,
	# andando mas não chegando): desvio lateral sondado.
	if quer_andar and dist_alvo > parar + 0.5:
		if dist_alvo < _kaick_melhor_dist_alvo - 0.25:
			_kaick_melhor_dist_alvo = dist_alvo
			_kaick_progresso_t = 0.0
		else:
			_kaick_progresso_t += dt
			if _kaick_progresso_t > 1.1 and _kaick_desvio_t <= 0.0 \
					and _kaick_modo in ["seguindo", "correndo",
						"explorando", "atravessando", "despedida",
						"indo_sustentar"]:
				_kaick_rota.clear()
				if not _kaick_planejar_rota(kp, _kaick_alvo_final):
					_kaick_escolher_desvio(kp, para_alvo)
				_kaick_progresso_t = 0.0
				_kaick_melhor_dist_alvo = 1.0e9
	else:
		_kaick_progresso_t = 0.0
		_kaick_melhor_dist_alvo = 1.0e9
	# Orientação: andando olha pra onde vai; parado olha pro
	# Marley/objetivo, com varredura lenta ao esperar.
	var alvo_yaw: float = _kaick.rotation.y
	var taxa_yaw: float = 3.2
	if vel_real > 0.25 and deslocado.length() > 0.001:
		alvo_yaw = atan2(deslocado.x, deslocado.z)
		taxa_yaw = 6.5
	else:
		var dir_olhar: Vector3 = olhar - _kaick.global_position
		dir_olhar.y = 0.0
		if dir_olhar.length() > 0.4:
			if _kaick_modo == "esperando":
				dir_olhar = dir_olhar.rotated(Vector3.UP,
					sin(_kaick_olhar_t * 0.55) * 0.38)
			alvo_yaw = atan2(dir_olhar.x, dir_olhar.z)
	var dyaw: float = wrapf(alvo_yaw - _kaick.rotation.y, -PI, PI)
	# Onda 16: virar a esquerda andando com o clipe Mixamo
	# (giro -39 graus do perfil aplicado ao no, igual ao
	# virar_180 da inspecao; raiz no lugar, o steering segue
	# deslocando). So andando de verdade, corpo livre e com
	# cooldown — curva suave continua no lerp de sempre.
	_kaick_virar_cd = maxf(0.0, _kaick_virar_cd - dt)
	# Direcao do ALVO a esquerda dele (o dyaw do deslocamento
	# ja vem virado pelo steering e nunca passava do limiar).
	var dyaw_alvo: float = wrapf(atan2(para_alvo.x,
		para_alvo.z) - _kaick.rotation.y, -PI, PI) \
		if dist_alvo > 0.05 else 0.0
	if _kaick_virar_t < 0.0 and vel_real > 0.6 \
			and dyaw_alvo < -0.55 and _kaick_virar_cd <= 0.0 \
			and _kaick_modo in ["seguindo", "correndo",
				"explorando", "despedida"] \
			and String(_kaick.get("animacao_atual")) == "" \
			and _kaick.has_method("info_animacao"):
		var info_virar: Dictionary = _kaick.info_animacao(
			"virar_esquerda_andando_mixamo")
		if not info_virar.is_empty() and _animacao_mixamo(
				"kaick", "virar_esquerda_andando_mixamo",
				"", 1.25):
			_kaick_virar_t = 0.0
			_kaick_virar_yaw0 = _kaick.rotation.y
			_kaick_virar_giro = info_virar.get("giro", [])
			_kaick_virar_cd = 2.5
	if _kaick_virar_t >= 0.0:
		_kaick_virar_t += dt
		var fase_virar: float = clampf(
			_kaick_virar_t / 1.1833, 0.0, 1.0)
		var graus_virar: float = 0.0
		for par_virar: Array in _kaick_virar_giro:
			if float(par_virar[0]) <= fase_virar:
				graus_virar = float(par_virar[1])
		_kaick.rotation.y = _kaick_virar_yaw0 \
			+ deg_to_rad(graus_virar)
		if fase_virar >= 1.0:
			_kaick_virar_t = -1.0
	else:
		_kaick.rotation.y += clampf(dyaw,
			-taxa_yaw * dt, taxa_yaw * dt)
	_kaick_vel_visual = lerpf(_kaick_vel_visual, vel_real,
		clampf(dt * 10.0, 0.0, 1.0))
	if _kaick_vel_visual < 0.04 and vel_real < 0.04:
		_kaick_vel_visual = 0.0
	_kaick.set("velocidade_visual", _kaick_vel_visual)
	_kaick.set("velocidade_local", Vector2(0.0, _kaick_vel_visual))


## Direção com desvio: leque de candidatos pontuado por progresso
## ao alvo + folga física à frente. É o "contornar carro/escombro"
## sem navmesh; o cast do passo continua sendo a garantia final.
func _kaick_dir_desvio(kp: Vector3, dir_alvo: Vector3,
		velocidade: float) -> Vector3:
	var alcance: float = clampf(velocidade * 0.6 + 0.75, 0.95, 2.6)
	var frente_livre: float = _kaick_alcance_livre(kp, dir_alvo, alcance)
	var peso_progresso: float = 1.7 if frente_livre > 0.85 else 0.85
	var peso_folga: float = 1.15 if frente_livre > 0.85 else 1.7
	var melhor_dir: Vector3 = dir_alvo
	var melhor_nota: float = -1.0e9
	var melhor_graus: float = 0.0
	for graus: float in [0.0, -22.0, 22.0, -45.0, 45.0, -70.0, 70.0,
			-100.0, 100.0, -135.0, 135.0]:
		var dir: Vector3 = dir_alvo.rotated(Vector3.UP, deg_to_rad(graus))
		var livre: float = _kaick_alcance_livre(kp, dir, alcance)
		var nota: float = dir.dot(dir_alvo) * peso_progresso \
			+ (livre / alcance) * peso_folga - absf(graus) * 0.0012
		if livre < 0.55:
			nota -= 2.5  # obstáculo colado: quase nunca
		# Compromisso: manter o lado do desvio anterior evita
		# oscilar norte/sul encostado na face do obstáculo.
		if graus != 0.0 and signf(graus) == _kaick_lado_desvio:
			nota += 0.38
		if nota > melhor_nota:
			melhor_nota = nota
			melhor_dir = dir
			melhor_graus = graus
	# Mistura com o alvo pra não ziguezaguear; frente bloqueada,
	# mistura pouco (diagonal pra dentro da face trava o deslize).
	if absf(melhor_graus) >= 22.0:
		_kaick_lado_desvio = signf(melhor_graus)
	elif frente_livre > 1.6:
		_kaick_lado_desvio = 0.0
	var mistura: float = 0.28 if frente_livre > 0.85 else 0.08
	var dir_final: Vector3 = melhor_dir * (1.0 - mistura) \
		+ dir_alvo * mistura
	return dir_final.normalized() if dir_final.length() > 0.01 \
		else dir_alvo


## Rota local em grade (A* leve) quando o steering local não
## progride: células de 0,55 m ao redor de Kaick+alvo, livre =
## cápsula reduzida sem colisão. Não é navmesh do mapa inteiro —
## é um plano curto de contorno, calculado só quando preso.
func _kaick_planejar_rota(de: Vector3, para: Vector3) -> bool:
	var celula: float = 0.55
	var min_x: float = minf(de.x, para.x) - 7.5
	var max_x: float = maxf(de.x, para.x) + 7.5
	var min_z: float = minf(de.z, para.z) - 7.5
	var max_z: float = maxf(de.z, para.z) + 7.5
	# Teto de grade: plano local, nunca o mapa inteiro.
	if max_x - min_x > 23.0 or max_z - min_z > 23.0:
		return false
	var nx: int = int((max_x - min_x) / celula) + 1
	var nz: int = int((max_z - min_z) / celula) + 1
	var livre_cache: Dictionary = {}
	var livre := func(cx: int, cz: int) -> bool:
		var chave := Vector2i(cx, cz)
		if livre_cache.has(chave):
			return bool(livre_cache[chave])
		var ponto := Vector3(min_x + float(cx) * celula, de.y,
			min_z + float(cz) * celula)
		var ok_livre: bool = _kaick_livre(ponto)
		livre_cache[chave] = ok_livre
		return ok_livre
	var celula_de := func(p: Vector3) -> Vector2i:
		return Vector2i(
			clampi(int(round((p.x - min_x) / celula)), 0, nx - 1),
			clampi(int(round((p.z - min_z) / celula)), 0, nz - 1))
	var inicio: Vector2i = celula_de.call(de)
	var fim: Vector2i = celula_de.call(para)
	# Início/fim dentro de obstáculo: célula livre mais próxima.
	for alvo_celula: Array in [[inicio, true], [fim, false]]:
		var c: Vector2i = alvo_celula[0]
		if livre.call(c.x, c.y):
			continue
		var achou: bool = false
		for raio: int in range(1, 6):
			for dx: int in range(-raio, raio + 1):
				for dz: int in range(-raio, raio + 1):
					var n := Vector2i(c.x + dx, c.y + dz)
					if n.x >= 0 and n.y >= 0 and n.x < nx and n.y < nz \
							and livre.call(n.x, n.y):
						c = n
						achou = true
						break
				if achou:
					break
			if achou:
				break
		if not achou:
			return false
		if bool(alvo_celula[1]):
			inicio = c
		else:
			fim = c
	# A* 8 direções sem cortar canto por diagonal bloqueada.
	var aberto: Array = [inicio]
	var veio_de: Dictionary = {}
	var custo: Dictionary = {inicio: 0.0}
	var estimado: Dictionary = {inicio: Vector2(inicio - fim).length()}
	var fechado: Dictionary = {}
	var direcoes: Array = [Vector2i(1, 0), Vector2i(-1, 0),
		Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1),
		Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	while not aberto.is_empty():
		var atual: Vector2i = aberto[0]
		var melhor_i: int = 0
		for i: int in aberto.size():
			if float(estimado.get(aberto[i], 1.0e9)) \
					< float(estimado.get(atual, 1.0e9)):
				atual = aberto[i]
				melhor_i = i
		aberto.remove_at(melhor_i)
		if atual == fim:
			break
		if fechado.has(atual):
			continue
		fechado[atual] = true
		for dir: Vector2i in direcoes:
			var viz: Vector2i = atual + dir
			if viz.x < 0 or viz.y < 0 or viz.x >= nx or viz.y >= nz:
				continue
			if not livre.call(viz.x, viz.y):
				continue
			if dir.x != 0 and dir.y != 0 and (
					not livre.call(atual.x + dir.x, atual.y)
					or not livre.call(atual.x, atual.y + dir.y)):
				continue
			var novo_custo: float = float(custo[atual]) \
				+ Vector2(dir).length()
			if novo_custo < float(custo.get(viz, 1.0e9)):
				custo[viz] = novo_custo
				veio_de[viz] = atual
				estimado[viz] = novo_custo \
					+ Vector2(viz - fim).length()
				if viz not in aberto:
					aberto.append(viz)
	if not veio_de.has(fim) and fim != inicio:
		return false
	# Reconstrói e simplifica por linha de visão livre.
	var caminho: Array = []
	var cursor: Vector2i = fim
	while cursor != inicio:
		caminho.push_front(Vector3(min_x + float(cursor.x) * celula,
			de.y, min_z + float(cursor.y) * celula))
		cursor = veio_de[cursor]
	var simplificado: Array = []
	var ancora: Vector3 = de
	var i: int = 0
	while i < caminho.size():
		var j: int = caminho.size() - 1
		while j > i and not _kaick_segmento_livre(ancora, caminho[j]):
			j -= 1
		simplificado.append(caminho[j])
		ancora = caminho[j]
		i = j + 1
	_kaick_rota = simplificado
	_kaick_metricas["rotas_planejadas"] = \
		int(_kaick_metricas.get("rotas_planejadas", 0)) + 1
	return not simplificado.is_empty()


## Segmento livre pra cápsula reduzida (amostras a cada ~0,35 m).
func _kaick_segmento_livre(de: Vector3, para: Vector3) -> bool:
	var dist: float = Vector2(para.x - de.x, para.z - de.z).length()
	var amostras: int = maxi(1, int(dist / 0.35))
	for i: int in range(1, amostras + 1):
		var ponto: Vector3 = de.lerp(para, float(i) / float(amostras))
		if not _kaick_livre_menor(ponto):
			return false
	return true


## Preso: waypoint lateral pelo lado com mais folga (fallback).
func _kaick_escolher_desvio(kp: Vector3, para_alvo: Vector3) -> void:
	var dir_alvo: Vector3 = para_alvo
	dir_alvo.y = 0.0
	dir_alvo = dir_alvo.normalized() if dir_alvo.length() > 0.05 \
		else Vector3(1, 0, 0)
	var perp := Vector3(-dir_alvo.z, 0, dir_alvo.x)
	# Sonda candidatos laterais em várias larguras e pontua pela
	# folga PRA FRENTE a partir de cada um: é assim que ele acha
	# a ponta do carro/parede sem navmesh (candidato aquém da
	# ponta continua com a frente bloqueada e perde).
	var largura_base: float = 1.9 \
		+ clampf(_kaick_preso_t - 0.85, 0.0, 2.4) * 0.9
	var melhor: Vector3 = Vector3.ZERO
	var melhor_nota: float = -1.0e9
	for lado: float in [1.0, -1.0]:
		for extra: float in [0.0, 0.9, 1.8, 2.7, 3.6]:
			var largura: float = largura_base + extra
			# Lateral e levemente pra trás: waypoint à frente caía
			# dentro do obstáculo e o caminho diagonal travava.
			var candidato: Vector3 = kp + perp * lado * largura \
				- dir_alvo * 0.35
			candidato.y = kp.y
			if not _kaick_livre(candidato):
				continue
			# Folga pra frente e de retorno ao eixo (contornando
			# a ponta): a diagonal direta pro alvo ainda bate no
			# obstáculo a partir do candidato certo.
			var folga_frente: float = maxf(
				_kaick_alcance_livre(candidato, dir_alvo, 3.4),
				_kaick_alcance_livre(candidato,
					dir_alvo.rotated(Vector3.UP, lado * 0.61), 3.4))
			var folga_lateral: float = _kaick_alcance_livre(kp,
				(perp * lado).normalized(), largura + 0.6)
			# E do candidato até o alvo: candidato aquém da ponta
			# tem retorno livre mas continua sem caminho pro alvo.
			var alvo_pos: Vector3 = kp + para_alvo
			var para_alvo_cand: Vector3 = alvo_pos - candidato
			para_alvo_cand.y = 0.0
			var dist_alvo_cand: float = maxf(para_alvo_cand.length(), 0.1)
			var folga_alvo: float = _kaick_alcance_livre(candidato,
				para_alvo_cand / dist_alvo_cand, dist_alvo_cand)
			var nota: float = folga_frente * 1.2 \
				+ (folga_alvo / dist_alvo_cand) * 3.0 \
				+ minf(folga_lateral, largura) * 0.35 \
				- largura * 0.22
			if nota > melhor_nota:
				melhor_nota = nota
				melhor = candidato
	if melhor == Vector3.ZERO:
		melhor = kp + perp * largura_base - dir_alvo * 0.35
	_kaick_desvio_alvo = melhor
	_kaick_desvio_t = 3.2
	_kaick_metricas["desvios"] = int(_kaick_metricas["desvios"]) + 1


func _kaick_ajustar_chao(dt: float) -> void:
	var kp: Vector3 = _kaick.global_position
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		kp + Vector3(0, 1.6, 0), kp + Vector3(0, -1.6, 0),
		1, _kaick_excluir())
	var r: Dictionary = espaco.intersect_ray(q)
	var alvo_y: float = 0.0
	if not r.is_empty():
		var hy: float = (r["position"] as Vector3).y
		if hy >= -0.6 and hy <= 1.0:
			alvo_y = hy
	kp.y = move_toward(kp.y, alvo_y, 3.0 * dt)
	_kaick.global_position = kp


# ------------------------------------------------- cooperativo/restore
## Kaick chegou (ou teto anti-soft-lock): sustenta e a estrutura
## abre UMA vez, pra posição absoluta (repetir não empurra mais).
func _abrir_estrutura_coop() -> void:
	if _estrutura_aberta or _coop_estado != "indo_sustentar":
		return
	if _capitulo1 != null \
			and _capitulo1.proximo_evento() == "kaick_sustentando":
		_cap_evento("kaick_sustentando")
	_estrutura_aberta = true
	_coop_estado = "sustentando"
	# Sustentando a estrutura com o peso nos bracos (onda 3);
	# impaciencia de quem segura peso esperando (onda 4).
	_animacao("kaick", "segurar_caixa")
	_kaick.set("gesto_pedido", "expr_impaciencia")
	if _estrutura_saida != null:
		var tween: Tween = create_tween()
		tween.tween_property(_estrutura_saida, "position:x",
			ESTRUTURA_X_ABERTA, 1.6)
		tween.parallel().tween_property(_estrutura_saida,
			"rotation_degrees:z", 18.0, 1.6)


## Ponto livre ao lado do Marley (anel validado): restore/catch-up
## nunca colocam o Kaick dentro de carro/estrutura/parede.
func _kaick_ponto_ao_lado(pos: Vector3) -> Vector3:
	var frente: Vector3 = _marley.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 \
		else Vector3(0, 0, 1)
	var base: Vector3 = (-frente).rotated(Vector3.UP, -0.6)
	for raio: float in [2.1, 2.7, 3.4, 1.6]:
		for i: int in 16:
			var dir: Vector3 = base.rotated(Vector3.UP,
				TAU * float(i) / 16.0)
			var candidato: Vector3 = pos + dir * raio
			candidato.y = 0.0
			if _kaick_livre(candidato):
				return candidato
	var reserva: Vector3 = pos + Vector3(-2.1, 0, -2.1)
	reserva.y = 0.0
	return reserva


## Restore pós-Kaick em qualquer etapa: Kaick visível ao lado (ou no
## ponto roteirizado do cooperativo), estado coerente com etapa +
## próximo evento do capítulo, sem depender de timer que morreu no
## reload. Save antigo (sem kaick_coop/kaick_pos) deduz tudo daqui.
func _restaurar_kaick(dados: Dictionary, etapa: int) -> void:
	_kaick_vel = Vector3.ZERO
	_kaick_vel_visual = 0.0
	_kaick_preso_t = 0.0
	_kaick_desvio_t = 0.0
	_kaick_waypoints = []
	_dinamico_pendente.clear()
	_coop_estado = ""
	_coop_tempo = 0.0
	if _kaick == null:
		return
	if etapa not in [Etapa.FAROL, Etapa.SUPRIMENTOS, Etapa.COOPERATIVO,
			Etapa.DESPEDIDA]:
		# Antes do encontro o Kaick não acompanha (save editado
		# com kaick_ativo cedo não vaza ator pra cena errada).
		_kaick_ativo = false
		_kaick.visible = false
		_kaick_modo = "ausente"
		return
	if not _kaick_ativo and etapa != Etapa.FAROL:
		# Etapas depois do encontro implicam Kaick revelado, mesmo
		# se um save antigo/manual perdeu a flag.
		_kaick_ativo = true
	_kaick.visible = _kaick_ativo
	if not _kaick_ativo:
		_kaick_modo = "escondido"
		return
	var pos: Vector3 = _marley.global_position
	var prox: String = _capitulo1.proximo_evento() \
		if _capitulo1 != null else ""
	match etapa:
		Etapa.FAROL:
			# Ponto da revelação, se livre; senão ao lado do Marley.
			var revelacao := Vector3(65.5, 0, 36.5)
			_kaick.global_position = revelacao \
				if _kaick_livre(revelacao) else _kaick_ponto_ao_lado(pos)
			_kaick_modo = "encontro"
			if _capitulo1 != null:
				_capitulo1.forcar_estado_kaick(2)  # REVELADO
		Etapa.SUPRIMENTOS:
			_kaick.global_position = _kaick_pos_salva_ou_ao_lado(
				dados, pos)
			_kaick_modo = "seguindo"
			if _capitulo1 != null and _capitulo1.kaick_estado_nome() \
					not in ["seguindo", "esperando", "explorando"]:
				_capitulo1.forcar_estado_kaick(3)  # SEGUINDO
		Etapa.COOPERATIVO:
			# Fecha eventos que o timer levaria e deixa a estrutura
			# aberta com o Kaick sustentando/aguardando no ponto.
			for evento: String in ["suprimentos_encerrados",
					"marley_moveu_estrutura", "kaick_sustentando"]:
				if _capitulo1 != null \
						and _capitulo1.proximo_evento() == evento:
					_cap_evento(evento)
			_estrutura_aberta = true
			if _estrutura_saida != null:
				_estrutura_saida.position.x = ESTRUTURA_X_ABERTA
				_estrutura_saida.rotation_degrees.z = 18.0
			prox = _capitulo1.proximo_evento() \
				if _capitulo1 != null else ""
			if prox == "ajudou_kaick_atravessar":
				_coop_estado = "aguardando"
				_kaick.global_position = KAICK_PONTO_BOCA
				_kaick_modo = "aguardando_ajuda"
				if _capitulo1 != null:
					_capitulo1.forcar_estado_kaick(7)  # AGUARDANDO_AJUDA
			else:
				_coop_estado = "sustentando"
				_kaick.global_position = KAICK_PONTO_SUSTENTAR
				_kaick_modo = "sustentando"
				if _capitulo1 != null:
					_capitulo1.forcar_estado_kaick(6)  # COOPERANDO
		Etapa.DESPEDIDA:
			_coop_estado = "concluido"
			_kaick.global_position = _kaick_pos_salva_ou_ao_lado(
				dados, pos)
			_kaick_modo = "despedida"
			if _capitulo1 != null:
				_capitulo1.forcar_estado_kaick(8)  # SAINDO
	# Olhando pro Marley, velocidade visual zerada (sem deslize).
	var olhar: Vector3 = pos - _kaick.global_position
	olhar.y = 0.0
	if olhar.length() > 0.3:
		_kaick.rotation.y = atan2(olhar.x, olhar.z)
	_kaick.set("velocidade_visual", 0.0)
	_kaick.set("velocidade_local", Vector2.ZERO)


func _kaick_pos_salva_ou_ao_lado(dados: Dictionary,
		pos: Vector3) -> Vector3:
	var salva: Variant = dados.get("kaick_pos", [])
	if typeof(salva) == TYPE_ARRAY and (salva as Array).size() == 3:
		var candidato := Vector3(float(salva[0]), 0.0, float(salva[2]))
		var d: float = Vector2(candidato.x - pos.x,
			candidato.z - pos.z).length()
		if d >= 1.25 and d <= 3.6 and _kaick_livre(candidato):
			return candidato
	return _kaick_ponto_ao_lado(pos)
