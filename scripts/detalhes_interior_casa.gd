extends Node3D
## Detalhes arquitetônicos do interior da casa do Marley.
## Geometria agrupada em poucas malhas para não multiplicar draw calls no Mobile.

const C := preload("res://scripts/construtor.gd")


func _ready() -> void:
	_montar_fissuras_parede()
	_montar_revestimento_cozinha()
	_montar_eletrica()
	_montar_luminaria_danificada()


func _montar_fissuras_parede() -> void:
	var trincas := C.Malha.new()
	var reboco := C.Malha.new()
	var tijolos := C.Malha.new()
	var sombra := Color(0.19, 0.17, 0.15)
	var fissura := Color(0.28, 0.25, 0.22)
	# Fissuras finas na face interna da parede oeste. Elas se ramificam
	# de forma irregular, sem repetir um padrão decorativo artificial.
	var x := -4.326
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
			tijolos.caixa(Vector3(-4.309, y, z), Vector3(0.012, 0.043, 0.119),
				cores_tijolo[(fiada * 2 + peca) % cores_tijolo.size()])
	var fissuras_mi: MeshInstance3D = trincas.fechar("FissurasRebocoOeste", C.material_vertice("generico", 0.98))
	var perda_mi: MeshInstance3D = reboco.fechar("PerdaRebocoOeste", C.material_vertice("concreto", 0.98))
	var tijolos_mi: MeshInstance3D = tijolos.fechar("AlvenariaExpostaOeste", C.material_vertice("ceramica", 0.94))
	add_child(fissuras_mi)
	add_child(perda_mi)
	add_child(tijolos_mi)


func _montar_revestimento_cozinha() -> void:
	var base := C.Malha.new()
	var azulejos := C.Malha.new()
	var fragmentos := C.Malha.new()
	var rejunte := Color(0.39, 0.39, 0.36)
	var ceramica := Color(0.76, 0.73, 0.66)
	# Painel de argamassa por trás dos azulejos, na parede leste.
	base.caixa(Vector3(4.325, 1.55, -13.25), Vector3(0.035, 1.12, 2.5), rejunte)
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
				fragmentos.caixa(Vector3(4.296, y - 0.095, z - 0.07), Vector3(0.028, 0.065, 0.13), cor.darkened(0.08))
				fragmentos.caixa(Vector3(4.296, y + 0.035, z + 0.075), Vector3(0.028, 0.045, 0.11), cor.lightened(0.04))
			else:
				azulejos.caixa(Vector3(4.296, y, z), Vector3(0.028, 0.265, 0.285), cor)
	# Faixa de acabamento mais escura no limite inferior do revestimento.
	base.caixa(Vector3(4.285, 0.94, -13.25), Vector3(0.055, 0.055, 2.55), Color(0.48, 0.43, 0.35))
	var painel: MeshInstance3D = base.fechar("ArgamassaEAcabamento", C.material_vertice("ceramica", 0.92))
	var pecas: MeshInstance3D = azulejos.fechar("AzulejosCozinha", C.material_vertice("ceramica", 0.72))
	var cacos: MeshInstance3D = fragmentos.fechar("FragmentosAzulejo", C.material_vertice("ceramica", 0.88))
	add_child(painel)
	add_child(pecas)
	add_child(cacos)


func _montar_eletrica() -> void:
	var placas := C.Malha.new()
	var detalhes := C.Malha.new()
	var branco := Color(0.72, 0.70, 0.64)
	var sombra := Color(0.16, 0.17, 0.17)

	# Interruptor perto da passagem para o quarto.
	placas.caixa(Vector3(-4.315, 1.42, -10.0), Vector3(0.035, 0.19, 0.13), branco)
	detalhes.caixa(Vector3(-4.292, 1.42, -10.0), Vector3(0.012, 0.075, 0.035), sombra)
	detalhes.caixa(Vector3(-4.292, 1.42, -10.0), Vector3(0.014, 0.012, 0.075), Color(0.88, 0.86, 0.78))

	# Tomada baixa na parede da cozinha: placa, dois alojamentos e pinos.
	placas.caixa(Vector3(4.315, 0.42, -12.05), Vector3(0.035, 0.16, 0.19), branco)
	for z_off: float in [-0.045, 0.045]:
		detalhes.caixa(Vector3(4.291, 0.42, -12.05 + z_off), Vector3(0.012, 0.07, 0.035), sombra)
		detalhes.caixa(Vector3(4.283, 0.42, -12.05 + z_off), Vector3(0.009, 0.012, 0.012), Color(0.82, 0.8, 0.72))

	var placas_mi: MeshInstance3D = placas.fechar("PlacasEletricas", C.material_vertice("generico", 0.9))
	var detalhes_mi: MeshInstance3D = detalhes.fechar("DetalhesEletricos", C.material_vertice("generico", 0.82))
	add_child(placas_mi)
	add_child(detalhes_mi)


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
	metal.viga(Vector3(0.50, 2.48, -11.93), Vector3(0.48, 2.63, -11.92), 0.006, Color(0.12, 0.12, 0.11), 5)
	metal.viga(Vector3(0.50, 2.48, -11.93), Vector3(0.49, 2.43, -11.91), 0.004, Color(0.72, 0.39, 0.16), 4)
	metal.viga(Vector3(0.50, 2.48, -11.93), Vector3(0.54, 2.44, -11.94), 0.004, Color(0.68, 0.62, 0.42), 4)
	metal.viga(Vector3(0.50, 2.48, -11.93), Vector3(0.46, 2.44, -11.90), 0.004, Color(0.48, 0.52, 0.58), 4)
	var luminaria: MeshInstance3D = base.fechar("LuminariaTeto", C.material_vertice("generico", 0.82))
	var acabamento: MeshInstance3D = metal.fechar("MetalLuminariaECabo", C.material_vertice("metal_pintado", 0.94))
	add_child(luminaria)
	add_child(acabamento)
