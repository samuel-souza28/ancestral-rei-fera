extends "res://scripts/missaotest.gd"
# --menutest=pasta com JOGO=textest: lista as texturas vivas (maiores primeiro) no Reino, perto da guilda.
func _corre() -> void:
	await _dorme(3.0)
	m = get_parent()
	jin = m.get_node("YSort/Jin")
	hud = m.hud_node
	it = m.torre.interior
	var o := Interior.REINO
	jin.global_position = o + Vector2(8000, 9900)
	m.torre.sincroniza()
	jin._cam.reset_smoothing()
	await _dorme(6.0)
	var l := _lista_tex()
	l.sort_custom(func(a, b): return a.bytes > b.bytes)
	var tot := 0
	var por := {}
	for x in l:
		tot += x.bytes
		var p: String = x.path
		var k := p.get_base_dir() if p != "" else "(sem caminho)"
		por[k] = por.get(k, 0) + x.bytes
	print("TEX total %d MB em %d texturas" % [tot / 1048576, l.size()])
	var ks := por.keys()
	ks.sort_custom(func(a, b): return por[a] > por[b])
	for k in ks.slice(0, 25):
		print("TEXPASTA %6.1f MB %s" % [por[k] / 1048576.0, k])
	for x in l.slice(0, 60):
		print("TEX %6.1f MB %dx%d f%d %s" % [x.bytes / 1048576.0, x.width, x.height, x.format, x.path])
	get_tree().quit()


func _lista_tex() -> Array:
	# percorre a árvore e os scripts atrás de Texture2D vivas
	var vistos := {}
	var fila: Array = [get_tree().root]
	while not fila.is_empty():
		var n: Object = fila.pop_back()
		if n is Node:
			for c in n.get_children(true):
				fila.append(c)
		for p in n.get_property_list():
			if p.type == TYPE_OBJECT or p.type == TYPE_DICTIONARY or p.type == TYPE_ARRAY:
				var v = n.get(p.name)
				_junta(v, vistos, 0)
	var l := []
	for t in vistos.values():
		var w: int = t.get_width()
		var h: int = t.get_height()
		var b := w * h * 4
		if t is CompressedTexture2D or t is ImageTexture:
			pass
		l.append({"bytes": b, "width": w, "height": h, "format": 0, "path": t.resource_path})
	return l


func _junta(v, vistos: Dictionary, d: int) -> void:
	if d > 3 or v == null:
		return
	if v is Texture2D:
		if not vistos.has(v.get_instance_id()):
			vistos[v.get_instance_id()] = v
			if v is AtlasTexture and v.atlas:
				vistos[v.atlas.get_instance_id()] = v.atlas
	elif v is Dictionary:
		for x in v.values():
			_junta(x, vistos, d + 1)
	elif v is Array:
		for x in v:
			_junta(x, vistos, d + 1)
	elif v is ShaderMaterial:
		for p in v.shader.get_shader_uniform_list() if v.shader else []:
			_junta(v.get_shader_parameter(p.name), vistos, d + 1)
	elif v is CanvasItemMaterial or v is Resource:
		pass
