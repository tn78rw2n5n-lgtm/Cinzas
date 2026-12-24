extends RefCounted
## CAPÍTULO 1 — "O FAROL" (roteiro do usuário de 2026-12-16,
## docs/capitulo1-roteiro-usuario.md). Módulo de DADOS + LÓGICA pura:
## sequência de etapas/objetivos, diálogos como dados, gatilhos e
## condições de avanço, escolha moral da vizinha com consequência
## persistente, especificação dos 7 puzzles físicos, contaminados
## humanos + contaminação simples e Kaick acompanhando (estados).
##
## NÃO depende de cena pronta e NÃO substitui gameplay.gd: a integração
## instancia este módulo, alimenta registrar_evento() a partir do mundo
## (interações, volumes, fim de cutscene) e reage aos sinais/retornos
## (objetivo no HUD, falas na fila de legendas com intervalo, câmera,
## áudio). Uso previsto:
##   const Capitulo1 := preload("res://scripts/capitulo1.gd")
##   var cap := Capitulo1.new()
##   cap.iniciar()  # entra em ESCOMBROS_SAIDA
##   var r: Dictionary = cap.registrar_evento("escombros_afastados")
##   # r = {aceito, avancou, etapa, objetivo, dialogos, efeitos, motivo}
##
## DESTINO RECONCILIADO: o Capítulo 1 termina no FAROL (placa/mapa da
## Farolândia, encontro com Kaick no Farol). Mercado Ultra e quadra da
## escola NÃO são mais destino/encontro — ver RECONCILIACAO abaixo e
## docs/capitulo1-integracao.md. O rádio do Amaric/Barra (prólogo)
## permanece como fio da família, sem contato recorrente.
##
## DIÁLOGOS: transcritos PALAVRA POR PALAVRA do arquivo do roteiro,
## inclusive "É MARLEY? SE FOR, DIGA LOGO! AQUI É KAIQUE!" (usuário
## confirmou em 2026-12-17: Pietro era engano; KAIQUE como escrito). ATENÇÃO:
## o arquivo é um resumo fiel — as falas completas das cenas 4, 8 e 9
## ("diálogo completo") estão no chat de 2026-12-16 21:58, não no
## arquivo. Onde o arquivo só resume, o dado marca "lacuna" com o
## resumo e NENHUMA fala foi inventada para preencher. Integração deve
## colar as falas completas do chat antes de considerar a cena pronta.
##
## Regras vigentes embutidas nas especificações: bloqueios só físicos/
## naturais (zero parede invisível), puzzles físicos sem marcador
## brilhante nem botão luminoso, objetivo discreto, lanterna no peito,
## contaminados são HUMANOS (não zumbis), intervalos reais entre falas
## (a fila de legendas existente já garante; diálogo dinâmico do Kaick
## nunca atropela fala principal).

## IA + sistemas (Frente B): contaminados com máquina de estados,
## grupo/alerta e estado do jogador (saúde/radiação/inventário).
## Ver docs/ia-e-sistemas.md. Ligação aditiva: nada aqui muda as
## 20 etapas, os eventos nem os diálogos acima.
const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
const EstadoJogador := preload("res://scripts/sistemas/estado_jogador.gd")
const Validacao := preload("res://scripts/core/validacao.gd")

signal etapa_mudou(de: String, para: String)
signal objetivo_mudou(texto: String)
signal escolha_registrada(escolha: String)
signal capitulo_concluido

enum Etapa {
	NAO_INICIADO,
	ESCOMBROS_SAIDA,        # Cena 1 — saindo dos escombros
	PLACA_FAROLANDIA,       # Cena 2 — placa + mapa; objetivo: Farol
	CAMINHO_RUA,            # Cena 3 — rua estreita até o bloqueio
	VIZINHA_VOZ,            # Cena 4 — corredor escuro, toc toc, voz
	VIZINHA_RESGATE,        # Cena 4 — Puzzle 3: tirar destroços/puxar
	VIZINHA_ESCOLHA,        # Cena 4 — escolha moral (consequência)
	CONTAMINADOS_ENCONTRO,  # Cena 7 — primeiro confronto, ~4 humanos
	CONTAMINADOS_POS,       # Cena 7 — tremor, outro batendo na porta
	PUZZLE_VIGA,            # Cena 3 — Puzzle 1: viga na avenida do farol
	PUZZLE_CARRO_JANELA,    # Cena 3 — Puzzle 2: carro -> capô -> janela
	PUZZLE_CORDA,           # Cena 5 — Puzzle 4: corda sobre o Canal 4
	ULTIMO_OBSTACULO,       # Cena 5 — Puzzle 6: alambrado tombado
	PASSAGEM_ESTREITA,      # Cena 5 — Puzzle 5: sem volta (concreto cai)
	FAROL_AO_LONGE,         # Cena 6 — Farol de pé, câmera afasta
	CHEGADA_TIROS,          # Cena 8 — tiros, abrigo atrás do carro
	ENCONTRO_KAICK,         # Cena 8 — reconhecimento, abraço, diálogo
	SUPRIMENTOS_KAICK,      # Cena 9 — Kaick acompanha, exploração
	PUZZLE_COOPERATIVO,     # Cena 10 — Puzzle 7: saída a dois
	DESPEDIDA_VIOLINO,      # Cena 10 — costas, Farol atrás, violino
	TELA_CONCLUIDO,         # Tela Capítulo 1 / Capítulo 2 Atalaia
	CONCLUIDO,
}

enum EscolhaVizinha { INDEFINIDA, AJUDAR, RECUSAR }

# Estados do Kaick acompanhando (lógica; navegação/animação são da
# integração com personagem.gd/player.gd).
enum EstadoKaick {
	AUSENTE,           # antes da Cena 8
	ESCONDIDO,         # atirando sem se revelar (Cena 8, tiros)
	REVELADO,          # reconhecimento/abraço/diálogo (cutscene)
	SEGUINDO,          # acompanha a distância de conversa
	ESPERANDO,         # Marley parado/explorando: para e olha em volta
	EXPLORANDO,        # Cena 9: examina caixas/foto, diálogo dinâmico
	COOPERANDO,        # Puzzle 7: sustenta a estrutura
	AGUARDANDO_AJUDA,  # Puzzle 7: Marley atravessou, ajuda Kaick
	SAINDO,            # despedida, câmera sobe
}

# Estados de um contaminado humano (ver CONTAMINADOS).
enum EstadoContaminado {
	SENTADO,       # Cena 7: sentado, pede ajuda, tremendo
	ALERTA,        # percebe Marley/lanterna, "não chega perto"
	DESCONTROLADO, # levanta sem controle, agressivo/desorientado
	ATACANDO,      # contato: aumenta contaminação do Marley
	NEUTRALIZADO,  # fora de combate (não presumir morte em tela)
	FUGINDO,       # alternativa de resolução sem confronto total
}

## Sequência vigente do capítulo, RECONCILIADA com a geografia
## construída (Frente I): casa -> placa -> porta-ponte/vão -> vizinha
## -> escolha -> área comercial/contaminados (Mercado Ultra como
## cenário, não destino) -> limite leste -> avenida do farol (viga
## z17, carro z20,8, corda Canal 4, alambrado, passagem estreita)
## -> praça do Farol. As cenas/falas/puzzles são os do roteiro; só a
## ORDEM das etapas segue o mapa jogável (contaminados antes da
## subida norte, alambrado antes da fenda). Campos:
## id/cena/titulo; objetivo = texto discreto pro HUD ("" = mantém o
## anterior; o HUD só mostra em mudança de objetivo); entrada =
## gatilho que a integração usa pra começar a etapa; eventos =
## condições de avanço, TODAS exigidas e NESTA ORDEM (registrar_evento
## rejeita fora de ordem); dialogos = ids de DIALOGOS tocados ao
## ENTRAR na etapa; puzzle = id em PUZZLES ou ""; checkpoint = ponto
## seguro de retomada; sem_volta = depois daqui não retorna à área
## anterior (bloqueio físico, não parede invisível).
const ETAPAS: Array = [
	{"id": "escombros_saida", "cena": 1, "titulo": "Saindo dos escombros",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "fim do apagão de dois dias do prólogo; som abafado, respiração pesada, zumbido",
		"eventos": ["escombros_afastados", "controle_assumido", "celular_examinado"],
		"dialogos": ["cena1_escombros", "cena1_rua"],
		"reaproveita": "gameplay Etapa.ESCOMBROS + mundo.escombros_spawn + pertences/rádio do prólogo (ver REAPROVEITAMENTO)"},
	{"id": "placa_farolandia", "cena": 2, "titulo": "A placa da Farolândia",
		"objetivo": "CHEGAR AO FAROL", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "Marley alcança a placa turística caída (FAROLÂNDIA + mapa com o Farol)",
		"eventos": ["placa_examinada", "mochila_ajeitada"],
		"dialogos": ["cena2_placa"],
		"reaproveita": "novo: placa/mapa no mundo; lanterna no peito acende aqui (ver LANTERNA_PEITO)"},
	{"id": "caminho_rua", "cena": 3, "titulo": "O caminho até o Farol",
		"objetivo": "", "checkpoint": false, "sem_volta": false, "puzzle": "",
		"entrada": "rua estreita; vento com sacolas/papéis, alarmes irregulares ao fundo",
		"eventos": ["chegou_ao_bloqueio"],
		"dialogos": ["cena3_rua"],
		"reaproveita": "rua destruída existente; vento/ambiente de audio_sintetico (vento())"},
	{"id": "vizinha_voz", "cena": 4, "titulo": "A vizinha — a voz",
		"objetivo": "", "checkpoint": false, "sem_volta": false, "puzzle": "",
		"entrada": "corredor escuro, lanterna no peito; som de toc toc",
		"eventos": ["ouviu_toc_toc", "localizou_vizinha"],
		"dialogos": ["cena4_voz"],
		"reaproveita": "gameplay Etapa.VOZ (seguir a voz sem revelar localização de imediato)"},
	{"id": "vizinha_resgate", "cena": 4, "titulo": "Puzzle 3 — o resgate",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "resgate_vizinha",
		"entrada": "vizinha presa sob estrutura; Marley chega nela",
		"eventos": ["destrocos_retirados", "estrutura_rangeu", "vizinha_puxada"],
		"dialogos": ["cena4_resgate", "cena4_pos_resgate"],
		"reaproveita": "gameplay Etapa.RESGATE + _montar_marta (agachado sob viga) + mundo.escombros_marta/pos_marta"},
	{"id": "vizinha_escolha", "cena": 4, "titulo": "A escolha",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "pós-resgate: ela reconhece Marley, marido desaparecido, sede; UI de escolha discreta (entregar comida+kit OU ficar com os recursos)",
		"eventos": ["escolha_feita"],
		"dialogos": ["cena4_escolha_ajudar", "cena4_escolha_recusar"],
		"reaproveita": "novo: UI de escolha + itens comida/kit médico (hoje só mochila/faca/garrafa/foto existem)"},
	{"id": "contaminados_encontro", "cena": 7, "titulo": "Os contaminados",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "área comercial destruída; homem sentado pede ajuda (olhos avermelhados, tremor)",
		"eventos": ["primeiro_contaminado_levantou", "confronto_resolvido"],
		"dialogos": ["cena7_encontro", "cena7_confronto"],
		"reaproveita": "contaminado único em suspense existente vira 1 dos ~4 (montar contaminado:true, curvado); área comercial = fachada/ruína do Mercado Ultra reaproveitada como cenário, não destino"},
	{"id": "contaminados_pos", "cena": 7, "titulo": "Depois do confronto",
		"objetivo": "", "checkpoint": false, "sem_volta": false, "puzzle": "",
		"entrada": "silêncio pós-confronto; tremor na mão do Marley; outro contaminado batendo em porta, gritando (não é novo confronto obrigatório)",
		"eventos": ["seguiu_pro_farol"],
		"dialogos": ["cena7_pos"],
		"reaproveita": "áudio de contaminado existente ao fundo; contaminação simples ativa (ver CONTAMINACAO)"},
	{"id": "puzzle_viga", "cena": 3, "titulo": "Puzzle 1 — a viga",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "viga",
		"entrada": "passagem bloqueada por escombros; viga de madeira por perto, sem marcador",
		"eventos": ["viga_pegada", "viga_escorregou", "viga_posicionada", "atravessou_viga"],
		"dialogos": ["cena3_viga"],
		"reaproveita": "mecânica da porta-ponte existente (gameplay _apoiar_ponte, mundo.pos_vao): pegar/carregar/apoiar/atravessar"},
	{"id": "puzzle_carro_janela", "cena": 3, "titulo": "Puzzle 2 — o carro e a janela",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "carro_janela",
		"entrada": "rua sem saída física; janela alta de casa como única passagem",
		"eventos": ["carro_arrastado", "subiu_no_capo", "entrou_pela_janela", "sala_examinada"],
		"dialogos": ["cena3_carro"],
		"reaproveita": "escalada contextual existente (player); novo: carro arrastável + interior revirado (fotos, TV caída, relógio parado)"},
	{"id": "puzzle_corda", "cena": 5, "titulo": "Puzzle 4 — a corda",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "corda",
		"entrada": "estrutura alta no caminho da subida; corda pendurada, sem marcador",
		"eventos": ["corda_alcancada", "subiu_pela_corda"],
		"dialogos": ["cena5_corda"],
		"reaproveita": "escalada existente; novo: animação/câmera perto na corda, esforço/dor"},
	{"id": "ultimo_obstaculo", "cena": 5, "titulo": "Puzzle 6 — o último obstáculo",
		"objetivo": "", "checkpoint": false, "sem_volta": false, "puzzle": "ultimo_obstaculo",
		"entrada": "estrutura metálica e viga até plataforma; vento e mar ao longe, silêncio relativo",
		"eventos": ["atravessou_estrutura", "chegou_plataforma"],
		"dialogos": [],
		"reaproveita": "novo: plataforma mirante; áudio vento/mar (vento() existente)"},
	{"id": "passagem_estreita", "cena": 5, "titulo": "Puzzle 5 — passagem estreita",
		"objetivo": "", "checkpoint": true, "sem_volta": true, "puzzle": "passagem_estreita",
		"entrada": "madeira bloqueando vão apertado; mover a madeira abre o espaço",
		"eventos": ["madeira_movida", "atravessou_estreito", "concreto_caiu_atras"],
		"dialogos": ["cena5_estreita"],
		"reaproveita": "squeeze/passagem estreita já especificado; novo: queda de concreto selando a volta (físico)"},
	{"id": "farol_ao_longe", "cena": 6, "titulo": "O Farol ao longe",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "câmera atrás do Marley e afasta; Farol de pé ao longe (cutscene curta, controle devolvido)",
		"eventos": ["viu_farol"],
		"dialogos": ["cena6_farol"],
		"reaproveita": "mundo._farol_distante (63,0,33) como destino visual; câmera cinematográfica existente"},
	{"id": "chegada_tiros", "cena": 8, "titulo": "Chegando ao Farol — tiros",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "sinais de passagem humana perto do Farol; tiros PÁ! PÁ!; Marley se abriga atrás de carro",
		"eventos": ["tiros_ouvidos", "abrigado_atras_do_carro"],
		"dialogos": ["cena8_tiros"],
		"reaproveita": "novo: área jogável do Farol (hoje só farol distante decorativo) + cobertura em carro"},
	{"id": "encontro_kaick", "cena": 8, "titulo": "Kaick",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "reconhecimento por voz; saem devagar, armas abaixadas; abraço forte; diálogo completo (lacuna no arquivo)",
		"eventos": ["reconhecimento", "abraco", "dialogo_encontro_fim"],
		"dialogos": ["cena8_reconhecimento", "cena8_abraco"],
		"reaproveita": "Kaick placeholder já montado nos bastidores (1,75m, cacheado curto, óculos, cavanhaque) — instanciar como ator"},
	{"id": "suprimentos_kaick", "cena": 9, "titulo": "Procurando suprimentos",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "",
		"entrada": "jogador controla Marley, Kaick acompanha (SEGUINDO/ESPERANDO/EXPLORANDO); caixas, enlatados, água, crafting, kit, munição, documentos; foto caída opcional",
		"eventos": ["suprimentos_encerrados"],
		"dialogos": ["cena9_foto", "cena9_dinamico"],
		"reaproveita": "itens/coletáveis existentes como base; novo: inventário/crafting e diálogo dinâmico (ver KAICK)"},
	{"id": "puzzle_cooperativo", "cena": 10, "titulo": "Puzzle 7 — saída cooperativa",
		"objetivo": "", "checkpoint": true, "sem_volta": false, "puzzle": "cooperativo_saida",
		"entrada": "saída do Farol bloqueada por estrutura pesada; só abre a dois",
		"eventos": ["marley_moveu_estrutura", "kaick_sustentando", "marley_atravessou", "ajudou_kaick_atravessar"],
		"dialogos": ["cena10_cooperativo"],
		"reaproveita": "novo: Kaick COOPERANDO/AGUARDANDO_AJUDA; física de objeto pesado compartilhado"},
	{"id": "despedida_violino", "cena": 10, "titulo": "Saindo do Farol",
		"objetivo": "", "checkpoint": false, "sem_volta": false, "puzzle": "",
		"entrada": "câmera de costas, Farol atrás; violino melancólico + acústico suave; câmera sobe, paisagem destruída",
		"eventos": ["camera_subiu"],
		"dialogos": ["cena10_despedida"],
		"reaproveita": "audio_sintetico.violino_recomposicao()/violino_menu() como base tímbrica (identidade original, sem copiar melodia)"},
	{"id": "tela_concluido", "cena": 10, "titulo": "Capítulo 1 concluído",
		"objetivo": "", "checkpoint": true, "sem_volta": true, "puzzle": "",
		"entrada": "fade para a tela de conclusão",
		"eventos": ["tela_confirmada"],
		"dialogos": ["cena10_tela"],
		"reaproveita": "novo: tela de capítulo (HUD/letterbox existentes); desbloqueia Capítulo 2 — Atalaia"},
]

## Diálogos como dados, palavra por palavra do arquivo do roteiro.
## Formato por fala: [falante, texto, tipo] com tipo em
## fala|rubrica|som|objetivo|tela. "completo": false = o arquivo só
## resume esta parte (falas completas no chat de 2026-12-16 21:58);
## "lacuna" guarda o resumo e a integração NÃO deve tocar resumo como
## legenda nem inventar fala — colar o texto completo do chat.
## A fila de legendas deve respeitar os intervalos entre falas já
## vigentes (Prologo.intervalo_entre via gameplay._dizer).
const DIALOGOS: Dictionary = {
	"cena1_escombros": {"completo": true, "lacuna": "", "falas": [
		["", "Som abafado, respiração pesada, zumbido.", "rubrica"],
		["MARLEY", "Ah… merda…", "fala"],
		["", "Tosse, sangue na mão. Afasta escombros, rasteja, jogador assume controle.", "rubrica"],
	]},
	"cena1_rua": {"completo": true, "lacuna": "", "falas": [
		["", "Rua irreconhecível.", "rubrica"],
		["MARLEY", "Pai…?", "fala"],
		["MARLEY", "Mãe?!", "fala"],
		["MARLEY", "Vô?!", "fala"],
		["", "Celular tela quebrada.", "rubrica"],
		["MARLEY", "Não… não, não…", "fala"],
	]},
	"cena2_placa": {"completo": true, "lacuna": "", "falas": [
		["", "Placa turística caída: FAROLÂNDIA + mapa com o Farol.", "rubrica"],
		["MARLEY", "Farolândia…", "fala"],
		["MARLEY", "O farol…", "fala"],
		["MARLEY", "Tá… é pra lá.", "fala"],
		["", "Ajeita mochila, lanterna no peito.", "rubrica"],
		["", "CHEGAR AO FAROL", "objetivo"],
	]},
	"cena3_rua": {"completo": true, "lacuna": "", "falas": [
		["", "Rua estreita, vento sacolas/papéis, alarmes irregulares.", "rubrica"],
		["MARLEY", "Que porra aconteceu aqui…", "fala"],  # baixo
	]},
	"cena3_viga": {"completo": true, "lacuna": "", "falas": [
		["", "Posiciona a viga de madeira sobre os escombros; ela escorrega.", "rubrica"],
		["MARLEY", "Porra…", "fala"],
		["", "Tenta de novo.", "rubrica"],
	]},
	"cena3_carro": {"completo": true, "lacuna": "", "falas": [
		["", "Arrasta o carro até a parede, sobe no capô, janela, entra.", "rubrica"],
		["MARLEY", "Vamos…", "fala"],
		["", "Sala revirada: fotos, TV caída, relógio parado.", "rubrica"],
	]},
	"cena4_voz": {"completo": true, "lacuna": "", "falas": [
		["", "Corredor escuro, lanterna no peito.", "rubrica"],
		["", "toc toc", "som"],
		["VOZ", "Socorro…", "fala"],
		["VOZ", "Tem alguém aí…? Por favor…", "fala"],
		["MARLEY", "Tem alguém aí?", "fala"],
		["VIZINHA", "Aqui! Aqui embaixo!", "fala"],
		["", "Presa sob estrutura.", "rubrica"],
	]},
	"cena4_resgate": {"completo": false,
		"lacuna": "Arquivo resume: diálogo completo de resgate; só as três falas abaixo estão transcritas. Completar com o chat de 2026-12-16 21:58 antes de integrar.",
		"falas": [
		["MARLEY", "Calma, calma. Eu vou tirar você daí.", "fala"],
		["VIZINHA", "Não me deixa aqui, por favor…", "fala"],
		["MARLEY", "Eu não vou te deixar. Calma.", "fala"],
		["", "Retira destroços, estrutura range.", "rubrica"],
		["MARLEY", "Vou te puxar… Agora! Vai!", "fala"],
	]},
	"cena4_pos_resgate": {"completo": false,
		"lacuna": "Arquivo resume: reconhece Marley, marido desaparecido, sede. Única fala transcrita é a do marido; completar com o chat de 2026-12-16 21:58.",
		"falas": [
		["VIZINHA", "ouvi ele me chamando, depois… parou", "fala"],
	]},
	"cena4_escolha_ajudar": {"completo": false,
		"lacuna": "Ramo AJUDAR resumido no arquivo: entrega água/comida/kit, Marley vai pro Farol. Única fala transcrita abaixo.",
		"falas": [
		["", "Entrega água, comida e kit médico.", "rubrica"],
		["VIZINHA", "Que Deus te proteja, meu filho", "fala"],
	]},
	"cena4_escolha_recusar": {"completo": false,
		"lacuna": "Ramo RECUSAR resumido no arquivo: fecha a mochila, pedidos diminuindo ao fundo enquanto ele se afasta. Única fala transcrita abaixo.",
		"falas": [
		["", "Fecha a mochila.", "rubrica"],
		["MARLEY", "Desculpa", "fala"],
		["", "Pedidos diminuindo ao fundo.", "rubrica"],
	]},
	"cena5_corda": {"completo": true, "lacuna": "", "falas": [
		["", "Sobe a estrutura pela corda, câmera perto, esforço/dor.", "rubrica"],
		["MARLEY", "Certo…", "fala"],
	]},
	"cena5_estreita": {"completo": true, "lacuna": "", "falas": [
		["", "Move a madeira, espaço apertado, concreto cai atrás, sem volta.", "rubrica"],
		["MARLEY", "Caralho!", "fala"],
	]},
	"cena6_farol": {"completo": true, "lacuna": "", "falas": [
		["", "Câmera atrás e afasta. Farol de pé.", "rubrica"],
		["MARLEY", "É… é ali.", "fala"],
		["MARLEY", "Tomara que tenha alguém…", "fala"],
	]},
	"cena7_encontro": {"completo": true, "lacuna": "", "falas": [
		["", "Área comercial destruída. Homem sentado, olhos avermelhados, tremor.", "rubrica"],
		["CONTAMINADO", "Me ajuda…", "fala"],
		["CONTAMINADO", "Não… não chega perto…", "fala"],
		["", "Levanta descontrolado.", "rubrica"],
	]},
	"cena7_confronto": {"completo": true, "lacuna": "", "falas": [
		["MARLEY", "Ei! EI!", "fala"],
		["MARLEY", "Fica longe!", "fala"],
		["", "Primeiro confronto, ~4 contaminados. Humanos, não zumbis.", "rubrica"],
	]},
	"cena7_pos": {"completo": true, "lacuna": "", "falas": [
		["MARLEY", "Que merda…", "fala"],
		["", "Tremor na mão.", "rubrica"],
		["MARLEY", "O que tá acontecendo com essas pessoas…?", "fala"],
		["", "Outro contaminado batendo em porta gritando.", "rubrica"],
		["MARLEY", "Eu só preciso chegar lá…", "fala"],
	]},
	"cena8_tiros": {"completo": true, "lacuna": "", "falas": [
		["", "Sinais de passagem humana.", "rubrica"],
		["", "PÁ! PÁ!", "som"],
		["", "Marley abriga atrás de carro.", "rubrica"],
	]},
	"cena8_reconhecimento": {"completo": true, "lacuna": "", "falas": [
		["DESCONHECIDO", "EI! QUEM É?!", "fala"],
		["MARLEY", "Vai se fuder!", "fala"],
		["DESCONHECIDO", "CALMA! CALMA!", "fala"],
		# Corrigido por decisão do usuário em 2026-12-17 (Pietro→Marley); não trocar
		# KAIQUE por Kaick sem ele dizer (ver RECONCILIACAO).
		["DESCONHECIDO", "É MARLEY? SE FOR, DIGA LOGO! AQUI É KAIQUE!", "fala"],
		["MARLEY", "…Kaick?", "fala"],
		["KAICK", "PORRA, RESPONDE!", "fala"],
		["MARLEY", "KAICK?!", "fala"],
		["", "Saem devagar, armas abaixadas.", "rubrica"],
	]},
	"cena8_abraco": {"completo": false,
		"lacuna": "Arquivo resume o diálogo completo pós-abraço: achou que morreu, Marley todo fudido, primeiro sorriso, Kaick sozinho, ninguém da família/dos meninos, 'pelo menos a gente tá vivo', procurar suprimento, 'que bom que tu tá vivo'. Só as duas falas abaixo estão transcritas como fala; completar com o chat de 2026-12-16 21:58.",
		"falas": [
		["KAICK", "Caralho…", "fala"],
		["MARLEY", "Mano…", "fala"],
		["", "Abraço forte.", "rubrica"],
	]},
	"cena9_foto": {"completo": true, "lacuna": "", "falas": [
		["", "Foto caída.", "rubrica"],
		["KAICK", "Ô, Marley… Olha isso aqui.", "fala"],
		["KAICK", "Se ainda tiver dono…", "fala"],
	]},
	"cena9_dinamico": {"completo": false,
		"lacuna": "Diálogo opcional dinâmico de exploração; arquivo transcreve só o exemplo de comida abaixo. Novos gatilhos entram como dados aqui, sem atropelar fala principal (ver KAICK.dialogo_dinamico).",
		"falas": [
		["KAICK", "Divide aí, miserável", "fala"],
		["KAICK", "Amizade é isso, irmão", "fala"],
	]},
	"cena10_cooperativo": {"completo": true, "lacuna": "", "falas": [
		["", "Saída bloqueada. Marley move a estrutura, Kaick sustenta; atravessam, Marley ajuda Kaick.", "rubrica"],
		["KAICK", "Vai, vai! Tô segurando!", "fala"],
		["KAICK", "Calma nada, essa merda tá pesada!", "fala"],
	]},
	"cena10_despedida": {"completo": true, "lacuna": "", "falas": [
		["", "Câmera de costas, Farol atrás, violino melancólico + acústico suave.", "rubrica"],
		["MARLEY", "Se ainda tem alguém vivo.", "fala"],
		["KAICK", "Tem que ter, mano.", "fala"],
		["", "Câmera sobe, paisagem destruída.", "rubrica"],
	]},
	"cena10_tela": {"completo": true, "lacuna": "", "falas": [
		["", "CAPÍTULO 1 CONCLUÍDO", "tela"],
		["", "O FAROL", "tela"],
		["", "CAPÍTULO 2", "tela"],
		["", "ATALAIA", "tela"],
	]},
}

## Especificação dos 7 puzzles: físicos, no mundo, sem marcador
## brilhante/botão luminoso; bloqueio sempre natural (escombros,
## estrutura, carro, concreto). "passos" espelha os eventos da etapa;
## "falha" é recuperação sem punição dura (vulnerabilidade do Marley,
## não frustração): nenhum puzzle tem timer nem morte por erro aqui.
const PUZZLES: Dictionary = {
	"viga": {"numero": 1, "etapa": "puzzle_viga",
		"bloqueio_natural": "escombros fechando a passagem da rua estreita",
		"passos": ["viga_pegada", "viga_escorregou", "viga_posicionada", "atravessou_viga"],
		"mecanica": "achar a viga de madeira no cenário (sem marcador), pegar com animação, transportar devagar, posicionar sobre os escombros e atravessar por cima equilibrando",
		"falha": "primeiro posicionamento ESCORREGA por roteiro ('Porra…'), sem dano; segunda tentativa firma. Se o jogador soltar a viga, ela fica onde caiu e pode ser pegada de novo",
		"camera_audio": "câmera próxima nas costas; madeira rangendo, escombros cedendo",
		"reaproveita": "porta-ponte existente (carregar/apoiar/atravessar) com outra peça e outro vão"},
	"carro_janela": {"numero": 2, "etapa": "puzzle_carro_janela",
		"bloqueio_natural": "fim da rua soterrado; janela alta da casa é a única passagem",
		"passos": ["carro_arrastado", "subiu_no_capo", "entrou_pela_janela", "sala_examinada"],
		"mecanica": "arrastar o carro (empurrar com esforço, rodas travando em entulho) até encostar na parede sob a janela, subir no capô, alcançar a janela e entrar; dentro, sala revirada explorável (fotos, TV caída, relógio parado)",
		"falha": "carro só anda em linha guiada pelo entulho (sem física livre que trave o progresso); se parar no meio, continua de onde parou",
		"camera_audio": "metal raspando no asfalto, vidro sob os pés; interior silencioso, lanterna no peito",
		"reaproveita": "escalada contextual por altura existente; carro arrastável é novo"},
	"resgate_vizinha": {"numero": 3, "etapa": "vizinha_resgate",
		"bloqueio_natural": "estrutura/destroços prendendo a vizinha no corredor",
		"passos": ["destrocos_retirados", "estrutura_rangeu", "vizinha_puxada"],
		"mecanica": "retirar destroços um a um com as mãos (interação física repetida, não um botão só), estrutura range avisando que pode ceder, puxar a vizinha no momento certo ('Vou te puxar… Agora! Vai!')",
		"falha": "sem timer: o rangido é tensão, não punição; soltar no meio só pausa o resgate",
		"camera_audio": "câmera perto, lanterna no peito iluminando ela; concreto rangendo, respiração dos dois",
		"reaproveita": "resgate da Dona Marta existente (agachado sob viga, escombros que saem do caminho) com mais passos físicos"},
	"corda": {"numero": 4, "etapa": "puzzle_corda",
		"bloqueio_natural": "desnível/estrutura alta na subida, sem escada nem rampa",
		"passos": ["corda_alcancada", "subiu_pela_corda"],
		"mecanica": "alcançar a corda pendurada e subir com esforço/dor (Marley ferido), câmera perto",
		"falha": "sem queda mortal: escorregar desce um trecho e tenta de novo",
		"camera_audio": "câmera perto do corpo; corda rangendo, respiração pesada",
		"reaproveita": "sistema de escalada existente; animação de corda é nova"},
	"passagem_estreita": {"numero": 5, "etapa": "passagem_estreita",
		"bloqueio_natural": "madeira e concreto apertando o vão; depois de passar, concreto cai atrás e sela a volta",
		"passos": ["madeira_movida", "atravessou_estreito", "concreto_caiu_atras"],
		"mecanica": "mover a madeira com as mãos, atravessar de lado em espaço apertado (squeeze), concreto cai atrás — SEM VOLTA físico, checkpoint logo depois",
		"falha": "não dá pra ficar preso: vão sempre atravessável depois da madeira movida",
		"camera_audio": "câmera colada/ajustada em ambiente estreito; concreto caindo atrás ('Caralho!')",
		"reaproveita": "passagem estreita especificada; queda que sela a volta é nova"},
	"ultimo_obstaculo": {"numero": 6, "etapa": "ultimo_obstaculo",
		"bloqueio_natural": "estrutura metálica torta e viga antes da plataforma",
		"passos": ["atravessou_estrutura", "chegou_plataforma"],
		"mecanica": "atravessar a estrutura metálica e a viga até a plataforma; respiro: vento, mar ao longe, silêncio relativo antes da vista do Farol",
		"falha": "sem queda mortal; tropeço só reposiciona na estrutura",
		"camera_audio": "vento e mar ao longe; música some (silêncio com valor narrativo)",
		"reaproveita": "equilíbrio em viga do Puzzle 1; plataforma/mirante novos"},
	"cooperativo_saida": {"numero": 7, "etapa": "puzzle_cooperativo",
		"bloqueio_natural": "estrutura pesada caída fechando a saída do Farol",
		"passos": ["marley_moveu_estrutura", "kaick_sustentando", "marley_atravessou", "ajudou_kaick_atravessar"],
		"mecanica": "Marley move/ergue a estrutura, Kaick sustenta o peso ('Vai, vai! Tô segurando!'), Marley atravessa e depois ajuda Kaick a atravessar — ninguém passa sozinho",
		"falha": "se o jogador demorar, Kaick reclama ('Calma nada, essa merda tá pesada!') mas não solta a ponto de travar o progresso",
		"camera_audio": "metal/concreto rangendo sob peso; esforço dos dois",
		"reaproveita": "novo: cooperação com NPC (estados COOPERANDO/AGUARDANDO_AJUDA em KAICK)"},
}

## Contaminados: HUMANOS, não zumbis (roteiro Cena 7). Ameaça
## ambiental/biológica: radiação aumenta a contaminação do Marley por
## exposição e contato. Primeiro confronto com ~4; Marley vulnerável
## e inexperiente — confronto é feio e custoso, não power fantasy.
const CONTAMINADOS: Dictionary = {
	"quantidade_primeiro_confronto": 4,
	"humanos": true,
	"tracos": ["ferimentos visíveis", "tremores", "olhos avermelhados",
		"desorientação", "respiração difícil", "agressividade sem controle"],
	"estados": ["sentado", "alerta", "descontrolado", "atacando",
		"neutralizado", "fugindo"],
	"transicoes": {
		"sentado->alerta": "Marley se aproxima ou a lanterna do peito ilumina o rosto dele ('Não… não chega perto…')",
		"alerta->descontrolado": "proximidade mantida ou barulho; levanta sem controle",
		"descontrolado->atacando": "alcança o Marley; contato aumenta contaminação",
		"qualquer->neutralizado": "fora de combate (fuga, queda, incapacitado) — não presumir morte em tela",
		"descontrolado->fugindo": "resolução alternativa: afastar/escapar também resolve o confronto",
	},
	"resolucao_confronto": "evento 'confronto_resolvido' quando nenhum contaminado segue atacando (neutralizados, fugiram ou Marley escapou da área) — integração informa via dados {restantes: int, escapou: bool}",
	"pos_confronto": "outro contaminado batendo em porta gritando ao fundo (som/presença, não segundo confronto obrigatório)",
	"reaproveita": "contaminado em suspense existente (gameplay _montar_contaminado, montar contaminado:true + curvado) vira um dos ~4; IA/combate são da integração",
}

## Contaminação simples do Marley (interface discreta, sem barra
## gigante): nível 0–100 sobe por exposição a área irradiada e por
## contato com contaminado; desce devagar fora de exposição e com
## kit/limpeza. Efeitos por faixa são de leitura corporal (tremor na
## mão pós-confronto é do roteiro), não punição escondida.
const CONTAMINACAO: Dictionary = {
	"minimo": 0.0, "maximo": 100.0,
	"taxa_exposicao_area_por_s": 0.6,   # área comercial/Cena 7
	"taxa_contato_por_s": 4.0,          # contaminado agarrando/atacando
	"taxa_recuperacao_por_s": 0.15,     # fora de exposição, ar limpo
	"limpeza_kit": 25.0,                # usar kit médico/limpeza
	"faixas": [
		{"ate": 24.0, "id": "limpo", "efeito": "nenhum; ícone discreto apagado"},
		{"ate": 49.0, "id": "exposto", "efeito": "tosse leve ocasional; ícone acende discreto"},
		{"ate": 74.0, "id": "contaminado", "efeito": "tremor na mão (mira/respiração), náusea em falas"},
		{"ate": 100.0, "id": "critico", "efeito": "visão/respiração pesadas; procurar kit/limpeza — sem morte súbita por número"},
	],
	"interface": "ícone/indicador simples e discreto no HUD (roteiro: 'interface de contaminação simples'); nunca barra grande nem número na tela",
}

## Lanterna no peito (roteiro Cenas 2 e 4): luz presa ao tronco do
## Marley, acende ao ajeitar a mochila na placa. Ilumina o corredor
## escuro e o rosto da vizinha/contaminado; mãos livres pros puzzles.
const LANTERNA_PEITO: Dictionary = {
	"acende_em": "placa_farolandia (evento mochila_ajeitada)",
	"uso": ["corredor escuro da Cena 4", "sala revirada do Puzzle 2",
		"revelar olhos avermelhados/tremor do contaminado sentado"],
	"regra": "luz acompanha o tronco (não a câmera); em área de contaminados, luz acesa de perto chama atenção (transição sentado->alerta) — proposta de lógica, confirmar na integração",
	"reaproveita": "mochila já anexada ao tronco (gameplay anexar_mochila); SpotLight3D no peito é novo",
}

## Kaick acompanhando (Cenas 8–10): lógica/estados apenas. Navegação,
## animação e colisão são da integração; aqui ficam as decisões.
const KAICK: Dictionary = {
	"distancia_seguir_m": 2.2,       # distância de conversa atrás/ao lado
	"distancia_esperar_m": 1.2,      # abaixo disso, para (não empurra Marley)
	"distancia_separacao_m": 1.15,   # raio mínimo Kaick<->Marley (não cola/atravessa)
	"distancia_correr_m": 6.0,       # acima disso, corre pra alcançar
	"distancia_parar_correr_m": 3.2, # histerese: só volta a andar abaixo disso
	"distancia_reposicionar_m": 18.0, # longe e fora de vista: reposiciona discreto (nunca na frente da câmera)
	"distancia_preso_reposicionar_m": 10.0, # preso + longe + fora de vista também reposiciona
	"preso_para_reposicionar_s": 2.5,
	"marley_parado_para_esperar_s": 2.5,
	# Velocidades casadas com o Marley (player: anda 1,45 / corre 3,15):
	# a integração soma a velocidade dele com um termo de aproximação
	# proporcional ao atraso, com estes tetos — sem elástico visível.
	"velocidade_andar_max": 2.1,
	"velocidade_correr_max": 3.65,
	"velocidade_explorar_max": 1.15,
	"estados": ["ausente", "escondido", "revelado", "seguindo", "esperando",
		"explorando", "cooperando", "aguardando_ajuda", "saindo"],
	"dialogo_dinamico": {
		"regra": "só dispara sem fala principal ativa e respeitando o intervalo entre falas; cooldown por gatilho; nunca repete a mesma fala na mesma exploração",
		"cooldown_padrao_s": 20.0,
		"gatilhos": [
			{"id": "foto_caida", "quando": "Marley examina a foto caída (Cena 9)", "dialogo": "cena9_foto", "opcional": true},
			{"id": "comida_encontrada", "quando": "Marley pega comida nos suprimentos", "dialogo": "cena9_dinamico", "opcional": true},
		],
		"lacuna": "arquivo transcreve só foto + exemplo de comida; novos gatilhos/falas entram como dados, sem inventar fala do usuário",
	},
	"cooperativo": "COOPERANDO sustenta a estrutura do Puzzle 7; AGUARDANDO_AJUDA espera Marley ajudar a atravessar; reclama do peso sem travar o progresso",
}

## Escolha moral da vizinha (Cena 4): consequência registrada e
## persistente (salvar_estado/carregar_estado). Irreversível depois
## de feita; checkpoint fica ANTES da escolha.
const ESCOLHA_VIZINHA: Dictionary = {
	"opcoes": {
		"ajudar": {
			"rotulo": "Entregar comida e kit médico",
			"custo_inventario": {"comida": 1, "kit_medico": 1, "agua": 1},
			"dialogo": "cena4_escolha_ajudar",
			"flags": {"vizinha_ajudada": true, "vizinha_recusada": false},
			"consequencias": [
				"Marley segue pro Farol com menos recursos (suprimentos da Cena 9 importam mais)",
				"registro persistente pra capítulos seguintes (reencontro/notícia dela: a definir com o usuário)",
			],
		},
		"recusar": {
			"rotulo": "Ficar com os recursos",
			"custo_inventario": {},
			"dialogo": "cena4_escolha_recusar",
			"flags": {"vizinha_ajudada": false, "vizinha_recusada": true, "culpa_marley": true},
			"consequencias": [
				"Marley mantém comida/kit/água; pedidos dela diminuindo ao fundo ao se afastar",
				"registro persistente pra capítulos seguintes (culpa/consequência: a definir com o usuário)",
			],
		},
	},
	"regra": "sem resposta óbvia nem recompensa/punição imediata anunciada; a consequência persiste no estado salvo",
}

## O que já existe no jogo e é reaproveitado (não duplicar).
const REAPROVEITAMENTO: Array = [
	{"existente": "gameplay Etapa.PROLOGO/ESCOMBROS/PERTENCES/RADIO (prólogo, escombros, pertences, rádio do Amaric cortando de vez)",
		"vira": "base das Cenas 1–2; rádio/Barra permanece fio da família, sem contato recorrente"},
	{"existente": "gameplay Etapa.PORTA/ATRAVESSAR + _apoiar_ponte + mundo.pos_porta_inicial/pos_vao",
		"vira": "mecânica do Puzzle 1 (viga): pegar/carregar/apoiar/atravessar"},
	{"existente": "gameplay Etapa.VOZ/RESGATE + _montar_marta + mundo.pos_marta/escombros_marta",
		"vira": "Cena 4 (voz -> resgate da vizinha) com mais passos físicos + escolha moral nova"},
	{"existente": "gameplay Etapa.MERCADO/FIM + mundo.pos_mercado/fachada do Mercado Ultra",
		"vira": "NÃO é mais destino: fachada/ruína reaproveitada como área comercial da Cena 7 ou cenário lateral; objetivo passa a ser o Farol"},
	{"existente": "contaminado único em suspense (gameplay _montar_contaminado)",
		"vira": "1 dos ~4 contaminados humanos da Cena 7"},
	{"existente": "mundo._farol_distante em (63,0,33) + quadra em (-7,0,19.2)",
		"vira": "Farol vira destino (Cenas 6/8) e precisa de área jogável; quadra sai do caminho principal do Capítulo 1"},
	{"existente": "hud.definir_objetivo/mostrar_legenda + gameplay._dizer com intervalos entre falas",
		"vira": "objetivo discreto 'CHEGAR AO FAROL' e fila de falas deste módulo"},
	{"existente": "audio_sintetico: vento(), violino_menu(), violino_recomposicao(), contaminado(), radio_fragmento()",
		"vira": "vento/alarmes da Cena 3, violino da Cena 10, presença dos contaminados"},
	{"existente": "itens mochila/faca/garrafa/foto (mundo.itens, gameplay._pegar_item)",
		"vira": "base de inventário; comida/kit médico/água/munição/documentos da Cena 9 são novos"},
	{"existente": "Kaick placeholder com identidade (1,75m, cacheado curto, óculos, cavanhaque)",
		"vira": "ator da Cena 8 em diante (escondido -> revelado -> acompanhando)"},
]

## Reconciliação com a sequência atual (integração): destino é o
## FAROL, não Mercado Ultra/quadra. Conflitos a resolver NA
## INTEGRAÇÃO (este módulo não edita gameplay/prologo/mundo):
const RECONCILIACAO: Array = [
	"gameplay Etapa.RECOMPOR hoje diz 'Acha o Kaick na quadra da escola' e o rádio cita '...Kaick... quadra...': pelo roteiro novo, o destino imediato nasce da PLACA (Farol) e o encontro é NO FAROL. Ajustar falas/objetivo na integração; fio Barra/família permanece.",
	"Etapas MERCADO/FIM saem como destino/fim do capítulo; entram caminho da subida (Cena 5), Farol ao longe (6), contaminados (7), tiros/encontro (8), suprimentos (9) e saída cooperativa + tela (10).",
	"A vizinha do roteiro novo não tem nome; no jogo ela é a Dona Marta. Decidir na integração/com o usuário se continua Marta (provável reaproveitamento) — este módulo usa 'vizinha' como o roteiro.",
	"'É MARLEY? ... AQUI É KAIQUE!' — usuário confirmou em 2026-12-17 que Pietro era engano e deve ser Marley; KAIQUE mantido como escrito.",
	"Falas completas das Cenas 4, 8 e 9 estão no chat de 2026-12-16 21:58, não no arquivo-resumo: colar nos DIALOGOS marcados completo=false antes de fechar as cenas.",
	"Área jogável do Farol não existe (só farol distante decorativo): construir praça/base do Farol, cobertura de carro (tiros), interior/área de suprimentos e saída bloqueada do Puzzle 7.",
	"Combate/contaminação/Kaick acompanhando ainda não existem como sistemas: este módulo entrega estados/regras; IA, dano, navegação e animações são integração.",
]

# ------------------------------------------------------------------
# Estado em runtime (instância). A integração cria uma instância,
# chama iniciar() e alimenta registrar_evento() a partir do mundo.
# ------------------------------------------------------------------

var _etapa_i: int = -1  # índice em ETAPAS; -1 = não iniciado
var _eventos_feitos: Array[String] = []  # cumpridos na etapa atual
var _objetivo: String = ""
var _escolha: EscolhaVizinha = EscolhaVizinha.INDEFINIDA
var _flags: Dictionary = {}
var _inventario: Dictionary = {"comida": 0, "kit_medico": 0, "agua": 0,
	"municao": 0, "documentos": 0}
var _contaminacao: float = 0.0
var _kaick_estado: EstadoKaick = EstadoKaick.AUSENTE
var _kaick_correndo: bool = false  # latch de histerese correr<->andar
var _sem_volta: bool = false
var _concluido: bool = false
var _dinamicos_usados: Dictionary = {}   # gatilho -> true (não repete)
var _dinamicos_ultimo: Dictionary = {}   # gatilho -> instante (s)
# Tipos = scripts preloaded (sem class_name): erro de chamada vira
# erro de parse. null = ainda não criado (preguiçoso).
var _sistemas: EstadoJogador
var _grupo_contaminados: GrupoAlerta
var _contaminados: Array[ContaminadoIA] = []  # IAs da Cena 7


static func etapa_por_id(id: String) -> Dictionary:
	for e: Dictionary in ETAPAS:
		if String(e["id"]) == id:
			return e
	return {}


static func falas(dialogo_id: String) -> Array:
	# Falas [falante, texto, tipo] de um diálogo; [] se não existir.
	# Resumo de lacuna NUNCA volta aqui como fala.
	if not DIALOGOS.has(dialogo_id):
		return []
	return (DIALOGOS[dialogo_id] as Dictionary)["falas"]


static func validar_dados() -> Array:
	# Integridade dos dados (usado no teste headless e na integração):
	# ids únicos, cenas em ordem, diálogos/puzzles referenciados
	# existem, toda etapa tem condição de avanço.
	var erros: Array = []
	var vistos: Dictionary = {}
	var cena_anterior: int = 0
	for e: Dictionary in ETAPAS:
		var id: String = String(e["id"])
		if vistos.has(id):
			erros.append("etapa duplicada: " + id)
		vistos[id] = true
		# Cena é referência do roteiro; a ordem das etapas segue a
		# geografia construída (ver ETAPAS), então cena não é monotona.
		cena_anterior = int(e["cena"])
		if (e["eventos"] as Array).is_empty():
			erros.append("etapa sem condição de avanço: " + id)
		for d: String in e["dialogos"]:
			if not DIALOGOS.has(d):
				erros.append("diálogo inexistente %s em %s" % [d, id])
		var p: String = String(e["puzzle"])
		if p != "" and not PUZZLES.has(p):
			erros.append("puzzle inexistente %s em %s" % [p, id])
	for pid: String in PUZZLES:
		var pz: Dictionary = PUZZLES[pid]
		var etapa: Dictionary = etapa_por_id(String(pz["etapa"]))
		if etapa.is_empty():
			erros.append("puzzle %s aponta pra etapa inexistente" % pid)
		elif etapa["eventos"] != pz["passos"]:
			erros.append("passos do puzzle %s divergem dos eventos da etapa" % pid)
	return erros


func iniciar(inventario_inicial: Dictionary = {}) -> Dictionary:
	# Começa o capítulo (Cena 1). inventario_inicial soma ao padrão
	# zerado — integração informa o que o Marley já carrega (ex.:
	# comida/kit pegos na casa antes da escolha da vizinha).
	reiniciar()
	for k: String in inventario_inicial:
		_inventario[k] = Validacao.inteiro(_inventario, k, 0,
			-1000000, 1000000) + Validacao.inteiro(inventario_inicial, k,
			0, -1000000, 1000000)
	return _entrar_etapa(0)


func reiniciar() -> void:
	_etapa_i = -1
	_eventos_feitos = []
	_objetivo = ""
	_escolha = EscolhaVizinha.INDEFINIDA
	_flags = {}
	_inventario = {"comida": 0, "kit_medico": 0, "agua": 0,
		"municao": 0, "documentos": 0}
	_contaminacao = 0.0
	_kaick_estado = EstadoKaick.AUSENTE
	_kaick_correndo = false
	_sem_volta = false
	_concluido = false
	_dinamicos_usados = {}
	_dinamicos_ultimo = {}
	_sistemas = null
	_grupo_contaminados = null
	_contaminados = []


func etapa_id() -> String:
	if _concluido:
		return "concluido"
	if _etapa_i < 0 or _etapa_i >= ETAPAS.size():
		return "nao_iniciado"
	return String(ETAPAS[_etapa_i]["id"])


func etapa_atual() -> Dictionary:
	if _etapa_i < 0 or _etapa_i >= ETAPAS.size():
		return {}
	return ETAPAS[_etapa_i]


## Etapa atual como enum (espelho tipado de etapa_id()/_etapa_i:
## ETAPAS[i] corresponde a Etapa i+1; fora da lista, NAO_INICIADO/
## CONCLUIDO). Pra integração comparar sem string solta.
func etapa_enum() -> Etapa:
	if _concluido:
		return Etapa.CONCLUIDO
	if _etapa_i < 0 or _etapa_i >= ETAPAS.size():
		return Etapa.NAO_INICIADO
	return (_etapa_i + 1) as Etapa


func objetivo_atual() -> String:
	return _objetivo


func proximo_evento() -> String:
	# Próxima condição de avanço esperada ("" = nenhuma/concluído).
	var e: Dictionary = etapa_atual()
	if e.is_empty() or _concluido:
		return ""
	var eventos: Array = e["eventos"]
	if _eventos_feitos.size() >= eventos.size():
		return ""
	return String(eventos[_eventos_feitos.size()])


func escolha_vizinha() -> String:
	match _escolha:
		EscolhaVizinha.AJUDAR:
			return "ajudar"
		EscolhaVizinha.RECUSAR:
			return "recusar"
	return "indefinida"


func kaick_estado() -> EstadoKaick:
	return _kaick_estado


func inventario() -> Dictionary:
	return _inventario.duplicate()


func flags() -> Dictionary:
	return _flags.duplicate()


func _entrar_etapa(i: int) -> Dictionary:
	var anterior: String = etapa_id()
	_etapa_i = i
	_eventos_feitos = []
	var e: Dictionary = ETAPAS[i]
	var efeitos: Array = []
	if String(e["objetivo"]) != "":
		_objetivo = String(e["objetivo"])
		objetivo_mudou.emit(_objetivo)
		efeitos.append("objetivo:" + _objetivo)
	if bool(e["checkpoint"]):
		efeitos.append("checkpoint:" + String(e["id"]))
	# Kaick muda de estado ao entrar nas cenas dele.
	match String(e["id"]):
		"chegada_tiros":
			_kaick_estado = EstadoKaick.ESCONDIDO
		"encontro_kaick":
			_kaick_estado = EstadoKaick.REVELADO
		"suprimentos_kaick":
			_kaick_estado = EstadoKaick.SEGUINDO
		"despedida_violino":
			_kaick_estado = EstadoKaick.SAINDO
	etapa_mudou.emit(anterior, String(e["id"]))
	return {"aceito": true, "avancou": true, "etapa": String(e["id"]),
		"objetivo": _objetivo, "dialogos": (e["dialogos"] as Array).duplicate(),
		"efeitos": efeitos, "motivo": ""}


func _rejeitar_evento(motivo: String) -> Dictionary:
	return {"aceito": false, "avancou": false, "etapa": etapa_id(),
		"objetivo": _objetivo, "dialogos": [], "efeitos": [],
		"motivo": motivo}


func registrar_evento(evento: String, dados: Dictionary = {}) -> Dictionary:
	# Único caminho de avanço: a integração chama quando algo acontece
	# no mundo (interação, volume, fim de cutscene). Evento fora da
	# ordem da etapa atual é rejeitado sem mudar estado.
	if _concluido:
		return _rejeitar_evento("capítulo já concluído")
	if _etapa_i < 0:
		return _rejeitar_evento(
			"capítulo não iniciado (chamar iniciar())")
	if evento == "escolha_feita":
		return _rejeitar_evento(
			"escolha moral só via escolher_vizinha(opcao)")
	var esperado: String = proximo_evento()
	if evento != esperado:
		return _rejeitar_evento("esperado '%s' na etapa %s, veio '%s'"
			% [esperado, etapa_id(), evento])
	if evento == "confronto_resolvido":
		var restantes: int = Validacao.inteiro(dados, "restantes", 0,
			-1000000, 1000000)
		var escapou: bool = Validacao.booleano(dados, "escapou", false)
		if restantes > 0 and not escapou:
			return _rejeitar_evento(
				"confronto não resolvido: %d contaminado(s) ainda atacando"
				% restantes)
	_eventos_feitos.append(evento)
	var efeitos: Array = []
	# Efeitos pontuais de eventos nomeados.
	match evento:
		"mochila_ajeitada":
			efeitos.append("lanterna_peito:acender")
			_flags["lanterna_peito"] = true
		"concreto_caiu_atras":
			_sem_volta = true
			_flags["sem_volta_passagem_estreita"] = true
			efeitos.append("sem_volta:passagem_estreita")
		"kaick_sustentando":
			_kaick_estado = EstadoKaick.COOPERANDO
			efeitos.append("kaick:cooperando")
		"marley_atravessou":
			_kaick_estado = EstadoKaick.AGUARDANDO_AJUDA
			efeitos.append("kaick:aguardando_ajuda")
		"ajudou_kaick_atravessar":
			_kaick_estado = EstadoKaick.SEGUINDO
			efeitos.append("kaick:seguindo")
	var e: Dictionary = etapa_atual()
	if _eventos_feitos.size() < (e["eventos"] as Array).size():
		return {"aceito": true, "avancou": false, "etapa": etapa_id(),
			"objetivo": _objetivo, "dialogos": [], "efeitos": efeitos,
			"motivo": "", "proximo_evento": proximo_evento()}
	# Etapa completa: avança ou conclui o capítulo.
	if _etapa_i + 1 >= ETAPAS.size():
		_concluido = true
		_sem_volta = true
		efeitos.append("desbloquear:capitulo2_atalaia")
		capitulo_concluido.emit()
		etapa_mudou.emit(String(e["id"]), "concluido")
		return {"aceito": true, "avancou": true, "etapa": "concluido",
			"objetivo": _objetivo, "dialogos": [], "efeitos": efeitos,
			"motivo": ""}
	var r: Dictionary = _entrar_etapa(_etapa_i + 1)
	(r["efeitos"] as Array).append_array(efeitos)
	return r


func escolher_vizinha(opcao: String) -> Dictionary:
	# Escolha moral da Cena 4: registra, aplica custo/flags e avança.
	# Irreversível; só na etapa vizinha_escolha. Ajudar entrega o que
	# o Marley tiver de comida/kit/água (sem soft-lock se faltar item:
	# o entregue real fica registrado em flags).
	if etapa_id() != "vizinha_escolha":
		return {"aceito": false, "avancou": false, "etapa": etapa_id(),
			"motivo": "escolha só na etapa vizinha_escolha (atual: %s)" % etapa_id()}
	if _escolha != EscolhaVizinha.INDEFINIDA:
		return {"aceito": false, "avancou": false, "etapa": etapa_id(),
			"motivo": "escolha já registrada e irreversível: " + escolha_vizinha()}
	if not ESCOLHA_VIZINHA["opcoes"].has(opcao):
		return {"aceito": false, "avancou": false, "etapa": etapa_id(),
			"motivo": "opção inválida: " + opcao + " (ajudar|recusar)"}
	var spec: Dictionary = ESCOLHA_VIZINHA["opcoes"][opcao]
	_escolha = EscolhaVizinha.AJUDAR if opcao == "ajudar" else EscolhaVizinha.RECUSAR
	var entregue: Dictionary = {}
	for item: String in spec["custo_inventario"]:
		var quer: int = int(spec["custo_inventario"][item])
		var tem: int = Validacao.inteiro(_inventario, item, 0,
			-1000000, 1000000)
		var da: int = mini(quer, tem)
		_inventario[item] = tem - da
		entregue[item] = da
	for f: String in spec["flags"]:
		_flags[f] = spec["flags"][f]
	_flags["escolha_vizinha"] = opcao
	_flags["vizinha_entregue"] = entregue
	escolha_registrada.emit(opcao)
	sincronizar_sistemas()  # custo da escolha reflete no inventário real
	_eventos_feitos.append("escolha_feita")
	var r: Dictionary = _entrar_etapa(_etapa_i + 1)
	(r["efeitos"] as Array).append("escolha_vizinha:" + opcao)
	r["dialogos_escolha"] = [String(spec["dialogo"])]
	r["consequencias"] = (spec["consequencias"] as Array).duplicate()
	r["entregue"] = entregue
	return r


func tentar_voltar() -> Dictionary:
	# Depois do concreto cair (Puzzle 5) não há volta — bloqueio
	# físico, não parede invisível. Antes disso, voltar é livre.
	if _sem_volta:
		return {"permitido": false,
			"motivo": "concreto caiu atrás e selou a passagem (sem volta)"}
	return {"permitido": true, "motivo": ""}


func atualizar_contaminacao(delta: float, exposicao_area: bool,
		em_contato: bool) -> Dictionary:
	# Contaminação simples: sobe por exposição/contato, desce devagar
	# fora de exposição. Retorna nível + faixa/efeito pra HUD/corpo.
	# Com os sistemas ligados, quem calcula é radiacao.gd (mesmas
	# taxas de CONTAMINACAO + redução de máscara do inventário).
	if _sistemas != null:
		var r: Dictionary = _sistemas.radiacao.atualizar(delta, {
			"taxa_ambiental": float(CONTAMINACAO["taxa_exposicao_area_por_s"])
				if exposicao_area else 0.0,
			"em_contato": em_contato,
			"mascara_equipada": _sistemas.inventario.mascara_equipada()})
		_contaminacao = float(r["nivel"])
		return faixa_contaminacao()
	var taxa: float = 0.0
	if exposicao_area:
		taxa += float(CONTAMINACAO["taxa_exposicao_area_por_s"])
	if em_contato:
		taxa += float(CONTAMINACAO["taxa_contato_por_s"])
	if taxa == 0.0:
		taxa = -float(CONTAMINACAO["taxa_recuperacao_por_s"])
	_contaminacao = clampf(_contaminacao + taxa * delta,
		float(CONTAMINACAO["minimo"]), float(CONTAMINACAO["maximo"]))
	return faixa_contaminacao()


func faixa_contaminacao() -> Dictionary:
	for faixa: Dictionary in CONTAMINACAO["faixas"]:
		if _contaminacao <= float(faixa["ate"]):
			return {"nivel": _contaminacao, "faixa": String(faixa["id"]),
				"efeito": String(faixa["efeito"])}
	var ultima: Dictionary = (CONTAMINACAO["faixas"] as Array).back()
	return {"nivel": _contaminacao, "faixa": String(ultima["id"]),
		"efeito": String(ultima["efeito"])}


func usar_kit_limpeza() -> Dictionary:
	# Consome 1 kit médico pra reduzir a contaminação (se tiver).
	if Validacao.inteiro(_inventario, "kit_medico", 0,
			-1000000, 1000000) <= 0:
		return {"aceito": false, "motivo": "sem kit médico",
			"nivel": _contaminacao}
	_inventario["kit_medico"] = int(_inventario["kit_medico"]) - 1
	_contaminacao = clampf(_contaminacao - float(CONTAMINACAO["limpeza_kit"]),
		float(CONTAMINACAO["minimo"]), float(CONTAMINACAO["maximo"]))
	var r: Dictionary = faixa_contaminacao()
	r["aceito"] = true
	return r


func decidir_kaick(distancia_m: float, marley_parado_s: float,
		em_exploracao: bool, visivel: bool, preso_s: float = 0.0) -> Dictionary:
	# Decisão do Kaick acompanhando (Cena 9): seguir/esperar/explorar/
	# correr pra alcançar/reposicionar discreto. Só decide nos estados
	# de acompanhamento; nos demais devolve o estado atual sem mudar.
	# "visivel" é visibilidade REAL (frustum da câmera + linha de
	# visão), calculada pela integração — nunca só distância: catch-up
	# discreto jamais pode acontecer na frente do jogador.
	# "preso_s": há quanto tempo o steering não progride (obstáculo).
	if _kaick_estado not in [EstadoKaick.SEGUINDO, EstadoKaick.ESPERANDO,
			EstadoKaick.EXPLORANDO]:
		return {"estado": _kaick_estado, "acao": "manter",
			"motivo": "Kaick não está acompanhando agora"}
	# Catch-up discreto: só longe E fora de vista (preso longe idem).
	# Visível = corre de verdade, mesmo que demore — sem teleporte.
	if not visivel and (distancia_m >= float(KAICK["distancia_reposicionar_m"])
			or (preso_s >= float(KAICK["preso_para_reposicionar_s"])
				and distancia_m >= float(
					KAICK["distancia_preso_reposicionar_m"]))):
		_kaick_estado = EstadoKaick.SEGUINDO
		_kaick_correndo = false
		return {"estado": _kaick_estado, "acao": "reposicionar_discreto",
			"motivo": "longe/preso e fora de vista: reposicionar sem aparecer na câmera"}
	# Perto demais manda em tudo (inclusive explorar): não cola nem
	# empurra o Marley; a separação física é da integração.
	if distancia_m <= float(KAICK["distancia_esperar_m"]):
		_kaick_estado = EstadoKaick.ESPERANDO
		_kaick_correndo = false
		return {"estado": _kaick_estado, "acao": "parar_nao_empurrar",
			"motivo": "perto demais: não empurra o Marley"}
	# Correr com histerese: entra a 6m, só desarma a 3,2m — sem
	# oscilar anda/corre a cada frame na fronteira.
	if distancia_m >= float(KAICK["distancia_correr_m"]):
		_kaick_correndo = true
	elif distancia_m <= float(KAICK["distancia_parar_correr_m"]):
		_kaick_correndo = false
	if _kaick_correndo:
		_kaick_estado = EstadoKaick.SEGUINDO
		return {"estado": _kaick_estado, "acao": "correr_pra_alcancar",
			"motivo": "Marley se afastou"}
	if marley_parado_s >= float(KAICK["marley_parado_para_esperar_s"]):
		# Marley parado longe: primeiro APROXIMA até a distância de
		# conversa, depois espera/explora (antes congelava onde
		# estivesse, mesmo a 5m, porque esperar não movia).
		if distancia_m > float(KAICK["distancia_seguir_m"]) + 0.5:
			_kaick_estado = EstadoKaick.SEGUINDO
			return {"estado": _kaick_estado, "acao": "seguir",
				"motivo": "aproximar antes de esperar"}
		if em_exploracao:
			_kaick_estado = EstadoKaick.EXPLORANDO
			return {"estado": _kaick_estado, "acao": "explorar_perto",
				"motivo": "Marley explorando suprimentos: Kaick examina caixas/foto"}
		_kaick_estado = EstadoKaick.ESPERANDO
		return {"estado": _kaick_estado, "acao": "esperar_olhando_em_volta",
			"motivo": "Marley parado"}
	_kaick_estado = EstadoKaick.SEGUINDO
	return {"estado": _kaick_estado, "acao": "seguir",
		"motivo": "acompanhar a %.1fm" % float(KAICK["distancia_seguir_m"])}


## Força o estado do Kaick (restore/reconciliação da integração:
## ex.: save antigo com estado ESPERANDO numa etapa cooperativa).
## Valor fora do enum é ignorado — nunca quebra o estado salvo.
func forcar_estado_kaick(estado: int) -> void:
	if estado >= EstadoKaick.AUSENTE and estado <= EstadoKaick.SAINDO:
		_kaick_estado = estado as EstadoKaick
		if estado not in [EstadoKaick.SEGUINDO, EstadoKaick.EXPLORANDO]:
			_kaick_correndo = false


func kaick_estado_nome() -> String:
	var nomes: Array = KAICK["estados"]
	if _kaick_estado >= 0 and _kaick_estado < nomes.size():
		return String(nomes[_kaick_estado])
	return "desconhecido"


func dialogo_dinamico_usado(gatilho: String) -> bool:
	return Validacao.booleano(_dinamicos_usados, gatilho, false)


func dialogo_dinamico_disponivel(gatilho: String,
		fala_principal_ativa: bool, agora_s: float) -> Dictionary:
	# Diálogo dinâmico do Kaick: nunca atropela fala principal, tem
	# cooldown e não repete na mesma exploração.
	var spec: Dictionary = {}
	for g: Dictionary in KAICK["dialogo_dinamico"]["gatilhos"]:
		if String(g["id"]) == gatilho:
			spec = g
	if spec.is_empty():
		return {"disponivel": false, "dialogo": "",
			"motivo": "gatilho desconhecido: " + gatilho}
	if fala_principal_ativa:
		return {"disponivel": false, "dialogo": "",
			"motivo": "fala principal ativa: dinâmico espera (intervalo entre falas)"}
	if Validacao.booleano(_dinamicos_usados, gatilho, false):
		return {"disponivel": false, "dialogo": "",
			"motivo": "já tocou nesta exploração: não repete"}
	var ultimo: float = Validacao.numero(_dinamicos_ultimo, gatilho,
		-1.0e9, -1.0e18, 1.0e18)
	if agora_s - ultimo < float(KAICK["dialogo_dinamico"]["cooldown_padrao_s"]):
		return {"disponivel": false, "dialogo": "",
			"motivo": "cooldown do diálogo dinâmico"}
	return {"disponivel": true, "dialogo": String(spec["dialogo"]),
		"motivo": ""}


func registrar_dialogo_dinamico(gatilho: String, agora_s: float) -> void:
	_dinamicos_usados[gatilho] = true
	_dinamicos_ultimo[gatilho] = agora_s


func adicionar_item(item: String, quantidade: int = 1) -> int:
	_inventario[item] = Validacao.inteiro(_inventario, item, 0,
		-1000000, 1000000) + quantidade
	return int(_inventario[item])


func salvar_estado() -> Dictionary:
	# Estado persistente (JSON-safe): a consequência da escolha moral
	# e o progresso sobrevivem a fechar o jogo / capítulos seguintes.
	return {
		"versao": 1,
		"etapa_i": _etapa_i,
		"eventos_feitos": _eventos_feitos.duplicate(),
		"objetivo": _objetivo,
		"escolha_vizinha": escolha_vizinha(),
		"flags": _flags.duplicate(true),
		"inventario": _inventario.duplicate(),
		"contaminacao": _contaminacao,
		"kaick_estado": _kaick_estado,
		# Opcional (Frente Y): save antigo sem a chave restaura igual.
		"kaick_correndo": _kaick_correndo,
		"sem_volta": _sem_volta,
		"concluido": _concluido,
		"dinamicos_usados": _dinamicos_usados.duplicate(),
	}


func carregar_estado(d: Dictionary) -> bool:
	# Leitura via core/validacao: save editado/corrompido cai em padrão
	# seguro em vez de erro de script (valores válidos: idêntico).
	if Validacao.inteiro(d, "versao", 0, -1000000, 1000000) != 1:
		return false
	_etapa_i = Validacao.inteiro(d, "etapa_i", -1, -1, ETAPAS.size() - 1)
	_eventos_feitos.clear()
	for evento: Variant in Validacao.lista(d, "eventos_feitos"):
		_eventos_feitos.append(String(evento))
	_objetivo = Validacao.texto(d, "objetivo", "")
	match Validacao.texto(d, "escolha_vizinha", "indefinida"):
		"ajudar":
			_escolha = EscolhaVizinha.AJUDAR
		"recusar":
			_escolha = EscolhaVizinha.RECUSAR
		_:
			_escolha = EscolhaVizinha.INDEFINIDA
	_flags = Validacao.dicionario(d, "flags").duplicate(true)
	_inventario = Validacao.dicionario(d, "inventario")
	_contaminacao = Validacao.numero(d, "contaminacao", 0.0, 0.0, 100.0)
	_kaick_estado = Validacao.inteiro(d, "kaick_estado",
		EstadoKaick.AUSENTE, EstadoKaick.AUSENTE,
		EstadoKaick.SAINDO) as EstadoKaick
	_kaick_correndo = Validacao.booleano(d, "kaick_correndo", false)
	_sem_volta = Validacao.booleano(d, "sem_volta", false)
	_concluido = Validacao.booleano(d, "concluido", false)
	_dinamicos_usados = Validacao.dicionario(d, "dinamicos_usados")
	_dinamicos_ultimo = {}  # cooldown é da sessão, não do save
	return true


func estado_resumo() -> String:
	return "etapa=%s objetivo='%s' proximo='%s' escolha=%s contaminacao=%.1f kaick=%d sem_volta=%s concluido=%s" % [
		etapa_id(), _objetivo, proximo_evento(), escolha_vizinha(),
		_contaminacao, _kaick_estado, str(_sem_volta), str(_concluido)]


# ------------------------------------------------------------------
# IA + SISTEMAS (Frente B) — ligação com scripts/ia/ e
# scripts/sistemas/. Aditivo: as 20 etapas, eventos e diálogos não
# mudam. Integração: sistemas_jogador() uma vez, criar o encontro da
# Cena 7 ao entrar em contaminados_encontro, atualizar_ia(delta, ctx)
# por frame, e o avanço de etapa acontece sozinho pelos sinais da IA
# (primeiro_contaminado_levantou / confronto_resolvido).
# ------------------------------------------------------------------

## Estado do jogador (saúde/radiação/inventário/interação), criado
## preguiçosamente e semeado com o inventário atual do capítulo.
func sistemas_jogador() -> EstadoJogador:
	if _sistemas == null:
		_sistemas = EstadoJogador.new()
		for item: String in _inventario:
			_sistemas.inventario.adicionar(item, int(_inventario[item]))
		_sistemas.radiacao.definir_nivel(_contaminacao)
	return _sistemas


## Espelha o inventário do capítulo nos sistemas (ex.: depois da
## escolha moral, o custo já saiu de _inventario; isto sincroniza).
func sincronizar_sistemas() -> void:
	if _sistemas == null:
		return
	for item: String in _inventario:
		var atual: int = _sistemas.inventario.quantidade(item)
		var alvo: int = int(_inventario[item])
		if alvo > atual:
			_sistemas.inventario.adicionar(item, alvo - atual)
		elif alvo < atual:
			_sistemas.inventario.remover(item, atual - alvo)


## Cria o encontro da Cena 7: ~4 contaminados humanos em grupo. O
## primeiro nasce SENTADO (roteiro: pede ajuda, "não chega perto",
## levanta descontrolado com proximidade/lanterna); os demais patrulham
## os waypoints dados (ou repousam). posicoes: Array[Vector3].
## Retorna {grupo, contaminados}. Sinais da IA avançam a etapa:
## primeiro a perseguir -> "primeiro_contaminado_levantou"; todos
## neutralizados/fugidos (ou Marley escapou) -> "confronto_resolvido".
func criar_encontro_contaminados(posicoes: Array,
		seed_base: int = 7000, waypoints_por_contaminado: Array = []) -> Dictionary:
	_grupo_contaminados = GrupoAlerta.new()
	_contaminados = []
	var qtd: int = mini(posicoes.size(),
		int(CONTAMINADOS["quantidade_primeiro_confronto"]))
	for i: int in qtd:
		var params: Dictionary = {"seed": seed_base + i * 131,
			"posicao": posicoes[i], "sentado": i == 0}
		if i > 0 and i < waypoints_por_contaminado.size():
			params["waypoints"] = waypoints_por_contaminado[i]
		var ia: ContaminadoIA = ContaminadoIA.new(params)
		_grupo_contaminados.registrar(ia)
		ia.estado_mudou.connect(_ao_contaminado_mudar_estado)
		_contaminados.append(ia)
	return {"grupo": _grupo_contaminados, "contaminados": _contaminados.duplicate()}


func contaminados() -> Array[ContaminadoIA]:
	return _contaminados.duplicate()


func grupo_contaminados() -> GrupoAlerta:
	return _grupo_contaminados


## Tique de IA do encontro + entrega de alertas do grupo. ctx é o
## contexto de percepção do Marley (ver contaminado_ia.atualizar).
## Retorna as saídas de cada contaminado (velocidade/estado/alerta).
func atualizar_ia(delta: float, ctx: Dictionary) -> Array:
	if _grupo_contaminados != null:
		_grupo_contaminados.atualizar(delta)
	var saidas: Array = []
	for ia: ContaminadoIA in _contaminados:
		saidas.append(ia.atualizar(delta, ctx))
	return saidas


## Ruído do mundo pros contaminados do encontro (passo/tiro/queda).
func ruido_para_contaminados(pos: Vector3, tipo: String, raio_m: float) -> void:
	for ia: ContaminadoIA in _contaminados:
		ia.ouvir_ruido(pos, tipo, raio_m)


## Confronto resolvido? (ninguém mais ativo ou Marley escapou)
func confronto_resolvido(escapou: bool = false) -> bool:
	if _contaminados.is_empty():
		return false
	if escapou:
		return true
	return _grupo_contaminados.ativos() == 0


func _ao_contaminado_mudar_estado(_de: int, para: int) -> void:
	if etapa_id() != "contaminados_encontro":
		return
	# Primeiro a levantar/perseguir avança a etapa (enum da IA, sem
	# número mágico: reordenar Estado não quebra o capítulo em silêncio).
	if para == ContaminadoIA.Estado.PERSEGUIR \
			and proximo_evento() == "primeiro_contaminado_levantou":
		registrar_evento("primeiro_contaminado_levantou")
	if proximo_evento() == "confronto_resolvido" and confronto_resolvido():
		registrar_evento("confronto_resolvido", {"restantes": 0})
