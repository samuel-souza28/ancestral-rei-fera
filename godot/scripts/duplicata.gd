class_name Duplicata
extends Node2D
# Núcleo de Cristal: com a vida do Jin em 50% ou menos, uma cópia dele talhada em cristal se forma ao lado, segue e luta
# (cada lasca vale o dobro da chama do Jin) até a vida voltar a 75%; aí se desfaz.
const LIGA := 0.50
const DESLIGA := 0.75
const FORCA := 2.0
const VISTA := 330.0             # procura monstros até esta distância do Jin
const ALCANCE := 190.0
const PAUSA := 0.80
const VEL := 250.0

var jin: Node2D
var vitals: Vitals
var monsters: Monsters
var viva := false
var forma := 0.0
var t := 0.0
var dir := 4
var _spr: Sprite2D
var _roupa: Roupa
var _mat: ShaderMaterial
var _alvo = null
var _cd := 0.0
var _lanca := -1.0
var _solta := false
var _fase := 0.0
var _anda := 0.0
var _corre := false
var _pt := 0.0
var _tiros: Array = []
var _ar: Node2D                  # as lascas voando
var _luz: Texture2D


func _ready() -> void:
	visible = false
	_luz = NightLights._radial(64, [[0.0, Color(0.85, 0.98, 1, 1)], [0.4, Color(0.35, 0.75, 1, 0.42)], [1.0, Color(0.2, 0.5, 1, 0)]])
	var so := Node2D.new()
	so.draw.connect(func():
		so.draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.34))
		so.draw_circle(Vector2.ZERO, 21.0, Color(0.02, 0.07, 0.12, 0.34), true, -1.0, true)
		so.draw_set_transform_matrix(Transform2D.IDENTITY)
		so.draw_texture_rect(_luz, Rect2(-46, -20, 92, 40), false, Color(1, 1, 1, 0.34)))
	add_child(so)
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.scale = Vector2(0.5, 0.5)
	_spr.offset = Vector2(-128, -246)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/cristal_jin.gdshader")
	_spr.material = _mat
	add_child(_spr)
	_roupa = Roupa.new()
	_roupa.simples = true
	_roupa.jin = _spr
	_spr.add_child(_roupa)
	_ar = Node2D.new()
	_ar.z_index = 3
	_ar.draw.connect(_desenha_tiros)
	get_parent().get_parent().add_child(_ar)


func _quer() -> bool:
	if Loot.current == null or not Loot.current.veste("nucleocristal") or jin.special or vitals.fighting_train:
		return false
	var r: float = vitals.v.hp / maxf(1.0, vitals.mx.hp)
	return r > 0.0 and r < (DESLIGA if viva else LIGA + 0.0001)


func _process(dt: float) -> void:
	if jin == null or vitals == null:
		return
	dt = minf(dt, 0.1)
	t = fmod(t + dt, 600.0)
	var q := _quer()
	if q and not viva:
		_nasce()
	elif not q and viva:
		_quebra()
	if not _tiros.is_empty():
		_voa(dt)
	if not viva:
		return
	forma = minf(1.0, forma + dt / 0.7)
	_cd -= dt
	if forma >= 1.0:
		_pensa(dt)
	_pinta(dt)


func _nasce() -> void:
	viva = true
	visible = true
	forma = 0.0
	_alvo = null
	_lanca = -1.0
	_cd = 0.4
	dir = jin.dir
	var d: Vector2 = FireMagic.FIRE_DIR[dir]
	global_position = jin.global_position + Vector2(-d.y * 58.0, d.x * 34.0)
	_cacos(9, 1.1)
	if monsters and monsters.gelo:
		monsters.gelo._som_junta(1.0)
	if monsters and monsters.floats:
		monsters.floats.lvl_float("Duplicata de Cristal", Color("#a8efff"), global_position.x, global_position.y, false)


func _quebra() -> void:
	viva = false
	visible = false
	_cacos(12, 1.3)
	if monsters and monsters.gelo:
		monsters.gelo._som_quebra(0.8)


func _cacos(n: int, k: float) -> void:
	if Vfx.current == null:
		return
	Vfx.current.spawn("geloAnel", global_position.x, global_position.y, 0, {"sc": 1.2, "layer": "ground", "alpha": 0.7})
	for i in n:
		Vfx.current.spawn("geloCaco", global_position.x + randf_range(-20, 20), global_position.y + randf_range(-3, 5), randf_range(0, 95), {"sc": randf_range(0.6, 1.0) * k, "layer": "sorted", "delay": 0.03 * i})


func _pensa(dt: float) -> void:
	var P := jin.global_position
	if global_position.distance_to(P) > 620.0:            # o Jin mudou de lugar de repente
		_nasce()
		return
	if _alvo != null and (_alvo.dead or _alvo.get("gone", false) or Vector2(_alvo.x - P.x, _alvo.y - P.y).length() > VISTA * 1.3):
		_alvo = null
	if _alvo == null and monsters:
		var bd := VISTA
		for m in monsters.list:
			if m.dead or m.get("recua", false) or (not monsters.is_night() and float(m.get("prov", 0.0)) <= 0.0 and m.st != "chase" and m.st != "attack"):
				continue                                   # não provoca quem está manso
			var d := Vector2(m.x - P.x, (m.y - P.y) * 1.2).length()
			if d < bd:
				bd = d
				_alvo = m
	_anda = 0.0
	if _lanca >= 0.0:
		_lanca += dt
		if not _solta and _lanca >= 0.26:
			_solta = true
			_atira()
		if _lanca >= 0.55:
			_lanca = -1.0
		return
	if _alvo != null:
		var v := Vector2(_alvo.x, _alvo.y) - global_position
		var r := ALCANCE + float(Monsters.MON_T[_alvo.t].r)
		if v.length() > r:
			_passo(v.normalized(), dt, true)
		else:
			_vira(v)
			if _cd <= 0.0:
				_cd = PAUSA
				_lanca = 0.0
				_solta = false
		return
	var d: Vector2 = FireMagic.FIRE_DIR[jin.dir]
	var alvo := P + Vector2(-d.y * 58.0 - d.x * 26.0, d.x * 34.0 - d.y * 26.0)
	var w := alvo - global_position
	if w.length() > (14.0 if _corre or _fase > 0.0 else 40.0):
		_passo(w.normalized(), dt, w.length() > 120.0 or jin.running)
	else:
		_fase = 0.0
		_corre = false


func _vira(v: Vector2) -> void:
	dir = posmod(int(round((v.angle() + PI / 2.0) / (PI / 4.0))), 8)


func _passo(u: Vector2, dt: float, corre: bool) -> void:
	var sp := (VEL if corre else 150.0) * dt
	var v := u
	for a in [0.0, 0.6, -0.6, 1.2, -1.2]:                 # contorna; se não der, o cristal passa por dentro
		var w := u.rotated(a)
		if jin.creature_free(global_position.x + w.x * 12.0, global_position.y + w.y * 12.0):
			v = w
			break
	global_position += v * sp
	_vira(v)
	_corre = corre
	_anda = sp
	_fase = fmod(_fase + sp / (float(GameData.RUN_ST[dir]) if corre else jin.VSTRIDE), 1.0)
	if _fase <= 0.0:
		_fase = 0.0001


func _pinta(dt: float) -> void:
	_pt += dt
	var tx: Texture2D
	var c := 4
	var l := 8
	var f := 0
	if _lanca >= 0.0:
		tx = jin._cast_idle
		f = dir * 4 + jin._cast_frame(_lanca * 1.12)
	elif _anda > 0.0:
		var n: int = GameData.RUN_N[dir] if _corre else GameData.WALK_N[dir]
		tx = jin._run[dir] if _corre else jin._walk[dir]
		l = int(ceil(n / 4.0))
		f = int(floor(_fase * n)) % n
	else:
		tx = jin._idle_first
		c = 8
		l = 1
		f = dir
	if _spr.texture != tx or _spr.hframes != c or _spr.vframes != l:
		_spr.frame = 0
		_spr.texture = tx
		_spr.hframes = c
		_spr.vframes = l
	_spr.frame = f
	_mat.set_shader_parameter("grade", Vector2(c, l))
	_mat.set_shader_parameter("t", t)
	_mat.set_shader_parameter("forma", forma)
	_roupa.visible = forma >= 1.0
	_roupa.atualiza()


# ---------- lascas ----------
func _atira() -> void:
	if _alvo == null or _alvo.dead:
		return
	var d: Vector2 = FireMagic.FIRE_DIR[dir]
	var tp: Array = FireMagic.FIRE_TIPS["castIdle"][dir]
	var p := global_position + Vector2((tp[0] - 128.0) * 0.5, d.y * 4.0)
	_tiros.append({"x": p.x, "y": p.y, "z": (246.0 - tp[1]) * 0.5, "m": _alvo, "t": 0.0, "a": d.angle(), "r": []})
	if monsters.gelo:
		monsters.gelo._som_solta(0.8)


func _voa(dt: float) -> void:
	for i in range(_tiros.size() - 1, -1, -1):
		var b: Dictionary = _tiros[i]
		b.t += dt
		var m: Dictionary = b.m
		if m.dead or m.get("gone", false) or b.t > 1.8:
			if Vfx.current:
				Vfx.current.spawn("geloCaco", b.x, b.y, b.z, {"sc": 0.7, "layer": "sorted"})
			_tiros.remove_at(i)
			continue
		var q := Vector2(m.x - b.x, m.y - b.y)
		var z := float(m.z) + float(m.markZ) * 0.55
		var sp := 430.0 * dt
		b.a = lerp_angle(b.a, q.angle(), minf(1.0, dt * 11.0))
		b.r.push_front(Vector2(b.x, b.y - b.z))
		if b.r.size() > 7:
			b.r.pop_back()
		if q.length() <= float(Monsters.MON_T[m.t].r) * 0.7 + sp:
			var u := q.normalized()
			monsters.damage(m, FORCA * (2.0 if jin.feral and jin.feral.feral else 1.0), u.x, u.y, 130.0, "cristal")
			if Vfx.current:
				Vfx.current.spawn("geloCaco", b.x, b.y, b.z, {"sc": 1.0, "layer": "sorted"})
			if monsters.gelo:
				monsters.gelo._som_quebra(0.5)
			_tiros.remove_at(i)
			continue
		var v := Vector2.from_angle(b.a) * sp
		b.x += v.x
		b.y += v.y
		b.z = move_toward(b.z, z, dt * 120.0)
	_ar.queue_redraw()


func _desenha_tiros() -> void:
	for b in _tiros:
		var p := Vector2(b.x, b.y - b.z)
		for i in b.r.size():
			var k: float = 1.0 - (i + 1.0) / 8.0
			_ar.draw_texture_rect(_luz, Rect2(b.r[i] - Vector2(9, 9) * k, Vector2(18, 18) * k), false, Color(1, 1, 1, 0.42 * k))
		_ar.draw_texture_rect(_luz, Rect2(p - Vector2(20, 20), Vector2(40, 40)), false, Color(1, 1, 1, 0.6))
		Leao.cristal(_ar, p, 14.0, 5.0, b.a + PI / 2.0, 1.0, b.t * 3.0)


func luzes() -> Array:
	return [[global_position - Vector2(0, 45), 95.0, 0.55 * forma]] if viva else []


func night_lights_draw(nl: NightLights, night: float, _clk: float) -> void:
	if viva:
		var P := global_position
		nl.add_light(_luz, Rect2(P.x - 70, P.y - 118, 140, 140), 0.34 * night * forma)
	for b in _tiros:
		nl.add_light(_luz, Rect2(b.x - 34, b.y - b.z - 34, 68, 68), 0.7 * night)
