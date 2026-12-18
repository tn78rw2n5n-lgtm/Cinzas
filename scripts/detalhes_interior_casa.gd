extends Node3D
## Detalhes arquitetônicos do interior da casa do Marley.
## Geometria agrupada em poucas malhas para não multiplicar draw calls no Mobile.

const C := preload("res://scripts/construtor.gd")


func _ready() -> void:
	_montar_rodapes()
	_montar_revestimento_cozinha()
	_montar_eletrica()
	_montar_luminaria_danificada()


func _montar_rodapes() -> void:
	var madeira := C.Malha.new()
	var lascas := C.Malha.new()
	var cor_base := Color(0.31, 0.23, 0.17)
	var cor_poeira := Color(0.42, 0.34, 0.27)

	# Rodapé contínuo nas paredes que ainda permanecem em pé.
	madeira.caixa(Vector3(-4.31, 0.105, -11.0), Vector3(0.075, 0.17, 7.45), cor_base)
	madeira.caixa(Vector3(4.31, 0.105, -11.0), Vector3(0.075, 0.17, 7.45), cor_base)
	madeira.caixa(Vector3(0.0, 0.105, -14.81), Vector3(8.45, 0.17, 0.075), cor_base)
	# Friso superior estreito e sombra de junta.
	madeira.caixa(Vector3(-4.305, 0.19, -11.0), Vector3(0.082, 0.018, 7.45), Color(0.49, 0.37, 0.26))
	madeira.caixa(Vector3(4.305, 0.19, -11.0), Vector3(0.082, 0.018, 7.45), Color(0.49, 0.37, 0.26))
	madeira.caixa(Vector3(0.0, 0.19, -14.805), Vector3(8.45, 0.018, 0.082), Color(0.49, 0.37, 0.26))

	# Trechos lascados, pequenos e localizados: a madeira não parece uma
	# faixa perfeita depois do impacto, mas também não vira ruído visual.
	for dado: Array in [
		[Vector3(-4.305, 0.12, -13.7), Vector3(0.09, 0.09, 0.38)],
		[Vector3(4.305, 0.13, -9.0), Vector3(0.09, 0.07, 0.27)],
		[Vector3(2.65, 0.12, -14.805), Vector3(0.42, 0.09, 0.09)],
	]:
		lascas.caixa(dado[0], dado[1], cor_poeira)
	var rodapes: MeshInstance3D = madeira.fechar("RodapesMadeira", C.material_vertice("madeira", 0.88))
	add_child(rodapes)
	var desgaste: MeshInstance3D = lascas.fechar("RodapesLascados", C.material_vertice("madeira", 0.96))
	add_child(desgaste)


func _montar_revestimento_cozinha() -> void:
	var base := C.Malha.new()
	var azulejos := C.Malha.new()
	var rejunte := Color(0.39, 0.39, 0.36)
	var ceramica := Color(0.76, 0.73, 0.66)
	# Painel de argamassa por trás dos azulejos, na parede leste.
	base.caixa(Vector3(4.325, 1.55, -13.25), Vector3(0.035, 1.12, 2.5), rejunte)
	for linha: int in 4:
		for coluna: int in 8:
			var y := 1.10 + float(linha) * 0.285
			var z := -14.30 + float(coluna) * 0.305
			var variacao := 0.035 * sin(float(linha * 11 + coluna * 7))
			var cor := ceramica.darkened(absf(variacao)) if variacao < 0.0 else ceramica.lightened(variacao)
			azulejos.caixa(Vector3(4.296, y, z), Vector3(0.028, 0.265, 0.285), cor)
	# Faixa de acabamento mais escura no limite inferior do revestimento.
	base.caixa(Vector3(4.285, 0.94, -13.25), Vector3(0.055, 0.055, 2.55), Color(0.48, 0.43, 0.35))
	var painel: MeshInstance3D = base.fechar("ArgamassaEAcabamento", C.material_vertice("ceramica", 0.92))
	var pecas: MeshInstance3D = azulejos.fechar("AzulejosCozinha", C.material_vertice("ceramica", 0.72))
	add_child(painel)
	add_child(pecas)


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
	metal.caixa(Vector3(0.48, 2.63, -11.92), Vector3(0.018, 0.27, 0.018), Color(0.13, 0.13, 0.12))
	var luminaria: MeshInstance3D = base.fechar("LuminariaTeto", C.material_vertice("generico", 0.82))
	var acabamento: MeshInstance3D = metal.fechar("MetalLuminariaECabo", C.material_vertice("metal_pintado", 0.94))
	add_child(luminaria)
	add_child(acabamento)
