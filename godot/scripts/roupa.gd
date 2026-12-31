class_name Roupa
extends Node2D
# As peças que aparecem no Jin (Luvas e Ombreira de Âmbar). Cada quadro das folhas do Jin tem o seu recorte num atlas
# (tools/arte_ambar.py -> assets/jin/ambar_*.webp e data/ambar.json), desenhado por cima, com o mesmo material dele
# (sombra, água e colina valem também para a roupa). O atlas só carrega quando a peça está equipada.
const PECAS := {"botas": "botacristal", "colar": "colarnoite", "ombreira": "ombreiraambar", "luvas": "luvaambar", "cachecol": "cachecolfogo"}      # ordem: a luva passa na frente de tudo
const FOLHA := {"botas": "cristal", "colar": "cristal", "ombreira": "ambar", "luvas": "ambar", "cachecol": "dragao"}      # assets/jin/<folha>_<peça>.webp, data/<folha>.json
const TOM := {"botas": 1, "colar": 2, "ombreira": 0, "luvas": 0, "cachecol": 3}            # cor da aura: 0 âmbar, 1 gelo, 2 noite

var jin: Sprite2D
var _dados := {}
var _tex := {}
var _no := {}
var _nomes := {}
var _pontas: Cachecol
var simples := false               # na duplicata de cristal: só as peças, sem aura
# raridade: a épica tem um brilho lilás suave; a lendária, chama dourada, veios vivos, fagulhas e luz mais forte
const BORDA := 20.0
var _aura := {}
var _pt := {}                      # peça -> pontos (a partir do Jin) das mãos ou do ombro, no quadro de agora
var _fag: Node2D
var _mt := {}                      # material próprio, quando o conjunto muda a cor da peça
var tema := 0
var _fagulhas: Array = []
var _conta := 0.0
var _t := 0.0
var _luz_e: Texture2D
var _luz_elem := {}
var _luz_l: Texture2D
var _luz_t: Array = []             # luz da lendária por tom


func _ready() -> void:
	use_parent_material = true
	for k in PECAS:
		var s := Sprite2D.new()
		s.name = k
		s.centered = false
		s.region_enabled = true
		s.region_filter_clip_enabled = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.use_parent_material = true
		s.visible = false
		add_child(s)
		_no[k] = s
	for k in PECAS:
		var a := Sprite2D.new()
		a.name = "aura_" + k
		a.centered = false
		a.region_enabled = true
		a.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/aura_ambar.gdshader")
		a.material = m
		m.set_shader_parameter("tom", TOM[k])
		m.set_shader_parameter("forca", 0.34 if k == "cachecol" else 1.0)      # a chama não pode esconder as dobras nem o rosto
		a.visible = false
		add_child(a)
		_aura[k] = a
	_luz_e = NightLights._radial(64, [[0.0, Color(0.80, 0.62, 1.0, 1)], [0.4, Color(0.62, 0.42, 1.0, 0.42)], [1.0, Color(0.5, 0.3, 1.0, 0)]])
	_luz_l = NightLights._radial(64, [[0.0, Color(1, 0.84, 0.48, 1)], [0.4, Color(1, 0.62, 0.22, 0.46)], [1.0, Color(1, 0.45, 0.12, 0)]])
	_luz_t = [_luz_l, NightLights._radial(64, [[0.0, Color(0.82, 0.98, 1.0, 1)], [0.4, Color(0.30, 0.76, 1.0, 0.46)], [1.0, Color(0.16, 0.5, 1.0, 0)]]),
			NightLights._radial(64, [[0.0, Color(0.90, 0.78, 1.0, 1)], [0.4, Color(0.58, 0.30, 1.0, 0.46)], [1.0, Color(0.4, 0.15, 1.0, 0)]]),
			NightLights._radial(64, [[0.0, Color(1, 0.76, 0.50, 1)], [0.4, Color(1, 0.36, 0.14, 0.46)], [1.0, Color(1, 0.18, 0.05, 0)]])]
	if not simples:
		_pontas = Cachecol.new()
		_pontas.name = "pontas"
		_pontas.roupa = self
		_pontas.jin = jin
		_pontas.visible = false
		jin.add_child.call_deferred(_pontas)
		(func(): if is_instance_valid(_pontas) and get_parent() == jin: jin.move_child(_pontas, get_index())).call_deferred()      # o nó passa por cima da raiz das pontas
	_fag = Node2D.new()
	_fag.name = "fagulhas"
	_fag.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fag.material = cm
	_fag.draw.connect(_draw_fagulhas)
	add_child(_fag)


func _tom(k: String) -> int:
	return tema - 1 if tema > 0 else TOM[k]


func _cor(k: String) -> Texture2D:
	if k == "cachecol":                                      # a luz dele acompanha o elemento
		var e := Cachecol.luz()
		if e.a > 0.0:
			if not _luz_elem.has(e):
				_luz_elem[e] = NightLights._radial(64, [[0.0, Color(e.lerp(Color.WHITE, 0.55), 1.0)], [0.4, Color(e, 0.46)], [1.0, Color(e, 0.0)]])
			return _luz_elem[e]
	return _luz_t[_tom(k)] if _rar(k) == "l" else _luz_e


func _rar(k: String) -> String:
	return Loot.current.raridade(PECAS[k]) if Loot.current else ""


func _process(dt: float) -> void:
	_t = fmod(_t + dt, 600.0)
	for k in PECAS:                                            # fagulhas só na lendária
		if _aura[k].visible and _rar(k) == "l" and _pt.has(k):
			_conta += dt * {"luvas": 9.0, "botas": 7.0, "colar": 4.0}.get(k, 6.0)
			while _conta > 1.0:
				_conta -= 1.0
				var p: Vector2 = global_position + _pt[k].pick_random()
				var a := randf() * TAU
				_fagulhas.append({"p": p + Vector2(cos(a), sin(a) * 0.8) * randf_range(5.0, 14.0), "vx": randf_range(-7, 7), "vy": randf_range(-30, -14), "t": 0.0, "d": randf_range(0.6, 1.25), "r": randf_range(1.3, 2.7), "f": randf() * TAU, "l": _luz_t[_tom(k)]})
	if _fagulhas.is_empty():
		return
	for f in _fagulhas:
		f.t += dt
		f.p += Vector2(f.vx + sin(f.t * 6.0 + f.f) * 9.0, f.vy) * dt
	_fagulhas = _fagulhas.filter(func(f): return f.t < f.d)
	_fag.queue_redraw()


func _draw_fagulhas() -> void:
	var e := 1.0 / maxf(0.01, _fag.global_scale.x)
	for f in _fagulhas:
		var u: float = f.t / f.d
		var a := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.55, 1.0, u)) * (0.8 + 0.2 * sin(f.t * 22.0 + f.f))
		var p: Vector2 = _fag.to_local(f.p)
		for q in [[f.r * 2.6, 0.55], [f.r, 1.0]]:
			var r: float = q[0] * e
			_fag.draw_texture_rect(f.l, Rect2(p.x - r, p.y - r, r * 2, r * 2), false, Color(1, 1, 1, a * q[1]))


# abre um pouco a escuridão em volta do Jin: [ponto, raio, força]
func luzes() -> Array:
	var f := 0.0
	for k in PECAS:
		if _aura[k].visible:
			f = maxf(f, {"e": 0.5, "l": 1.0}.get(_rar(k), 0.0))
	if f <= 0.0:
		return []
	var v := 1.0 + 0.03 * sin(_t * 2.6)
	return [[global_position - Vector2(0, 40), (52.0 + 66.0 * f) * v, 0.16 + 0.44 * f]]


# de noite, a luz das peças no Jin e no chão
func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	var nv := 0
	for k in PECAS:
		nv += int(_aura[k].visible)
	night *= 1.0 / sqrt(maxf(1.0, nv))                       # várias peças juntas não estouram a luz
	if Loot.current and Loot.current.ressonancia():
		night *= 0.7                                          # a aura do leão já ilumina o corpo todo
	for k in PECAS:
		if not _aura[k].visible or not _pt.has(k):
			continue
		var l := _rar(k) == "l"
		var v := (0.90 + 0.10 * sin(_t * 2.6)) if l else (0.92 + 0.08 * sin(_t * 1.5))
		var r := (40.0 if l else 24.0) * v
		for d in _pt[k]:
			var p: Vector2 = global_position + d
			nl.add_light(_cor(k), Rect2(p.x - r, p.y - r, r * 2, r * 2), night * (0.42 if l else 0.24) * v)
	if _pontas and _pontas.visible and Cachecol.vida > 0.02:      # as fitas de aura iluminam por onde passam
		for j in 2:
			var pp: PackedVector2Array = _pontas._p[j]
			for i in range(1, pp.size() - 1, 2):
				if i / float(pp.size()) > Cachecol.vida:
					break
				var r := (27.0 - i * 0.8) * (0.94 + 0.06 * sin(_t * 5.0 + i))
				nl.add_light(_cor("cachecol"), Rect2(pp[i].x - r, pp[i].y - r, r * 2, r * 2), night * 0.23)
	var ch: Array = luzes()
	if not ch.is_empty():
		var l := PECAS.keys().any(func(k): return _aura[k].visible and _rar(k) == "l")
		var r := 78.0 if l else 46.0
		var lz := _luz_e
		for k in PECAS:                                   # o âmbar manda na luz do chão; sem ele, a cor da peça que houver
			if _aura[k].visible and _rar(k) == "l":
				lz = _cor(k)
		nl.add_light(lz, Rect2(global_position.x - r, global_position.y - r * 0.45, r * 2, r * 0.9), night * (0.34 if l else 0.16), true)


func pecas() -> Array:
	return _no.values().filter(func(s): return s.visible)


func _pronta(k: String) -> bool:
	if not Loot.aparece(k):
		return false
	if Loot.current == null or not Loot.current.veste(PECAS[k]):
		if _tex.has(k):
			_tex.erase(k)
			_no[k].texture = null
		return false
	if _dados.is_empty():
		for f in ["ambar", "cristal", "dragao_jin"]:
			_dados.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f)))
	if not _tex.has(k):
		var p := "res://assets/jin/%s_%s.webp" % [FOLHA[k], k]
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_tex[k] = ResourceLoader.load_threaded_get(p)
		elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ResourceLoader.load_threaded_request(p)
	return _tex.has(k)


func _nome(t: Texture2D) -> String:
	if t == null:
		return ""
	if not _nomes.has(t.resource_path):
		_nomes[t.resource_path] = t.resource_path.get_file().get_basename()
	return _nomes[t.resource_path]


func atualiza() -> void:
	if jin == null:
		return
	var n := _nome(jin.texture)
	tema = Loot.current.tema() if Loot.current else 0
	var bota = null
	for k in PECAS:
		var s: Sprite2D = _no[k]
		var q = _dados[k].get(n, {}).get(str(jin.frame)) if _pronta(k) else null
		s.visible = q != null
		if q != null:
			s.texture = _tex[k]
			s.region_rect = Rect2(q[0], q[1], q[2], q[3])
			s.offset = jin.offset + Vector2(q[4], q[5])
			_pinta(k, s)
			if k == "botas":
				bota = q
		_poe_aura(k, s, q)
	_tira_bota(bota)
	if _pontas:
		var pt = null
		if _no.cachecol.visible:
			if _pontas.tex == null:
				_pontas.tex = load("res://assets/jin/cachecol_fogo_volta.png")
			pt = _dados.pontas.get(n, {}).get(str(jin.frame))
		if pt != null:
			_copia(_pontas._mat)
		_pontas.anda(pt, get_process_delta_time())


# a bota antiga some do Jin onde a de cristal não cobre (marca no próprio atlas, lida pelo material dele)
func _tira_bota(q) -> void:
	var jm := jin.material as ShaderMaterial
	if jm == null:
		return
	if (jm.get_shader_parameter("bota_on") == true) != (q != null):
		jm.set_shader_parameter("bota_on", q != null)
	if q == null:
		return
	jm.set_shader_parameter("bota_tex", _tex.botas)
	jm.set_shader_parameter("bota", Vector4(q[0], q[1], q[4], q[5]))
	jm.set_shader_parameter("bota_wh", Vector2(q[2], q[3]))
	jm.set_shader_parameter("jin_off", jin.offset)
	jm.set_shader_parameter("jin_tam", jin.texture.get_size())


const COPIA := ["shade", "wet_y", "hill_on", "hill_tex", "hill_origin", "hill_size", "hill_feet", "hill_front"]
func _copia(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tema", tema if tema != TOM.cachecol + 1 else 0)
	var jm := jin.material as ShaderMaterial
	if jm:
		for p in COPIA:
			m.set_shader_parameter(p, jm.get_shader_parameter(p))


func _pinta(k: String, s: Sprite2D) -> void:
	if k == "cachecol":                                      # fogo e luz: o atlas só diz onde ele aparece neste quadro
		if not _mt.has("pano"):
			_mt.pano = Cachecol.pano(false)
			s.use_parent_material = false
			s.material = _mt.pano
		_copia(_mt.pano)
		if simples and get_parent() and get_parent().get_parent() is Duplicata:
			_mt.pano.set_shader_parameter("tema", 2)             # na duplicata de cristal, a chama é gelada
		else:
			Cachecol.tinge(_mt.pano, Cachecol.cores())
		var an: Array = _dados.anel[_nome(jin.texture)][str(jin.frame)]
		_mt.pano.set_shader_parameter("anel", Vector4(an[0], an[1], an[2], an[3]))
		_mt.pano.set_shader_parameter("canto", Vector4(s.region_rect.position.x, s.region_rect.position.y, s.offset.x - jin.offset.x, s.offset.y - jin.offset.y))
		_mt.pano.set_shader_parameter("tempo", _t)
		var ac := 1.0 + (0.0 if simples else Cachecol.calor * 0.9)
		s.self_modulate = Color(ac, ac, ac)
		_mt.pano.set_shader_parameter("vida", 1.0 if simples else Cachecol.vida_volta)
		_mt.pano.set_shader_parameter("volta", Cachecol.renascendo)
		return
	var muda: bool = tema > 0 and tema - 1 != TOM[k] and not (simples and get_parent() and get_parent().get_parent() is Duplicata)
	if s.use_parent_material == muda:
		s.use_parent_material = not muda
		if muda and not _mt.has(k):
			_mt[k] = ShaderMaterial.new()
			_mt[k].shader = load("res://scripts/jin_shade.gdshader")
		s.material = _mt[k] if muda else null
	if not muda:
		return
	_mt[k].set_shader_parameter("tema", tema)
	var jm := jin.material as ShaderMaterial
	if jm:
		for p in COPIA:
			_mt[k].set_shader_parameter(p, jm.get_shader_parameter(p))


func _poe_aura(k: String, s: Sprite2D, q) -> void:
	var a: Sprite2D = _aura[k]
	var jm := jin.material as ShaderMaterial
	a.visible = q != null and not simples and not (jm and jm.get_shader_parameter("hill_on") == true) and not (k == "cachecol" and Cachecol.vida_volta < 0.98)
	if not a.visible:
		return
	a.texture = s.texture if k != "cachecol" else null       # ele já é luz
	a.region_rect = s.region_rect.grow(BORDA)
	a.offset = s.offset - Vector2(BORDA, BORDA)
	var ts: Vector2 = s.texture.get_size()
	var r := s.region_rect
	a.material.set_shader_parameter("reg", Vector4(r.position.x / ts.x, r.position.y / ts.y, r.end.x / ts.x, r.end.y / ts.y))
	a.material.set_shader_parameter("lenda", _rar(k) == "l")
	a.material.set_shader_parameter("t", _t)
	a.material.set_shader_parameter("tom", _tom(k))
	var ps := []
	for i in range(6, q.size(), 2):
		ps.append(jin.to_global(s.offset + Vector2(q[i], q[i + 1])) - global_position)
	_pt[k] = ps if not ps.is_empty() else [jin.to_global(s.offset + r.size / 2.0) - global_position]


# o retrato do Jin na tela de atributos
func luz_em(c: CanvasItem, folha: String, quadro: int, pos: Vector2, esc: float) -> void:
	for k in PECAS:
		if not _pronta(k):
			continue
		var q = _dados[k].get(folha, {}).get(str(quadro))
		if q != null:
			var l := _rar(k) == "l"
			for i in range(6, q.size(), 2):
				var p := pos + Vector2(q[4] + q[i], q[5] + q[i + 1]) * esc
				var r := (34.0 if l else 26.0) * esc * (1.0 + 0.08 * sin(_t * (2.6 if l else 1.5)))
				c.draw_texture_rect(_cor(k), Rect2(p.x - r, p.y - r, r * 2, r * 2), false, Color(1, 1, 1, (0.24 if l else 0.17) + 0.04 * sin(_t * 2.6)))
