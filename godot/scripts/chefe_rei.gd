extends Node
# Rei Cogumelo: o chefe do 3o andar das Cavernas de Âmbar (arte do Samuel, tools/arte_rei_cogumelo.py; o corpo se mexe em rei_cogumelo.gdshader).
# Fica enraizado no meio da sala, sem rosto e sem braços. Dorme até o Jin chegar perto.
# Estados: acorda, espera, chuva (esporos em arco), raizes (brotam do chão atrás do Jin), cerca (raízes em volta dele), invoca (cogumelos brotam), onda (anel de esporos), cansado, morto.

# ============================================================ NÚMEROS PARA AJUSTAR
const NOME := "Rei Cogumelo"
const VOLTA := 1800.0                  # segundos até ele voltar depois de vencido
const ACORDA_R := 470.0

const DANO_CHUVA := 980.0
const DANO_PO := 430.0                 # ficar dentro da nuvem
const DANO_RAIZ := 1080.0
const DANO_CERCA := 1180.0
const DANO_ONDA := 1020.0

const PAUSA := [1.5, 0.8]              # respiro entre um golpe e outro [1a fase, 2a fase]
const RECARGA := {"chuva": [5.0, 3.6], "raizes": [4.0, 2.8], "invoca": [17.0, 13.0], "onda": [14.0, 8.0], "cerca": [3.6, 2.6]}
const ESPOROS := [9, 15]
const LINHAS := [1, 3]                 # linhas de raízes por golpe
const CRIAS := [2, 3]                  # quantos monstros por invocação
const CRIAS_MAX := 4                   # vivos ao mesmo tempo
const QUEM := ["cg_esqueleto", "cg_esqueleto", "cg_geleia", "cg_lanterna", "cg_espinhento", "cg_bruto"]
const CHUVA_R := 62.0
const RAIZ_R := 46.0
const CERCA_R := 235.0
const ONDA_VEL := [250.0, 310.0]
const ONDA_MAX := 700.0
const ONDA_VAO := 0.62                 # abertura do anel por onde dá para passar (radianos); pular também serve
const CANSADO_DURA := 2.6
const SENTE := {"cansado": 1.7, "invoca": 1.2}
# ============================================================

const SAVE := "user://chefe_rei.json"
var andar := "gruta3"
const E := 0.50
const PASTA := "res://assets/boss/rei/"

var gelo: Gelo
var mon: Monsters
var m = null
var luta := false
var t := 0.0
var cam := Vector2.ZERO
var _venceu := 0.0
var _D: Dictionary
var _corpo: Node2D
var _malha: MeshInstance2D
var _mat: ShaderMaterial
var _somb: Sprite2D
var _acordando := -1.0
var _longe := 0.0
var _vida := 0.0
var _estufa := 0.0
var _vel := 0.0                        # o chapéu tem mola: passa do ponto e volta
var _quer := 0.0
var _carga := 0.0
var _treme := 0.0
var _corre := 0.0
var _mostra := 1.0
var _rec := {}
var _nos: Array = []
var _voa: Array = []                   # esporos no ar
var _nuvens: Array = []
var _rz: Array = []                    # raízes: {t, p, dono, g, ...}
var _aneis: Array = []
var _brotos: Array = []
var _fonte: Font
var _barra: Control
const VISTAS := ["frente", "lado", "dcostas", "costas"]
const DE_DIR := [[3, false], [2, false], [1, false], [1, false], [0, false], [1, true], [1, true], [2, true]]      # N NE L SE S SO O NO
var _txv: Array = []
var _vista := [0, false]
var _prox := [0, false]
var _vt := 1.0                         # 0 a 1: virando
var _inclina := 0.0
var _txn: Array = []


func _ready() -> void:
	mon = gelo.mon
	_D = JSON.parse_string(FileAccess.get_file_as_string("res://data/chefe_rei.json"))
	if FileAccess.file_exists(SAVE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if j is Dictionary:
			_venceu = float(j.get("t", 0.0))
	_fonte = load("res://assets/menu/gaia.woff2")
	var tela := CanvasLayer.new()
	tela.layer = 10
	add_child(tela)
	_barra = Control.new()
	_barra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.visible = false
	_barra.draw.connect(_desenha_barra)
	tela.add_child(_barra)
	for k in RECARGA:
		_rec[k] = 0.0


func _toca(n: String, db := -6.0, tom := 1.0) -> void:
	var au := GameAudio.current
	if au and au.sfx_level > 0.0:
		au._play_stream(load("res://assets/sfx/%s.ogg" % n), db, tom)


func _som(d: float, v: float, f0: float, f1: float, q := 1.0, tipo := "lowpass") -> void:
	if GameAudio.current:
		GameAudio.current.hit(d, v, f0, f1, q, tipo)


func _P() -> Vector2:
	return mon.player.global_position


func _g():
	return mon.main.torre.interior.gruta if mon.main.torre else null


func _aqui() -> bool:
	return gelo.sala == andar and _g() != null and _g().s == andar


func centro() -> Vector2:
	var g = _g()
	if g == null or not g.d.has("chefe"):
		return Vector2(-9e6, -9e6)
	return g.o() + Vector2(g.d.chefe[0], g.d.chefe[1])


func lugar() -> Vector2:
	return centro() + Vector2(0, -36)


func fase() -> int:
	return 1 if m != null and m.hp < m.hpMax * 0.5 else 0


func _pronto() -> bool:                # ainda não voltou desde a última derrota?
	return Time.get_unix_time_from_system() - _venceu > VOLTA


func some() -> void:
	m = null
	luta = false
	_acordando = -1.0
	_longe = 0.0
	_vida = 0.0
	_quer = 0.0
	_estufa = 0.0
	_carga = 0.0
	_treme = 0.0
	if _barra:
		_barra.visible = false
	for n in _nos:
		if is_instance_valid(n):
			n.queue_free()
	for l in [_nos, _voa, _nuvens, _rz, _aneis, _brotos]:
		l.clear()
	if is_instance_valid(_corpo):
		_corpo.queue_free()
	_corpo = null
	_txn.clear()
	_txv.clear()
	_gj.clear()
	_tfl = null
	_trz = null


# ============================================================ o corpo
func _monta() -> void:
	_corpo = Node2D.new()
	_corpo.position = lugar()
	_somb = Sprite2D.new()
	_somb.texture = NightLights._radial(64, [[0.0, Color(0.01, 0.02, 0.03, 0.78)], [0.6, Color(0.01, 0.02, 0.03, 0.50)], [1.0, Color(0.01, 0.02, 0.03, 0)]])
	_somb.scale = Vector2(560, 190) / 64.0
	_somb.position = Vector2(0, -8)
	_somb.z_index = -10
	_corpo.add_child(_somb)
	_malha = MeshInstance2D.new()
	_malha.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var NX := 26
	var NY := 30
	var w := float(_D.w)
	var h := float(_D.h)
	var ve := PackedVector2Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in NY + 1:
		for i in NX + 1:
			var q := Vector2(float(i) / NX, float(j) / NY)
			uv.append(q)
			ve.append(Vector2((q.x - 0.5) * w, q.y * h - float(_D.pe)) * E)
	for j in NY:
		for i in NX:
			var a := j * (NX + 1) + i
			ix.append_array([a, a + 1, a + NX + 1, a + 1, a + NX + 2, a + NX + 1])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = ve
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	_malha.mesh = me
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/rei_cogumelo.gdshader")
	_vista = [0, false]
	_prox = [0, false]
	_vt = 1.0
	for n in VISTAS:
		_txv.append([load(PASTA + "rei_%s.webp" % n), load(PASTA + "veios_%s.png" % n)])
	_poe_vista("tex1", "veios", "vira1", _vista)
	_mat.set_shader_parameter("tam", Vector2(w, h))
	_mat.set_shader_parameter("pe", float(_D.pe))
	_mat.set_shader_parameter("escala", E)
	_malha.material = _mat
	_corpo.add_child(_malha)
	mon.ysort.add_child(_corpo)


func _poe_vista(a: String, b: String, c: String, v: Array) -> void:
	_mat.set_shader_parameter(a, _txv[v[0]][0])
	_mat.set_shader_parameter(b, _txv[v[0]][1])
	_mat.set_shader_parameter(c, 1.0 if v[1] else 0.0)


# volta-se para o Jin: torce o corpo e uma vista se transforma na outra, das raízes para o chapéu
func _encara() -> void:
	if _vt < 1.0:
		return
	var v := _P() - lugar()
	v.y *= 1.3
	var q: Array = DE_DIR[Monsters.dir8(v.x, v.y)]
	if q == _vista:
		return
	_prox = q
	_vt = 0.0
	_poe_vista("tex2", "veios2", "vira2", _prox)


# ============================================================ a cada quadro
func quadro(dt: float, live: bool) -> void:
	t += dt
	if not _aqui():
		cam = Vector2.ZERO
		return
	_anda_efeitos(dt, live)
	if _corpo == null and _pronto() and _P().distance_to(centro()) < 1900.0:
		_monta()
	if _corpo == null:
		cam = cam.lerp(Vector2.ZERO, 1.0 - exp(-dt * 3.5))
		return
	var c := lugar()
	var p := _P()
	var quer := Vector2.ZERO
	if _acordando >= 0.0 or (m != null and m.st == "acorda"):
		quer = (c + Vector2(0, -150) - p).limit_length(520.0)
	elif m != null and not m.dead:
		quer = ((c + Vector2(0, -150) - p) * 0.52).limit_length(235.0)
	elif m != null and m.deadT < 4.2:                 # a queda dele aparece inteira
		quer = (c + Vector2(0, -150) - p).limit_length(420.0)
	cam = cam.lerp(quer, 1.0 - exp(-dt * 3.2))
	_empurra(dt)
	if m == null:
		_dorme(dt, live, c, p)
		return
	_longe = _longe + dt if p.distance_to(centro()) > 1350.0 else 0.0
	if _longe > 3.0 and not m.dead:       # o Jin fugiu: ele volta a dormir, com a vida cheia
		_solta_crias()
		mon._free_node(m)
		m.gone = true
		mon.list.erase(m)
		some()
		return
	if luta:
		_barra.visible = mon.main.hud_node.visible
		_barra.queue_redraw()


func _dorme(dt: float, live: bool, c: Vector2, p: Vector2) -> void:
	if _acordando < 0.0:
		if live and not gelo.pausa and Vector2(p.x - c.x, (p.y - c.y) * 1.2).length() < ACORDA_R:
			_acordando = 0.0
			for o in mon.list:
				o.recua = true
			_toca("tatu_estrondo", -4.0, 0.7)
		return
	_acordando += dt
	_treme = 0.7 * smoothstep(0.0, 0.8, _acordando)
	_vida = 0.35 * smoothstep(0.2, 1.0, _acordando)
	mon.player.shake = maxf(mon.player.shake, 0.10)
	if _acordando > 1.1:
		_nasce(c)


func _nasce(c: Vector2) -> void:
	_acordando = -1.0
	m = mon.spawn("chefecogumelo", c.x, c.y)
	if m == null or m.is_empty():
		m = null
		return
	m.born = 1.0
	m.cd = 1.0
	m.ult = ""
	m.fase = 0
	m.fx = 0.0
	m.fy = 1.0
	_faz("acorda")
	_mostra = 1.0
	luta = true
	for k in _rec:
		_rec[k] = 0.0
	_rec.invoca = 9.0
	_rec.onda = 12.0
	for k in ["spr", "halo", "shadow", "bar", "aura0", "aura1"]:
		if m.has(k):
			m[k].visible = false


func _faz(st: String) -> void:
	m.st = st
	m.at = 0.0
	m.fez = 0


func _volta(pausa := -1.0) -> void:
	_faz("espera")
	m.cd = (PAUSA[fase()] if pausa < 0.0 else pausa) * randf_range(0.8, 1.2)
	_quer = 0.0


# ============================================================ a máquina de estados
func passo(dt: float, live: bool) -> void:
	var a: float = m.at
	var q := Vector2(m.x, m.y)
	m.hurtT = maxf(0.0, m.hurtT - dt)
	m.kvx = 0.0
	m.kvy = 0.0
	if m.dead:
		m.deadT += dt
		_morrendo(dt)
		return
	m.barUntil = 0.0
	for k in _rec:
		_rec[k] -= dt
	if fase() == 1 and int(m.fase) == 0 and m.st in ["espera", "cansado"]:
		m.fase = 1
		_rec.onda = 0.0
		_rec.invoca = minf(_rec.invoca, 4.0)
		_faz("furia")
		mon.main.hud_node.toast("Os veios do Rei Cogumelo se acenderam!", true)
		return
	match str(m.st):
		"acorda":
			_vida = 0.35 + 0.65 * smoothstep(0.0, 1.4, a)
			_quer = -0.7 if a < 1.0 else (1.0 if a < 1.7 else 0.0)
			_treme = 0.7 * (1.0 - smoothstep(0.9, 1.6, a))
			if m.fez == 0 and a > 1.0:
				m.fez = 1
				_rugido(1.0)
			if a > 2.6:
				_volta(0.8)
		"furia":
			_quer = -1.0 if a < 0.7 else (1.15 if a < 1.5 else 0.0)
			if m.fez == 0 and a > 0.7:
				m.fez = 1
				_rugido(1.3)
			if a > 1.9:
				_volta(0.2)
		"espera":
			_encara()
			m.cd -= dt
			if live and m.cd <= 0.0 and _vt >= 1.0:
				_escolhe(q)
		"chuva": _chuva(a, q)
		"raizes": _raizes(a, q)
		"cerca": _cerca(a, q)
		"invoca": _invoca(a, q)
		"onda": _onda(a, q)
		"cansado":
			_quer = -0.55 + 0.10 * sin(t * 5.0)
			if a > CANSADO_DURA:
				_volta(0.4)


func _rugido(f: float) -> void:
	_toca("sal_rugido", -2.0, 0.55)
	_som(1.5, 0.22, 150.0, 45.0)
	mon.player.shake = maxf(mon.player.shake, 0.4 * f)
	var c := lugar() + Vector2(0, -230)
	for k in 14:
		var an := TAU * k / 14.0
		_fiapo(c + Vector2(cos(an) * 150.0, sin(an) * 34.0), Vector2(cos(an) * 190.0, sin(an) * 90.0 + 60.0), randf_range(0.7, 1.1), 1.3)
	_graos(c, 46, 190.0, 1.0)


func _escolhe(q: Vector2) -> void:
	var p := _P()
	var d := Vector2(p.x - q.x, (p.y - q.y) * 1.4).length()
	var op: Array = []
	if d < 215.0 and _rec.cerca <= 0.0:
		op.append_array(["cerca", "cerca", "cerca"])
	if _rec.invoca <= 0.0 and _crias().size() < CRIAS_MAX - 1:
		op.append_array(["invoca", "invoca", "invoca"])
	if _rec.onda <= 0.0:
		op.append_array(["onda"] if fase() == 0 else ["onda", "onda", "onda"])
	if _rec.chuva <= 0.0:
		op.append_array(["chuva", "chuva"])
	if _rec.raizes <= 0.0:
		op.append_array(["raizes", "raizes"])
	if op.is_empty():
		return
	var s: String = op.pick_random()
	if s == m.ult:
		s = op.pick_random()
	m.ult = s
	_rec[s] = RECARGA[s][fase()]
	_faz(s)


# ---------- 1. Chuva de Esporos: o chapéu encolhe, estufa e lança ----------
func _chuva(a: float, q: Vector2) -> void:
	var av := 0.95 if fase() == 0 else 0.7
	if a < av:
		_quer = -1.0 * smoothstep(0.0, av * 0.8, a)
		_treme = maxf(_treme, 0.35 * a / av)
		if m.fez == 0:
			m.fez = 1
			_som(av, 0.12, 90.0, 260.0)
		return
	_quer = 1.1 if a < av + 0.55 else 0.0
	var n: int = ESPOROS[fase()]
	if m.fez == 1:
		m.fez = 2
		m.solta = 0
		_toca("sal_bafo", -3.0, 0.7)
		mon.player.shake = maxf(mon.player.shake, 0.25)
		_graos(q + Vector2(0, -250), 26, 160.0, 1.0)
	while int(m.solta) < n and a > av + 0.035 * int(m.solta):
		var k := int(m.solta)
		m.solta = k + 1
		var p := _P()
		var al: Vector2 = p + mon.player.get("velocity") * 0.35 if k == 0 and mon.player.get("velocity") is Vector2 else p
		if k > 0:
			var an := TAU * (k * 0.381966) + randf() * 0.4
			al = p + Vector2(cos(an), sin(an) * 0.75) * (70.0 + 265.0 * sqrt(float(k) / n))
		if _g().parede(al.x, al.y):
			al = q.lerp(al, 0.6)
		_lanca(q + Vector2(randf_range(-120, 120), 0), 250.0 + randf_range(-20, 25), al)
	if a > av + 1.0:
		if fase() == 0 or randf() < 0.5:
			_faz("cansado")
		else:
			_volta()


func _peca(k: int) -> Sprite2D:
	_arte()
	var s := Sprite2D.new()
	s.texture = _tfl
	s.region_enabled = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_casa(s, k)
	return s


func _casa(s: Sprite2D, k: int) -> void:
	var w := float(_gj.flutua[0])
	var h := float(_gj.flutua[1])
	s.region_rect = Rect2((k % 5) * w, (k / 5) * h, w, h)


# um em cada três é um mini cogumelo, que sobe, abre o chapéu e desce como um paraquedas; os outros são esporos que caem em arco
func _lanca(de: Vector2, z: float, ate: Vector2) -> void:
	_n_lanca += 1
	var cog := _n_lanca % 3 == 0
	var no := Node2D.new()
	var so := Sprite2D.new()
	so.texture = _somb.texture if is_instance_valid(_somb) else mon.main.torre._floco
	so.scale = Vector2(0.6, 0.26)
	so.z_index = -9
	no.add_child(so)
	var k := 5 if cog else 10 + randi() % 5
	var s := _peca(k)
	no.add_child(s)
	no.position = de
	mon.ysort.add_child(no)
	_nos.append(no)
	var dura := randf_range(1.75, 2.15) if cog else randf_range(0.95, 1.25)
	_marca(ate, CHUVA_R, dura)
	_voa.append({"no": no, "spr": s, "cog": cog, "f": randf() * TAU, "de": de, "z": z, "ate": ate, "t": 0.0, "dura": dura, "e": randf_range(0.46, 0.60), "gira": randf_range(-6, 6), "rasto": 0.0})


# ---------- 2. Raízes: correm por baixo da terra até o Jin ----------
func _raizes(a: float, q: Vector2) -> void:
	var av := 0.55
	_treme = maxf(_treme, 0.5 * (1.0 - smoothstep(av, av + 0.5, a)))
	_quer = -0.45 if a < av else 0.25
	if m.fez == 0 and a > av:
		m.fez = 1
		_toca("tatu_estrondo", -6.0, 1.2)
		var li: int = LINHAS[fase()]
		var p := _P()
		var an := Vector2(p.x - q.x, (p.y - q.y) * 1.25).angle()
		var al := maxf(300.0, q.distance_to(p) + 130.0)
		for l in li:
			var u := Vector2.from_angle(an + (l - (li - 1) / 2.0) * 0.42) * Vector2(1, 0.8)
			var k := 0
			var r := 170.0
			while r < minf(al, 760.0):
				var w := q + u * r + u.orthogonal() * sin(k * 1.3 + l) * 13.0
				if _g().parede(w.x, w.y):
					break
				_raiz(w, 0.50 + 0.10 * k, DANO_RAIZ, randf_range(0.36, 0.42))
				r += 86.0
				k += 1
	if a > av + 1.25:
		_volta()


# ---------- quem gruda nele leva raízes em volta do tronco ----------
func _cerca(a: float, q: Vector2) -> void:
	var av := 0.75 if fase() == 0 else 0.6
	_quer = -0.8 if a < av else 0.5
	if m.fez == 0:
		m.fez = 1
		_marca(q + Vector2(0, 4), CERCA_R, av)
		_som(av, 0.14, 60.0, 170.0)
	elif m.fez == 1 and a > av:
		m.fez = 2
		_toca("tatu_estrondo", -3.0, 0.95)
		mon.player.shake = maxf(mon.player.shake, 0.35)
		for k in 11:
			var an := TAU * k / 11.0
			var w := q + Vector2(cos(an) * 182.0, sin(an) * 112.0 + 6.0)
			if not _g().parede(w.x, w.y):
				_raiz(w, 0.05, 0.0, randf_range(0.34, 0.40))
	elif m.fez == 2 and a > av + 0.05 + BATE:
		m.fez = 3
		if Vector2(_P().x - q.x, (_P().y - q.y - 4.0) * 1.45).length() < CERCA_R:
			mon.hit_player(m, DANO_CERCA)
	if a > av + 1.35:
		_volta()


# uma moita de raízes: a rachadura acende (aviso), as pontas furam a terra, armam, golpeiam e se recolhem. As folhas são do Samuel
var _gj := {}
var _tfl: Texture2D
var _trz: Texture2D
var _n_lanca := 0
func _arte() -> void:
	if _gj.is_empty():
		_gj = JSON.parse_string(FileAccess.get_file_as_string("res://data/chefe_rei_golpes.json"))
		_tfl = load(PASTA + "flutua.webp")
		_trz = load(PASTA + "raizes.webp")


# [até quando, momento] a partir da hora em que rompe o chão: 0 a 7 nasce e arma, 8 desce, 9 crava; depois recolhe com os mesmos quadros ao contrário
const RITMO := [[0.045, 1], [0.09, 2], [0.135, 3], [0.18, 4], [0.225, 5], [0.27, 6], [0.38, 7], [0.42, 8], [0.72, 9], [0.79, 7], [0.86, 6], [0.92, 5], [0.98, 4], [1.04, 3], [1.10, 2], [1.17, 1], [1.45, 0]]
const BATE := 0.42
func _raiz(p: Vector2, espera: float, dano: float, g: float, so_racha := false) -> void:
	_arte()
	var s := Sprite2D.new()
	s.texture = _trz
	s.region_enabled = true
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.position = p
	s.modulate.a = 0.0
	mon.ysort.add_child(s)
	_nos.append(s)
	_rz.append({"p": p, "t": -maxf(0.05, espera), "e0": maxf(0.05, espera), "dano": dano, "g": g, "s": s, "foi": false, "saiu": false, "f": randf() * TAU, "vira": _P().x > p.x if dano > 0.0 else p.x > lugar().x, "so": so_racha})


# ---------- 3. Invocação: cogumelos brotam do chão e saem andando ----------
func _crias() -> Array:
	return mon.list.filter(func(o): return o.get("cria", false) and not o.dead)


func _solta_crias() -> void:
	for o in mon.list:
		if o.get("cria", false):
			o.recua = true


func _invoca(a: float, q: Vector2) -> void:
	_treme = maxf(_treme, 0.8 * (1.0 - smoothstep(1.1, 1.7, a)))
	_quer = -0.6 + 0.35 * sin(a * 14.0) if a < 1.1 else (0.9 if a < 1.6 else 0.0)
	if m.fez == 0:
		m.fez = 1
		_toca("sal_rugido", -7.0, 0.8)
		m.onde = []
		var n: int = mini(CRIAS[fase()], CRIAS_MAX - _crias().size())
		var g0 := randf() * TAU
		for k in n:
			for tenta in 12:
				var an := g0 + TAU * k / n + tenta * 0.5
				var w := q + Vector2(cos(an) * randf_range(290, 390), sin(an) * randf_range(190, 270) + 20.0)
				if gelo.livre(w.x, w.y) and w.distance_to(_P()) > 95.0 and m.onde.all(func(x): return x.distance_to(w) > 120.0):
					m.onde.append(w)
					_marca(w, 54.0, 1.15)
					break
	elif m.fez == 1 and a > 1.15:
		m.fez = 2
		_som(0.8, 0.2, 220.0, 60.0)
		mon.player.shake = maxf(mon.player.shake, 0.2)
		var quem := QUEM.duplicate()
		quem.shuffle()
		for w in m.onde:
			var o: Dictionary = gelo._poe(quem.pop_back(), w)
			if o.is_empty():
				continue
			o.cria = true
			o.brota = 0.0
			o.born = 1.0
			var v: Vector2 = _P() - w
			o.fx = v.x
			o.fy = v.y
			o.prov = 60.0                          # já nasce atrás do Jin
			_raiz(w + Vector2(0, -4), 0.05, 0.0, 0.40, true)
			_graos(w + Vector2(0, -20), 16, 60.0, 0.8)
	if a > 2.1:
		_faz("cansado")


# ---------- 4. Onda de Esporos: um anel que se abre; passe pela falha ou pule ----------
func _onda(a: float, q: Vector2) -> void:
	var av := 1.0 if fase() == 0 else 0.75
	if a < av:
		_quer = -1.1 * smoothstep(0.0, av, a)
		_treme = maxf(_treme, 0.6 * a / av)
		if m.fez == 0:
			m.fez = 1
			_som(av, 0.16, 70.0, 330.0)
		return
	_quer = 1.25 if a < av + 0.5 else 0.0
	var n := 1 if fase() == 0 else 2
	if int(m.fez) <= n and a > av + 0.75 * (int(m.fez) - 1):
		m.fez = int(m.fez) + 1
		_toca("sal_cauda", -3.0, 0.8)
		mon.player.shake = maxf(mon.player.shake, 0.35)
		var p := _P()
		var an := Vector2(p.x - q.x, (p.y - q.y) * 1.4).angle()
		_solta_anel(q, an + [-1, 1].pick_random() * randf_range(0.7, 1.4))
	if a > av + 0.75 * n + 0.6:
		_faz("cansado")


func _solta_anel(q: Vector2, vao: float) -> void:
	var bo: Array = []
	var N := 44
	for k in N:
		var an := TAU * k / N
		if absf(angle_difference(an, vao)) < ONDA_VAO * 0.5 + 0.06:
			continue
		var s := _nevoa(k)
		s.modulate = Color(0.50, 0.95, 0.72, 0.0)
		mon.ysort.add_child(s)
		_nos.append(s)
		bo.append({"s": s, "an": an + randf_range(-0.03, 0.03), "f": randf() * TAU, "e": randf_range(0.34, 0.50), "gi": randf_range(-2.2, 2.2)})
	_aneis.append({"p": q, "r": 120.0, "vao": vao, "bo": bo, "foi": false})


# ============================================================ golpes nele
func dano(d: float) -> float:
	if m == null or m.st == "acorda":
		return 0.0
	return d * float(SENTE.get(str(m.st), 1.0))


func apanhou() -> void:
	m.hurtT = 0.10
	_vel += randf_range(-1.4, -0.7)           # o chapéu sente a pancada


func morre() -> void:
	_venceu = Time.get_unix_time_from_system()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"t": _venceu}))
	m.fez = 0
	m.deadT = 0.0
	_solta_crias()
	for e in _voa:
		_tira_no(e.no)
	_voa.clear()
	for e in _aneis:
		for b in e.bo:
			_tira_no(b.s)
	_aneis.clear()
	for r in _rz:
		if r.t < 0.0:
			_tira_no(r.s)
	_rz = _rz.filter(func(r): return r.t >= 0.0)
	_toca("sal_rugido", -1.0, 0.5)
	load("res://scripts/nucleos.gd").cai("cogumelo", mon, Vector2(m.x, m.y))
	if Loot.current:
		var nv: int = Loot.current._nivel()
		Loot.current.derrama(m.x, m.y + 60.0, (2500 + 36 * nv) * int(Levels.forca(nv)), 32)
		for i in 9:
			Loot.current.drop({"t": m.t, "x": m.x - 190.0 + 47.0 * i, "y": m.y + 84.0 + 12.0 * (i % 2)}, Loot.KEYS[randi() % Loot.KEYS.size()])
		var g = Loot.current.drop({"t": m.t, "x": m.x, "y": m.y + 124.0}, Loot.KEYS[randi() % Loot.KEYS.size()])
		if g:
			g.q = "l"


# os veios se apagam das pontas para o pé, o chapéu murcha e ele se desfaz em esporos
func _morrendo(dt: float) -> void:
	var a: float = m.deadT
	_treme = 0.9 * (1.0 - smoothstep(0.4, 1.4, a))
	_quer = -0.4 * (1.0 - smoothstep(1.0, 2.0, a))
	if m.fez == 0 and a > 1.5:
		m.fez = 1
		_toca("tatu_estrondo", -2.0, 0.7)
		mon.player.shake = maxf(mon.player.shake, 0.5)
	if a > 2.2 and a < 4.2 and randf() < dt * 26.0:
		var u := (a - 2.2) / 2.0
		_graos(lugar() + Vector2(randf_range(-150, 150), -230.0 * (1.0 - u) + randf_range(-20, 20)), 5, 60.0, 1.2)
	if a > 4.8:
		m.fade = 0.0
		mon.main.hud_node.toast("%s foi vencido!" % NOME, true)
		if _g() != null:
			_g().abre_descida("gruta3")
		some()
	else:
		m.fade = 1.0


# o Jin não atravessa as raízes
func _empurra(dt: float) -> void:
	if m != null and m.dead and m.deadT > 2.0 or mon.player.special:
		return
	var p := _P()
	var c := lugar()
	var o := Vector2((p.x - c.x) / 150.0, (p.y - c.y - 4.0) / 58.0)
	if o.length() >= 1.0:
		return
	var u := (Vector2(o.x, o.y * 1.6) if o.length() > 0.05 else Vector2(0, 1)).normalized() * 330.0 * dt
	for w in [u, Vector2(signf(u.x + 0.01) * u.length(), 0), Vector2(0, u.length())]:
		if gelo.livre(p.x + w.x, p.y + w.y):
			mon.player.global_position = p + w
			return


# ============================================================ desenho
func desenha(dt: float) -> void:
	if not is_instance_valid(_corpo):
		return
	_vel += (_quer - _estufa) * 95.0 * dt - _vel * 8.5 * dt       # mola: estufa, passa do ponto e assenta
	_estufa = clampf(_estufa + _vel * dt, -1.35, 1.5)
	_treme = maxf(0.0, _treme - dt * 1.2)
	if _vt < 1.0:
		_vt = minf(1.0, _vt + dt / 0.55)
		if _vt >= 1.0:
			_vista = _prox
			_poe_vista("tex1", "veios", "vira1", _vista)
	_mat.set_shader_parameter("mistura", smoothstep(0.0, 1.0, _vt) if _vt < 1.0 else 0.0)
	_mat.set_shader_parameter("gira", sin(_vt * PI) * (-1.0 if _prox[1] else 1.0))
	var ql := 0.0                                                 # no golpe das raízes o tronco se joga para o lado do Jin
	if m != null and not m.dead and m.st == "raizes":
		ql = clampf((_P().x - m.x) / 220.0, -1.0, 1.0) * (-0.5 if m.at < 0.5 else 1.0 - smoothstep(1.0, 1.7, m.at))
	_inclina = lerpf(_inclina, ql, 1.0 - exp(-dt * 9.0))
	_mat.set_shader_parameter("inclina", _inclina)
	var f := 1.0 if m != null and int(m.get("fase", 0)) == 1 else 0.0
	_carga = lerpf(_carga, 0.55 * f + 0.9 * maxf(0.0, -_quer) if m != null else 0.0, 1.0 - exp(-dt * 6.0))
	_corre = fmod(_corre + dt * (0.22 + 0.55 * _vida + 0.45 * f + 0.9 * _carga), 1000.0)
	_mat.set_shader_parameter("t", fmod(t, 1000.0))
	_mat.set_shader_parameter("vida", _vida)
	_mat.set_shader_parameter("estufa", _estufa)
	_mat.set_shader_parameter("treme", _treme)
	_mat.set_shader_parameter("carga", _carga)
	_mat.set_shader_parameter("corre", _corre)
	var a: float = m.deadT if m != null and m.dead else 0.0
	_mat.set_shader_parameter("murcha", smoothstep(0.9, 2.4, a))
	_mat.set_shader_parameter("apaga", smoothstep(0.3, 1.8, a) * (0.8 + 0.2 * sin(a * 23.0)))
	_mat.set_shader_parameter("fim", clampf((a - 2.2) / 2.2, 0.0, 1.0))
	_somb.modulate.a = 1.0 - smoothstep(2.6, 4.2, a)
	_mat.set_shader_parameter("pisca", Color(1.0, 0.92, 0.80, 0.30 if m != null and m.hurtT > 0.0 and not m.dead else 0.0))
	if m != null:
		m.node.position = Vector2(m.x, m.y)
	var p := _P()
	var c := lugar()
	var tapa := p.y < c.y and absf(p.x - c.x) < 185.0 and p.y > c.y - 330.0      # atrás dele o Jin continua à vista
	_malha.self_modulate.a = lerpf(_malha.self_modulate.a, 0.45 if tapa else 1.0, 1.0 - exp(-dt * 8.0))


# ============================================================ efeitos
func _nevoa(k: int) -> Sprite2D:
	if _txn.is_empty():
		for i in 3:
			_txn.append(load(PASTA + "nuvem%d.png" % (i + 1)))
	var s := Sprite2D.new()
	s.texture = _txn[k % 3]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.rotation = randf() * TAU
	s.scale = Vector2(0.1, 0.1)
	return s


func _tira_no(n: Node) -> void:
	_nos.erase(n)
	if is_instance_valid(n):
		n.queue_free()


# marca no chão: aviso de onde vai cair
var _arx: Texture2D
func _marca(q: Vector2, r: float, dura: float) -> void:
	if _arx == null:
		_arx = NightLights._radial(128, [[0.0, Color(0.35, 1, 0.75, 0.10)], [0.72, Color(0.35, 1, 0.75, 0.20)], [0.88, Color(0.5, 1, 0.85, 0.5)], [0.94, Color(0.85, 1, 0.95, 0.95)], [1.0, Color(0.5, 1, 0.8, 0)]])
	var s := Sprite2D.new()
	s.texture = _arx
	s.position = q
	s.scale = Vector2(r, r / 1.45) * 2.0 / 128.0 * 0.35
	s.modulate = Color(1, 1, 1, 0)
	s.z_index = -9
	Torre._soma(s)
	mon.ysort.add_child(s)
	_nos.append(s)
	var tw := s.create_tween()
	tw.set_parallel()
	tw.tween_property(s, "scale", Vector2(r, r / 1.45) * 2.0 / 128.0, dura * 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.9, dura * 0.8)
	tw.chain().tween_property(s, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(_tira_no.bind(s))


# grãos de luz que saltam e caem devagar
func _graos(q: Vector2, n: int, vel: float, dura: float) -> void:
	var g = _g()
	if g == null or g._raiz == null:
		return
	var p: CPUParticles2D = g._floco_novo(n, 1.7 * dura, 0.07, 0.20, Color(0.62, 1.0, 0.78, 0.95), vel, true)
	p.preprocess = 0.0
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_rect_extents = Vector2(18, 10)
	p.damping_min = vel * 0.5
	p.damping_max = vel * 0.9
	p.gravity = Vector2(0, 26.0)
	p.global_position = q
	p.z_index = 45
	p.emitting = true
	p.finished.connect(p.queue_free)


# um fiapo de pó que se abre e some
func _fiapo(q: Vector2, vai: Vector2, dura: float, e: float) -> void:
	var s := _nevoa(randi() % 3)
	s.position = q
	s.modulate = Color(0.48, 0.92, 0.70, 0.62)
	s.z_index = 7
	mon.ysort.add_child(s)
	_nos.append(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "position", q + vai, dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(s, "scale", Vector2.ONE * 0.62 * e, dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(s, "rotation", s.rotation + randf_range(-1.6, 1.6), dura)
	tw.tween_property(s, "modulate:a", 0.0, dura).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_tira_no.bind(s))


# a casca racha, explode em luz e os cacos somem
func _estoura(q: Vector2, cog: bool, e: float) -> void:
	var s := _peca(8 if cog else 17)
	s.position = q + Vector2(0, -16)
	s.scale = Vector2.ONE * e
	s.z_index = 6
	mon.ysort.add_child(s)
	_nos.append(s)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE * e * 1.25, 0.07)
	tw.tween_callback(func(): _casa(s, 9 if cog else 18))
	tw.tween_property(s, "scale", Vector2.ONE * e * 1.6, 0.10)
	tw.tween_callback(func(): _casa(s, 9 if cog else 19))
	tw.set_parallel()
	tw.tween_property(s, "scale", Vector2.ONE * e * 2.0, 0.38).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "position:y", q.y + 4.0, 0.38).set_ease(Tween.EASE_IN)
	tw.tween_property(s, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(_tira_no.bind(s))


# nuvem de esporos no chão; quem = monstro dono do dano (null: só enfeite)
func nuvem(q: Vector2, r: float, dura: float, dono, forte: float, fraco: float) -> void:
	var sp: Array = []
	for k in 6:
		var s := _nevoa(k)
		var an := TAU * k / 6.0 + randf() * 0.6
		var no := Vector2(cos(an) * r * 0.42, sin(an) * r * 0.26) if k > 0 else Vector2.ZERO
		s.position = q + no + Vector2(0, -12)
		s.modulate = Color(0.46, 0.90, 0.68, 0.0)
		mon.ysort.add_child(s)
		_nos.append(s)
		sp.append({"s": s, "o": no, "f": randf() * TAU, "gi": randf_range(-0.7, 0.7)})
	_nuvens.append({"p": q, "r": r, "t": 0.0, "dura": dura, "dono": dono, "forte": forte, "fraco": fraco, "sp": sp, "foi": false})
	_graos(q + Vector2(0, -16), 12, r * 1.5, 0.8)


# um cogumelo que cai se desfaz num sopro
func estouro(x: float, y: float) -> void:
	for k in 4:
		var an := TAU * k / 4.0 + randf()
		_fiapo(Vector2(x, y - 50.0), Vector2(cos(an) * 60.0, sin(an) * 34.0 - 14.0), randf_range(0.8, 1.2), 0.8)
	_graos(Vector2(x, y - 60.0), 18, 80.0, 1.1)
	_som(0.5, 0.10, 700.0, 180.0, 0.7, "bandpass")


func _anda_efeitos(dt: float, live: bool) -> void:
	var p := _P()
	var vivo: bool = m != null and not m.dead
	for i in range(_voa.size() - 1, -1, -1):          # esporos em arco
		var e: Dictionary = _voa[i]
		e.t += dt
		var u := clampf(e.t / e.dura, 0.0, 1.0)
		var q: Vector2 = (e.de as Vector2).lerp(e.ate, u)
		var z: float = e.z * (1.0 - u) + 190.0 * 4.0 * u * (1.0 - u)
		if e.cog:                                     # sobe depressa, abre e desce balançando
			q = (e.de as Vector2).lerp(e.ate, smoothstep(0.0, 0.92, u)) + Vector2(sin(e.t * 3.4 + e.f) * 16.0 * (1.0 - u), 0)
			z = lerpf(e.z, 360.0, 1.0 - pow(1.0 - minf(1.0, u / 0.3), 2.0)) * (1.0 if u < 0.3 else 1.0 - pow((u - 0.3) / 0.7, 1.15))
			_casa(e.spr, 5 if u < 0.14 else (6 if u < 0.24 else (7 if u < 0.80 else 8)))
		e.no.position = q
		e.spr.position = Vector2(0, -z)
		if e.cog:
			e.spr.rotation = 0.20 * cos(e.t * 3.4 + e.f)
		else:
			e.spr.rotation += e.gira * dt
		var pul := 1.0 + (0.10 * sin(e.t * 7.5) if e.cog else 0.06 * sin(e.t * 22.0))
		e.spr.scale = Vector2(pul, 2.0 - pul) * e.e * (0.6 + 0.4 * minf(1.0, e.t * 5.0))
		e.rasto -= dt
		if e.rasto <= 0.0:
			e.rasto = 0.075
			_fiapo(q + Vector2(0, -z), Vector2(randf_range(-10, 10), 10), 0.45, 0.30)
		if u >= 1.0:
			nuvem(e.ate, CHUVA_R, 1.7 if fase() == 0 else 2.6, m, DANO_CHUVA, DANO_PO)
			if GameAudio.current and GameAudio.current.gate("reiesp", 3, 0.05, 0.3):
				_som(0.35, 0.14, 520.0, 90.0)
			_estoura(e.ate, e.cog, e.e)
			_tira_no(e.no)
			_voa.remove_at(i)
	for i in range(_nuvens.size() - 1, -1, -1):
		var n: Dictionary = _nuvens[i]
		n.t += dt
		var ab := 1.0 - pow(1.0 - clampf(n.t / 0.42, 0.0, 1.0), 3.0)
		var fi := 1.0 - smoothstep(n.dura - 0.6, n.dura, n.t)
		for b in n.sp:
			var s: Sprite2D = b.s
			s.rotation += b.gi * dt * (1.0 + 3.0 * (1.0 - ab))
			s.scale = Vector2(1.0, 0.76) * (n.r / 104.0) * (0.25 + 0.75 * ab) * (1.0 + 0.07 * sin(n.t * 3.1 + b.f)) * (1.0 + 0.25 * (1.0 - fi))
			s.position = n.p + b.o * (0.3 + 0.7 * ab) + Vector2(4.0 * sin(n.t * 1.7 + b.f), -12.0 - 9.0 * n.t)
			s.modulate.a = 0.70 * fi * minf(1.0, n.t * 8.0)
		if live and n.dono != null and not n.dono.dead and fi > 0.4 and Vector2(p.x - n.p.x, (p.y - n.p.y) * 1.4).length() < n.r * 0.92:
			mon.hit_player(n.dono, n.forte if n.t < 0.30 else n.fraco)
		if n.t >= n.dura:
			for b in n.sp:
				_tira_no(b.s)
			_nuvens.remove_at(i)
	for i in range(_rz.size() - 1, -1, -1):           # raízes que brotam
		var r: Dictionary = _rz[i]
		r.t += dt
		var s: Sprite2D = r.s
		var k := 0
		var fim: float = 1.45
		if r.t >= 0.0 and not r.so:
			for q in RITMO:
				if r.t < q[0]:
					k = q[1]
					break
		if r.t >= 0.0 and not r.saiu:
			r.saiu = true
			for z in 2:                                # pó que sobe da rachadura
				_fiapo(r.p + Vector2(-26 + 52 * z, 2), Vector2(-20 + 40 * z, -16), randf_range(0.5, 0.75), 0.42)
			if not r.so:
				_graos(r.p + Vector2(0, -14), 7, 70.0, 0.7)
			if GameAudio.current and GameAudio.current.gate("reiraiz", 3, 0.06, 0.3):
				_som(0.30, 0.16, 300.0, 80.0)
		if not r.foi and r.t > BATE and not r.so:
			r.foi = true
			mon.player.shake = maxf(mon.player.shake, 0.12)
			if live and vivo and r.dano > 0.0 and Vector2(p.x - r.p.x, (p.y - r.p.y) * 1.4).length() < RAIZ_R:
				mon.hit_player(m, r.dano)
		var w := float(_gj.raizes[0])
		var h := float(_gj.raizes[1])
		s.region_rect = Rect2((k % 4) * w, (k / 4) * h, w, h)
		var tr := 0.0                                 # cada pose chega com um tranco e assenta
		if r.get("k", -1) != k:
			r["k"] = k
			r["kt"] = r.t
		if k in [1, 7, 9]:
			tr = exp(-(r.t - float(r.kt)) * 15.0)
		var cres := smoothstep(0.0, 1.0, clampf((r.t + r.e0) / minf(0.30, r.e0), 0.0, 1.0))      # a rachadura se abre
		var e := Vector2(r.g * (0.55 + 0.45 * cres) * (1.0 + 0.05 * tr), r.g * (0.55 + 0.45 * cres) * (1.0 + (0.07 if k != 9 else -0.10) * tr))
		if k in [3, 4, 5, 6, 7]:
			s.skew = 0.030 * sin(r.t * 12.0 + r.f)
		else:
			s.skew = 0.0
		s.scale = Vector2(-e.x if r.vira else e.x, e.y)
		s.offset = Vector2(-float(_gj.raizes[5]), -float(_gj.raizes[4]))
		s.position = r.p + (Vector2(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8)) if r.t < 0.0 else Vector2.ZERO)
		s.z_index = -9 if k == 0 else 0
		var pu := 1.0 + 0.22 * sin(t * 17.0 + r.f) * (1.0 if r.t < 0.0 else 0.3)
		s.modulate = Color(pu, pu, pu, cres * (1.0 - smoothstep(1.17, fim, r.t)))
		if r.t > fim:
			_tira_no(s)
			_rz.remove_at(i)
	for i in range(_aneis.size() - 1, -1, -1):        # a onda que se abre
		var n: Dictionary = _aneis[i]
		var antes: float = n.r
		n.r += ONDA_VEL[fase()] * dt
		var fi := (1.0 - smoothstep(ONDA_MAX - 160.0, ONDA_MAX, n.r)) * smoothstep(120.0, 180.0, n.r)
		for b in n.bo:
			var s: Sprite2D = b.s
			s.rotation += b.gi * dt
			var r2: float = n.r + 9.0 * sin(t * 6.0 + b.f)
			s.position = n.p + Vector2(cos(b.an) * r2, sin(b.an) * r2 / 1.4)
			s.scale = Vector2(1.0, 0.95) * b.e * (0.62 + 0.62 * n.r / 420.0) * (1.0 + 0.10 * sin(t * 9.0 + b.f))
			s.offset = Vector2(0, 0)
			s.modulate.a = 0.78 * fi
			if _g().parede(s.position.x, s.position.y):
				s.modulate.a = 0.0
		var o := Vector2(p.x - n.p.x, (p.y - n.p.y) * 1.4)
		if live and vivo and fi > 0.25 and o.length() > antes - 24.0 and o.length() < n.r + 20.0 and absf(angle_difference(o.angle(), n.vao)) > ONDA_VAO * 0.5:
			mon.hit_player(m, DANO_ONDA)
		if n.r >= ONDA_MAX:
			for b in n.bo:
				_tira_no(b.s)
			_aneis.remove_at(i)


# por cima do escuro da caverna
func luz(it: Interior, focos: Array) -> void:
	var cla: Texture2D = it.torre._clara
	if m != null and m.dead:                         # os esporos em que ele se desfaz ainda clareiam
		focos.append([lugar() + Vector2(0, -110), 430.0, 0.85 * (1.0 - smoothstep(3.6, 4.8, m.deadT))])
	if is_instance_valid(_corpo):
		var c := lugar()
		var ap: float = 1.0 if m == null or not m.dead else 1.0 - smoothstep(0.4, 2.0, m.deadT)
		var pu := (0.35 + 0.65 * _vida) * (0.86 + 0.14 * sin(_corre * TAU)) * ap
		var cor := Color(0.35, 1.0, 0.85)
		it._brilho(cla, c + Vector2(0, -250), 330, 190, Color(cor, (0.16 + 0.20 * _carga) * pu))
		it._brilho(cla, c + Vector2(0, -110), 210, 230, Color(cor, (0.13 + 0.12 * _carga) * pu))
		it._brilho(cla, c + Vector2(0, 8), 330, 120, Color(cor, (0.15 + 0.12 * _carga) * pu))
		focos.append([c + Vector2(0, -190), 400.0, 0.62 + 0.30 * _vida])
		focos.append([c + Vector2(0, 20), 430.0, 0.50 + 0.34 * _vida])
		if luta:
			focos.append([c + Vector2(0, 60), 620.0, 0.55, Color(0.60, 0.92, 0.95)])
	for e in _voa:
		var q: Vector2 = e.no.position + e.spr.position
		it._brilho(cla, q, 74, 74, Color(0.55, 1.0, 0.70, 0.42))
		focos.append([q, 95.0, 0.6])
	for n in _nuvens:
		var f: float = 1.0 - smoothstep(n.dura - 0.6, n.dura, n.t)
		it._brilho(cla, n.p, n.r * 1.7, n.r * 1.2, Color(0.40, 1.0, 0.70, 0.20 * f))
		focos.append([n.p, n.r * 1.9, 0.85 * f])
	for r in _rz:
		var f: float = 1.0 - smoothstep(1.0, 1.4, r.t)
		it._brilho(cla, r.p + Vector2(0, -24), 92, 74, Color(0.35, 1.0, 0.88, 0.24 * f * smoothstep(-r.e0, -r.e0 + 0.3, r.t)))
		focos.append([r.p - Vector2(0, 20), 125.0, 0.75 * f])


# ============================================================ barra de vida
func _desenha_barra() -> void:
	if m == null:
		return
	var vs := _barra.size
	var w := minf(vs.x * 0.36, 390.0)
	var fs := int(clampf(vs.x * 0.018, 13.0, 18.0))
	var bh := clampf(vs.x * 0.011, 8.0, 12.0)
	var x0 := (vs.x - w) / 2.0
	var by := vs.y - 34.0 - bh
	var al := smoothstep(1.2, 2.2, float(m.at)) if m.st == "acorda" else (1.0 - smoothstep(1.6, 2.6, float(m.deadT)) if m.dead else 1.0)
	_texto(NOME, Vector2(vs.x / 2.0, by - 8.0), fs, Color(0.88, 1.0, 0.95, al))
	Monsters.Poderes.selo(_barra, "terra", Vector2(vs.x / 2.0 - _fonte.get_string_size(NOME, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0 - fs, by - 8.0 - fs * 0.34), fs * 0.72, al)
	_mostra += (clampf(m.hp / m.hpMax, 0.0, 1.0) - _mostra) * 0.2
	var hora: bool = m.st == "cansado"
	if hora:
		_barra.draw_rect(Rect2(x0 - 7, by - 7, w + 14, bh + 14), Color(1, 0.85, 0.4, (0.22 + 0.12 * sin(t * 12.0)) * al))
	_barra.draw_rect(Rect2(x0 - 4, by - 4, w + 8, bh + 8), Color(0.05, 0.08, 0.07, al))
	_barra.draw_rect(Rect2(x0 - 2, by - 2, w + 4, bh + 4), Color(0.45, 0.56, 0.44, al))
	_barra.draw_rect(Rect2(x0, by, w, bh), Color(0.05, 0.09, 0.08, al))
	var fw := w * _mostra
	if fw > 0.5:
		var f := fase() == 1
		var c0 := Color(0.72, 1.0, 0.90, al)
		var c1 := Color(0.12, 0.86, 0.72, al) if f else Color(0.22, 0.70, 0.52, al)
		var c2 := Color(0.03, 0.42, 0.42, al) if f else Color(0.07, 0.34, 0.26, al)
		_barra.draw_polygon(PackedVector2Array([Vector2(x0, by), Vector2(x0 + fw, by), Vector2(x0 + fw, by + bh * 0.55), Vector2(x0 + fw, by + bh), Vector2(x0, by + bh), Vector2(x0, by + bh * 0.55)]), PackedColorArray([c0, c0, c1, c2, c2, c1]))
	_barra.draw_rect(Rect2(x0 + w * 0.5, by, 2, bh), Color(0.03, 0.08, 0.07, 0.85 * al))
	if hora:
		_texto("Murchou! Ataque!", Vector2(vs.x / 2.0, by + bh + 20.0), fs - 2, Color(1, 0.95, 0.6, al))


func _texto(s: String, p: Vector2, fs: int, c: Color) -> void:
	var q := Vector2(p.x - _fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, p.y)
	_barra.draw_string_outline(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.03, 0.06, 0.05, 0.85 * c.a))
	_barra.draw_string(_fonte, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
