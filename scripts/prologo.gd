extends RefCounted
## PRÓLOGO — roteiro do usuário (docs/prologo-roteiro-usuario.md), diálogos
## EXATOS como escritos: Cena 1 notícias, Cena 2 jantar (piada do Amaric),
## Cena 3 sofá/WhatsApp com Kaick, Cena 4 último momento com Amaric,
## Cena 5 explosão. Depois do corte pra preto conecta no apagão de 2 dias,
## escombros jogável, rádio fragmentado e recomposição. Nenhuma fala foi
## cortada ou alterada; o WhatsApp só ganhou apresentação de mensagem.
##
## Direção de câmera (polimento): planos nomeados por cômodo, cortes secos
## entre quem fala no jantar/corredor, push-in/pull-back lentos dentro do
## plano (deriva) e FOV por plano. Nenhum plano atravessa parede/móvel:
## layout da casa em mundo.gd — sala z>-11,4 (sofá -2,9/-9,2 com braços
## x -2,01..-1,75, TV -2,7/-7,9), divisórias x=-1,2 (z -15..-10,2) e
## z=-11,4 (x 0..4,4) com vão em x<0, cozinha/mesa 3,1/-13,4 (geladeira
## x 3,66..4,38/z -12,89..-12,21 e pia x 3,58../z -14,85..-13,75 comem
## as cadeiras do lado leste — Amaric/Marquise sentam nas cabeceiras
## norte/sul da mesa, cadeiras do mundo fora dos eletros), quarto x<-1,2/z<-10,2
## (cama x -4,3..-2,8/z -14,95..-12,85: Marley fica na faixa livre
## x -2,45..-2,3, NUNCA sobre a cama). Caminhos passam pelo vão e pela
## frente do sofá, nunca por parede/móvel. Quem fala fica visível no
## plano dele; Marquise serve em pé a oeste da mesa, senta no jantar e
## levanta pra pia (como o roteiro diz).
##
## Cada passo: [duração_s, legenda, câmera_pos, câmera_alvo, ação,
## movimentos, opções]. Duração 0 = proporcional à legenda
## (duracao_legenda): falas curtas rápidas, TV longa legível, WhatsApp
## ágil; durações explícitas são pausas dramáticas/entradas. Entre um
## passo e o próximo há SEMPRE um intervalo sem legenda (a fala atual
## sai com fade antes da próxima entrar): intervalo_entre() define
## 0,35s WhatsApp, 0,40s mesmo falante, 0,55s troca de personagem,
## 0,65s rubrica/troca de cena e 0,80s momento emocional/rádio/
## explosão. Nenhuma fala fica em cima da outra. Opções:
## {"corte": true} corte seco (senão o diretor desliza), {"deriva":
## Vector3} deslocamento lento da câmera durante o plano, {"fov": float}
## sobrescreve o FOV do plano. Movimento: [ator, destino, rot_y] ou
## [ator, destino, rot_y, [via...], "olhar_caminho"] com waypoints.
## Ação pode encadear com ";": sons/cena nomeados no diretor e
## "gesto:<ator>:<tipo>" (risada, enfase, suspiro, olhar, servir, beijo,
## beber, celular) aplicados pelo diretor sem depender de API nova do
## personagem. Encenação facial/olhar por cena vai pelo mesmo canal:
## "gesto:<ator>:expr_<neutro|alegria|tristeza|medo|surpresa|
## sofrimento>" e "gesto:<ator>:olhar_<marley|amaric|marquise|josias|
## tv>" — o personagem traduz p/ definir_expressao/olhar_para (ver
## personagem.gd _gesto_diretor). Expressão/olhar persistem até o
## próximo gesto expr_/olhar_ do ator; vêm ANTES do gesto corporal
## do passo p/ não apagar o gesto de raiz do diretor. Limpeza de
## transição (Frente AS): "gesto:<ator>:olhar_limpar" ->
## limpar_olhar() e "gesto:<ator>:expr_limpar" -> neutro, emitidos
## quando o interlocutor/cena acabou (família fora de quadro no
## corte p/ o sofá, Marquise voltando p/ a cozinha, Marley sozinho
## no quarto e nos escombros) — nunca com interlocutor presente,
## onde o olhar deve persistir. Nenhuma fala, duração ou intervalo
## muda por causa da encenação.
##
## Encenação final (Frente AM, docs/prologo-encenacao.md): gesto
## corporal nunca repete em passos seguidos p/ o mesmo ator (WhatsApp
## alterna ler=celular / responder=digitar; escombros alterna
## enfase/tossir/enfase); "gesto:<ator>:olhar" (varredura de cabeça)
## só sem interlocutor — procurar coisas/origem do som/resposta nos
## escombros —, com interlocutor vai olhar_<ator> (olhar_para vence o
## olhar_desvio automático do gameplay e persiste, então reemitir a
## cada troca de interlocutor); uma anim: por ator por passo (a
## segunda substituía a primeira no mesmo frame); deriva da câmera
## nunca cruza divisória (quarto: x final < -1,2).
## Duração total: ver duracao_total().

# Planos: [posição, alvo, fov]. Posições dentro dos cômodos, sem invadir
# sofá (-2,9/-9,2), mesa (3,1/-13,4), pia/armário (x>3,5) nem divisórias.
const TV_CLOSE: Array = [Vector3(-1.55, 1.35, -8.75), Vector3(-2.7, 1.05, -7.95), 40.0]
const SALA_OTS: Array = [Vector3(-1.7, 1.55, -10.35), Vector3(-2.7, 1.0, -7.95), 44.0]
const SALA_MEDIO: Array = [Vector3(-0.7, 1.5, -8.3), Vector3(-2.65, 1.0, -9.25), 46.0]
const SALA_GERAL: Array = [Vector3(0.55, 2.0, -10.9), Vector3(-2.75, 0.85, -8.7), 50.0]
const SALA_CELULAR: Array = [Vector3(-0.75, 1.58, -8.15), Vector3(-2.55, 1.22, -9.25), 46.0]
const SALA_DOIS: Array = [Vector3(0.15, 1.6, -8.35), Vector3(-1.8, 1.05, -9.45), 46.0]
const MARQUISE_SALA: Array = [Vector3(-2.15, 1.5, -10.3), Vector3(-1.0, 1.32, -9.35), 42.0]
const MARLEY_SALA: Array = [Vector3(-0.55, 1.45, -8.55), Vector3(-2.6, 1.02, -9.3), 40.0]
const SALA_BEIJO: Array = [Vector3(-2.9, 1.55, -10.6), Vector3(-1.35, 1.3, -9.0), 44.0]
const COZ_GERAL: Array = [Vector3(0.2, 2.2, -13.4), Vector3(3.1, 0.9, -13.45), 52.0]
const COZ_MARLEY: Array = [Vector3(3.3, 1.42, -13.55), Vector3(2.32, 1.22, -12.6), 42.0]
const COZ_AMARIC: Array = [Vector3(2.5, 1.42, -13.95), Vector3(3.32, 1.28, -12.55), 42.0]
const COZ_JOSIAS: Array = [Vector3(3.75, 1.5, -13.15), Vector3(2.3, 1.2, -14.3), 42.0]
const COZ_MARQUISE: Array = [Vector3(3.6, 1.5, -13.25), Vector3(1.8, 1.25, -13.45), 42.0]
const COZ_MARQUISE_SENTADA: Array = [Vector3(2.45, 1.52, -12.9), Vector3(3.32, 1.32, -14.15), 42.0]
const COZ_DOIS_AJ: Array = [Vector3(1.15, 1.68, -12.15), Vector3(3.0, 1.05, -13.55), 48.0]
const COZ_MARQUISE_PIA: Array = [Vector3(1.9, 1.55, -13.1), Vector3(3.32, 1.25, -14.3), 44.0]
const CORREDOR_DOIS: Array = [Vector3(1.35, 1.7, -9.2), Vector3(-0.7, 1.3, -9.2), 48.0]
const CORREDOR_AMARIC: Array = [Vector3(-0.02, 1.56, -9.8), Vector3(-0.85, 1.45, -8.55), 40.0]
const CORREDOR_MARLEY: Array = [Vector3(-0.42, 1.58, -8.32), Vector3(-0.42, 1.42, -9.85), 40.0]
const QUARTO_GERAL: Array = [Vector3(-1.45, 1.8, -10.95), Vector3(-2.7, 1.05, -13.35), 48.0]
const QUARTO_CLOSE: Array = [Vector3(-1.35, 1.58, -11.85), Vector3(-2.35, 1.25, -13.2), 44.0]
const ESCOMBROS_BAIXO: Array = [Vector3(1.35, 0.72, -9.65), Vector3(-0.05, 0.52, -11.0), 48.0]
const ESCOMBROS_MEDIO: Array = [Vector3(1.85, 1.18, -9.15), Vector3(0.0, 0.68, -11.0), 46.0]


static func duracao_legenda(legenda: String) -> float:
	# Tempo de leitura proporcional: WhatsApp ágil, fala normal, TV longa
	# legível (teto pra não travar o ritmo), rubrica curta.
	if "· WhatsApp" in legenda or "· digitando" in legenda:
		var msg: String = legenda.split("\n", true, 1)[1] if "\n" in legenda else legenda
		return clampf(0.95 + float(msg.length()) * 0.025, 1.05, 1.7)
	if "(TV):" in legenda:
		var fala_tv: String = legenda.split(":", true, 1)[1].strip_edges()
		return clampf(0.8 + float(fala_tv.length()) / 26.0, 2.6, 7.0)
	if legenda.begins_with("["):
		return clampf(1.3 + float(legenda.length()) / 34.0, 1.5, 2.8)
	var fala: String = legenda.split(":", true, 1)[1].strip_edges() if ":" in legenda else legenda
	return clampf(0.7 + float(fala.length()) / 20.0, 1.1, 3.8)


# Intervalos entre falas (s): a legenda atual sai (fade rápido no HUD)
# e só depois desse respiro a próxima entra. Faixa 0,35–0,80 conforme
# o contexto — nunca zero, nunca uma fala em cima da outra.
const INTERVALO_WHATSAPP: float = 0.35
const INTERVALO_MESMO_FALANTE: float = 0.40
const INTERVALO_TROCA_PERSONAGEM: float = 0.55
const INTERVALO_CENA: float = 0.65
const INTERVALO_EMOCIONAL: float = 0.80

# Trechos que pedem o respiro maior (0,80s): despedidas, última
# conversa com o Amaric, explosão, escombros, rádio e resgate.
const _MARCADORES_EMOCIONAIS: Array[String] = [
	"[beijo rápido", "Te amo, viu?", "Também te amo",
	"intervenção militar direta", "interferência na imagem",
	"Ô, Marley!", "E fecha a porta quando sair!", "som grave de avião",
	"antes de enviar", "QUE PORRA É ESSA", "estrondo gigantesco",
	"zumbido agudo", "Pai…?", "[sem resposta]", "Mãe?!", "PAI!",
	"MÃE! MÃE!", "CORTE PARA PRETO", "dois dias assim", "fresta de luz",
	"[rádio", "rádio morre", "Pai? ...Pai!", "uma voz fraca",
	"chorando e rindo", "tu tá vivo", "Não são de gente",
	"Isso não era uma pessoa", "respiração áspera",
	"A gente vai se ver de novo", "foto da família no bolso",
]


static func eh_whatsapp(legenda: String) -> bool:
	return "· WhatsApp" in legenda or "· digitando" in legenda \
		or legenda.begins_with("[WhatsApp]")


static func _falante(legenda: String) -> String:
	# Quem fala, pelo prefixo do roteiro; "" = rubrica de cena.
	if legenda.begins_with("["):
		# "[rádio] AMARIC: ..." tem falante depois da rubrica.
		var fecha: int = legenda.find("] ")
		if fecha > 0:
			var resto: String = legenda.substr(fecha + 2)
			if ":" in resto:
				return resto.split(":", true, 1)[0].strip_edges()
		return ""
	if "·" in legenda:
		return legenda.split("·", true, 1)[0].strip_edges()
	if ":" in legenda:
		return legenda.split(":", true, 1)[0].strip_edges()
	return ""


static func _eh_emocional(legenda: String) -> bool:
	for marcador: String in _MARCADORES_EMOCIONAIS:
		if marcador in legenda:
			return true
	return false


## Respiro sem legenda entre a fala atual e a próxima. Também usado
## pela fila de falas do gameplay (rádio, Marta etc.), pra regra ser
## uma só no jogo inteiro. proxima vazia = fim da sequência.
static func intervalo_entre(atual: String, proxima: String) -> float:
	if atual == "":
		return INTERVALO_WHATSAPP
	if proxima == "":
		return INTERVALO_EMOCIONAL if _eh_emocional(atual) else INTERVALO_CENA
	if _eh_emocional(atual) or _eh_emocional(proxima):
		return INTERVALO_EMOCIONAL
	var whats_atual: bool = eh_whatsapp(atual)
	var whats_proxima: bool = eh_whatsapp(proxima)
	if whats_atual and whats_proxima:
		return INTERVALO_WHATSAPP
	if whats_atual != whats_proxima:
		return INTERVALO_CENA  # entra/sai do celular: troca de cena
	var falante_atual: String = _falante(atual)
	var falante_proxima: String = _falante(proxima)
	if falante_atual == "" or falante_proxima == "":
		return INTERVALO_CENA  # rubrica envolvida: respiro de cena
	if falante_atual == falante_proxima:
		return INTERVALO_MESMO_FALANTE
	return INTERVALO_TROCA_PERSONAGEM


## Tempo em que a legenda do passo fica na tela (sem o intervalo).
static func duracao_exibicao(passo: Array) -> float:
	var d: float = float(passo[0])
	return d if d > 0.0 else duracao_legenda(String(passo[1]))


static func duracao_total() -> float:
	# Exibição de cada passo + intervalo sem legenda depois dele
	# (inclusive o respiro final antes do gameplay assumir).
	var lista: Array = passos()
	var total: float = 0.0
	for i: int in range(lista.size()):
		var passo: Array = lista[i]
		var proxima: String = String(lista[i + 1][1]) if i + 1 < lista.size() else ""
		total += duracao_exibicao(passo) + intervalo_entre(String(passo[1]), proxima)
	return total


static func _p(duracao: float, legenda: String, plano: Array, acao: String = "", movimentos: Array = [], opcoes: Dictionary = {}) -> Array:
	var opc: Dictionary = opcoes.duplicate()
	if not opc.has("fov"):
		opc["fov"] = float(plano[2])
	return [duracao, legenda, plano[0], plano[1], acao, movimentos, opc]


static func passos() -> Array:
	return [
		_p(2.8, "[TELA PRETA. Som de televisão ao fundo.]", TV_CLOSE, "gesto:marley:expr_neutro;gesto:marley:olhar_tv;abertura", [], {"corte": true, "deriva": Vector3(-0.1, -0.02, 0.08)}),
		_p(0.0, "JORNALISTA (TV): Boa noite. Interrompemos nossa programação para uma atualização sobre o agravamento do conflito entre Brasil e Estados Unidos.", TV_CLOSE, "", [], {"deriva": Vector3(-0.12, -0.02, 0.09)}),
		_p(0.0, "JORNALISTA (TV): Nas últimas horas, a situação diplomática entre os dois países atingiu um novo nível de tensão. O governo brasileiro acusa os Estados Unidos de violação territorial, enquanto Washington afirma que novas medidas serão tomadas caso os ataques continuem.", TV_CLOSE, "", [], {"deriva": Vector3(-0.06, 0.01, 0.05)}),
		_p(0.0, "JORNALISTA (TV): Organizações internacionais já demonstram preocupação com a possibilidade de uma escalada militar de proporções imprevisíveis. Especialistas alertam para o risco de utilização de armamentos de grande poder destrutivo.", SALA_OTS, "", [], {"corte": true}),
		_p(0.0, "JORNALISTA 2 (TV): Moradores de diferentes regiões do país relatam movimentações militares e dificuldades para encontrar combustível. O governo recomenda que a população acompanhe os comunicados oficiais.", SALA_MEDIO, "gesto:marley:celular", [], {"corte": true}),
		_p(3.0, "[a câmera se afasta: Marley no sofá, distraído entre a TV e o celular]", SALA_GERAL, "anim:marley:mexer_celular", [], {}),
		_p(0.0, "JORNALISTA (TV): Até o momento, não há confirmação de ataques em território brasileiro…", SALA_OTS, "gesto:marley:olhar_tv;tv_baixa", [], {"corte": true}),
		_p(0.0, "MARQUISE: Marley! A comida tá na mesa!", COZ_MARQUISE, "gesto:marquise:enfase", [], {"corte": true}),
		_p(0.0, "MARQUISE: Marley!", SALA_MEDIO, "gesto:marquise:olhar_marley;gesto:marley:expr_surpresa;gesto:marley:olhar_marquise;", [], {"corte": true}),
		_p(0.0, "MARLEY: Já vou!", MARLEY_SALA, "gesto:marley:expr_neutro;gesto:marley:olhar_marquise;", [], {"corte": true}),
		_p(0.0, "MARQUISE: Você falou isso faz cinco minutos!", COZ_MARQUISE, "gesto:marquise:enfase", [], {"corte": true}),
		_p(2.2, "MARLEY: Meu Deus…", MARLEY_SALA, "gesto:marley:olhar_tv;levantar_marley;anim:marley:levantar_sofa", [["marley", Vector3(0.15, 0, -10.15), 2.55, [Vector3(-2.35, 0, -8.45), Vector3(-1.55, 0, -8.6), Vector3(0.0, 0, -9.55)], "olhar_caminho"]], {"corte": true}),
		_p(3.4, "AMARIC: Olha quem resolveu aparecer.", COZ_GERAL, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:expr_alegria;gesto:marley:olhar_amaric;gesto:josias:expr_alegria;gesto:josias:olhar_marley;gesto:marquise:expr_alegria;gesto:marquise:olhar_marley;sentar_jantar", [["marley", Vector3(2.3, 0, -12.55), 2.39, [Vector3(-0.5, 0, -10.9), Vector3(-0.45, 0, -12.3), Vector3(1.15, 0, -12.35)], "olhar_caminho"], ["marquise", Vector3(1.75, 0, -13.55), 1.46, [], "olhar_caminho"]], {"corte": true, "deriva": Vector3(0.35, -0.12, -0.25)}),
		_p(0.0, "MARLEY: Calma, pô. Tô aqui.", COZ_GERAL, "gesto:marley:olhar_josias;gesto:amaric:olhar_marley;gesto:josias:olhar_marley;gesto:marquise:olhar_marley", [], {}),
		_p(0.0, "JOSIAS: Esse menino, quando era pequeno, era o primeiro a sentar na mesa.", COZ_DOIS_AJ, "gesto:josias:olhar_marley;gesto:marley:olhar_josias;anim:amaric:comer", [], {"corte": true}),
		_p(0.0, "MARLEY: Vô, eu tava assistindo uma coisa.", COZ_MARLEY, "gesto:marley:olhar_josias;gesto:josias:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARQUISE: Uma coisa muito importante, pelo visto. Tive que chamar umas três vezes.", COZ_MARQUISE, "gesto:marquise:olhar_marley;gesto:marley:olhar_marquise;gesto:marquise:enfase", [], {"corte": true}),
		_p(0.0, "AMARIC: Deixa o menino. Deve estar resolvendo os problemas do país.", COZ_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;", [], {"corte": true}),
		_p(0.0, "MARLEY: Exatamente. Tô trabalhando pra melhorar o Brasil.", COZ_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley;gesto:josias:olhar_marley;gesto:marquise:olhar_marley;anim:josias:comer", [], {"corte": true}),
		_p(0.0, "JOSIAS: Então começa lavando os pratos depois.", COZ_JOSIAS, "gesto:josias:expr_alegria;gesto:josias:olhar_marley;", [], {"corte": true}),
		_p(2.0, "[Amaric ri]", COZ_AMARIC, "risada:amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Aí já é querer demais.", COZ_MARLEY, "gesto:marley:olhar_josias;gesto:marley:expr_alegria", [], {"corte": true}),
		_p(0.0, "MARQUISE: Vai querer mais arroz?", COZ_MARQUISE, "gesto:marquise:expr_alegria;gesto:marquise:olhar_marley;gesto:marley:olhar_marquise", [], {"corte": true}),
		_p(0.0, "MARLEY: Quero.", COZ_MARLEY, "anim:marquise:servir_mesa", [], {"corte": true}),
		_p(0.0, "AMARIC: E aí, como foi o dia?", COZ_DOIS_AJ, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;gesto:marquise:olhar_marley", [["marquise", Vector3(1.9, 0, -14.7), 1.57, [Vector3(1.82, 0, -13.95)], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "MARLEY: Foi tranquilo. Nada demais.", COZ_MARLEY, "marquise_senta_logo", [["marquise", Vector3(3.32, 0, -14.18), -0.27, [Vector3(2.6, 0, -14.72)], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "AMARIC: Treinou hoje?", COZ_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;anim:marley:comer", [], {"corte": true}),
		_p(0.0, "MARLEY: Não. Vou mais tarde.", COZ_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley", [], {"corte": true}),
		_p(0.0, "AMARIC: Mais tarde quando? Você fala isso todo dia.", COZ_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Hoje eu vou, pai. O Kaick tá me chamando.", COZ_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley", [], {"corte": true}),
		_p(0.0, "JOSIAS: Kaick… esse é aquele teu amigo?", COZ_JOSIAS, "gesto:josias:expr_neutro;gesto:marley:olhar_josias;gesto:josias:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARLEY: É, vô.", COZ_MARLEY, "gesto:marley:olhar_josias;gesto:josias:olhar_marley", [], {"corte": true}),
		_p(0.0, "JOSIAS: Rapaz, vocês não cansam de ficar correndo pra lá e pra cá?", COZ_JOSIAS, "gesto:josias:olhar_marley;gesto:marley:olhar_josias;gesto:amaric:olhar_josias", [], {"corte": true}),
		_p(0.0, "MARLEY: É treino, vô.", COZ_MARLEY, "gesto:marley:olhar_josias;gesto:josias:olhar_marley", [], {"corte": true}),
		_p(0.0, "JOSIAS: No meu tempo, treino era carregar saco de cimento. Quero ver vocês aguentarem.", COZ_JOSIAS, "gesto:josias:expr_alegria;gesto:amaric:olhar_josias;gesto:josias:enfase;anim:marquise:comer", [], {"corte": true, "deriva": Vector3(0.22, -0.03, 0.05)}),
		_p(0.0, "AMARIC: Deixa ele, pai. Daqui a pouco o Marley vai querer carregar cimento também, só pra provar que consegue.", COZ_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;gesto:josias:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Vocês dois tão muito engraçados hoje.", COZ_GERAL, "gesto:marley:expr_alegria;gesto:marley:olhar_amaric;gesto:amaric:olhar_marley;gesto:josias:olhar_marley;gesto:marquise:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARQUISE: Falando nisso, Marley, você viu que a conta de luz veio mais cara?", COZ_MARQUISE_SENTADA, "gesto:marquise:expr_neutro;gesto:marley:olhar_marquise;gesto:marquise:olhar_marley;anim:amaric:beber", [], {"corte": true}),
		_p(0.0, "MARLEY: Não fui eu.", COZ_MARLEY, "gesto:marley:olhar_marquise;gesto:marquise:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARQUISE: Ninguém falou que foi você.", COZ_MARQUISE_SENTADA, "gesto:marquise:olhar_marley;gesto:marley:olhar_marquise;gesto:marquise:expr_alegria", [], {"corte": true}),
		_p(0.0, "AMARIC: Mas ele já se defendeu. Alguma coisa tem.", COZ_AMARIC, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;", [], {"corte": true}),
		_p(2.2, "[todos riem]", COZ_GERAL, "gesto:marley:expr_alegria;gesto:marley:olhar_amaric;gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marquise:expr_alegria;gesto:marquise:olhar_marley;gesto:josias:expr_alegria;gesto:josias:olhar_amaric;risada:todos", [], {"corte": true}),
		_p(0.0, "MARLEY: É porque nessa casa tudo sobra pra mim.", COZ_MARLEY, "gesto:marley:expr_alegria;gesto:marley:olhar_amaric;gesto:amaric:olhar_marley;gesto:marquise:olhar_marley;gesto:josias:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARQUISE: Ah, claro. O injustiçado da família.", COZ_MARQUISE_SENTADA, "gesto:marquise:expr_alegria;gesto:marquise:olhar_marley;gesto:marley:olhar_marquise;anim:josias:beber", [], {"corte": true}),
		_p(0.0, "JOSIAS: Eu queria ver vocês reclamando de alguma coisa lá na roça, no meu tempo.", COZ_JOSIAS, "gesto:josias:olhar_marley;gesto:marley:olhar_josias;gesto:amaric:olhar_josias", [], {"corte": true}),
		_p(0.0, "AMARIC: Pai, lá no seu tempo nem televisão tinha.", COZ_AMARIC, "gesto:amaric:olhar_josias", [], {"corte": true}),
		_p(0.0, "JOSIAS: E era muito melhor.", COZ_JOSIAS, "gesto:josias:expr_alegria;gesto:josias:olhar_marley;", [], {"corte": true}),
		_p(0.0, "MARLEY: Então por que o senhor assiste televisão todo dia?", COZ_MARLEY, "gesto:marley:olhar_josias;gesto:josias:olhar_marley", [], {"corte": true}),
		_p(0.0, "JOSIAS: Pra ver se aparece alguém falando alguma coisa que preste.", COZ_JOSIAS, "gesto:josias:olhar_marley", [], {"corte": true}),
		_p(2.0, "[Amaric ri]", COZ_AMARIC, "risada:amaric", [], {"corte": true}),
		_p(0.0, "AMARIC: Vocês sabem por que o computador foi ao médico?", COZ_AMARIC, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;gesto:amaric:enfase", [], {"deriva": Vector3(0.05, -0.02, -0.14)}),
		_p(0.0, "MARLEY: Não, pai. Lá vem.", COZ_MARLEY, "gesto:marley:expr_neutro;gesto:marley:suspiro", [], {"corte": true}),
		_p(0.0, "AMARIC: Porque tava com um vírus.", COZ_AMARIC, "gesto:amaric:enfase", [], {"corte": true}),
		_p(2.6, "[Amaric ri da própria piada. Marley, sem expressão.]", COZ_GERAL, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:expr_neutro;gesto:marley:olhar_amaric;gesto:marquise:expr_alegria;gesto:josias:expr_alegria;risada:amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Caramba, pai. Essa foi muito ruim.", COZ_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley;anim:josias:comer", [], {"corte": true}),
		_p(0.0, "MARQUISE: Amaric, pelo amor de Deus…", COZ_MARQUISE_SENTADA, "gesto:marquise:olhar_amaric;gesto:marquise:suspiro", [], {"corte": true}),
		_p(0.0, "JOSIAS: Eu já ouvi essa umas vinte vezes.", COZ_JOSIAS, "gesto:josias:olhar_amaric;gesto:amaric:olhar_josias;", [], {"corte": true}),
		_p(0.0, "AMARIC: Mas continua boa.", COZ_AMARIC, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;gesto:josias:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Boa pra quem, velho?", COZ_MARLEY, "gesto:marley:expr_alegria;gesto:marley:olhar_amaric;gesto:amaric:olhar_marley", [], {"corte": true}),
		_p(0.0, "AMARIC: Pra mim, que sou o dono da piada.", COZ_AMARIC, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(2.6, "[todos riem. Marquise levanta.]", COZ_GERAL, "gesto:marley:expr_alegria;gesto:marley:olhar_marquise;gesto:amaric:expr_alegria;gesto:marquise:expr_alegria;gesto:marquise:olhar_marley;gesto:josias:expr_alegria;marquise_levantar;risada:todos", [["marquise", Vector3(3.3, 0, -14.28), 1.35, [], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "MARQUISE: Marley, quando terminar, deixa seu prato na pia, tá?", COZ_MARQUISE_PIA, "gesto:marquise:expr_neutro;gesto:marquise:olhar_marley;gesto:marley:olhar_marquise;anim:marquise:pegar_prato", [], {"corte": true}),
		_p(0.0, "MARLEY: Tá bom.", COZ_MARLEY, "gesto:marley:olhar_marquise;gesto:marquise:olhar_marley", [], {"corte": true}),
		_p(0.0, "AMARIC: E não esquece de levar o do seu avô.", COZ_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "JOSIAS: Eu consigo levar meu próprio prato, rapaz.", COZ_JOSIAS, "gesto:josias:olhar_amaric;gesto:amaric:olhar_josias;gesto:josias:enfase", [], {"corte": true}),
		_p(0.0, "AMARIC: Eu sei, pai. Tô tentando educar o menino.", COZ_AMARIC, "gesto:amaric:olhar_josias;gesto:josias:olhar_amaric;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Eu tô ouvindo, sabia?", COZ_MARLEY, "gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARQUISE: Então aproveita e obedece.", COZ_MARQUISE_PIA, "anim:marquise:lavar_louca", [], {"corte": true}),
		_p(3.8, "[todos riem. A conversa baixa ao fundo, a família termina o jantar.]", COZ_GERAL, "gesto:marley:expr_alegria;gesto:marley:olhar_amaric;gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marquise:expr_alegria;gesto:josias:expr_alegria;gesto:josias:olhar_marley;risada:todos;fade_meio", [], {"corte": true, "deriva": Vector3(-0.55, 0.22, 0.45)}),
		_p(3.2, "[Marley deitado no sofá, TV num programa qualquer. O celular vibra.]", SALA_GERAL, "gesto:marley:expr_neutro;gesto:marley:olhar_tv;gesto:amaric:expr_limpar;gesto:amaric:olhar_limpar;gesto:josias:expr_limpar;gesto:josias:olhar_limpar;gesto:marquise:expr_limpar;gesto:marquise:olhar_limpar;cena_sofa;celular_vibra", [], {"corte": true}),
		_p(0.0, "KAICK · WhatsApp\ntu vai colar hj?", SALA_CELULAR, "whats_recebe;gesto:marley:celular", [], {"corte": true, "deriva": Vector3(0.14, -0.03, 0.1)}),
		_p(0.0, "MARLEY · WhatsApp\nvou sim", SALA_CELULAR, "whats_envia;anim:marley:digitar", [], {}),
		_p(0.0, "KAICK · WhatsApp\naté agora nada kkkkk", SALA_MEDIO, "whats_recebe;gesto:marley:celular", [], {"corte": true}),
		_p(0.0, "MARLEY · WhatsApp\ncalma doido", SALA_MEDIO, "whats_envia;anim:marley:digitar", [], {}),
		_p(0.0, "KAICK · WhatsApp\njá tô esperando faz mó cota", SALA_CELULAR, "whats_recebe;gesto:marley:celular", [], {"corte": true}),
		_p(0.0, "MARLEY · WhatsApp\nnem falei que tava indo ainda", SALA_CELULAR, "whats_envia;anim:marley:digitar", [], {}),
		_p(0.0, "KAICK · WhatsApp\nentão vai logo", SALA_MEDIO, "whats_recebe;gesto:marley:celular", [], {"corte": true}),
		_p(0.0, "MARLEY · WhatsApp\nvou me arrumar aqui", SALA_MEDIO, "whats_envia;anim:marley:digitar", [], {}),
		_p(0.0, "KAICK · WhatsApp\ntraz a luva", SALA_CELULAR, "whats_recebe;gesto:marley:celular", [["marquise", Vector3(1.9, 0, -14.7), -1.57, [Vector3(2.6, 0, -14.7)], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "MARLEY · WhatsApp\ntá comigo", SALA_CELULAR, "whats_envia;anim:marley:digitar", [["marquise", Vector3(-0.45, 0, -13.7), 3.14, [Vector3(0.4, 0, -14.65), Vector3(-0.45, 0, -14.45)], "olhar_caminho"]], {}),
		_p(0.0, "KAICK · WhatsApp\ne vê se hoje tu não fica reclamando", SALA_MEDIO, "whats_recebe;gesto:marley:celular", [["marquise", Vector3(-0.5, 0, -11.2), 0.0, [], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "MARLEY · WhatsApp\nvai sonhando kkkkk", SALA_MEDIO, "gesto:marley:expr_alegria;whats_envia;anim:marley:digitar", [["marquise", Vector3(-0.62, 0, -10.4), 0.0, [], "olhar_caminho"]], {}),
		_p(0.0, "KAICK · WhatsApp\nkkkkkkkk", SALA_CELULAR, "whats_recebe;gesto:marley:celular", [["marquise", Vector3(-0.7, 0, -9.95), -0.6, [], "olhar_caminho"]], {"corte": true}),
		_p(2.6, "[Marley sorri. Marquise aparece na entrada da sala.]", SALA_DOIS, "gesto:marley:expr_alegria;gesto:marley:olhar_marquise;gesto:marquise:expr_alegria;gesto:marquise:olhar_marley", [["marquise", Vector3(-0.85, 0, -9.7), -1.35, [], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "MARQUISE: Vai sair?", MARQUISE_SALA, "gesto:marquise:olhar_marley;gesto:marley:olhar_marquise;", [], {"corte": true}),
		_p(0.0, "MARLEY: Vou ali treinar com o Kaick.", MARLEY_SALA, "gesto:marley:expr_neutro;gesto:marley:olhar_marquise;gesto:marquise:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARQUISE: Agora?", MARQUISE_SALA, "gesto:marquise:expr_surpresa;gesto:marquise:olhar_marley;gesto:marley:olhar_marquise", [], {"corte": true}),
		_p(0.0, "MARLEY: É rapidinho.", MARLEY_SALA, "gesto:marley:olhar_marquise;gesto:marquise:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARQUISE: Rapidinho… Sei.", MARQUISE_SALA, "gesto:marquise:expr_neutro;gesto:marquise:suspiro", [], {"corte": true}),
		_p(0.0, "MARQUISE: Não vai voltar tarde, hein?", SALA_DOIS, "gesto:marquise:expr_tristeza;gesto:marquise:olhar_marley;gesto:marley:expr_neutro;gesto:marley:olhar_marquise;", [], {"corte": true}),
		_p(0.0, "MARLEY: Não, mãe.", MARLEY_SALA, "gesto:marley:olhar_marquise;gesto:marquise:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARQUISE: E leva um casaco. Tá ventando.", MARQUISE_SALA, "gesto:marquise:enfase", [], {"corte": true}),
		_p(0.0, "MARLEY: Mãe, tá calor.", MARLEY_SALA, "gesto:marley:olhar_marquise;gesto:marquise:olhar_marley;gesto:marley:expr_alegria", [], {"corte": true}),
		_p(0.0, "MARQUISE: Marley…", MARQUISE_SALA, "gesto:marquise:expr_tristeza;gesto:marquise:olhar_marley", [], {"corte": true}),
		_p(0.0, "MARLEY: Tá bom, vou levar.", MARLEY_SALA, "gesto:marley:expr_alegria;gesto:marley:olhar_marquise;gesto:marquise:expr_alegria;", [], {"corte": true}),
		_p(0.0, "MARQUISE: Seu pai tá lá fora. Vai falar com ele antes de sair.", SALA_DOIS, "gesto:marquise:olhar_marley;gesto:marley:olhar_marquise", [], {"corte": true}),
		_p(0.0, "MARLEY: Tá.", SALA_DOIS, "levantar_marley", [["marley", Vector3(-1.72, 0, -8.78), 1.84, [Vector3(-2.3, 0, -8.45), Vector3(-1.95, 0, -8.55)], "olhar_caminho"], ["marquise", Vector3(-1.05, 0, -9.2), -1.15, [], "olhar_caminho"]], {"corte": true}),
		_p(3.25, "[beijo rápido na cabeça dele]", SALA_BEIJO, "gesto:marquise:expr_alegria;gesto:marquise:olhar_marley;gesto:marley:expr_alegria;gesto:marley:olhar_marquise;anim:marquise:beijar_cabeca;anim:marley:abracar", [], {"corte": true}),
		_p(0.0, "MARQUISE: Te amo, viu?", MARQUISE_SALA, "gesto:marquise:expr_alegria;gesto:marquise:olhar_marley;gesto:marley:expr_alegria;gesto:marley:olhar_marquise;", [], {"corte": true}),
		_p(0.0, "MARLEY: Também te amo, mãe.", SALA_DOIS, "gesto:marley:expr_alegria;gesto:marley:olhar_marquise;gesto:marquise:expr_alegria;gesto:marquise:olhar_marley", [["marquise", Vector3(-0.45, 0, -11.55), 3.14, [Vector3(-0.55, 0, -10.55)], "olhar_caminho"], ["marley", Vector3(-1.55, 0, -9.35), -0.6, [], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "JORNALISTA (TV): …as autoridades ainda não descartam a possibilidade de uma intervenção militar direta nas próximas horas.", TV_CLOSE, "gesto:marley:expr_medo;gesto:marley:olhar_tv;gesto:marquise:expr_limpar;gesto:marquise:olhar_limpar;tv_tensao", [["marquise", Vector3(0.65, 0, -12.42), 1.57, [Vector3(-0.45, 0, -12.3)], "olhar_caminho"]], {"corte": true}),
		_p(2.3, "[interferência na imagem]", TV_CLOSE, "gesto:marley:expr_medo;gesto:marley:olhar_tv;tv_interferencia", [["marquise", Vector3(1.82, 0, -12.85), 1.98, [Vector3(1.2, 0, -12.5)], "olhar_caminho"]], {"deriva": Vector3(-0.08, 0.02, 0.06)}),
		_p(0.0, "MARLEY: Que merda…", SALA_MEDIO, "gesto:marley:expr_medo;gesto:marley:olhar_tv;passos_casa;amaric_porta", [["marley", Vector3(-0.4, 0, -9.85), -0.2, [Vector3(-0.95, 0, -9.55)], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "AMARIC: Vai sair, filho?", CORREDOR_DOIS, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:expr_neutro;gesto:marley:olhar_amaric;", [["amaric", Vector3(-0.85, 0, -8.55), 3.14, [], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "MARLEY: Vou, pai. Treinar com o Kaick.", CORREDOR_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley", [], {"corte": true}),
		_p(0.0, "AMARIC: Ah, tá. Vai com cuidado.", CORREDOR_AMARIC, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Pode deixar.", CORREDOR_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley", [], {"corte": true}),
		_p(0.0, "AMARIC: E não vai inventar de ficar brigando por aí, não.", CORREDOR_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric;gesto:amaric:enfase", [], {"corte": true}),
		_p(0.0, "MARLEY: É treino, pai.", CORREDOR_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley;gesto:marley:expr_alegria", [], {"corte": true}),
		_p(0.0, "AMARIC: Eu sei. Tô falando mesmo assim.", CORREDOR_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Tá bom, pai.", CORREDOR_DOIS, "gesto:marley:expr_alegria", [["marley", Vector3(-0.42, 0, -10.05), -0.18, [], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "AMARIC: Vai lá.", CORREDOR_AMARIC, "", [], {"corte": true}),
		_p(0.0, "AMARIC: Ô, Marley!", CORREDOR_AMARIC, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:amaric:enfase", [], {}),
		_p(0.0, "MARLEY: Oi?", CORREDOR_MARLEY, "gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "AMARIC: Depois vê se me ajuda com aquele negócio lá de fora.", CORREDOR_AMARIC, "gesto:amaric:olhar_marley;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Que negócio?", CORREDOR_MARLEY, "gesto:marley:expr_surpresa;gesto:marley:olhar_amaric;gesto:amaric:olhar_marley", [], {"corte": true}),
		_p(0.0, "AMARIC: Depois eu te mostro.", CORREDOR_AMARIC, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:olhar_amaric", [], {"corte": true}),
		_p(0.0, "MARLEY: Tá bom.", CORREDOR_MARLEY, "gesto:marley:olhar_amaric;gesto:amaric:olhar_marley", [], {"corte": true}),
		_p(0.0, "AMARIC: E fecha a porta quando sair!", CORREDOR_DOIS, "gesto:amaric:expr_alegria;gesto:amaric:olhar_marley;gesto:marley:expr_alegria;gesto:marley:olhar_amaric;amaric_senta_logo;anim:amaric:pegar_controle", [["amaric", Vector3(-2.25, 0, -9.28), -0.31, [Vector3(-1.5, 0, -8.62), Vector3(-2.2, 0, -8.5)], "olhar_caminho"]], {"corte": true}),
		_p(3.4, "MARLEY: Tá!", CORREDOR_DOIS, "aviao;anim:marley:abrir_porta", [["marley", Vector3(-2.3, 0, -12.95), -2.06, [Vector3(-0.9, 0, -9.95), Vector3(-1.75, 0, -10.15), Vector3(-2.05, 0, -11.6)], "olhar_caminho"]], {"corte": true}),
		_p(3.4, "[som grave de avião, muito longe. Marley procura suas coisas no quarto.]", QUARTO_GERAL, "gesto:marley:expr_neutro;gesto:marley:olhar_limpar;gesto:amaric:expr_limpar;gesto:amaric:olhar_limpar;gesto:marley:olhar;anim:marley:procurar_caixa", [["marley", Vector3(-2.42, 0, -13.75), -1.5, [Vector3(-2.45, 0, -13.35)], "olhar_caminho"]], {"corte": true}),
		_p(0.0, "KAICK · WhatsApp\ncadê tu, porra?", QUARTO_CLOSE, "celular;gesto:marley:celular", [["marley", Vector3(-2.3, 0, -13.1), 0.86, [Vector3(-2.42, 0, -13.3)], "olhar_caminho"]], {"corte": true}),
		_p(2.4, "MARLEY · digitando…\njá tô indo kkkkk", QUARTO_CLOSE, "whats_envia;anim:marley:digitar", [], {"deriva": Vector3(0.02, -0.02, -0.12)}),
		_p(3.6, "[antes de enviar… um som extremamente forte. Luz branca atravessa a janela.]", QUARTO_CLOSE, "gesto:marley:expr_medo;gesto:marley:olhar;pre_explosao", [], {"deriva": Vector3(-0.04, -0.01, -0.06)}),
		_p(1.9, "MARLEY: QUE PORRA É ESSA?!", QUARTO_CLOSE, "gesto:marley:expr_medo;onda;anim:marley:proteger_rosto", [], {"deriva": Vector3(-0.18, -0.3, 0.22)}),
		_p(4.6, "[estrondo gigantesco. A casa cede. Imagem branca. O som some.]", QUARTO_CLOSE, "apagao", [], {}),
		_p(3.6, "[zumbido agudo. A imagem volta fragmentada, poeira por tudo.]", ESCOMBROS_BAIXO, "gesto:marley:expr_sofrimento;gesto:marley:olhar_limpar;zumbido", [], {"corte": true}),
		_p(0.0, "MARLEY: Ah… ah…", ESCOMBROS_BAIXO, "gesto:marley:expr_sofrimento;", [], {"deriva": Vector3(0.1, 0.03, -0.12)}),
		_p(0.0, "MARLEY: Pai…?", ESCOMBROS_BAIXO, "gesto:marley:expr_medo;acordar", [], {}),
		_p(2.5, "[sem resposta]", ESCOMBROS_BAIXO, "gesto:marley:olhar", [], {}),
		_p(0.0, "MARLEY: Mãe?!", ESCOMBROS_BAIXO, "gesto:marley:expr_tristeza;gesto:marley:enfase", [], {}),
		_p(0.0, "MARLEY: PAI!", ESCOMBROS_BAIXO, "gesto:marley:expr_sofrimento;anim:marley:tossir", [], {}),
		_p(0.0, "MARLEY: MÃE! MÃE!", ESCOMBROS_BAIXO, "gesto:marley:expr_sofrimento;gesto:marley:enfase", [], {}),
		_p(4.4, "[a câmera perde o foco. Escurece. CORTE PARA PRETO.]", ESCOMBROS_MEDIO, "preto", [], {"corte": true}),
		_p(5.6, "[dois dias assim. Sede. Escuro. O cheiro de fumaça entrando pelas frestas.]", ESCOMBROS_MEDIO, "gesto:marley:expr_sofrimento;tempo2", [], {}),
		_p(4.2, "[até que uma fresta de luz aparece. E o corpo lembra que tá vivo.]", ESCOMBROS_BAIXO, "gesto:marley:expr_tristeza;acordar2", [], {"corte": true, "deriva": Vector3(0.12, 0.05, -0.14)}),
	]
