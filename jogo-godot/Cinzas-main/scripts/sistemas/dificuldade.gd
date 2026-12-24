extends RefCounted
## DIFICULDADE — perfil único Fácil/Normal/Difícil (Frente U).
## A opção já existia no menu (Config.dificuldade, persistida em
## configuracoes.gd) mas NENHUM sistema lia o valor: trocar no menu
## não mudava nada no jogo. Aqui mora a tabela de multiplicadores;
## quem aplica é cada sistema (IA, radiação, estado do jogador) e o
## gameplay só repassa Config.dificuldade na montagem/restauração.
##
## Regras:
## - Normal = 1.0 em tudo: o balanceamento atual é o Normal, intacto.
## - A dificuldade NÃO entra no save de progresso (versão/formato
##   inalterados): ela já persiste nas opções (Config). Trocar no
##   menu e continuar um checkpoint antigo aplica o perfil novo na
##   cena nova sem tocar em HP/inventário/etapa salvos.
## - Recurso narrativo único (faca, garrafa, kit da mochila da
##   escolha moral) nunca some no Difícil: o eixo "recursos" mexe em
##   quantidade de munição e na eficácia de cura/limpeza, não em
##   remover item que a história exige.

const FACIL: int = 0
const NORMAL: int = 1
const DIFICIL: int = 2

const NOMES: Array[String] = ["Fácil", "Normal", "Difícil"]

## Multiplicadores por nível [Fácil, Normal, Difícil]:
## dano_contaminado: golpe do contaminado (ia/contaminado_ia.gd)
## percepcao_visao/audicao: alcance dos sentidos (ia/percepcao.gd,
##   por cima da variação individual de cada contaminado)
## alerta: velocidade de encher o medidor ao ver o Marley
## radiacao: exposição ambiental + contato (sistemas/radiacao.gd)
## recuperacao_radiacao: queda em ar limpo (Fácil limpa mais rápido)
## cura: kit/comida/água + limpeza de contaminação do kit
## recursos: quantidade de munição encontrada (gameplay)
## sangramento: taxa do sangramento aberto (Frente AF, estado_jogador)
## sintomas: intensidade dos sintomas de contaminação (tremor/mira/
##   ritmo em radiacao.sintomas) — Fácil amortece, Difícil aperta
## necessidades: velocidade de fome/sede quando ativadas (Frente AF)
## Todos monotônicos com Normal = 1.0 (base intacta).
const PERFIS: Dictionary = {
	"dano_contaminado": [0.65, 1.0, 1.45],
	"percepcao_visao": [0.75, 1.0, 1.25],
	"percepcao_audicao": [0.7, 1.0, 1.3],
	"alerta": [0.7, 1.0, 1.35],
	"radiacao": [0.6, 1.0, 1.5],
	"recuperacao_radiacao": [1.4, 1.0, 0.7],
	"cura": [1.35, 1.0, 0.75],
	"recursos": [1.5, 1.0, 0.65],
	"sangramento": [0.6, 1.0, 1.4],
	"sintomas": [0.7, 1.0, 1.3],
	"necessidades": [0.6, 1.0, 1.4],
}


## Qualquer valor fora de 0..2 (save/opção editada) cai no limite.
static func normalizar(nivel: int) -> int:
	return clampi(nivel, FACIL, DIFICIL)


static func nome(nivel: int) -> String:
	return NOMES[normalizar(nivel)]


## Multiplicador de um eixo no nível dado (eixo desconhecido = 1.0,
## nunca quebra quem chamou com nome errado).
static func mult(eixo: String, nivel: int) -> float:
	var valores: Array = PERFIS.get(eixo, [1.0, 1.0, 1.0])
	return float(valores[normalizar(nivel)])


## Perfil completo do nível: {eixo: multiplicador}.
static func perfil(nivel: int) -> Dictionary:
	var p: Dictionary = {}
	for eixo: String in PERFIS:
		p[eixo] = mult(eixo, nivel)
	return p


## Quantidade de recurso divisível (munição) encontrada: Fácil acha
## mais, Difícil acha menos, nunca zero (achar nada onde o roteiro
## pôs munição seria soft-lock disfarçado).
static func quantidade_recurso(base: int, nivel: int) -> int:
	if base <= 0:
		return 0
	return maxi(1, int(round(float(base) * mult("recursos", nivel))))


## 500: perfil customizado validado (acessibilidade fina: dano do
## Facil com recursos do Normal etc.): eixo desconhecido fora,
## multiplicador limitado 0,3..2,0, base = nivel dado.
static func perfil_customizado(nivel_base: int,
		ajustes: Dictionary) -> Dictionary:
	var p: Dictionary = perfil(nivel_base)
	for eixo: Variant in ajustes.keys():
		if typeof(eixo) != TYPE_STRING or not PERFIS.has(String(eixo)):
			continue
		var valor: Variant = ajustes[eixo]
		if typeof(valor) == TYPE_INT or typeof(valor) == TYPE_FLOAT:
			if is_finite(float(valor)):
				p[String(eixo)] = clampf(float(valor), 0.3, 2.0)
	return p
