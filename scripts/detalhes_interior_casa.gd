extends Node3D
## Detalhes arquitetônicos do interior da casa do Marley.
## Geometria agrupada em poucas malhas para não multiplicar draw calls no Mobile.

const C := preload("res://scripts/construtor.gd")

@export_group("Camadas do interior")
@export var danos_estruturais: bool = true
@export var revestimento_cozinha: bool = true
@export var detalhes_eletricos: bool = true
@export var luminaria_danificada: bool = true


func _ready() -> void:
	if danos_estruturais:
		_montar_fissuras_parede()
		_montar_umidade_parede_leste()
		_montar_detritos_piso()
	if revestimento_cozinha:
		_montar_revestimento_cozinha()
	if detalhes_eletricos:
		_montar_eletrica()
	if luminaria_danificada:
		_montar_luminaria_danificada()


func _montar_fissuras_parede() -> void:
	var trincas := C.Malha.new()
	var reboco := C.Malha.new()
	var tijolos := C.Malha.new()
	var sombra := Color(0.19, 0.17, 0.15)
	var fissura := Color(0.28, 0.25, 0.22)
	# Fissuras finas na face interna da parede oeste. Elas se ramificam
	# de forma irregular, sem repetir um padrão decorativo artificial.
	var x := -4.344
	var linhas: Array = [
		[Vector3(x, 2.56, -8.55), Vector3(x, 2.31, -8.62)],
		[Vector3(x, 2.31, -8.62), Vector3(x, 2.13, -8.48)],
		[Vector3(x, 2.13, -8.48), Vector3(x, 1.91, -8.53)],
		[Vector3(x, 2.32, -8.62), Vector3(x, 2.27, -8.82)],
		[Vector3(x, 2.27, -8.82), Vector3(x, 2.12, -8.91)],
		[Vector3(x, 1.86, -8.54), Vector3(x, 1.69, -8.69)],
		[Vector3(x, 1.69, -8.69), Vector3(x, 1.48, -8.66)],
		[Vector3(x, 2.48, -13.25), Vector3(x, 2.29, -13.18)],
		[Vector3(x, 2.29, -13.18), Vector3(x, 2.12, -13.32)],
		[Vector3(x, 2.12, -13.32), Vector3(x, 1.92, -13.28)],
		[Vector3(x, 2.29, -13.18), Vector3(x, 2.23, -12.99)],
		[Vector3(x, 2.23, -12.99), Vector3(x, 2.08, -12.91)],
	]
	for linha: Array in linhas:
		trincas.viga(linha[0], linha[1], 0.006, fissura, 4)
	# Pequenos pontos de perda do reboco, com borda irregular em vez de
	# placas retangulares grandes. A alvenaria fica parcialmente aparente.
	for dado: Array in [
		[Vector3(x, 1.48, -8.66), Vector3(0.018, 0.12, 0.18)],
		[Vector3(x, 1.91, -13.28), Vector3(0.018, 0.10, 0.22)],
		[Vector3(x, 2.05, -13.36), Vector3(0.018, 0.045, 0.11)],
	]:
		reboco.caixa(dado[0], dado[1], sombra)
	# Tijolos aparentes em fiadas curtas, com junta funda e variação de tom.
	var cores_tijolo: Array[Color] = [
		Color(0.42, 0.25, 0.19), Color(0.48, 0.29, 0.21),
		Color(0.37, 0.23, 0.19), Color(0.52, 0.33, 0.24),
	]
	for fiada: int in 3:
		for peca: int in 2:
			var z := -13.42 + float(peca) * 0.13 + (0.065 if fiada % 2 == 1 else 0.0)
			var y := 1.91 + float(fiada) * 0.052
			tijolos.caixa(Vector3(-4.342, y, z), Vector3(0.012, 0.043, 0.119),
				cores_tijolo[(fiada * 2 + peca) % cores_tijolo.size()])
	var fissuras_mi: MeshInstance3D = trincas.fechar("FissurasRebocoOeste", C.material_vertice("generico", 0.98))
	var perda_mi: MeshInstance3D = reboco.fechar("PerdaRebocoOeste", C.material_vertice("concreto", 0.98))
	var tijolos_mi: MeshInstance3D = tijolos.fechar("AlvenariaExpostaOeste", C.material_vertice("ceramica", 0.94))
	add_child(fissuras_mi)
	add_child(perda_mi)
	add_child(tijolos_mi)



func _montar_umidade_parede_leste() -> void:
	var manchas := C.Malha.new()
	var descascado := C.Malha.new()
	var escorridos := C.Malha.new()
	# A parede junto à área da cozinha recebe humidade antiga, fuligem
	# e tinta levantada. Volumes rasos ficam ligeiramente à frente do
	# reboco para evitar z-fighting sem parecerem placas flutuantes.
	var x := 4.342
	var base := Color(0.29, 0.30, 0.27)
	var meio := Color(0.38, 0.37, 0.32)
	var claro := Color(0.57, 0.53, 0.45)
	manchas.caixa(Vector3(x, 0.22, -8.25), Vector3(0.009, 0.34, 0.82), base)
	manchas.caixa(Vector3(x, 0.39, -8.48), Vector3(0.010, 0.18, 0.46), meio)
	manchas.caixa(Vector3(x, 0.18, -9.42), Vector3(0.009, 0.27, 0.54), base.darkened(0.12))
	manchas.caixa(Vector3(x, 0.31, -9.28), Vector3(0.010, 0.12, 0.30), meio.darkened(0.08))
	# Escorridos verticais interrompidos, mais estreitos na descida.
	for trilha: Array in [
		[Vector3(x - 0.002, 1.16, -8.08), Vector3(x - 0.008, 0.53, -8.12), 0.012],
		[Vector3(x - 0.002, 1.02, -8.34), Vector3(x - 0.009, 0.48, -8.39), 0.008],
		[Vector3(x - 0.008, 0.91, -9.51), Vector3(x - 0.008, 0.44, -9.48), 0.010],
	]:
		escorridos.viga(trilha[0], trilha[1], float(trilha[2]), meio, 5, float(trilha[2]) * 0.55)
	# Perda de tinta irregular nas bordas das manchas; tons de massa
	# corrida e reboco cru em fragmentos pequenos, nunca um retângulo só.
	descascado.caixa(Vector3(x - 0.003, 0.52, -8.02), Vector3(0.012, 0.055, 0.17), claro)
	descascado.caixa(Vector3(x - 0.012, 0.47, -8.15), Vector3(0.012, 0.035, 0.09), claro.darkened(0.08))
	descascado.caixa(Vector3(x - 0.012, 0.29, -8.72), Vector3(0.012, 0.08, 0.12), claro)
	descascado.caixa(Vector3(x - 0.012, 0.62, -9.68), Vector3(0.012, 0.045, 0.14), claro.darkened(0.12))
	descascado.caixa(Vector3(x - 0.012, 0.20, -9.12), Vector3(0.012, 0.035, 0.08), claro)
	var manchas_mi: MeshInstance3D = manchas.fechar("UmidadeParedeLeste", C.material_vertice("reboco", 0.99))
	var descascado_mi: MeshInstance3D = descascado.fechar("TintaDescascadaLeste", C.material_vertice("concreto", 0.98))
	var escorridos_mi: MeshInstance3D = escorridos.fechar("EscorridosUmidadeLeste", C.material_vertice("reboco", 1.0))
	add_child(manchas_mi)
	add_child(descascado_mi)
	add_child(escorridos_mi)



func _montar_detritos_piso() -> void:
	var cacos := C.Malha.new()
	var poeira := C.Malha.new()
	var tons: Array[Color] = [
		Color(0.34, 0.31, 0.27), Color(0.43, 0.39, 0.33),
		Color(0.52, 0.47, 0.39), Color(0.27, 0.25, 0.22),
	]
	# Fragmentos baixos e irregulares junto às zonas de reboco perdido.
	# São triângulos planos no piso, agrupados em duas malhas estáticas.
	var fragmentos: Array = [
		[Vector3(-4.18, 0.018, -8.58), Vector3(-4.07, 0.018, -8.62), Vector3(-4.13, 0.018, -8.49)],
		[Vector3(-4.12, 0.019, -8.71), Vector3(-4.02, 0.019, -8.67), Vector3(-4.08, 0.019, -8.78)],
		[Vector3(-4.21, 0.018, -8.83), Vector3(-4.13, 0.018, -8.88), Vector3(-4.17, 0.018, -8.76)],
		[Vector3(-4.18, 0.018, -13.22), Vector3(-4.06, 0.018, -13.27), Vector3(-4.11, 0.018, -13.15)],
		[Vector3(-4.12, 0.019, -13.39), Vector3(-4.01, 0.019, -13.36), Vector3(-4.07, 0.019, -13.47)],
		[Vector3(-4.24, 0.018, -13.31), Vector3(-4.16, 0.018, -13.42), Vector3(-4.14, 0.018, -13.29)],
	]
	for i: int in fragmentos.size():
		var p: Array = fragmentos[i]
		cacos.tri(p[0], p[1], p[2], tons[i % tons.size()])
	# Manchas de pó muito discretas, quebradas em polígonos para evitar
	# círculos perfeitos ou decals de borda artificial.
	poeira.tri(Vector3(-4.27, 0.012, -8.42), Vector3(-3.96, 0.012, -8.51), Vector3(-4.08, 0.012, -8.91), Color(0.31, 0.29, 0.26))
	poeira.tri(Vector3(-4.27, 0.012, -8.42), Vector3(-4.08, 0.012, -8.91), Vector3(-4.34, 0.012, -8.79), Color(0.29, 0.27, 0.24))
	poeira.tri(Vector3(-4.28, 0.012, -13.10), Vector3(-3.99, 0.012, -13.17), Vector3(-4.13, 0.012, -13.56), Color(0.33, 0.30, 0.26))
	poeira.tri(Vector3(-4.28, 0.012, -13.10), Vector3(-4.13, 0.012, -13.56), Vector3(-4.35, 0.012, -13.43), Color(0.31, 0.28, 0.24))
	var cacos_mi: MeshInstance3D = cacos.fechar("FragmentosRebocoPiso", C.material_vertice("concreto", 0.98))
	var poeira_mi: MeshInstance3D = poeira.fechar("PoeiraAcumuladaRodape", C.material_vertice("concreto", 1.0))
	add_child(cacos_mi)
	add_child(poeira_mi)


func _montar_revestimento_cozinha() -> void:
	var base := C.Malha.new()
	var azulejos := C.Malha.new()
	var fragmentos := C.Malha.new()
	var fissuras := C.Malha.new()
	var rejunte := Color(0.39, 0.39, 0.36)
	var ceramica := Color(0.76, 0.73, 0.66)
	# Painel de argamassa por trás dos azulejos, na parede leste.
	base.caixa(Vector3(4.365, 1.55, -13.25), Vector3(0.035, 1.12, 2.5), rejunte)
	for linha: int in 4:
		for coluna: int in 8:
			var y := 1.10 + float(linha) * 0.285
			var z := -14.30 + float(coluna) * 0.305
			# Duas peças ausentes deixam a argamassa exposta; uma terceira
			# sobrevive só em fragmentos junto à borda inferior.
			if (linha == 1 and coluna == 5) or (linha == 3 and coluna == 1):
				continue
			var variacao := 0.035 * sin(float(linha * 11 + coluna * 7))
			var cor := ceramica.darkened(absf(variacao)) if variacao < 0.0 else ceramica.lightened(variacao)
			if linha == 0 and coluna == 6:
				fragmentos.caixa(Vector3(4.335, y - 0.095, z - 0.07), Vector3(0.028, 0.065, 0.13), cor.darkened(0.08))
				fragmentos.caixa(Vector3(4.335, y + 0.035, z + 0.075), Vector3(0.028, 0.045, 0.11), cor.lightened(0.04))
			else:
				azulejos.caixa(Vector3(4.335, y, z), Vector3(0.028, 0.265, 0.285), cor)
	# Fissuras superficiais atravessam a esmaltação sem abrir um vão
	# profundo: a malha fica quase coplanar à face frontal dos azulejos.
	var esmalte_gasto := Color(0.30, 0.29, 0.26)
	var x_fissura := 4.318
	for trecho: Array in [
		[Vector3(x_fissura, 1.49, -13.18), Vector3(x_fissura, 1.43, -13.13)],
		[Vector3(x_fissura, 1.43, -13.13), Vector3(x_fissura, 1.39, -13.06)],
		[Vector3(x_fissura, 1.39, -13.06), Vector3(x_fissura, 1.32, -13.02)],
		[Vector3(x_fissura, 1.43, -13.13), Vector3(x_fissura, 1.37, -13.20)],
		[Vector3(x_fissura, 1.66, -12.72), Vector3(x_fissura, 1.61, -12.78)],
		[Vector3(x_fissura, 1.61, -12.78), Vector3(x_fissura, 1.55, -12.80)],
		[Vector3(x_fissura, 1.55, -12.80), Vector3(x_fissura, 1.50, -12.86)],
	]:
		fissuras.viga(trecho[0], trecho[1], 0.0028, esmalte_gasto, 5, 0.0018)
	# Pequenas lascas claras na borda inferior de uma peça quebrada.
	fragmentos.tri(
		Vector3(4.317, 1.025, -12.93),
		Vector3(4.317, 1.045, -12.88),
		Vector3(4.317, 1.012, -12.85),
		ceramica.lightened(0.12))
	# Faixa de acabamento mais escura no limite inferior do revestimento.
	base.caixa(Vector3(4.335, 0.94, -13.25), Vector3(0.055, 0.055, 2.55), Color(0.48, 0.43, 0.35))
	var painel: MeshInstance3D = base.fechar("ArgamassaEAcabamento", C.material_vertice("ceramica", 0.92))
	var pecas: MeshInstance3D = azulejos.fechar("AzulejosCozinha", C.material_vertice("ceramica", 0.72))
	var cacos: MeshInstance3D = fragmentos.fechar("FragmentosAzulejo", C.material_vertice("ceramica", 0.88))
	var trincas: MeshInstance3D = fissuras.fechar("FissurasEsmalteAzulejos", C.material_vertice("ceramica", 0.98))
	add_child(painel)
	add_child(pecas)
	add_child(cacos)
	add_child(trincas)


func _montar_eletrica() -> void:
	var placas := C.Malha.new()
	var detalhes := C.Malha.new()
	var parafusos := C.Malha.new()
	var branco := Color(0.72, 0.70, 0.64)
	var sombra := Color(0.16, 0.17, 0.17)

	# Interruptor perto da passagem para o quarto.
	placas.caixa(Vector3(-4.342, 1.42, -10.0), Vector3(0.035, 0.19, 0.13), branco)
	detalhes.caixa(Vector3(-4.315, 1.42, -10.0), Vector3(0.012, 0.075, 0.035), sombra)
	detalhes.caixa(Vector3(-4.292, 1.42, -10.0), Vector3(0.014, 0.012, 0.075), Color(0.88, 0.86, 0.78))
	# Cabeças dos parafusos embutidas na placa, sem peças físicas separadas.
	for y_off: float in [-0.072, 0.072]:
		parafusos.viga(Vector3(-4.316, 1.42 + y_off, -10.0),
			Vector3(-4.311, 1.42 + y_off, -10.0), 0.009,
			Color(0.32, 0.32, 0.30), 8)

	# Tomada baixa na parede da cozinha: placa, dois alojamentos e pinos.
	placas.caixa(Vector3(4.365, 0.42, -12.05), Vector3(0.035, 0.16, 0.19), branco)
	for z_off: float in [-0.045, 0.045]:
		detalhes.caixa(Vector3(4.337, 0.42, -12.05 + z_off), Vector3(0.012, 0.07, 0.035), sombra)
		detalhes.caixa(Vector3(4.329, 0.42, -12.05 + z_off), Vector3(0.009, 0.012, 0.012), Color(0.82, 0.8, 0.72))
	for y_off: float in [-0.058, 0.058]:
		parafusos.viga(Vector3(4.343, 0.42 + y_off, -12.05),
			Vector3(4.338, 0.42 + y_off, -12.05), 0.008,
			Color(0.30, 0.30, 0.28), 8)

	var placas_mi: MeshInstance3D = placas.fechar("PlacasEletricas", C.material_vertice("generico", 0.9))
	var detalhes_mi: MeshInstance3D = detalhes.fechar("DetalhesEletricos", C.material_vertice("generico", 0.82))
	var parafusos_mi: MeshInstance3D = parafusos.fechar("ParafusosEletricos", C.material_vertice("metal_pintado", 0.88))
	add_child(placas_mi)
	add_child(detalhes_mi)
	add_child(parafusos_mi)


func _montar_luminaria_danificada() -> void:
	var base := C.Malha.new()
	var metal := C.Malha.new()
	# Canopla presa ao teto e corpo da luminária com difusor opaco.
	base.caixa(Vector3(0.35, 2.91, -12.0), Vector3(0.34, 0.055, 0.34), Color(0.32, 0.31, 0.28))
	base.caixa(Vector3(0.35, 2.84, -12.0), Vector3(0.23, 0.10, 0.23), Color(0.66, 0.61, 0.5))
	metal.caixa(Vector3(0.35, 2.77, -12.0), Vector3(0.29, 0.025, 0.29), Color(0.26, 0.27, 0.26))
	# Cabo rompido pendendo do lado da luminária.
	# O cabo não termina como um bloco: desce torto e revela três
	# filamentos curtos na ponta rompida.
	metal.viga(Vector3(0.48, 2.76, -11.92), Vector3(0.51, 2.66, -11.92), 0.012, Color(0.12, 0.12, 0.11), 5)
	metal.viga(Vector3(0.51, 2.66, -11.92), Vector3(0.47, 2.54, -11.94), 0.011, Color(0.12, 0.12, 0.11), 5)
	metal.viga(Vector3(0.47, 2.54, -11.94), Vector3(0.50, 2.48, -11.93), 0.009, Color(0.12, 0.12, 0.11), 5)
	metal.viga(Vector3(0.50, 2.48, -11.93), Vector3(0.49, 2.43, -11.91), 0.004, Color(0.72, 0.39, 0.16), 4)
	metal.viga(Vector3(0.50, 2.48, -11.93), Vector3(0.54, 2.44, -11.94), 0.004, Color(0.68, 0.62, 0.42), 4)
	metal.viga(Vector3(0.50, 2.48, -11.93), Vector3(0.46, 2.44, -11.90), 0.004, Color(0.48, 0.52, 0.58), 4)
	var luminaria: MeshInstance3D = base.fechar("LuminariaTeto", C.material_vertice("generico", 0.82))
	var acabamento: MeshInstance3D = metal.fechar("MetalLuminariaECabo", C.material_vertice("metal_pintado", 0.94))
	add_child(luminaria)
	add_child(acabamento)
