extends Node3D
## Probe temporario onda 18: distancia entre pulsos de TODAS as
## animacoes procedurais em 5 fases, p/ achar as de duas maos
## com ombro Z p/ fora (maos longe segurando o mesmo objeto).
const Personagem := preload("res://scripts/personagem.gd")

var _p: Node3D
var _esc: Skeleton3D


func _osso_pos(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	return _esc.global_transform \
		* _esc.get_bone_global_pose(i).origin \
		if i >= 0 else Vector3.ZERO


func _ready() -> void:
	_p = Personagem.new()
	add_child(_p)
	_p.call("montar", {"identidade": "marley", "altura": 1.9,
		"cavanhaque": true, "idade": 0.12, "lod": "perto"})
	_esc = _p.find_child("Esqueleto", true, false)
	for i: int in 5:
		await get_tree().process_frame
	var nomes: Array = _p.call("animacoes_disponiveis")
	print("TOTAL_ANIMS ", nomes.size())
	for nome_v: Variant in nomes:
		var nome: String = str(nome_v)
		if "mixamo" in nome:
			continue
		var info: Dictionary = _p.call("info_animacao", nome)
		var dur: float = float(info.get("dur", 1.0))
		_p.call("tocar_animacao", nome, -1.0, 0.2)
		_p.set("_anim_peso", 1.0)
		_p.set("_cross_t", 1.0)
		var dists: Array[float] = []
		var pos_min := Vector3.ZERO
		var fase_min: float = 0.0
		var menor: float = 99.0
		for fase: float in [0.2, 0.35, 0.5, 0.65, 0.8]:
			_p.set("_anim_t", dur * fase)
			_p.set("_anim_peso", 1.0)
			_p.set("_cross_t", 1.0)
			for k: int in 6:
				await get_tree().process_frame
				_p.set("_anim_t", dur * fase)
				_p.set("_anim_peso", 1.0)
			var pe: Vector3 = _osso_pos("pulso_e")
			var pd: Vector3 = _osso_pos("pulso_d")
			var dd: float = pe.distance_to(pd)
			dists.append(dd)
			if dd < menor:
				menor = dd
				fase_min = fase
				pos_min = (pe + pd) * 0.5
		dists.sort()
		print("AUDIT %s min=%.3f med=%.3f fase_min=%.2f meio=(%.2f,%.2f,%.2f) loop=%s prop=%s" % [
			nome, menor, dists[2], fase_min,
			pos_min.x, pos_min.y, pos_min.z,
			str(info.get("loop", false)),
			str(info.get("prop", ""))])
		_p.call("parar_animacao")
		for k2: int in 3:
			await get_tree().process_frame
	print("PROBE18_FIM")
	get_tree().quit(0)
