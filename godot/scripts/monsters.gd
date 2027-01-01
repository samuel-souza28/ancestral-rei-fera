class_name Monsters
extends Node
const Poderes := preload("res://scripts/poderes.gd")
# Monstros da v508 (MON_T, monSpawn, monTrySpawn, monUpdate, monDamage, monHitArc, monFireHit, drawMonster,
# monHalo, portais das 19h e Troncos que caem ao amanhecer). Mesmos números, mesmas regras.
# Folhas: as da v508 cortadas por animação (assets/mon/<folha>_r<linha>.png); cada uma é aberta numa thread
# quando o primeiro monstro do tipo nasce (uma por vez) e solta 20 s depois que nenhum monstro a usa
# (na v508: monSheetLoad/monSheetGC, "as linhas de um tipo saem da memória 20 s depois").

const FUNGO_KEYS := ["fungomawcap", "fungobloodstalker", "fungodeathcap", "fungolanterncap", "fungoironcap", "fungoblightbloat", "fungothorncap", "fungoghostcap", "fungosporeshaman"]
const CRAB_COLORS := ["red", "purple", "gold", "blue", "green"]
const PORTAL_OPEN_MIN := 1140.0
const PORTAL_CLOSE_MIN := 1200.0
const SLIME_WILD_MIN := 1110.0
const PORTAL_N := 3
const A_SLIME := {"idle": "Idle", "walk": "Walk", "chase": "Run", "attack": "Attack", "hurt": "Hurt", "death": "Death"}
const A_DIR8 := {"idle": "Idle", "walk": "Walk", "chase": "Walk", "attack": "Attack", "hurt": "Idle", "death": "Death"}

static var MON_T := {}
static var current: Monsters = null

var player: Node2D
var hud: Node
var vitals: Vitals
var levels: Levels
var floats: FloatText
var solar: Solar
var river: River
var hill: Node
var hives: Node
var jupiter: Node2D
var ysort: Node2D
var main: Node
var nevoa := 0.0                 # Névoa do Lago: enquanto dura, os bichos perdem o Jin de vista (os chefes não)
var meta := {}                  # MVFX_META.mon
var list: Array = []            # MON
var portals: Array = []         # PORTALS
var spawn_t := 2.0              # MON_SPAWN_T
var inv := 0.0                  # MON_INV
var onca: Node = null           # onças de Âmbar (rivais dos monstros)
var bambar: RefCounted = preload("res://scripts/bambar.gd").new(self)      # Besouro de Âmbar das cavernas
var salao: RefCounted = preload("res://scripts/salao.gd").new(self)        # monstros dos Salões de Cristal
var boss: Node = null           # Besouro de Âmbar (chefe da clareira)
var night := 0.0                # MON_NIGHT (nightness)
var clk := 0.0                  # MON_CLK (minuto do relógio dos monstros)
var clock_override = null       # MON_CLOCK_OVERRIDE (testes)
var _portal_prev = null
var _id := 0
var time := 0.0
var _sheets := {}               # caminho -> {st: 0 fila/1 abrindo/2 pronta/3 falhou, tex, used}
var _queue: Array = []
var _loading := ""
var _gc_t := 0.0
var _halo_shader: Shader
var _shadow_tex: Texture2D


static func _init_types() -> void:
	if not MON_T.is_empty():
		return
	MON_T.slime1 = {"sheet": "slime1", "kind": "dir4", "ground": 42, "sc": 2.3, "hp": 3, "r": 22, "speed": 34, "chase": 58, "sense": 250, "atkR": 44, "atkCd": 1.6, "hitAt": 0.55, "pow": 200, "fps": 9, "a": A_SLIME, "end": "slimeSplat", "markZ": 26}
	MON_T.slime2 = {"sheet": "slime2", "kind": "dir4", "ground": 42, "sc": 2.3, "hp": 4, "r": 22, "speed": 30, "chase": 62, "sense": 270, "atkR": 44, "atkCd": 1.5, "hitAt": 0.55, "pow": 220, "fps": 9, "a": A_SLIME, "end": "deathPoof", "markZ": 26}
	MON_T.slime3 = {"sheet": "slime3", "kind": "dir4", "ground": 42, "sc": 2.3, "hp": 5, "r": 22, "speed": 30, "chase": 66, "sense": 280, "atkR": 46, "atkCd": 1.4, "hitAt": 0.55, "pow": 240, "fps": 9, "glow": 42, "a": A_SLIME, "end": "fbImpact", "markZ": 26}
	MON_T.crab = {"kind": "dir8", "ground": 78, "cx": 48, "sc": 1.55, "hp": 5, "r": 34, "speed": 26, "chase": 54, "sense": 240, "atkR": 58, "atkCd": 1.8, "hitAt": 0.5, "pow": 260, "fps": 10, "a": {"idle": "Idle", "walk": "Walk", "chase": "Walk", "attack": "Attack", "hurt": "Idle", "death": "Death"}, "end": "deathPoof", "markZ": 40, "bank": true}
	var FS := {"fungomawcap": {"hp": 7, "speed": 30, "chase": 52, "sense": 170, "atkR": 52, "hitAt": 0.5},
		"fungobloodstalker": {"hp": 7, "speed": 34, "chase": 56, "sense": 170, "atkR": 50, "hitAt": 0.45},
		"fungodeathcap": {"hp": 8, "speed": 26, "chase": 46, "sense": 170, "atkR": 50, "hitAt": 0.5},
		"fungolanterncap": {"hp": 6, "speed": 26, "chase": 40, "sense": 190, "atkR": 60, "hitAt": 0.6, "glow": 40},
		"fungoironcap": {"hp": 12, "speed": 20, "chase": 40, "sense": 160, "atkR": 50, "hitAt": 0.55},
		"fungoblightbloat": {"hp": 7, "speed": 22, "chase": 38, "sense": 170, "atkR": 50, "hitAt": 0.5},
		"fungothorncap": {"hp": 8, "speed": 28, "chase": 50, "sense": 170, "atkR": 50, "hitAt": 0.5},
		"fungoghostcap": {"hp": 5, "speed": 30, "chase": 44, "sense": 190, "atkR": 50, "hitAt": 0.5, "fly": 12, "glow": 30},
		"fungosporeshaman": {"hp": 6, "speed": 22, "chase": 42, "sense": 190, "atkR": 56, "hitAt": 0.55}}
	for k in FUNGO_KEYS:
		var T := {"sheet": k, "kind": "dir8", "ground": 128, "cx": 80, "sc": 1.6, "shadow": 22, "r": 30, "pow": 220, "fps": 9, "dmg": 1,
			"a": A_DIR8, "end": "deathPoof", "markZ": 40, "night": true, "fungo": true}
		T.merge(FS[k], true)
		MON_T[k] = T
	MON_T.tronco = {"sheet": "tronco", "kind": "dir8", "ground": 124, "cx": 64, "sc": 1.0, "shadow": 26, "hp": 14, "r": 30, "speed": 24, "chase": 50, "sense": 0, "atkR": 46, "atkCd": 1.8, "hitAt": 0.5, "pow": 260, "fps": 8, "dmg": 3,
		"a": {"idle": "Idle", "walk": "Walk", "chase": "Walk", "attack": "Attack", "hurt": "Idle", "death": "Death", "wake": "Wake"}, "end": "deathPoof", "markZ": 40, "night": true,
		"glow": 44, "slam": {"r": 70, "at": 0.8, "cd": 4.5, "min": 80, "max": 240}, "revive": true}
	MON_T.slimeambar = {"sheet": "slimeambar", "kind": "one", "ground": 84, "cx": 48, "sc": 1.0, "hp": 6, "r": 24, "speed": 30, "chase": 62, "sense": 270, "atkR": 46, "atkCd": 1.5, "hitAt": 0.62, "pow": 230, "fps": 9, "glow": 38,
		"a": A_SLIME, "end": "", "markZ": 30}
	# fortes como as onças (30 de vida +15% por nível e o mesmo golpe), no nível do Jin; a geleia tem o dobro de vida
	# Catarata de Cristal: a mesma slime em gelo e a geleia grande, de corpo de cristal (magias em gelo.gd)
	MON_T.slimecristal = {"sheet": "slimecristal", "kind": "one", "ground": 84, "cx": 48, "sc": 1.15, "hp": 30, "r": 26, "speed": 34, "chase": 80, "sense": 320, "atkR": 52, "atkCd": 1.2, "hitAt": 0.62, "pow": 360.0, "fps": 9, "glow": 38,
		"a": A_SLIME, "end": "", "markZ": 32, "gelo": 1}
	MON_T.geleiacristal = {"sheet": "geleiacristal", "kind": "one", "sc": 1.0, "hp": 60, "r": 54, "speed": 24, "chase": 48, "sense": 400, "atkR": 96, "atkCd": 1.8, "hitAt": 0.62, "pow": 432, "fps": 9, "glow": 38,
		"a": A_SLIME, "end": "", "markZ": 78, "gelo": 2, "firme": true}
	# cavernas de Âmbar: a grande em âmbar fervente, sempre raivosa; mais que o dobro da vida da geleia e golpe bem mais pesado
	MON_T.ambarraiva = {"sheet": "ambarraiva", "kind": "one", "sc": 1.0, "hp": 150, "r": 54, "speed": 40, "chase": 92, "sense": 430, "atkR": 100, "atkCd": 1.1, "hitAt": 0.55, "pow": 680, "fps": 9, "glow": 38,
		"a": A_SLIME, "end": "", "markZ": 78, "firme": true, "raiva": true, "cav": true, "liso": true, "slam": {"r": 84, "at": 0.62, "cd": 2.6, "min": 130, "max": 300}}
	# morcego: dorme pendurado na parede; acorda com o Jin perto, ronda em volta dele e mergulha para morder
	MON_T.morcego = {"sheet": "morcego", "kind": "dir8", "sc": 0.5, "fly": 44, "shadow": 22, "hp": 80, "r": 34, "speed": 60, "chase": 215, "sense": 460, "atkR": 62, "atkCd": 1.5, "hitAt": 0.45, "pow": 540, "fps": 11, "glow": 30,
		"a": {"idle": "Fly", "walk": "Fly", "chase": "Dive", "attack": "Bite", "hurt": "Hurt", "death": "Fall"}, "end": "deathPoof", "markZ": 34, "morcego": true, "cav": true, "liso": true}
	# tatu: couraça de bronze; garrada, golpe duplo e a bola que atravessa a sala. Fechado quase não sente; tonto na parede, sente mais
	MON_T.tatu = {"sheet": "tatu", "kind": "dir8", "sc": 0.55, "shadow": 46, "hp": 190, "r": 50, "speed": 34, "chase": 84, "sense": 420, "atkR": 84, "atkCd": 1.0, "hitAt": 0.5, "pow": 600, "fps": 9,
		"a": {"idle": "Idle", "walk": "Walk", "chase": "Run", "attack": "Claw", "hurt": "Hurt", "death": "Fall"}, "end": "deathPoof", "markZ": 46, "tatu": true, "cav": true, "liso": true, "firme": true}
	# besouro de âmbar (arte do Samuel, 1/1): pequeno, do tamanho dos coelhos de âmbar; couraça no chão, chifrada e queda do alto. A luta dele mora em bambar.gd
	MON_T.bambar = {"sheet": "bambar", "kind": "dir8", "sc": 0.55, "shadow": 19, "hp": 110, "r": 30, "speed": 40, "chase": 112, "sense": 430, "atkR": 62, "atkCd": 1.0, "hitAt": 0.5, "pow": 500, "fps": 9, "passada": 27.0,
		"a": {"idle": "Idle", "walk": "Walk", "chase": "Run", "attack": "Horn", "hurt": "Hurt", "death": "Fall"}, "end": "deathPoof", "markZ": 30, "bambar": true, "cav": true, "liso": true}
	# 5o andar, Salões de Cristal (arte e vídeos do Samuel, tools/arte_salao_cristal.py). As lutas moram em salao.gd
	var CR := {"idle": "Idle", "walk": "Walk", "chase": "Run", "attack": "Attack", "hurt": "Hurt", "death": "Death"}
	MON_T.cr_saltadora = {"sheet": "cr_saltadora", "kind": "dir8", "sc": 0.43, "shadow": 30, "hp": 170, "r": 34, "speed": 48, "chase": 150, "sense": 480, "atkR": 64, "atkCd": 0.9, "hitAt": 0.5, "pow": 760, "fps": 10, "passada": 58.0,
		"a": CR, "end": "", "markZ": 44, "cav": true, "liso": true, "salao": true}
	MON_T.cr_tecela = {"sheet": "cr_tecela", "kind": "dir8", "sc": 0.56, "shadow": 38, "hp": 250, "r": 42, "speed": 32, "chase": 84, "sense": 520, "atkR": 74, "atkCd": 1.2, "hitAt": 0.5, "pow": 820, "fps": 10, "passada": 70.0,
		"a": CR, "end": "", "markZ": 58, "cav": true, "liso": true, "salao": true}
	MON_T.cr_couracada = {"sheet": "cr_couracada", "kind": "dir8", "sc": 0.66, "shadow": 52, "hp": 430, "r": 54, "speed": 22, "chase": 56, "sense": 460, "atkR": 96, "atkCd": 1.5, "hitAt": 0.5, "pow": 1020, "fps": 10, "passada": 46.0,
		"a": CR, "end": "", "markZ": 66, "cav": true, "liso": true, "firme": true, "salao": true}
	MON_T.cr_golem = {"sheet": "cr_golem", "kind": "dir8", "sc": 0.62, "shadow": 46, "hp": 390, "r": 50, "speed": 28, "chase": 76, "sense": 480, "atkR": 92, "atkCd": 1.3, "hitAt": 0.5, "pow": 1060, "fps": 10, "passada": 92.0,
		"a": CR, "end": "", "markZ": 84, "cav": true, "liso": true, "firme": true, "salao": true}
	MON_T.cr_slime = {"sheet": "cr_slime", "kind": "dir8", "sc": 0.46, "shadow": 40, "hp": 280, "r": 42, "speed": 30, "chase": 60, "sense": 440, "atkR": 0, "atkCd": 1.0, "hitAt": 0.5, "pow": 840, "fps": 10, "passada": 40.0,
		"a": {"idle": "Idle", "walk": "Idle", "chase": "Idle", "attack": "Air", "hurt": "Hurt", "death": "Death"}, "end": "", "markZ": 58, "cav": true, "liso": true, "firme": true, "salao": true}
	MON_T.rainhacristal = {"sheet": "cr_saltadora", "kind": "dir8", "sc": 1.0, "hp": 3200, "r": 88, "speed": 0, "chase": 0, "sense": 0, "atkR": 190, "atkCd": 0.5, "hitAt": 0.5, "pow": 1100.0, "fps": 10,
		"a": CR, "end": "", "markZ": 170, "cav": true, "firme": true, "mestre": true}      # chefe_rainha.gd
	# 3o andar, Bosque de Cogumelos (arte e vídeos do Samuel, tools/arte_cogumelos.py). passada: chão andado em um ciclo da caminhada, para o pé não escorregar
	var CG := {"idle": "Idle", "walk": "Walk", "chase": "Run", "attack": "Attack", "hurt": "Hurt", "death": "Death"}
	MON_T.cg_geleia = {"sheet": "cg_geleia", "kind": "dir8", "sc": 0.68, "shadow": 46, "hp": 240, "r": 50, "speed": 30, "chase": 70, "sense": 430, "atkR": 92, "atkCd": 1.2, "hitAt": 0.58, "pow": 740, "fps": 10, "passada": 78.0,
		"a": CG, "end": "deathPoof", "markZ": 60, "cav": true, "liso": true, "firme": true, "esporo": true, "slam": {"r": 82, "at": 0.56, "cd": 3.2, "min": 130, "max": 250}}
	MON_T.cg_esqueleto = {"sheet": "cg_esqueleto", "kind": "dir8", "sc": 0.60, "shadow": 34, "hp": 160, "r": 38, "speed": 42, "chase": 126, "sense": 480, "atkR": 78, "atkCd": 0.9, "hitAt": 0.62, "pow": 690, "fps": 10, "passada": 96.0,
		"a": CG, "end": "deathPoof", "markZ": 60, "cav": true, "liso": true, "esporo": true}
	MON_T.cg_bruto = {"sheet": "cg_bruto", "kind": "dir8", "sc": 0.76, "shadow": 54, "hp": 340, "r": 56, "speed": 30, "chase": 78, "sense": 430, "atkR": 102, "atkCd": 1.4, "hitAt": 0.58, "pow": 880, "fps": 10, "passada": 92.0,
		"a": CG, "end": "deathPoof", "markZ": 72, "cav": true, "liso": true, "firme": true, "esporo": true}
	MON_T.cg_espinhento = {"sheet": "cg_espinhento", "kind": "dir8", "sc": 0.66, "shadow": 38, "hp": 210, "r": 42, "speed": 36, "chase": 100, "sense": 460, "atkR": 86, "atkCd": 1.1, "hitAt": 0.50, "pow": 790, "fps": 10, "passada": 92.0,
		"a": CG, "end": "deathPoof", "markZ": 64, "cav": true, "liso": true, "esporo": true}
	MON_T.cg_lanterna = {"sheet": "cg_lanterna", "kind": "dir8", "sc": 0.61, "shadow": 34, "hp": 140, "r": 38, "speed": 36, "chase": 84, "sense": 500, "atkR": 76, "atkCd": 1.2, "hitAt": 0.62, "pow": 620, "fps": 10, "passada": 96.0,
		"a": CG, "end": "deathPoof", "markZ": 60, "cav": true, "liso": true, "esporo": true, "slam": {"r": 0, "at": 0.62, "cd": 2.8, "min": 120, "max": 330, "nuvem": 74.0}}
	MON_T.chefecogumelo = {"sheet": "cg_bruto", "kind": "dir8", "sc": 1.0, "hp": 2500, "r": 150, "speed": 0, "chase": 0, "sense": 0, "atkR": 190, "atkCd": 0.5, "hitAt": 0.5, "pow": 950.0, "fps": 9,
		"a": CG, "end": "", "markZ": 190, "cav": true, "firme": true, "mestre": true}      # chefe_rei.gd
	MON_T.chefecristal = {"sheet": "geleiacristal", "kind": "one", "sc": 1.0, "hp": 240, "r": 104, "speed": 62, "chase": 62, "sense": 0, "atkR": 200, "atkCd": 1.0, "hitAt": 0.5, "pow": 360.0, "fps": 9,
		"a": A_SLIME, "end": "", "markZ": 128, "gelo": 2, "firme": true, "mestre": true}      # chefe_cristal.gd
	MON_T.salamandra = {"sheet": "tatu", "kind": "dir8", "sc": 1.0, "hp": 1900, "r": 98, "speed": 90, "chase": 90, "sense": 0, "atkR": 190, "atkCd": 0.5, "hitAt": 0.5, "pow": 900.0, "fps": 9,
		"a": {"idle": "Idle", "walk": "Walk", "chase": "Walk", "attack": "Claw", "hurt": "Hurt", "death": "Fall"}, "end": "", "markZ": 150, "cav": true, "firme": true, "mestre": true}      # chefe_salamandra.gd
	MON_T.chefetatu = {"sheet": "tatu", "kind": "dir8", "sc": 1.0, "hp": 1440, "r": 92, "speed": 150, "chase": 150, "sense": 0, "atkR": 190, "atkCd": 0.5, "hitAt": 0.5, "pow": 800.0, "fps": 9,
		"a": {"idle": "Idle", "walk": "Walk", "chase": "Walk", "attack": "Claw", "hurt": "Hurt", "death": "Fall"}, "end": "", "markZ": 128, "cav": true, "firme": true, "mestre": true}      # chefe_tatu.gd
	MON_T.besouro = {"sheet": "besouro", "kind": "dir8", "ground": 176, "cx": 96, "sc": 1.35, "shadow": 72, "hp": 90, "r": 62, "speed": 36, "chase": 36, "sense": 0,
		"atkR": 86, "atkCd": 1.3, "hitAt": 0.5, "pow": 320, "fps": 8, "dmg": 0, "a": {"idle": "Idle", "walk": "Walk", "chase": "Walk", "attack": "Attack", "hurt": "Idle", "death": "Death"},
		"end": "", "markZ": 80, "boss": true}
	for k in ["slime1", "slime2", "slime3", "slimeambar", "slimecristal", "geleiacristal"]:
		MON_T[k].slime = true
	for k in MON_T:   # valores que a v508 lê com || (atkCd e outros podem faltar nos fungos)
		var T: Dictionary = MON_T[k]
		if not T.has("atkCd"):
			T.atkCd = 0.0


func _ready() -> void:
	current = self
	_init_types()
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://data/mon_sheets.json"))
	_halo_shader = load("res://scripts/mon_halo.gdshader")
	_shadow_tex = _ellipse_tex()


# sombra elíptica dos fungos e do Tronco: rgba(8,10,20,.28)
static func _ellipse_tex() -> Texture2D:
	var W := 64
	var H := 21
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var dx := (x + 0.5 - W / 2.0) / (W / 2.0)
			var dy := (y + 0.5 - H / 2.0) / (H / 2.0)
			var d := dx * dx + dy * dy
			if d <= 1.0:
				img.set_pixel(x, y, Color(8 / 255.0, 10 / 255.0, 20 / 255.0, 0.28 * clampf((1.0 - d) * 8.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


# ---------- relógio ----------
func clock_min() -> float:
	if clock_override != null:
		return float(clock_override)
	return solar.current_minute() if solar else 720.0


func clk_night(c: float) -> bool:
	return c >= PORTAL_OPEN_MIN or c < (solar.sunrise if solar else 330.0)


func clk_slime_wild(c: float) -> bool:
	return c >= SLIME_WILD_MIN or c < (solar.sunrise if solar else 330.0)


func is_night() -> bool:
	return clk_night(clk)


# ---------- folhas ----------
func sheet_key(m: Dictionary) -> String:
	return "crab" + m.color if m.t == "crab" else MON_T[m.t].sheet


func _anim_file(sk: String, an: Dictionary) -> String:
	return "res://assets/mon/%s_r%d.png" % [an.get("sheet", sk), int(an.row)]


func _want_sheets(sk: String) -> void:
	var me: Dictionary = meta.get(sk, {})
	for a in me.get("anims", {}):
		var path := _anim_file(sk, me.anims[a])
		if not _sheets.has(path):
			_sheets[path] = {"st": 0, "tex": null, "used": time}
			_queue.append(path)
		else:
			_sheets[path].used = time


func _pump_loads() -> void:
	if _loading != "":
		var st := ResourceLoader.load_threaded_get_status(_loading)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var e: Dictionary = _sheets.get(_loading, {})
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var tex = ResourceLoader.load_threaded_get(_loading)
			if not e.is_empty():
				e.tex = tex
				e.st = 2
		elif not e.is_empty():
			e.st = 3
		_loading = ""
	while not _queue.is_empty() and _loading == "":
		var path: String = _queue.pop_front()
		if not _sheets.has(path):
			continue
		if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			_loading = path
			_sheets[path].st = 1
		else:
			_sheets[path].st = 3


func _tex_for(path: String) -> Texture2D:
	var e: Dictionary = _sheets.get(path, {})
	if e.is_empty() or e.st != 2:
		return null
	e.used = time
	return e.tex


# monSheetGC: a cada 3 s, folha sem monstro que a use há 20 s sai da memória
func _sheet_gc() -> void:
	if time - _gc_t < 3.0:
		return
	_gc_t = time
	var keep := {}
	for m in list:
		var sk := sheet_key(m)
		var me: Dictionary = meta.get(sk, {})
		for a in me.get("anims", {}):
			keep[_anim_file(sk, me.anims[a])] = true
	for path in _sheets.keys():
		var e: Dictionary = _sheets[path]
		if keep.has(path):
			e.used = time
			continue
		if e.st == 2 and time - float(e.used) > 20.0:
			_sheets.erase(path)


# ---------- regras ----------
func _world() -> Vector2:
	return player.world_size if player else Vector2(44835, 4600)


var gelo: Gelo = null           # Catarata: quem nasce lá, as magias de gelo e onde se pode andar
func mon_free(x: float, y: float, fly := false) -> bool:
	if gelo and gelo.sala != "":
		var gr = main.torre.interior.gruta if fly and main and main.torre and gelo.sala.begins_with("gruta") else null
		if gr != null:                             # quem voa passa por cima de cristais, carrinhos e água; só a parede segura
			return not (gr.parede(x - 14.0, y) or gr.parede(x + 14.0, y) or gr.parede(x, y - 8.0) or gr.parede(x, y) or gr.campo.dentro_do_campo(Vector2(x, y)))
		return gelo.livre(x, y) and not (gelo.sala == "gruta4" and main.torre.interior.gruta.campo.dentro_do_campo(Vector2(x, y)))      # nenhum monstro entra no acampamento
	var W := _world()
	if x < 30 or y < 30 or x > W.x - 30 or y > W.y - 30:
		return false
	if fly:
		return true
	return player.creature_free(x, y)


func active_zone() -> bool:
	if player == null or player.special:
		return false
	if hill and int(hill.level) > 0:
		return false
	if gelo and (gelo.sala == "cabana" or (gelo.sala == "gruta4" and main.torre.interior.gruta.campo.dentro_do_campo(player.global_position))):      # lugar seguro
		return false
	if main and main.get("hud_node") and main.hud_node.get("talk") and main.hud_node.talk.open:   # JUP.open
		return false
	if main and main.game and not main.game.get("_playing"):
		return false
	return true


func spawn(t: String, x: float, y: float, color := "") -> Dictionary:
	var T: Dictionary = MON_T.get(t, {})
	if T.is_empty():
		return {}
	if not T.get("boss", false) and boss and boss.eng:
		return {}
	_id += 1
	var m := {"id": _id, "t": t, "x": x, "y": y, "z": float(T.get("fly", 0)), "hp": float(T.hp), "st": "wander", "an": "idle", "at": randf(),
		"fx": 0.0, "fy": 1.0, "tx": x, "ty": y, "wt": 0.0, "cd": 0.6, "hurtT": 0.0, "kvx": 0.0, "kvy": 0.0, "dead": false, "deadT": 0.0,
		"fade": 1.0, "born": 0.0, "color": color if color != "" else CRAB_COLORS[randi() % CRAB_COLORS.size()], "hit": false, "markZ": float(T.markZ),
		"prov": 0.0, "rc": 0.0, "rv": null, "rvNo": 0.0, "rvBlk": 0.0, "barUntil": 0.0, "endFx": false, "lieDay": false, "reviveT": 0.0}
	m.an = T.a.idle
	_want_sheets(sheet_key(m))
	if levels:
		levels.scale(m)
	_make_node(m)
	if T.has("gelo") and gelo:
		gelo.acende(m)
	list.append(m)
	return m


func _pick_type(bank: bool) -> String:
	var r := randf()
	if bank and r < 0.75:
		return "crab"
	var nt := night > 0.5
	var w: Array = [["slime1", 22], ["slime2", 14], ["slime3", 14 if nt else 8], ["slimeambar", 14 if nt else 10]]
	if nt and list.filter(func(m): return m.t == "tronco").size() < 2:
		w.append(["tronco", 9])
	if nt and list.filter(func(m): return str(m.t).begins_with("fungo") and not m.dead).size() < 6:
		w.append(["fungo", 16])
	var s := 0.0
	for e in w:
		s += e[1]
	s *= randf()
	for e in w:
		s -= e[1]
		if s <= 0:
			return e[0]
	return "slime1"


static func _enemy(a: Dictionary, b: Dictionary) -> bool:
	return (a.t == "tronco" and str(b.t).begins_with("fungo")) or (b.t == "tronco" and str(a.t).begins_with("fungo"))


func _view_size() -> Vector2:
	if main and main.has_method("_view_rect"):
		return main._view_rect().size
	return Vector2(787, 384)


func try_spawn() -> Dictionary:
	var vs := _view_size()
	var R0 := maxf(vs.x, vs.y) * 0.62 + 60.0
	var R1 := R0 + 380.0
	var W := _world()
	var P: Vector2 = player.global_position
	for k in 12:
		var a := randf() * TAU
		var d := R0 + randf() * (R1 - R0)
		var x := P.x + cos(a) * d
		var y := P.y + sin(a) * d
		if x < 40 or y < 40 or x > W.x - 40 or y > W.y - 40:
			continue
		var zr: int = river.zone_at(x, y) if river else 7
		if zr < 3 or zr == 8:
			continue
		if hill and hill.near(x, y):
			continue
		if hives and hives.blocked_at(x, y):
			continue
		if not mon_free(x, y):
			continue
		if jupiter and Vector2(x, y).distance_to(jupiter.global_position) < 260:
			continue
		var bank := zr >= 3 and zr <= 6
		var t := _pick_type(bank)
		if t == "fungo":
			t = FUNGO_KEYS[randi() % FUNGO_KEYS.size()]
		if t == "crab" and not bank:
			continue
		if t == "tronco" and (night <= 0.5 or Vector2(x, y).distance_to(P) < R0):
			continue
		if t.begins_with("fungo") and (night <= 0.5 or Vector2(x, y).distance_to(P) < R0):
			continue
		return spawn(t, x, y)
	return {}


func anim_len(m: Dictionary, name: String) -> float:
	var me: Dictionary = meta.get(sheet_key(m), {})
	var an: Dictionary = me.get("anims", {}).get(name, {})
	if an.is_empty():
		return 0.5
	return float(an.n) / float(an.get("fps", MON_T[m.t].fps))


func set_anim(m: Dictionary, name: String) -> void:
	if m.an != name:
		m.an = name
		m.at = 0.0


func move(m: Dictionary, dx: float, dy: float) -> bool:
	var fly: bool = MON_T[m.t].has("fly")
	if dx == 0.0 and dy == 0.0:
		return true
	if float(m.get("gosma_ate", -1.0)) > time:                 # Gosma Lenta da Albi (os chefes resistem à metade)
		var gl := 1.0 - float(m.gosma) * (0.5 if MON_T[m.t].get("boss", false) or MON_T[m.t].get("mestre", false) else 1.0)
		dx *= gl
		dy *= gl
	var nx: float = m.x + dx
	var ny: float = m.y + dy
	if mon_free(nx, ny, fly):
		m.x = nx
		m.y = ny
		return true
	if dx != 0.0 and mon_free(m.x + dx, m.y, fly):
		m.x += dx
		return false
	if dy != 0.0 and mon_free(m.x, m.y + dy, fly):
		m.y += dy
		return false
	return false


func _vol(x: float, y: float) -> float:
	var P: Vector2 = player.global_position
	return clampf(1.0 - Vector2(x - P.x, (y - P.y) * 1.4).length() / 760.0, 0.0, 1.0)


func hit_player(m: Dictionary, forca := -1.0) -> void:
	var T: Dictionary = MON_T[m.t]
	var mtn = player.get("mountains")
	if mtn and int(mtn.level) > 0 and not T.has("fly"):
		return
	if player.voa > 14.0 and not T.has("fly") and not T.get("boss", false) and not T.get("mestre", false):      # Asas de Vento: fora do alcance de quem está no chão (os chefes alcançam)
		return
	if player.special or inv > 0.0 or player.jump_z > 22.0 or not active_zone() or (Passivas.current and Passivas.current.el != null and Passivas.current.el.anc != null and Passivas.current.el.anc.protege()) or (Passivas.current and Passivas.current.no_ar()):
		return
	inv = 1.1
	if T.has("gelo") and Loot.aquecido():      # a Labareda derrete o gelo antes de ele pegar
		Cachecol.calor = 1.0
	elif T.has("gelo") and Loot.ef("sem_frio") <= 0.0:
		player.frio = maxf(player.frio, (1.6 + 0.6 * float(T.gelo)) * (1.0 - minf(0.6, Loot.ef("frio"))))      # o gelo deixa o Jin lento
	var pw := float(T.pow) if forca < 0.0 else forca
	if vitals:
		vitals.hurt(pw * (gelo.bravo() if T.has("gelo") else 1.0), m)
	var P: Vector2 = player.global_position
	var dx: float = P.x - m.x
	var dy: float = P.y - m.y
	var l := maxf(0.0001, Vector2(dx, dy).length())
	if not (player.skill != null and Passivas.tem("pfk")) and not (Passivas.current and Passivas.current.barreira > 0.0):
		var em := minf(pw, 440.0)               # golpe muito forte machuca mais, mas não arremessa mais longe
		player.knock = {"vx": dx / l * em, "vy": dy / l * em * 0.7, "t": 0.2}
		player.stagger = 0.28
	player.hurt_flash = 0.3
	player.shake = maxf(player.shake, 0.18)
	if Vfx.current:
		Vfx.current.spawn("hitSpark", P.x, P.y, 48, {"sc": 1.5, "add": true})
	_snd_hit_jin()


func damage(m: Dictionary, dmg: float, nx: float, ny: float, kb: float, kind: String) -> bool:
	if m.dead or m.has("aliada"):              # aliada da Albi: os golpes do Jin passam direto
		return false
	var T: Dictionary = MON_T[m.t]
	if T.get("boss", false) and boss:
		dmg = boss.dmg_hook(m, dmg, kind)
		if not (dmg > 0.0):
			return false
	if T.get("mestre", false):
		dmg = gelo.mestre(m.t).dano(dmg)
		if not (dmg > 0.0):
			return false
	if T.get("tatu", false):
		if m.st in ["fecha", "rola"]:
			dmg *= 0.2
			if GameAudio.current:                    # a couraça tine
				GameAudio.current.tone(1900, 1300, 0.12, 0.05 * _vol(m.x, m.y), "triangle")
		elif m.st == "tonteia":
			dmg *= 1.6
	if T.get("bambar", false):
		dmg = bambar.dano(m, dmg)
	if T.get("salao", false):
		dmg = salao.dano(m, dmg, kind, nx, ny)
		if not (dmg > 0.0):
			return false
	var lvm := {"m": 1.0, "c": false}
	if kind != "luta" and levels:
		lvm = levels.atk(kind)
	var focus := 1.25 if float(player.get("focus_t") if player.get("focus_t") != null else 0.0) > 0.0 else 1.0
	var d: float = dmg * focus * float(lvm.m)
	d *= Poderes.fraqueza(Poderes.do_monstro(m), kind)
	if T.has("gelo"):
		d /= gelo.bravo()
	if kind != "luta" and Passivas.current:
		if Passivas.tem("f5") and m.hp >= float(m.get("hpMax", T.hp)) - 0.01 and Passivas.FISICO.has(kind):
			d *= 1.2
		if Passivas.tem("f4") and Passivas.FISICO.has(kind):
			kb *= 1.25
		Passivas.current.acertou(m, kind)
	if float(m.get("pedra", 0.0)) > 0.0:
		d *= 1.25                               # pedra rachada
	m.hp -= d
	if T.get("boss", false) and boss:
		boss.clamp_hp(m)
	if T.get("mestre", false):
		gelo.mestre(m.t).apanhou()
	m.barUntil = time + 3.0
	if floats:
		floats.hit(m, T, d, focus > 1.0 or bool(lvm.c))
	if kind != "luta":
		m.prov = 6.0
	if T.get("firme", false):
		kb *= 0.22
	m.kvx = nx * kb
	m.kvy = ny * kb
	m.hurtT = 0.10 if T.get("firme", false) else minf(0.45, anim_len(m, T.a.hurt))
	if Vfx.current and not kind.begins_with("el_"):
		Vfx.current.spawn("hitSpark", m.x, m.y, float(m.z) + float(m.markZ) * 0.6, {"sc": 1.5, "add": true})
	_snd_hit_mon(_vol(m.x, m.y), kind == "luta")
	if m.hp <= 0:
		m.dead = true
		m.deadT = 0.0
		if kind != "luta":
			if Loot.current:
				Loot.current.drop(m)
				Loot.current.do_monstro(m)
			if main and main.get("missoes"):
				main.missoes.morreu(m, kind)
			if levels:
				levels.kill(m)
		if floats:
			floats.ko(m, T)
		if T.get("revive", false):
			m.reviveT = 20.0
		var antes := str(m.st)
		m.st = "dead"
		if T.has("gelo"):
			gelo.quebra(m, kind)
		elif T.get("mestre", false):
			gelo.mestre(m.t).morre()
		elif T.get("esporo", false):
			gelo.rei.estouro(m.x, m.y)
		set_anim(m, T.a.death)
		if T.get("bambar", false):
			bambar.morre(m, antes)
		if T.get("salao", false):
			salao.morre(m)
		_snd_death(_vol(m.x, m.y))
	elif m.st != "waking" and not T.get("boss", false) and not T.get("mestre", false) and not (T.get("firme", false) and m.st in ["mag", "attack"]) and not (T.get("tatu", false) and m.st in TATU_ST) and not (T.get("bambar", false) and m.st in bambar.ST) and not (T.get("salao", false) and m.st in salao.NOSSOS):
		m.st = "chase"
	if kind == "punhos" and not m.dead and Loot.current and Loot.current.veste("luvaambar"):
		_pedra_conta(m)
	return true


# atordoa por s segundos (chefes bem menos, e com descanso); devolve se pegou
func atordoa(m: Dictionary, s: float) -> bool:
	if m.dead or float(m.get("pedra", 0.0)) > 0.0 or time < float(m.get("tonto_ate", -1.0)):
		return false
	var T: Dictionary = MON_T[m.t]
	var chefe: bool = T.get("boss", false) or T.get("mestre", false)
	if chefe:
		if m.st in ["fury", "furyGo", "armorUp", "intro", "casca", "nasce", "salto", "fecha", "rola", "risco", "vai", "desliza"] or float(m.z) > 0.0:
			return false
		s *= 0.4
	m.tonto = s
	m.tonto_ate = time + s + (9.0 if chefe else 1.5)
	return true


# ---------- Luvas de Âmbar: o terceiro golpe dos Punhos no mesmo alvo vira pedra ----------
const PEDRA_T := 3.0
const PEDRA_CHEFE := 1.2
func _pedra_conta(m: Dictionary) -> void:
	if float(m.get("pedra", 0.0)) > 0.0 or time < float(m.get("pedra_ate", -1.0)):
		return
	m.punhos = int(m.get("punhos", 0)) + 1 if time - float(m.get("punhos_t", -99.0)) < 9.0 else 1
	m.punhos_t = time
	if Vfx.current:
		Vfx.current.spawn("bShatter", m.x, m.y, 10.0, {"sc": 0.7 + 0.25 * int(m.punhos), "layer": "sorted"})
	if int(m.punhos) < 3:
		if floats:
			floats.lvl_float("Âmbar %d/3" % int(m.punhos), Color("#ffcf5c"), m.x, m.y - float(m.markZ) * 0.5, false)
		return
	m.punhos = 0
	var T: Dictionary = MON_T[m.t]
	var chefe: bool = T.get("boss", false) or T.get("mestre", false)
	if chefe and (m.st in ["fury", "furyGo", "armorUp", "intro", "casca", "nasce", "salto", "fecha", "rola", "risco", "vai", "desliza"] or float(m.z) > 0.0):
		return
	var lenda: bool = Loot.current.raridade("luvaambar") == "l"
	m.pedra = (PEDRA_CHEFE if chefe else PEDRA_T) + ((0.6 if chefe else 1.0) if lenda else 0.0)
	m.pedra_max = m.pedra
	m.pedra_ate = time + (12.0 if chefe else float(m.pedra) + 1.0)
	m.pedra_x = m.x
	m.kvx = 0.0
	m.kvy = 0.0
	if floats:
		floats.lvl_float("Petrificado!", Color("#ffd98a"), m.x, m.y - float(m.markZ) * 0.6, false)
	if Vfx.current:
		Vfx.current.spawn("bRing", m.x, m.y, 0, {"sc": 1.1 if not chefe else 2.0, "layer": "ground", "alpha": 0.8})
		Vfx.current.spawn("bDust", m.x, m.y + 4.0, 0, {"sc": 1.0, "layer": "sorted", "alpha": 0.8})
	_snd_slam(_vol(m.x, m.y) * 0.8)
	if T.get("mestre", false):
		return
	var p := Sprite2D.new()                       # a casca de pedra por cima do bicho
	p.centered = false
	p.region_enabled = true
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/petrifica.gdshader")
	p.material = mt
	m.node.add_child(p)
	m.pedra_spr = p


func _pedra_passa(m: Dictionary, dt: float) -> void:
	m.pedra = float(m.pedra) - dt
	m.hurtT = 0.0
	m.kvx = 0.0
	m.kvy = 0.0
	# no fim treme antes de quebrar
	m.x = float(m.pedra_x) + (sin(time * 70.0) * 1.6 if float(m.pedra) < 0.45 else 0.0)
	if float(m.pedra) <= 0.0:
		m.x = m.pedra_x
		_pedra_solta(m)
		if Vfx.current:
			for k in 3:
				Vfx.current.spawn("bShatter", m.x + randf_range(-20, 20), m.y + 2.0, randf_range(0, 30), {"sc": 1.2, "layer": "sorted", "delay": 0.05 * k})
		_snd_hit_mon(_vol(m.x, m.y), false)


func _pedra_solta(m: Dictionary) -> void:
	m.pedra = 0.0
	if m.has("pedra_spr"):
		if is_instance_valid(m.pedra_spr):
			m.pedra_spr.queue_free()
		m.erase("pedra_spr")


func _pedra_desenha(m: Dictionary, spr: Sprite2D) -> void:
	var p: Sprite2D = m.pedra_spr
	p.visible = spr.visible
	p.texture = spr.texture
	p.region_rect = spr.region_rect
	p.scale = spr.scale
	p.offset = spr.offset
	p.position = spr.position
	p.modulate.a = spr.modulate.a
	var u := 1.0 - float(m.pedra) / float(m.pedra_max)
	p.material.set_shader_parameter("quanto", smoothstep(0.0, 0.10, u) if u < 0.5 else 1.0)
	p.material.set_shader_parameter("t", time)


# monHitArc(range, halfArc, dmg, kind, kb): golpe em arco à frente do Jin
func hit_arc(rng: float, half_arc: float, dmg: float, kind: String, kb: float) -> int:
	var d: Vector2 = FireMagic.FIRE_DIR[player.dir]
	var fa := atan2(d.y * 1.4, d.x)
	var n := 0
	var P: Vector2 = player.global_position
	for m in list:
		if m.dead:
			continue
		var dx: float = m.x - P.x
		var dy: float = (m.y - P.y) * 1.4
		var dist := Vector2(dx, dy).length()
		if dist > rng + float(MON_T[m.t].r):
			continue
		if half_arc < PI:
			var da := absf(atan2(dy, dx) - fa)
			if da > PI:
				da = TAU - da
			if dist > 40 and da > half_arc:
				continue
		var dd := maxf(dist, 0.0001)
		if damage(m, dmg, dx / dd, dy / 1.4 / dd, kb, kind):
			n += 1
	if boss:
		n += boss.rune_arc(rng, half_arc, dmg, fa)
	if onca:
		n += onca.jin_arc(rng, half_arc, dmg, kind)
	if Dragao.current:
		n += Dragao.current.arco(rng)
	return n


# monFireHit(b): a bola de fogo acerta o primeiro monstro no caminho
func fire_hit(b: Dictionary) -> bool:
	if boss and boss.rune_fire(b):
		return true
	if onca and onca.fire_hit(b):
		return true
	if Dragao.current and Dragao.current.bola(b):
		return true
	for m in list:
		if m.dead:
			continue
		var T: Dictionary = MON_T[m.t]
		var dz := absf(float(b.get("z", 0.0)) - (float(m.z) + 20.0))
		if Vector2(b.x - m.x, (b.y - m.y) * 1.4).length() < float(T.r) + 12.0 * float(b.get("e", 1.0)) and dz < 70.0:
			var v := maxf(0.0001, Vector2(b.vx, b.vy).length())
			var feral: bool = player.feral != null and player.feral.feral
			damage(m, ((2.0 if feral else 1.0) + (1.0 if b.get("wild", false) else 0.0)) * float(b.get("dano", 1.0)), b.vx / v, b.vy / v, 150.0, "fogo")
			b["alvo"] = m
			return true
	return false


func _tr_revive(m: Dictionary) -> void:
	var T: Dictionary = MON_T[m.t]
	m.dead = false
	m.prov = 0.0
	m.hp = float(T.hp)
	if levels:
		levels.scale(m)
	m.deadT = 0.0
	m.endFx = false
	m.lieDay = false
	m.reviveT = 0.0
	m.st = "wander"
	m.wt = 0.0
	m.tx = m.x
	m.ty = m.y
	m.at = 0.0
	m.born = 0.0
	m.fade = 1.0
	set_anim(m, T.a.idle)
	if T.a.has("wake") and meta.get(T.sheet, {}).get("anims", {}).has(T.a.wake):
		m.st = "waking"
		m.born = 1.0
		set_anim(m, T.a.wake)


# ---------- quadro ----------
func update(dt: float) -> void:
	if player == null:
		return
	dt = minf(dt, 0.1)
	time += dt
	if solar:
		night = float(solar.state.get("nightness", 0.0))
	clk = clock_min()
	if gelo and gelo.sala.begins_with("gruta"):      # debaixo da terra é sempre noite para eles
		night = 1.0
		clk = 1380.0
	_pump_loads()
	_sheet_gc()
	var fora: bool = gelo != null and gelo.sala != ""
	if boss and not fora:
		boss.tick(dt)
	if not fora:
		_portal_update(dt)
	if inv > 0.0:
		inv -= dt
	var live := active_zone()
	nevoa = maxf(0.0, nevoa - dt)
	spawn_t -= dt
	var mx := 9 if night > 0.5 else 7
	var alive := 0
	for m in list:
		if not m.dead:
			alive += 1
	if fora:
		gelo.quadro(dt, live)
	elif live and spawn_t <= 0.0:
		spawn_t = 2.4
		if alive < mx:
			try_spawn()
	var vs := _view_size()
	var P: Vector2 = player.global_position
	var i := list.size() - 1
	while i >= 0:
		var m: Dictionary = list[i]
		if _step(m, dt, live, vs, P):
			_free_node(m)
			m.gone = true
			m.rv = null
			list.remove_at(i)
		i -= 1
	for m in list:
		_draw_mon(m)
	if fora:
		gelo.chefe.desenha(dt)
		gelo.tatu.desenha(dt)
		gelo.salamandra.desenha(dt)
		gelo.rei.desenha(dt)
		gelo.rainha.desenha(dt)


# um monstro; devolve true quando ele sai do jogo
func _step(m: Dictionary, dt: float, live: bool, vs: Vector2, P: Vector2) -> bool:
	var T: Dictionary = MON_T[m.t]
	if float(m.get("pedra", 0.0)) > 0.0:
		if not m.dead:
			_pedra_passa(m, dt)
			if T.get("bambar", false):
				bambar.cai(m, dt)
			if T.get("salao", false):
				salao.cai(m, dt)
			return false
		_pedra_solta(m)
	if float(m.get("tonto", 0.0)) > 0.0 and not m.dead:          # atordoado pelo rugido do leão
		m.tonto = float(m.tonto) - dt
		if T.get("bambar", false):
			bambar.cai(m, dt)
		if T.get("salao", false):
			salao.cai(m, dt)
		m.hurtT = 0.0
		if absf(m.kvx) + absf(m.kvy) > 4.0:
			move(m, m.kvx * dt, m.kvy * dt)
		m.kvx *= maxf(0.0, 1.0 - dt * 6.0)
		m.kvy *= maxf(0.0, 1.0 - dt * 6.0)
		return false
	m.at += dt
	m.born = minf(1.0, m.born + dt * 2.0)
	if T.get("raiva", false):
		m.bate = float(m.get("bate", m.id * 0.37)) + dt * (0.55 if m.st == "wander" else 1.15)
	if T.get("boss", false):
		if boss:
			boss.step(m, dt)
		return false
	if T.get("mestre", false):
		gelo.mestre(m.t).passo(dt, live)
		return m.dead and m.fade <= 0.0
	if nevoa > 0.0:
		live = false
	if m.has("brota"):                         # nasce do chão, chamado pelo Rei Cogumelo
		m.brota = float(m.brota) + dt / 1.05
		set_anim(m, T.a.idle)
		if m.brota >= 1.0:
			m.erase("brota")
		if not m.dead:
			return false
	if m.has("surra"):                         # as três que batem na Albi (albi.gd)
		if m.dead or main.albi == null:
			m.erase("surra")
		elif main.albi.surra(m, dt):
			return false
	if m.has("aliada"):                        # slime sob o Controle da Albi: luta do lado do Jin (albi.gd)
		if m.dead or main.albi == null:
			m.erase("aliada")
		elif main.albi.aliada(m, dt):
			return false
	if m.get("recua", false):                 # o chefe da caverna chegou ou caiu: some sem lutar
		m.fade -= dt * 1.2
		if m.fade <= 0.0:
			return true
	if T.get("revive", false) and m.dead:
		m.deadT += dt
		if m.hurtT > 0.0:
			m.hurtT = maxf(0.0, m.hurtT - dt)
		if not m.lieDay and not clk_night(clk):
			m.lieDay = true
		if m.lieDay:
			if clk >= PORTAL_OPEN_MIN and clk < 1440.0:
				_tr_revive(m)
		else:
			if m.reviveT > 0.0:
				m.reviveT -= dt
			if m.reviveT <= 0.0 and clk_night(clk):
				_tr_revive(m)
		return false
	var dpx: float = P.x - m.x
	var dpy: float = P.y - m.y
	var dist := Vector2(dpx, dpy * 1.4).length()
	if (dist > 2300.0 and not (gelo and gelo.sala != "")) or (T.get("night", false) and not T.get("revive", false) and night < 0.35 and not m.dead and dist > maxf(vs.x, vs.y) * 0.7):
		m.fade -= dt * 2.0
		if m.fade <= 0.0:
			return true
	if m.dead:
		m.deadT += dt
		var dl := anim_len(m, T.a.death)
		if m.deadT >= dl and not m.endFx:
			m.endFx = true
			if T.end != "" and Vfx.current:
				Vfx.current.spawn(T.end, m.x, m.y, float(m.z) * 0.5, {"sc": 1.6, "add": T.end != "slimeSplat"})
		if m.deadT > dl + 0.15:
			m.fade -= dt * 2.2
			if m.fade <= 0.0:
				return true
		if T.has("fly") or T.get("bambar", false) or T.get("salao", false):
			m.z = maxf(0.0, m.z - dt * (90.0 if T.has("fly") else 300.0))
		return false
	if T.get("tatu", false) and _tatu(m, dt, live, dist, dpx, dpy, P):
		return false
	if T.get("morcego", false) and _morcego(m, dt, live, dist, dpx, dpy):
		return false
	if T.get("bambar", false) and bambar.passo(m, dt, live, dist, dpx, dpy, P):
		return false
	if T.get("salao", false) and salao.passo(m, dt, live, dist, dpx, dpy, P):
		return false
	# empurrão do golpe
	if m.kvx != 0.0 or m.kvy != 0.0:
		move(m, m.kvx * dt, m.kvy * dt)
		m.kvx *= 1.0 - dt * 7.0
		m.kvy *= 1.0 - dt * 7.0
		if absf(m.kvx) + absf(m.kvy) < 4.0:
			m.kvx = 0.0
			m.kvy = 0.0
	if T.has("fly") and not T.get("morcego", false):
		m.z = float(T.fly) + sin(time * 3.1 + m.id) * 7.0
	if m.cd > 0.0:
		m.cd -= dt
	if m.st == "waking":
		if m.hurtT > 0.0:
			m.hurtT -= dt
		set_anim(m, T.a.wake)
		if m.at >= anim_len(m, T.a.wake):
			m.st = "wander"
			m.wt = 0.0
			set_anim(m, T.a.idle)
		return false
	if m.hurtT > 0.0:
		m.hurtT -= dt
		if not T.get("firme", false):
			set_anim(m, T.a.hurt)
			return false
	# rivais: Tronco x fungos
	if T.get("fungo", false) or m.t == "tronco":
		m.rc -= dt
		if m.rvNo > 0.0:
			m.rvNo -= dt
		if m.rvNo > 0.0:
			m.rv = null
		elif m.rc <= 0.0 or m.rv == null or m.rv.dead or m.rv.get("gone", false):
			m.rc = 0.5
			m.rv = null
			var bd := 200.0
			for o in list:
				if is_same(o, m) or o.dead or not _enemy(m, o):
					continue
				var dd := Vector2(o.x - m.x, (o.y - m.y) * 1.4).length()
				if dd < bd:
					bd = dd
					m.rv = o
	if m.prov > 0.0:
		m.prov -= dt
	if onca and not T.has("gelo"):
		onca.mon_rival(m)
	var day_off: bool = (not clk_night(clk)) if (T.get("revive", false) or T.get("fungo", false)) else (T.get("night", false) and night < 0.35)
	if day_off and T.get("revive", false):
		m.dead = true
		m.lieDay = true
		m.deadT = 0.0
		m.st = "dead"
		m.kvx = 0.0
		m.kvy = 0.0
		set_anim(m, T.a.death)
		return false
	if day_off:
		m.fade -= dt * 1.5
		if m.fade <= 0.0:
			return true
	var calm_slime: bool = T.get("slime", false) and not clk_slime_wild(clk)
	var visto: float = Loot.efe.visto(m.t) if Loot.efe != null else 1.0
	var aggro: bool = live and not day_off and ((dist < float(T.sense) * (0.72 if Passivas.tem("a8") else 1.0) * visto and not calm_slime) or (m.prov > 0.0 and visto > 0.0)) and player.jump_z < 60.0
	if m.st == "fight":
		set_anim(m, T.a.attack)
		var al := anim_len(m, T.a.attack)
		if not m.hit and m.at >= al * float(T.hitAt):
			m.hit = true
			var r = m.rv
			if r != null and r.get("onca", false):
				if Vector2(r.x - m.x, (r.y - m.y) * 1.4).length() < float(T.atkR) + 44.0:
					onca.hurt(r, float(T.get("dmg", 1)), m.x, m.y, "mon")
			elif r != null and not r.dead:
				var rdx: float = r.x - m.x
				var rdy: float = r.y - m.y
				var l := maxf(0.0001, Vector2(rdx, rdy).length())
				if Vector2(rdx, rdy * 1.4).length() < float(T.atkR) + 24.0:
					damage(r, float(T.get("dmg", 1)), rdx / l, rdy / l, 140.0, "luta")
					if Vfx.current:
						Vfx.current.spawn("hitSpark", r.x, r.y, float(r.z) + 30.0, {"sc": 1.2, "add": true})
		if m.at >= al:
			m.st = "wander"
			m.cd = float(T.atkCd)
		return false
	if m.st == "slam":
		set_anim(m, T.a.attack)
		if not m.hit and m.at >= float(T.slam.at):
			m.hit = true
			if T.slam.has("nuvem"):                # Lanterna: sopro de esporos onde o Jin estava
				gelo.rei.nuvem(Vector2(m.slamX, m.slamY), float(T.slam.nuvem), 1.8, m, -1.0, float(T.pow) * 0.5)
			elif Vfx.current:
				Vfx.current.spawn("groundSlam", m.slamX, m.slamY, 0, {"sc": 1.2, "layer": "ground", "alpha": 0.85})
			_snd_slam(_vol(m.slamX, m.slamY))
			if Vector2(P.x - m.slamX, (P.y - m.slamY) * 1.4).length() < float(T.slam.r):
				hit_player(m)
		if m.at >= float(T.slam.at) + 0.6:
			m.st = "chase" if aggro else "wander"
			m.cd = float(T.slam.cd)
		return false
	if m.st == "mag":
		gelo.magia(m, dt, aggro)
		return false
	if m.st == "attack":
		set_anim(m, T.a.attack)
		var al := anim_len(m, T.a.attack)
		if not m.hit and m.at >= al * float(T.hitAt):
			m.hit = true
			if T.has("gelo"):
				gelo.espinhos_do_corpo(m)
			if dist < float(T.atkR) + 22.0:
				hit_player(m)
		if m.at >= al:
			m.st = "chase" if aggro else "wander"
			m.cd = float(T.atkCd)
		return false
	var vx := 0.0
	var vy := 0.0
	if aggro:
		m.st = "chase"
		if T.has("gelo") and gelo.decide(m, dist, dpx, dpy, dt):
			return false
		if T.has("slam") and m.cd <= 0.0 and dist >= float(T.slam.min) and dist < float(T.slam.max) and not (player.stagger > 0.0):
			m.st = "slam"
			m.hit = false
			m.at = 0.0
			m.slamX = P.x
			m.slamY = P.y
			set_anim(m, T.a.attack)
			if Vfx.current:
				Vfx.current.spawn("targetMark", m.slamX, m.slamY, 0, {"sc": 1.0, "layer": "ground", "alpha": 0.8, "dura": anim_len(m, T.a.attack) * float(T.slam.get("at", T.get("hitAt", 0.6))) + 0.1})
			_snd_rumble(_vol(m.slamX, m.slamY))
			return false
		if dist < float(T.atkR) and m.cd <= 0.0 and not T.get("tatu", false) and not T.get("bambar", false) and not T.get("salao", false) and not (player.stagger > 0.0):
			m.st = "attack"
			m.hit = false
			set_anim(m, T.a.attack)
			m.fx = dpx
			m.fy = dpy
			if T.get("morcego", false):
				_guincho(m)
			_snd_claw(_vol(m.x, m.y))
			return false
		if dist > float(T.atkR) * 0.75:
			var l := maxf(0.0001, Vector2(dpx, dpy).length())
			var ve := float(T.chase) * (gelo.bravo() if T.has("gelo") else 1.0)
			vx = dpx / l * ve
			vy = dpy / l * ve
		if T.get("morcego", false) and m.cd > 0.0:       # entre um mergulho e outro, ronda em círculo
			var l := maxf(0.0001, Vector2(dpx, dpy).length())
			var gi := 1.0 if int(m.id) % 2 == 0 else -1.0
			var pu := clampf((l - 165.0) / 60.0, -1.0, 1.0)
			vx = (dpx / l * pu - dpy / l * gi) * 165.0
			vy = (dpy / l * pu + dpx / l * gi) * 125.0
	elif m.rv != null and not m.rv.dead and not day_off:
		var rdx: float = m.rv.x - m.x
		var rdy: float = m.rv.y - m.y
		var rd := Vector2(rdx, rdy * 1.4).length()
		if rd < float(T.atkR) + 24.0 and m.cd <= 0.0:
			m.st = "fight"
			m.hit = false
			m.at = 0.0
			set_anim(m, T.a.attack)
			return false
		var l := maxf(0.0001, Vector2(rdx, rdy).length())
		vx = rdx / l * float(T.chase) * 0.8
		vy = rdy / l * float(T.chase) * 0.8
		m.st = "wander"
	else:
		if m.st == "chase":
			m.st = "wander"
		m.wt -= dt
		var tdx: float = m.tx - m.x
		var tdy: float = m.ty - m.y
		var tl := Vector2(tdx, tdy).length()
		if m.wt <= 0.0 or tl < 6.0:
			if m.wt <= 0.0 and randf() < 0.45:
				m.wt = 1.0 + randf() * 2.0
				m.tx = m.x
				m.ty = m.y
			else:
				var a := randf() * TAU
				var r := 60.0 + randf() * 130.0
				m.tx = m.x + cos(a) * r
				m.ty = m.y + sin(a) * r
				m.wt = 2.0 + randf() * 3.0
		elif float(T.speed) > 0.0:
			vx = tdx / tl * float(T.speed)
			vy = tdy / tl * float(T.speed)
	# separação entre monstros
	for o in list:
		if is_same(o, m) or o.dead:
			continue
		var ox: float = m.x - o.x
		var oy: float = m.y - o.y
		var od := Vector2(ox, oy).length()
		if od > 0.0 and od < 44.0:
			vx += ox / od * 40.0
			vy += oy / od * 40.0
	if vx != 0.0 or vy != 0.0:
		var ok := move(m, vx * dt, vy * dt)
		if not ok and m.st == "wander":
			m.wt = 0.0
			if m.rv != null:
				m.rvBlk += dt
				if m.rvBlk > 0.7:
					m.rvBlk = 0.0
					m.rvNo = 3.0
					m.rv = null
		elif ok:
			m.rvBlk = 0.0
		m.fx = vx
		m.fy = vy
		if T.has("passada") and ok:
			m.passo = float(m.get("passo", 0.0)) + Vector2(vx, vy).length() * dt / float(T.passada)
		set_anim(m, T.a.chase if m.st == "chase" else T.a.walk)
	else:
		set_anim(m, T.a.idle)
	return false


# ---------- portais das 19h (fungos saem deles), fecham às 20h ou ao amanhecer ----------
func _portal_win(c: float) -> bool:
	return c >= PORTAL_OPEN_MIN and c < PORTAL_CLOSE_MIN


func _portal_dur(name: String) -> float:
	if Vfx.current == null or not Vfx.current.meta.has(name):
		return 0.0
	var d: Dictionary = Vfx.current.meta[name]
	return float(d.n) * float(d.ms) / 1000.0


func _portal_spawn_pos():
	var W := _world()
	var P: Vector2 = player.global_position
	for k in 30:
		var a := randf() * TAU
		var d := 480.0 + randf() * 420.0
		var x := P.x + cos(a) * d
		var y := P.y + sin(a) * d
		if x < 60 or y < 60 or x > W.x - 60 or y > W.y - 60:
			continue
		if river and river.zone_at(x, y) < 3:
			continue
		if not mon_free(x, y):
			continue
		if hill and hill.near(x, y):
			continue
		var close := false
		for p in portals:
			if Vector2(p.x - x, p.y - y).length() < 260.0:
				close = true
				break
		if close:
			continue
		return Vector2(x, y)
	return null


func _portal_open_all() -> void:
	for i in PORTAL_N:
		var pos = _portal_spawn_pos()
		if pos == null:
			continue
		var p := {"x": pos.x, "y": pos.y, "st": "opening", "t": 0.0, "emitLeft": 2, "nextEmit": 0.0, "idle": null}
		portals.append(p)
		if GameAudio.current:
			GameAudio.current.file("portalOpen", 1.0)
		if Vfx.current:
			Vfx.current.spawn("portalOpen", p.x, p.y, 0, {"sc": 0.9, "layer": "sorted", "alpha": 0.95})


func _portal_emerge(p: Dictionary) -> void:
	var k: String = FUNGO_KEYS[randi() % FUNGO_KEYS.size()]
	var x: float = p.x + (randf() * 40.0 - 20.0)
	var y: float = p.y + (randf() * 30.0 - 15.0)
	if GameAudio.current:
		GameAudio.current.file("spawnPop", 1.0)
	if Vfx.current:
		Vfx.current.spawn("spawnPop", x, y, 0, {"sc": 1.2, "layer": "ground", "alpha": 0.95})
	var m := spawn(k, x, y)
	if not m.is_empty():
		m.born = 0.0
		m.portal = true                     # missão "Portal na hora errada"


func _portal_update(dt: float) -> void:
	var c := clk
	var prev = _portal_prev
	_portal_prev = c
	var now_n := clk_night(c)
	if prev == null:
		if _portal_win(c) and portals.is_empty() and active_zone():
			_portal_open_all()
	else:
		var any_open := false
		for p in portals:
			if p.st != "closing":
				any_open = true
		if float(prev) < PORTAL_OPEN_MIN and c >= PORTAL_OPEN_MIN and not any_open:
			_portal_open_all()
		if (float(prev) < PORTAL_CLOSE_MIN and c >= PORTAL_CLOSE_MIN) or (clk_night(float(prev)) and not now_n):
			for p in portals:
				if p.st != "closing":
					p.st = "closing"
					p.t = 0.0
					if p.idle != null:
						p.idle.until = Vfx.current.clock if Vfx.current else 0.0
					if GameAudio.current:
						GameAudio.current.file("portalClose", 1.0)
					if Vfx.current:
						Vfx.current.spawn("portalClose", p.x, p.y, 0, {"sc": 0.9, "layer": "sorted", "alpha": 0.95})
	var i := portals.size() - 1
	while i >= 0:
		var p: Dictionary = portals[i]
		p.t += dt
		if p.st == "opening" and p.t >= _portal_dur("portalOpen"):
			p.st = "open"
			p.t = 0.0
			p.nextEmit = 0.6
			if Vfx.current:
				p.idle = Vfx.current.spawn("portalIdle", p.x, p.y, 0, {"sc": 0.9, "layer": "sorted", "alpha": 0.95, "until": Vfx.current.clock + 1e9})
		if p.st == "open" and p.emitLeft > 0:
			p.nextEmit -= dt
			if p.nextEmit <= 0.0:
				p.nextEmit = 1.4
				p.emitLeft -= 1
				_portal_emerge(p)
		if p.st == "closing" and p.t >= _portal_dur("portalClose"):
			if p.idle != null and Vfx.current:
				p.idle.until = Vfx.current.clock
			portals.remove_at(i)
		i -= 1


# ---------- desenho (drawMonster) ----------
func _make_node(m: Dictionary) -> void:
	var n := Node2D.new()
	n.name = "Mon%d" % m.id
	var sh := Sprite2D.new()
	sh.texture = _shadow_tex
	sh.visible = false
	n.add_child(sh)
	var halo := Sprite2D.new()
	halo.centered = false
	halo.region_enabled = true
	halo.visible = false
	halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var hm := ShaderMaterial.new()
	hm.shader = _halo_shader
	halo.material = hm
	n.add_child(halo)
	var spr := Sprite2D.new()
	spr.centered = false
	spr.region_enabled = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if not MON_T[m.t].get("liso", false) else CanvasItem.TEXTURE_FILTER_LINEAR
	spr.visible = false
	n.add_child(spr)
	if MON_T[m.t].get("boss", false):
		var es := Sprite2D.new()
		sh.texture = NightLights._radial(64, [[0.0, Color(0.03, 0.01, 0.0, 0.66)], [0.55, Color(0.03, 0.01, 0.0, 0.5)], [1.0, Color(0.03, 0.01, 0.0, 0)]])   # sombra de contato
		es.centered = false
		es.region_enabled = true
		es.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		es.visible = false
		var em := CanvasItemMaterial.new()
		em.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		es.material = em
		n.add_child(es)
		m.emit = es
	var bar := Node2D.new()
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.draw.connect(_draw_bar.bind(m, bar))
	n.add_child(bar)
	m.node = n
	m.spr = spr
	m.halo = halo
	m.shadow = sh
	m.bar = bar
	if ysort:
		ysort.add_child(n)


func _free_node(m: Dictionary) -> void:
	if m.has("node") and is_instance_valid(m.node):
		m.node.queue_free()


static func dir8(dx: float, dy: float) -> int:
	return posmod(int(round(atan2(dy, dx) / (PI / 4.0))) + 2, 8)


const TATU_ST := ["ruge", "garra", "golpe", "fecha", "rola", "abre", "tonteia"]
# tatu: devolve true quando está num golpe; andando, segue o caminho comum
func _tatu(m: Dictionary, dt: float, live: bool, dist: float, dpx: float, dpy: float, P: Vector2) -> bool:
	var T: Dictionary = MON_T[m.t]
	var v := _vol(m.x, m.y)
	m.crola = float(m.get("crola", 1.2)) - dt
	match str(m.st):
		"ruge":
			set_anim(m, "Roar")
			if not m.hit and m.at > 0.22:
				m.hit = true
				player.shake = maxf(player.shake, 0.16 * v)
				if GameAudio.current and v > 0.02:
					GameAudio.current.tone(190, 78, 0.6, 0.12 * v, "sawtooth")
					GameAudio.current.hit(0.5, 0.09 * v, 1500, 320, 0.8)
			if m.at >= anim_len(m, "Roar"):
				m.st = "chase"
				m.cd = 0.1
			return true
		"garra", "golpe":
			var duplo: bool = m.st == "golpe"
			var nome := "Slam" if duplo else "Claw"
			set_anim(m, nome)
			if m.at < 0.28:
				m.fx = dpx
				m.fy = dpy
				if duplo and dist > 46.0:          # avança no golpe duplo
					var l := maxf(0.0001, Vector2(dpx, dpy).length())
					move(m, dpx / l * 130.0 * dt, dpy / l * 130.0 * dt)
			if not m.hit and m.at >= (0.44 if duplo else 0.30):
				m.hit = true
				var u := Vector2(m.fx, m.fy).normalized()
				var c := Vector2(m.x, m.y) + u * (44.0 if duplo else 36.0)
				if duplo:
					if Vfx.current:
						Vfx.current.spawn("groundSlam", c.x, c.y, 0, {"sc": 1.25, "layer": "ground", "alpha": 0.85})
					_snd_slam(v)
					player.shake = maxf(player.shake, 0.16 * v)
				if live and Vector2(P.x - c.x, (P.y - c.y) * 1.4).length() < (96.0 if duplo else 74.0):
					hit_player(m, float(T.pow) * (1.25 if duplo else 1.0))
			if m.at >= anim_len(m, nome):
				m.st = "chase"
				m.cd = float(T.atkCd) * (1.3 if duplo else 1.0)
			return true
		"fecha":
			set_anim(m, "Curl")
			if m.at >= anim_len(m, "Curl") + 0.12:
				m.st = "rola"
				m.at = 0.0
				m.rt = 1.7
				m.pinga = 0
				m.giro = 0.0
				m.hit = false
				m.po = 0.0
				var u := Vector2(dpx, dpy).normalized()
				m.ru = u
				set_anim(m, "Ball")
				_snd_rumble(v)
			return true
		"rola":
			set_anim(m, "Ball")
			m.rt = float(m.rt) - dt
			var u: Vector2 = m.ru
			if int(m.pinga) == 0 and m.rt > 1.0:         # no começo ainda corrige um pouco a mira
				u = u.slerp(Vector2(dpx, dpy).normalized(), minf(1.0, dt * 1.1)) if u.dot(Vector2(dpx, dpy).normalized()) > -0.2 else u
				m.ru = u
			var ve := 345.0 * minf(1.0, (1.7 - m.rt) * 4.0 + 0.25) * clampf(float(m.rt) * 3.0, 0.35, 1.0)
			var d := u * ve * dt
			var bx := mon_free(m.x + d.x + signf(d.x) * 22.0, m.y)
			var by := mon_free(m.x, m.y + d.y + signf(d.y) * 12.0)
			if bx and by and move(m, d.x, d.y):
				pass
			else:                                        # bateu na parede: quica uma vez, na segunda fica tonto
				m.pinga = int(m.pinga) + 1
				player.shake = maxf(player.shake, 0.18 * v)
				_snd_slam(v)
				if Vfx.current:
					Vfx.current.spawn("bDust", m.x, m.y, 10, {"sc": 1.2})
				if int(m.pinga) >= 2:
					m.st = "tonteia"
					m.at = 0.0
					set_anim(m, "Dizzy")
					m.crola = randf_range(3.5, 5.5)
					return true
				m.ru = Vector2(-u.x if not bx else u.x, -u.y if not by else u.y)
				m.hit = false
			m.fx = m.ru.x
			m.fy = m.ru.y
			m.giro = fposmod(float(m.giro) + ve * dt / 36.0 * (1.0 if m.ru.x >= 0.0 else -1.0), TAU)
			m.z = absf(sin(float(m.giro) * 1.5)) * 3.0
			m.po = float(m.po) - dt
			if m.po <= 0.0 and Vfx.current:
				m.po = 0.13
				Vfx.current.spawn("dashDust", m.x - m.ru.x * 26.0, m.y - m.ru.y * 12.0, 4, {"sc": 0.9})
			if live and not m.hit and dist < 58.0:
				m.hit = true
				hit_player(m, float(T.pow) * 1.15)
			if m.rt <= 0.0:
				m.st = "abre"
				m.at = 0.0
				m.crola = randf_range(3.5, 5.5)
			return true
		"abre":
			m.z = 0.0
			set_anim(m, "Open")
			if m.at >= anim_len(m, "Open"):
				m.st = "chase"
				m.cd = 0.3
			return true
		"tonteia":                               # de barriga no chão: a hora de bater
			m.z = 0.0
			set_anim(m, "Dizzy")
			if m.at >= 1.9:
				m.st = "chase"
				m.cd = 0.2
				m.at = 0.0
			return true
	var pega: bool = live and player.jump_z < 60.0 and not player.stagger > 0.0 and (dist < float(T.sense) or m.prov > 0.0)
	if not pega:
		return false
	if not m.get("rugiu", false):
		m.rugiu = true
		m.st = "ruge"
		m.at = 0.0
		m.hit = false
		m.fx = dpx
		m.fy = dpy
		return true
	if m.cd <= 0.0 and dist < float(T.atkR):
		m.st = "golpe" if randf() < 0.4 else "garra"
		m.at = 0.0
		m.hit = false
		m.fx = dpx
		m.fy = dpy
		_snd_claw(v)
		return true
	if m.crola <= 0.0 and dist > 130.0:
		m.st = "fecha"
		m.at = 0.0
		m.fx = dpx
		m.fy = dpy
		return true
	return false


# morcego: pendurado -> acorda (e chama os de perto) -> voa. Devolve true enquanto não voa.
func _morcego(m: Dictionary, dt: float, live: bool, dist: float, dpx: float, dpy: float) -> bool:
	var T: Dictionary = MON_T[m.t]
	if m.st == "pendura" or m.st == "solta":
		m.kvx = 0.0
		m.kvy = 0.0
	if m.st == "pendura":
		set_anim(m, "Hang")
		m.z = float(m.alto)
		if m.has("acorda"):
			m.acorda = float(m.acorda) - dt
		if live and (dist < 185.0 or float(m.get("acorda", 1.0)) <= 0.0):
			m.st = "solta"
			m.sai = 0.75
			_guincho(m)
			for o in list:
				if o.t == m.t and o.st == "pendura" and not o.has("acorda") and Vector2(o.x - m.x, o.y - m.y).length() < 520.0:
					o.acorda = randf_range(0.15, 0.8)
		return true
	if m.st == "solta":                          # abre os olhos, abre as asas e mergulha da parede (folha "se soltando")
		m.sai = float(m.sai) - dt
		m.an = "Wake"
		m.at = 0.75 - float(m.sai)
		if m.sai > 0.47:
			m.z = float(m.alto) + sin(time * 60.0) * 1.0
		else:
			m.z = move_toward(m.z, float(T.fly) - 14.0, 150.0 * dt)
			if m.sai <= 0.18 and m.has("lado"):
				m.erase("lado")
				m.fx = dpx
				m.fy = dpy
			if m.sai <= 0.0:
				m.st = "chase"
				m.cd = randf_range(0.2, 0.9)
				set_anim(m, "Dive")
		return true
	m.erase("lado")
	var alvo := float(T.fly) + sin(time * 4.2 + m.id) * 9.0
	if m.st == "attack" and not m.hit:           # o mergulho: desce até o Jin enquanto abre a boca
		alvo = 16.0
		var l := maxf(0.0001, Vector2(dpx, dpy).length())
		if l > 20.0:
			move(m, dpx / l * 150.0 * dt, dpy / l * 150.0 * dt)
	m.z = move_toward(m.z, alvo, (170.0 if m.st == "attack" else 85.0) * dt)
	return false


func _guincho(m: Dictionary) -> void:
	var v := _vol(m.x, m.y)
	if GameAudio.current and v > 0.02:
		GameAudio.current.tone(5200, 3400, 0.09, 0.035 * v, "triangle")
		get_tree().create_timer(0.11).timeout.connect(func(): GameAudio.current.tone(5800, 3900, 0.07, 0.028 * v, "triangle"))


# batida da slime raivosa (0 a 1): duas pancadas, como um coração
func pulso(m: Dictionary) -> float:
	if m.dead:
		return 0.0
	var f := fposmod(float(m.get("bate", 0.0)), 1.0)
	return maxf(exp(-pow((f - 0.18) / 0.10, 2.0)), 0.7 * exp(-pow((f - 0.46) / 0.11, 2.0)))


func _draw_mon(m: Dictionary) -> void:
	var T: Dictionary = MON_T[m.t]
	if T.get("mestre", false):
		return
	var n: Node2D = m.node
	var spr: Sprite2D = m.spr
	var sk := sheet_key(m)
	var me: Dictionary = meta.get(sk, {})
	var anims: Dictionary = me.get("anims", {})
	var an: Dictionary = anims.get(m.an, anims.get(T.a.idle, {}))
	var x := roundf(m.x)
	var y := roundf(m.y)
	n.position = Vector2(x, y)
	var a: float = m.fade * m.born
	if not m.dead and m.hurtT > 0.0 and int(floor(m.hurtT * 22.0)) % 2 == 1:
		a *= 0.45
	if m.dead and T.get("revive", false):
		a = 1.0
	var tex: Texture2D = _tex_for(_anim_file(sk, an)) if not an.is_empty() else null
	var vis := tex != null and a > 0.01
	# fora da tela (addMonsterItems: -160..vw+160, -60..vh+200): não desenha
	if vis and main:
		var v: Rect2 = main._view_rect()
		if x < v.position.x - 160 or x > v.end.x + 160 or y < v.position.y - 60 or y > v.end.y + 200:
			vis = false
	spr.visible = vis
	m.halo.visible = false
	if m.has("emit"):
		m.emit.visible = false
	m.shadow.visible = vis and T.has("shadow")
	m.bar.visible = vis
	if not vis:
		if m.has("pedra_spr"):
			m.pedra_spr.visible = false
		return
	var C: float = float(an.get("cell", me.cell))
	var sc: float = float(T.sc) * float(an.get("sc", 1.0)) * float(m.get("tam", 1.0))      # tam: fera marcada da caça, maior
	var once: bool = m.dead or m.an == T.a.attack or (T.a.has("wake") and m.an == T.a.wake) or (m.an == T.a.hurt and T.a.hurt != T.a.idle) or (T.get("tatu", false) and m.an in ["Roar", "Curl", "Open", "Slam"]) or (T.get("bambar", false) and m.an in ["Open", "Close", "Warn"]) or m.an == "Wake"
	var fps: float = float(an.get("fps", T.fps))
	var f := int(floor(m.at * fps))
	if m.has("passo") and (m.an == T.a.walk or (T.has("passada") and m.an == T.a.chase)):              # o quadro segue o chão andado: a perna nunca escorrega
		f = int(floor(fposmod(float(m.passo), 1.0) * int(an.n)))
	f = mini(int(an.n) - 1, f) if once else f % int(an.n)
	var col: int = int(an.seq[f]) if an.has("seq") else int(an.get("c0", 0)) + f
	var row := 0
	var flip := false
	if T.kind == "dir4":
		row = (3 if m.fx > 0 else 2) if absf(m.fx) > absf(m.fy) else (1 if m.fy < 0 else 0)
	elif T.kind == "dir8":
		row = int(m.lado) if m.has("lado") else dir8(m.fx, m.fy if (m.fx != 0.0 or m.fy != 0.0) else 1.0)
		if me.get("esp", false) and row > 4:           # folha com 5 vistas: SO, O e NO são o espelho
			row = 8 - row
			flip = true
	elif T.kind != "one":
		flip = m.fx < 0
	var gy: float = float(an.get("ground", T.get("ground", me.get("ground", C))))
	var cx: float = float(an.get("cx", T.get("cx", me.get("cx", C / 2.0))))
	var z: float = roundf(m.z)
	spr.texture = tex
	spr.region_rect = Rect2(col * C, row * C, C, C)
	spr.scale = Vector2(-sc if flip else sc, sc)
	spr.offset = Vector2(-cx, -gy)
	spr.position = Vector2(0, -z)
	if m.has("brota"):                         # só o que já saiu da terra
		var bu := 1.0 - pow(1.0 - clampf(float(m.brota), 0.0, 1.0), 2.0)
		var bh := (gy - 26.0) * bu
		spr.region_rect = Rect2(col * C, row * C + 26.0, C, maxf(1.0, bh))
		spr.offset = Vector2(-cx, -bh)
		spr.position.x = sin(float(m.brota) * 40.0) * 2.0 * (1.0 - bu)
	spr.modulate.a = a
	if T.get("morcego", false):
		spr.rotation = 0.0
	if T.get("tatu", false):
		var bola: bool = m.an == "Ball"
		spr.rotation = float(m.get("giro", 0.0)) if bola else 0.0
		if bola:                                 # gira em volta do meio da bola
			spr.offset = Vector2(-cx, -148.0)
			spr.position.y = -z - (gy - 148.0) * sc
		elif m.an == "Idle" or m.an == "Dizzy":
			spr.scale.y = sc * (1.0 + 0.018 * sin(time * 2.6 + m.id))
	if T.get("morcego", false):
		spr.rotation = clampf(m.deadT * 5.0, 0.0, 1.9) * (1.0 if int(m.id) % 2 == 0 else -1.0) if m.dead else 0.0      # cai rodando
	if T.get("bambar", false):
		bambar.desenha(m, spr, sc)
	if T.get("salao", false):
		salao.desenha(m, spr, sc, get_process_delta_time())
	if T.get("raiva", false):                    # raivosa: pulsa em amarelo, mais depressa quando persegue
		var pu := pulso(m)
		spr.modulate = Color(0.90 + 0.42 * pu, 0.80 + 0.50 * pu, 0.72 + 0.30 * pu, a)
	if m.has("pedra_spr"):
		_pedra_desenha(m, spr)
	if m.has("emit"):
		if boss:
			boss.emit(m, spr, m.emit, a)
	if T.has("shadow"):
		var sr: float = float(T.shadow) * (0.8 if T.has("fly") else 1.0)
		m.shadow.position = Vector2(0, -20.0 * sc / 1.35 if T.get("boss", false) else 1.0)
		m.shadow.scale = Vector2(sr * 2.0 / 64.0, float(T.shadow) * 0.64 / 21.0) if not T.get("boss", false) else Vector2(sr * 2.7, sr * 0.95) / 64.0
		m.shadow.modulate.a = a
	# monHalo: brilho do contorno no ataque (laranja) ou nos que brilham (âmbar)
	var hc = null
	var bh = boss.halo(m, a) if (T.get("boss", false) and boss and not m.dead and a > 0.05) else null
	if bh != null:
		hc = bh
	elif not m.dead and a > 0.05:
		if m.has("aliada"):
			hc = [Color("#f3efff"), (0.65 + 0.25 * sin(time * 5.0)) * a, 3.5]
		elif T.get("raiva", false):
			hc = [Color("#ffdf3a"), (0.25 + 0.75 * pulso(m)) * a, 2.0 + 3.0 * pulso(m)]
		elif m.st == "slam" or m.st == "fight" or m.st == "mag" or (m.an == T.a.attack and not (m.t == "cr_slime" and m.st == "wander")) or m.st == "dura":
			hc = [Color("#ff7a2a") if not T.has("gelo") and m.st != "dura" else Color("#6fd8ff"), 0.9 * a, 3.0]
		elif m.has("marcada"):                    # fera marcada da caça: contorno dourado que pulsa
			hc = [Color("#ffcf5c"), (0.55 + 0.3 * sin(time * 4.0)) * a, 3.0]
		elif T.has("glow"):
			hc = [Color("#ffd27a") if not T.has("gelo") else Color("#8fe4ff"), 0.28 * a, 2.0]
	if hc != null:
		var h: Sprite2D = m.halo
		h.visible = true
		h.texture = tex
		h.region_rect = spr.region_rect
		h.scale = spr.scale
		h.offset = spr.offset
		h.position = spr.position
		h.rotation = spr.rotation
		h.skew = spr.skew
		var rs := maxf(1.0, roundf(float(hc[2]) * C / (C * sc) * 4.0) / 4.0)
		var mat: ShaderMaterial = h.material
		mat.set_shader_parameter("col", hc[0])
		mat.set_shader_parameter("amp", hc[1])
		mat.set_shader_parameter("rad", rs)
		var ts := tex.get_size()
		mat.set_shader_parameter("region", Vector4(col * C / ts.x, row * C / ts.y, C / ts.x, C / ts.y))
	m.bar.queue_redraw()


# __monBar: barra de vida (Pixel UI pack 3) por 3 s depois de um golpe, com "Nv N"
var _bar_tex: Texture2D
var _bar_font: SystemFont
func _draw_bar(m: Dictionary, c: Node2D) -> void:
	if m.dead or float(m.barUntil) <= 0.0:
		return
	var left: float = float(m.barUntil) - time
	if left <= 0.0:
		return
	if _bar_tex == null:
		_bar_tex = load("res://assets/ui/ftxt_bar.png")
		_bar_font = SystemFont.new()
		_bar_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "serif"])
		_bar_font.font_weight = 700
		_bar_font.multichannel_signed_distance_field = true
	var T: Dictionary = MON_T[m.t]
	var mx := maxf(maxf(float(T.hp), float(m.get("hpMax", 0.0))), 1.0)
	var r := clampf(m.hp / mx, 0.0, 1.0)
	m.barShow = r if not m.has("barShow") else float(m.barShow) + (r - float(m.barShow)) * 0.25
	var BW := 32.0
	var BH := 5.0
	var w := roundf(BW * 1.5)
	var h := roundf(BH * 1.5)
	var x0 := roundf(-w / 2.0)
	var y0 := roundf(-float(m.z) - float(T.get("markZ", 30)) * 1.6 - 14.0)
	var al := minf(1.0, left / 0.4) * float(m.fade)
	c.draw_texture_rect_region(_bar_tex, Rect2(x0, y0, w, h), Rect2(0, 0, BW, BH), Color(1, 1, 1, al))
	Poderes.selo(c, Poderes.do_monstro(m), Vector2(x0 + w + 10.0, y0 + h / 2.0), 9.0, al)
	var fw := roundf(BW * float(m.barShow))
	if fw > 0:
		c.draw_texture_rect_region(_bar_tex, Rect2(x0, y0, roundf(fw * 1.5), h), Rect2(0, BH, fw, BH), Color(1, 1, 1, al))
	if Loot.ef("ver_vida") > 0.0:                 # Guia dos Monstros
		var tv := "%d / %d" % [ceili(m.hp), roundi(mx)]
		var pv := Vector2(-_bar_font.get_string_size(tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x / 2.0, y0 - 3.0)
		c.draw_string_outline(_bar_font, pv, tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color(0.1, 0.05, 0.02, al))
		c.draw_string(_bar_font, pv, tv, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.95, 0.8, al))
	if m.has("lv"):
		var jl: int = levels.lv if levels else 1
		var txt := "Nv %d" % int(m.lv)
		var tw := _bar_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var pos := Vector2(x0 - 2 - tw, y0 + h / 2.0 + 3.0)
		c.draw_string_outline(_bar_font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0x1a / 255.0, 0x0e / 255.0, 0x06 / 255.0, al))
		var col := Color("#ff7a55") if int(m.lv) > jl else (Color("#9fe8a0") if int(m.lv) < jl else Color("#fff3c4"))
		col.a = al
		c.draw_string(_bar_font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


# monstros projetam sombra no chão e escurecem dentro da sombra das árvores (GSH_REC_KINDS tem o 20)
func gsh_cast(sp: ShadowPass) -> void:
	for m in list:
		var spr: Sprite2D = m.spr
		if not spr.visible:
			continue
		sp.add_sprite(m.node, spr, m.y - (16.0 if m.t == "besouro" else 0.0), spr.modulate.a, false, true)
		sp.add_owner(m.node, m.x, m.y, [spr])


# ---------- sons (sfxHitJin, sfxHitMon, sfxMonDeath, sfxMonClaw, sfxSlam, sfxRootRumble) ----------
func _snd_hit_jin() -> void:
	var au := GameAudio.current
	if au == null or au.file("hitJin", 1.0):
		return
	au.hit(0.2, 0.26, 500, 120, 0.8, "lowpass")
	au.tone(260, 80, 0.18, 0.1, "square")


func _snd_hit_mon(v: float, luta: bool) -> void:
	var au := GameAudio.current
	if au == null or v <= 0.0 or not au.gate("hit", 3, 0.12, 0.2):
		return
	if au.file("hitLuta" if luta else "hitMon", v):
		return
	au.hit(0.12, (0.1 if luta else 0.13) * v, 700 if luta else 1400, 280 if luta else 500, 1.2)
	if not luta:
		au.tone(300, 120, 0.1, 0.05 * v, "square")


func _snd_death(v: float) -> void:
	var au := GameAudio.current
	if au == null or v <= 0.0 or not au.gate("mdeath", 2, 0.3, 0.6):
		return
	if au.file("monDeath", v):
		return
	au.tone(300, 50, 0.55, 0.15 * v, "sawtooth")
	au.hit(0.4, 0.14 * v, 600, 100, 0.9, "lowpass")


func _snd_claw(v: float) -> void:
	var au := GameAudio.current
	if au == null or v <= 0.0 or not au.gate("claw", 2, 0.2, 0.25):
		return
	if au.file("monClaw", v):
		return
	au.hit(0.16, 0.13 * v, 1100, 380, 1.6)


func _snd_slam(v: float) -> void:
	var au := GameAudio.current
	if au == null or v <= 0.0 or not au.gate("slam", 1, 0.6, 0.6):
		return
	if au.file("slam", v):
		return
	au.tone(110, 35, 0.5, 0.28 * v, "sine")
	au.hit(0.55, 0.28 * v, 400, 60, 0.8, "lowpass")


func _snd_rumble(v: float) -> void:
	var au := GameAudio.current
	if au == null or v <= 0.0 or not au.gate("rumble", 1, 1.0, 1.0):
		return
	if au.file("rumble", v * 0.7):
		return
	au.tone(60, 40, 0.9, 0.18 * v, "sine")
	au.hit(0.9, 0.11 * v, 220, 90, 0.7, "lowpass")
