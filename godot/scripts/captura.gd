extends Node
# Rede de insetos e vara de pesca. O botão do balão vira a rede perto de um inseto e a vara na beira do rio (hud.gd: com_quem, icone_acao).
# Rede: andando (sem correr) os bichos deixam chegar; um anel se fecha e o segundo toque, na hora do anel dourado, captura.
# Vara: segurar mede o arremesso; quando a boia afunda, um toque fisga; depois segurar puxa e soltar alivia a linha.
# Bichos e peixes em data/captura.json. A rede e a vara vêm da primeira missão da Rosa e do Seu Bento. (sem class_name: entra em atualização)
const ALCANCE := 104.0
const BOM := [13.0, 25.0]              # raio do anel que captura
const LINHA := 5.0
const DIRS := [Vector2(0, -1), Vector2(0.72, -0.62), Vector2(1, 0), Vector2(0.72, 0.62), Vector2(0, 1), Vector2(-0.72, 0.62), Vector2(-1, 0), Vector2(-0.72, -0.62)]

var main: Node
var player: Node2D
var ms: Node
var d: Dictionary
var ponta: Array
var t := 0.0
var est := ""                          # "", mira, golpe, forca, voa, espera, luta, volta, mostra
var _t0 := 0.0
var _alvo := {}                        # {b: bicho, esp, tipo}
var _agua = null                       # {dir, a, b}: água à frente
var _tx := {}
var _mundo: Node2D
var _k := 0.0
var _boia := Vector2.ZERO
var _de := Vector2.ZERO
var _para := Vector2.ZERO
var _fisga := 0.0                      # quando a boia afunda
var _belisca: Array = []
var _peixe := {}
var _tensao := 0.0
var _ganho := 0.0
var _puxao := 0.0
var _px_puxao := 0.0
var _folga := 0.0
var _solta := []                       # bichos voltando ao voo depois da mira
var _segura := false
var _dica := {}
var _achou := {}                       # o que acabou de pegar {ic, nome, t}
var _larga_t := 0.0
var _gotas: Array = []
var _ve := 0.0
var _carretel: AudioStreamPlayer        # som do vídeo do Samuel (tools/sons_pesca.py)
var _ouve := 0.0


func _ready() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://data/captura.json"))
	ponta = JSON.parse_string(FileAccess.get_file_as_string("res://data/ferramentas.json")).ponta
	_mundo = Node2D.new()
	_mundo.name = "CapturaMundo"
	_mundo.z_index = 61
	_mundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mundo.draw.connect(_desenha)
	(main._glow_layer if main._glow_layer else self).add_child(_mundo)      # acima do escurecer da noite, como a luz dos vaga-lumes
	_carretel = AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://assets/sfx/pesca_carretel.ogg").duplicate()
	s.loop = true
	_carretel.stream = s
	_carretel.bus = "SFX"
	_carretel.volume_db = -60.0
	add_child(_carretel)


func _exit_tree() -> void:
	Insects.calma = 1.0


func tem(k: String) -> bool:
	return ms.tem.has(k)


func ocupado() -> bool:
	return est != ""


func perto() -> bool:
	return est == "" and ms.ui == null and (not _alvo.is_empty() or _agua != null)


func icone() -> String:
	if est in ["mira", "golpe"] or (est == "" and not _alvo.is_empty()):
		return "rede"
	return "vara"


func _folha(k: String) -> Texture2D:
	var n := "%s_%d" % [k, player.dir]
	if not _tx.has(n):
		if _tx.size() > 5:
			_tx.clear()
		_tx[n] = load("res://assets/jin/%s.webp" % n)
	return _tx[n]


func _pose(k: String, q: int) -> void:
	player.ferramenta = {"tex": _folha(k), "f": q}


func _entra(e: String) -> void:
	est = e
	_t0 = t


func _sai() -> void:
	est = ""
	player.ferramenta = null
	player.special = false
	if not _alvo.is_empty():
		_larga(_alvo)
	_alvo = {}


func _som(f0: float, f1: float, dur: float, vol := 0.05, tipo := "sine") -> void:
	if GameAudio.current:
		GameAudio.current.tone(f0, f1, dur, vol, tipo)


func _toca(n: String, db := -7.0, tom := 1.0) -> void:
	if GameAudio.current and GameAudio.current.sfx_level > 0.0:
		GameAudio.current._play_stream(load("res://assets/sfx/%s.ogg" % n), db, tom * (0.97 + randf() * 0.06))


# o carretel gira enquanto a linha corre: mais grave e devagar com o peixe pesado, acelera no puxão
func _roda(dt: float) -> void:
	var on: bool = (est == "luta" and (_segura or _puxao > 0.0)) or (est == "volta" and t - _t0 < 0.3)
	_ouve = move_toward(_ouve, 1.0 if on else 0.0, dt * 9.0)
	if _ouve > 0.0 and GameAudio.current and GameAudio.current.sfx_level > 0.0:
		if not _carretel.playing:
			_carretel.play()
		_carretel.volume_db = linear_to_db(_ouve * 0.42)
		_carretel.pitch_scale = lerpf(_carretel.pitch_scale, (1.32 if _puxao > 0.0 else 1.08 - 0.22 * _tensao), 1.0 - exp(-dt * 10.0))
	elif _carretel.playing:
		_carretel.stop()


func _agua_som(vol := 0.12) -> void:
	if GameAudio.current:
		GameAudio.current.hit(0.28, vol, 900.0, 320.0, 0.8)


func _ensina(k: String, txt: String) -> void:
	if int(_dica.get(k, 0)) < 2:
		_dica[k] = int(_dica.get(k, 0)) + 1
		main.hud_node.toast(txt)


func hora() -> float:
	return Rotina.hora(main.solar)


func chove() -> bool:
	return (main.solar.weather_code >= 51 and main.solar.weather_code <= 99) or main.solar.precip >= 0.2


func _sala() -> String:
	return str(main.torre.interior.sala) if main.torre and main.torre.ativo and main.torre.interior else "bosque"


# ---------------------------------------------------------------- o que está por perto
func _bichos() -> Array:                 # [[lista de insetos, relógio], [grilos]]
	var s := _sala()
	if s == "bosque":
		return [main.insects, main.small]
	if s == "reino" and main.torre.interior.cidade and main.torre.interior.cidade.vida:
		return [main.torre.interior.cidade.vida.insetos, main.torre.interior.cidade.vida.grilos]
	return []


func _relogio(n: Node) -> float:
	return (Time.get_ticks_msec() - n._t0) * 0.001


func rara(b: Dictionary, esp: String) -> bool:      # uma em cada trinta, sorteada por dia
	if not b.has("homeX") or not d.bichos[esp].has("rara"):
		return false
	return hash("%d,%d,%s" % [int(b.homeX), int(b.homeY), Time.get_date_string_from_system()]) % (ms.rara_em(esp) if ms.has_method("rara_em") else 30) == 0


func _procura() -> Dictionary:
	var P := player.global_position
	var l := _bichos()
	if l.is_empty():
		return {}
	var melhor := {}
	var md := ALCANCE
	var cl := _relogio(l[0])
	for b in l[0].list:
		if not d.bichos.has(b.species) or not b.has("tela") or cl - float(b.tela_t) > 0.2 or b.has("pego"):
			continue
		var q := Vector2(b.tela.x, b.chao)
		var k := Vector2(q.x - P.x, (q.y - P.y) * 1.15).length()
		if k < md:
			md = k
			melhor = {"b": b, "esp": b.species, "n": l[0], "d": k}
	for g in l[1].grilos:
		if g.state < 0 or not g.has("node") or not g.node.visible:
			continue
		var k := Vector2(g.x - P.x, (g.y - P.y) * 1.15).length()
		if k < md - 12.0:
			md = k
			melhor = {"b": g, "esp": "grilo", "n": l[1], "d": k}
	return melhor


func _onde(a: Dictionary) -> Vector2:
	return Vector2(a.b.x, a.b.y - 9.0) if a.esp == "grilo" else a.b.tela


var _lago: Image = null                 # Catarata: a água do lago (assets/catarata/catarata_agua.png, na arte em 552,0)
const LAGO_EM := Vector2(552, 0)
func _funda(p: Vector2) -> bool:
	if _sala() == "catarata":
		if _lago == null:
			_lago = (load("res://assets/catarata/catarata_agua.png") as Texture2D).get_image()
			if _lago.is_compressed():
				_lago.decompress()
		var q := Interior.na_arte("catarata", p) - LAGO_EM
		if q.y < 760.0 or q.x < 0 or q.x >= _lago.get_width() or q.y >= _lago.get_height():     # embaixo da queda não se pesca
			return false
		if q.y + LAGO_EM.y > 1150.0:                     # o riacho da ponte para baixo é raso
			return false
		return _lago.get_pixel(int(q.x), int(q.y)).a > 0.5
	return main.river.foot_zone(p.x, p.y) <= 2


func _ve_agua():
	var cat := _sala() == "catarata"
	if not cat and (_sala() != "bosque" or not main.river):
		return null
	var P := player.global_position
	if cat:
		if _funda(P):
			return null
	elif P.x > main.river.RIVER_W or P.y > main.river.RIVER_H or main.river.foot_zone(P.x, P.y) <= 3:
		return null
	for i in [0, 1, -1, 2, -2]:
		var k: int = posmod(player.dir + i, 8)
		var a := -1.0
		var b := -1.0
		for n in range(3, 22):
			var r := n * 12.0
			if _funda(P + DIRS[k] * r):
				if a < 0.0:
					a = r
				b = r
			elif a >= 0.0:
				break
		if a > 0.0 and a < 86.0 and b - a >= 36.0:
			return {"dir": k, "a": a + 12.0, "b": b - 10.0}
	return null


# ---------------------------------------------------------------- toques
func toque() -> void:
	match est:
		"":
			if not _alvo.is_empty():
				_mira()
			elif _agua != null:
				player.dir = _agua.dir
				player.special = true
				_k = 0.0
				_entra("forca")
				_toca("pesca_vai", -10.0)
				_ensina("forca", "Segure para medir a distância e solte para arremessar.")
		"mira":
			_golpeia()
		"espera":
			_puxa_boia()


func _mira() -> void:
	var b: Dictionary = _alvo.b
	var P := player.global_position
	var q := _onde(_alvo)
	player.dir = player._direction_index(Vector2(q.x, b.y if _alvo.esp == "grilo" else b.chao) - P)
	player.special = true
	if _alvo.esp == "grilo":
		b.preso = true
		b.state = 0
	else:
		b.preso = {"x": b.tela.x, "y": b.chao, "alt": b.chao - b.tela.y, "k": 0.0}
	_alvo.calmo = not b.has("scare_at") or _relogio(_alvo.n) - float(b.scare_at) > 6.0
	_alvo.rara = rara(b, _alvo.esp)
	_entra("mira")
	_som(520, 660, 0.10, 0.03)
	_ensina("mira", "Toque quando o anel encostar no círculo dourado.")


func _anel() -> float:
	return lerpf(66.0, 7.0, fposmod((t - _t0) / (float(d.bichos[_alvo.esp].anel) * (1.3 if tem("redeseda") else 1.0)), 1.0))      # a rede de seda da Rosa fecha mais devagar


func _golpeia() -> void:
	if t - _t0 < 0.25:
		return
	var r := _anel()
	_alvo.ok = r >= BOM[0] and r <= BOM[1]
	_alvo.lugar = _onde(_alvo)
	_entra("golpe")
	_som(300, 760, 0.16, 0.03, "triangle")


func _larga(a: Dictionary) -> void:                  # solta o bicho: grilo pula, inseto volta ao voo
	if a.esp == "grilo":
		a.b.preso = false
		a.b.next = 0.0
	elif a.b.has("preso"):
		_solta.append(a.b)


# ---------------------------------------------------------------- pesca
func _sorteia() -> Dictionary:
	var h := hora()
	var l := []
	var soma := 0.0
	var onde := "catarata" if _sala() == "catarata" else "rio"
	for k in d.peixes:
		var p: Dictionary = d.peixes[k]
		var w := float(p.peso)
		if str(p.get("onde", "rio")) != onde:              # truta e peixe-cristal só na Catarata
			continue
		if p.has("h"):
			var a := float(p.h[0])
			var b := float(p.h[1])
			if not (h >= a and h < b if a < b else h >= a or h < b):
				continue
		if p.get("chuva", false) and not chove():
			continue
		if p.get("lenda", false) and not ms.pede_peixe(k):  # o pirarucu lendário só aparece para quem procura
			continue
		if p.has("missao"):                              # bota e garrafa só vêm quando alguém procura
			if not ms.pede_peixe(k):
				continue
		elif ms.pede_peixe(k):
			w *= 2.0
		l.append([k, w])
		soma += w
	var x := randf() * soma
	for e in l:
		x -= e[1]
		if x <= 0.0:
			return _faz_peixe(e[0])
	return _faz_peixe("truta" if onde == "catarata" else "lambari")


func _faz_peixe(k: String) -> Dictionary:
	var p: Dictionary = d.peixes[k]
	var g := pow(randf(), 1.6)
	var v: int = ms.valente(k) if ms.has_method("valente") else 0      # missão que pede o peixe valente: ele foge de novo antes de cansar
	if v > 0:
		g = maxf(g, 0.75)
	return {"k": k, "nome": p.nome, "cm": int(round(lerpf(p.cm[0], p.cm[1], g))), "f": minf(0.95, float(p.forca) * (0.9 + 0.25 * g)), "valente": v, "vezes": 0}


func _arremessa() -> void:
	_para = player.global_position + DIRS[player.dir] * lerpf(_agua.a, _agua.b, _k)
	if not _funda(_para):
		_para = player.global_position + DIRS[player.dir] * (float(_agua.a) + 8.0)
	_entra("voa")
	_toca("pesca_lanca")


func _espera() -> void:
	_entra("espera")
	_peixe = _sorteia()
	var q := t + 2.2 + randf() * 4.2 * (0.7 if chove() else 1.0)
	if Loot.efe != null:                              # isca e colar de pérolas
		q = t + (q - t) * Loot.efe.espera_do_peixe()
	_belisca = []
	for i in randi() % 3:
		_belisca.append(q + i * 0.9 + randf() * 0.3)
	_fisga = q + _belisca.size() * 0.9 + 0.7


func _puxa_boia() -> void:
	if t >= _fisga and t < _fisga + 1.0:
		_entra("luta")
		_tensao = 0.35
		_ganho = 0.12
		_px_puxao = t + 1.2
		_puxao = 0.0
		_folga = 0.0
		_agua_som(0.2)
		_toca("pesca_fisga")
		if Input.has_method("vibrate_handheld"):
			Input.vibrate_handheld(60)
		_ensina("luta", "Segure para puxar e solte quando a linha ficar vermelha.")
	else:
		_perde("Cedo demais!" if t < _fisga else "Escapou!")


func _perde(txt: String) -> void:
	if main.loot and main.loot.floats:
		main.loot.floats.lvl_float(txt, Color("#e8ddc8"), player.global_position.x, player.global_position.y - 118.0, false)
	ms.pescou("", 0, false)
	_som(330, 190, 0.24, 0.035)
	_agua_som(0.08)
	_entra("volta")


func _pegou(k: String, nome: String, ic: String, especial := false) -> void:
	_achou = {"ic": ic, "nome": nome, "t": t, "ouro": especial}
	if main.loot and main.loot.floats:
		main.loot.floats.lvl_float(nome, Color("#ffcf5c") if especial else Color("#fff3d2"), player.global_position.x, player.global_position.y - 176.0, false)
	for i in 3:
		if GameAudio.current:
			GameAudio.current._later(i * 0.09, _som.bind([659.0, 784.0, 1046.0][i], [659.0, 784.0, 1046.0][i], 0.14, 0.04, "triangle"))
	if main.levels:
		main.levels.add_xp(maxi(2, int(round(main.levels.need(main.levels.lv) * (0.02 if not especial else 0.08)))), player.global_position.x, player.global_position.y - 90.0)
	_entra("mostra")


# ---------------------------------------------------------------- quadro
func update(dt: float) -> void:
	t += dt
	var hud: Node = main.hud_node
	Insects.calma = 0.32 if tem("rede") and not (player.moving and player.running) else 1.0
	for i in range(_solta.size() - 1, -1, -1):
		var b: Dictionary = _solta[i]
		b.preso.k = maxf(0.0, float(b.preso.k) - dt * 1.6)
		if b.preso.k <= 0.0:
			b.erase("preso")
			_solta.remove_at(i)
	var dedo: bool = hud._btn_id.magic >= 0
	match est:
		"":
			_ve -= dt
			if _ve <= 0.0:
				_ve = 0.1
				var livre: bool = not player.special and player.skill == null and player.cast == null and player.dash == null and player.stagger <= 0.0 and not player.airborne() and ms.ui == null and not _luta_perto()
				_alvo = _procura() if livre and tem("rede") else {}
				_agua = _ve_agua() if livre and tem("vara") else null
				if _agua != null and not _alvo.is_empty():       # bicho e água juntos: vale o que a missão pede; sem missão, o bicho só se estiver colado
					if ms.quer_bicho(_alvo.esp) or (not ms.quer_peixe() and float(_alvo.d) < 58.0):
						_agua = null
					else:
						_alvo = {}
		"mira":
			_mira_anda(dt)
		"golpe":
			_golpe_anda()
		"forca":
			_k = 0.5 - 0.5 * cos((t - _t0) * 2.6)
			_pose("vara", [0, 2, 3, 4][clampi(int((t - _t0) * 9.0), 0, 3)])
			if not dedo:
				_arremessa()
		"voa":
			var q := t - _t0
			_pose("vara", 5 if q < 0.06 else (6 if q < 0.55 else (7 if q < 0.66 else 0)))
			_de = _ponta()
			var p := clampf((q - 0.14) / 0.55, 0.0, 1.0)
			_boia = _de.lerp(_para, p) + Vector2(0, -sin(p * PI) * 70.0)
			if p >= 1.0:
				_boia = _para
				_onda(_para, 1.0)
				_agua_som()
				_espera()
				_ensina("espera", "Espere a boia afundar e toque para fisgar.")
		"espera":
			_espera_anda(dt, hud)
		"luta":
			_luta_anda(dt, dedo)
		"volta":
			var p := clampf((t - _t0) / 0.4, 0.0, 1.0)
			_pose("vara", 9 if p < 0.45 else (11 if p < 0.8 else 0))
			_boia = _para.lerp(_ponta(), p) + Vector2(0, -sin(p * PI) * 26.0)
			if p >= 1.0:
				_sai()
		"mostra":
			if t - _t0 > 1.5 or (t - _t0 > 0.5 and hud.stick_vector.length() > 0.4):
				_sai()
	for i in range(_gotas.size() - 1, -1, -1):
		if t - float(_gotas[i].t) > 1.3:
			_gotas.remove_at(i)
	if est != "" and player.stagger > 0.0:
		_sai()
	_segura = dedo
	_roda(dt)
	_mundo.queue_redraw()


func _luta_perto() -> bool:
	return main.monsters != null and main.monsters.get("list") != null and _sala() == "bosque" and main.monsters.list.any(func(m): return absf(m.x - player.global_position.x) < 150.0 and absf(m.y - player.global_position.y) < 110.0 and float(m.get("hp", 1.0)) > 0.0)


func _mira_anda(dt: float) -> void:
	var b: Dictionary = _alvo.b
	if _alvo.esp != "grilo" and b.has("preso"):
		b.preso.k = minf(1.0, float(b.preso.k) + dt * 4.0)
	_pose("rede", clampi(int((t - _t0) * 11.0), 0, 4))
	var voltas := (t - _t0) / float(d.bichos[_alvo.esp].anel)
	if voltas > 3.0:                                   # demorou: o bicho percebe
		_foge()
	elif main.hud_node.stick_vector.length() > 0.55 and t - _t0 > 0.3:
		_sai()


func _foge() -> void:
	var a := _alvo
	if a.esp != "grilo":
		var L: Vector2 = (Vector2(a.b.tela.x, a.b.chao) - player.global_position).normalized()
		a.b.sdx = L.x
		a.b.sdy = L.y
		a.b.scare_at = _relogio(a.n)
	ms.capturou("", false, false)
	if main.loot and main.loot.floats:
		main.loot.floats.lvl_float("Fugiu!", Color("#e8ddc8"), _onde(a).x, _onde(a).y - 20.0, false)
	_som(330, 190, 0.2, 0.03)
	_sai()


func _golpe_anda() -> void:
	var q := t - _t0
	var f := 4
	var l := [0.05, 0.09, 0.13, 0.17, 0.22, 0.30, 0.52, 0.9]
	while f < 11 and q > l[f - 4]:
		f += 1
	_pose("rede", f)
	if q > 0.15 and not _alvo.has("deu"):
		_alvo.deu = true
		if _alvo.ok:
			if _alvo.esp == "grilo":
				_alvo.b.preso = false
				_alvo.b.state = -1
				_alvo.b.node.visible = false
			else:
				_alvo.b.erase("preso")
				_alvo.b.pego = _relogio(_alvo.n) + 240.0
			_som(880, 1320, 0.12, 0.04)
	if q > 0.42:
		if _alvo.ok:
			var bi: Dictionary = d.bichos[_alvo.esp]
			var a := _alvo
			_alvo = {}
			var nome: String = bi.rara if a.rara else bi.nome
			ms.capturou(a.esp, a.calmo, a.rara)
			if a.rara and main.loot:
				main.loot.ganha(40)
			_pegou(a.esp, nome, bi.ic, a.rara)
		else:
			_foge()


func _espera_anda(dt: float, hud: Node) -> void:
	_pose("vara", 0 if sin(t * 1.3) > 0.0 else 1)
	var y := sin(t * 2.1) * 1.4
	for b in _belisca:
		if t > b and t < b + 0.22:
			y += sin((t - b) / 0.22 * PI) * 6.0
			if t - dt <= b:
				_onda(_para, 0.45)
				_som(700, 520, 0.05, 0.02)
	if t >= _fisga:
		y = 13.0 + sin(t * 26.0) * 1.5
		if t - dt < _fisga:
			_onda(_para, 1.0)
			_agua_som(0.2)
			_som(1180, 1180, 0.10, 0.05, "triangle")
			Input.vibrate_handheld(90)
		if t > _fisga + 1.0:
			_perde("Escapou!")
			return
	_boia = _para + Vector2(0, y)
	_larga_t = _larga_t + dt if hud.stick_vector.length() > 0.55 else 0.0
	if _larga_t > 0.18:                                # quis andar: recolhe a linha
		_larga_t = 0.0
		_entra("volta")


func _luta_anda(dt: float, dedo: bool) -> void:
	var f: float = _peixe.f
	if t > _px_puxao:                                  # o peixe dá um puxão de tempos em tempos
		_puxao = 0.35 + f * 0.6
		_px_puxao = t + 1.4 + randf() * (2.6 - 1.2 * f)
		_onda(_boia, 0.8)
		_agua_som(0.10 + 0.08 * f)
	var puxando := _puxao > 0.0
	_puxao = maxf(0.0, _puxao - dt)
	var sobe := (0.42 + 0.35 * f) * (1.75 if puxando else 1.0)
	_tensao = clampf(_tensao + dt * (sobe if dedo else (-0.62 + (0.42 * f if puxando else 0.0))), 0.0, 1.05)
	if dedo:
		_ganho += dt * lerpf(0.46, 0.30, f) * (0.25 if puxando else 1.0) * (1.3 if tem("varadourada") else 1.0)      # a vara do Seu Bento cansa o peixe mais rápido
	else:
		_ganho -= dt * (0.03 + 0.09 * f * (1.0 if puxando else 0.4))
	_ganho = clampf(_ganho, 0.0, 1.0)
	_folga = _folga + dt if _tensao < 0.04 else 0.0
	_pose("vara", 10 if _tensao > 0.82 else (9 if _tensao > 0.5 else (8 if dedo else 0)))
	var perto_p: Vector2 = player.global_position + DIRS[player.dir] * (float(_agua.a) + (46.0 if player.dir in [0, 1, 7] else 6.0))
	var lado := Vector2(-DIRS[player.dir].y, DIRS[player.dir].x)
	var alvo := _para.lerp(perto_p, _ganho) + lado * sin(t * (2.4 + 3.0 * f)) * (7.0 + 13.0 * f) * (1.0 - _ganho * 0.6) + Vector2(0, 8)
	_boia = _boia.lerp(alvo, 1.0 - exp(-dt * 9.0))
	if randf() < dt * (3.0 + 5.0 * f):
		_onda(_boia, 0.5)
	if _tensao >= 1.04:
		_som(900, 120, 0.12, 0.06, "square")
		_perde("A linha arrebentou!")
	elif _folga > 1.6:
		_perde("O peixe escapou!")
	elif _ganho >= 1.0 and int(_peixe.get("vezes", 0)) < int(_peixe.get("valente", 0)):
		_peixe.vezes = int(_peixe.vezes) + 1                  # o valente dá mais um arranco e volta para longe
		_ganho = 0.32
		_tensao = 0.6
		_puxao = 1.2
		_px_puxao = t + 2.0
		_onda(_boia, 1.4)
		_agua_som(0.24)
		if Input.has_method("vibrate_handheld"):
			Input.vibrate_handheld(120)
		if main.loot and main.loot.floats:
			main.loot.floats.lvl_float("Ele puxou de novo! %d/%d" % [int(_peixe.vezes) + 1, int(_peixe.valente) + 1], Color("#ffcf5c"), player.global_position.x, player.global_position.y - 118.0, false)
	elif _ganho >= 1.0:
		_agua_som(0.24)
		_toca("pesca_carretel_fim", -8.0)
		_onda(_boia, 1.3)
		var rec: bool = ms.pescou(_peixe.k, _peixe.cm, true)
		var n: String = _peixe.nome if _peixe.cm <= 0 else "%s de %d cm" % [_peixe.nome, _peixe.cm]
		_pegou(_peixe.k, n + ("  Recorde!" if rec else ""), _peixe.k, rec or bool(d.peixes[_peixe.k].get("raro", false)))


# ---------------------------------------------------------------- traços
func _onda(p: Vector2, k: float) -> void:
	_gotas.append({"p": p, "k": k, "t": t})


func _ponta() -> Vector2:
	var f: int = player.ferramenta.f if player.ferramenta != null else 0
	var q: Array = ponta[player.dir][mini(f, 11)]
	return player.global_position + Vector2(q[0], q[1])


func _elipse(p: Vector2, rx: float, ry: float, c: Color, w: float) -> void:
	var pt := PackedVector2Array()
	for i in 29:
		var a := TAU * i / 28.0
		pt.append(p + Vector2(cos(a) * rx, sin(a) * ry))
	_mundo.draw_polyline(pt, c, w, true)


func _linha(a: Vector2, b: Vector2, folga: float, c: Color) -> void:
	var pt := PackedVector2Array()
	var m := (a + b) * 0.5 + Vector2(0, folga)
	for i in 17:
		var k := i / 16.0
		pt.append(a.lerp(m, k).lerp(m.lerp(b, k), k))
	_mundo.draw_polyline(pt, c, 1.4, true)


func _pil(r: Rect2, c: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(r.size.y * 0.5))
	s.anti_aliasing_size = 0.8
	_mundo.draw_style_box(s, r)


func _brilha(p: Vector2, n: int, r: float, k: float) -> void:
	for i in n:
		var g := t * 1.5 + i * TAU / n
		var q := p + Vector2(cos(g) * r, sin(g) * r * 0.75)
		var l := (2.6 + 1.6 * sin(t * 6.0 + i * 2.0)) * k
		_mundo.draw_line(q - Vector2(l, 0), q + Vector2(l, 0), Color(1, 0.93, 0.62, 0.95), 1.4, true)
		_mundo.draw_line(q - Vector2(0, l), q + Vector2(0, l), Color(1, 0.93, 0.62, 0.95), 1.4, true)


func _desenha() -> void:
	for g in _gotas:                                   # ondas na água
		var p := (t - float(g.t)) / 1.3
		for i in 2:
			var r: float = (6.0 + 34.0 * p) * g.k * (1.0 - i * 0.38)
			_elipse(g.p, r, r * 0.45, Color(0.88, 0.97, 1.0, 0.55 * (1.0 - p)), 1.6)
	if tem("rede") and est == "":                      # os raros faíscam de longe
		for n in _bichos().slice(0, 1):
			var cl := _relogio(n)
			for b in n.list:
				if b.has("tela") and cl - float(b.tela_t) < 0.2 and not b.has("pego") and d.bichos.has(b.species) and rara(b, b.species):
					_mundo.draw_circle(b.tela, 20.0 + 2.0 * sin(t * 4.0), Color(1.0, 0.86, 0.42, 0.20), true, -1.0, true)
					_brilha(b.tela, 4, 19.0, 1.0)
	if est == "" and not _alvo.is_empty():             # qual bicho está ao alcance
		var p := _onde(_alvo)
		_mundo.draw_arc(p, 21.0 + sin(t * 4.0), 0, TAU, 40, Color(1.0, 0.95, 0.78, 0.55), 1.8, true)
	if est == "mira":
		var p := _onde(_alvo)
		var r := _anel()
		var bom: bool = r >= BOM[0] and r <= BOM[1]
		var m: float = (BOM[0] + BOM[1]) * 0.5
		_mundo.draw_arc(p, m, 0, TAU, 48, Color(1.0, 0.78, 0.30, 0.34 if not bom else 0.75), BOM[1] - BOM[0], true)
		_mundo.draw_arc(p, r, 0, TAU, 56, Color(1, 1, 1, 0.95) if not bom else Color(1.0, 0.95, 0.65), 3.2, true)
		if _alvo.rara:
			_brilha(p, 4, 30.0, 1.0)
	if est == "forca":
		var a: Vector2 = player.global_position + DIRS[player.dir] * float(_agua.a)
		var q: Vector2 = player.global_position + DIRS[player.dir] * lerpf(_agua.a, _agua.b, _k)
		for i in 9:
			var k := i / 8.0
			var c := _ponta().lerp(q, k) + Vector2(0, -sin(k * PI) * 58.0)
			_mundo.draw_circle(c, 2.6, Color(1, 0.96, 0.82, 0.30 + 0.45 * k), true, -1.0, true)
		_elipse(q, 17.0, 8.0, Color(1.0, 0.86, 0.45, 0.95), 2.4)
		_elipse(q, 8.0, 3.8, Color(1.0, 0.95, 0.75, 0.9), 1.6)
	if est in ["voa", "espera", "luta", "volta"]:
		var a := _ponta()
		var tenso := est == "luta"
		var cor := Color(0.95, 0.97, 1.0, 0.85)
		if tenso and _tensao > 0.72:
			cor = cor.lerp(Color(1.0, 0.30, 0.20), clampf((_tensao - 0.72) / 0.25, 0.0, 1.0))
		_linha(a, _boia + Vector2(0, -7), 26.0 if est == "espera" else (12.0 if not tenso else lerpf(16.0, 0.0, _tensao)), cor)
		if tenso:
			var s: Texture2D = ms.icone(_peixe.k)          # a sombra do peixe embaixo d'água
			_mundo.draw_set_transform(_boia + Vector2(0, 8), sin(t * 7.0) * 0.35, Vector2(1.0 if sin(t * 2.4) > 0.0 else -1.0, 0.6))
			var l: float = 26.0 + 30.0 * float(_peixe.f)
			_mundo.draw_texture_rect(s, Rect2(-l * 0.5, -l * 0.5, l, l), false, Color(0.03, 0.10, 0.15, 0.55))
			_mundo.draw_set_transform_matrix(Transform2D.IDENTITY)
		var fundo: float = clampf((_boia.y - _para.y) / 13.0, 0.0, 1.0) if est == "espera" else (0.75 if tenso else 0.0)
		var b := 25.0
		var bt: Texture2D = ms.icone("boia")
		var corte := 1.0 - 0.62 * fundo                    # afunda: só a parte de cima fica fora d'água
		_mundo.draw_texture_rect_region(bt, Rect2(_boia + Vector2(-b * 0.5, -b * 0.8 + b * (1.0 - corte)), Vector2(b, b * corte)), Rect2(0, 0, bt.get_width(), bt.get_height() * corte))
		if est == "espera":
			_elipse(_para + Vector2(0, 3), 9.0 + sin(t * 2.1), 3.8, Color(0.9, 0.98, 1.0, 0.45), 1.3)
			if t >= _fisga:
				var k := 1.0 + 0.18 * sin(t * 18.0)
				var p: Vector2 = _para + Vector2(0, -46)
				_pil(Rect2(p + Vector2(-3.4, -17) * k, Vector2(6.8, 22) * k), Color("#ffcf4a"))
				_mundo.draw_circle(p + Vector2(0, 11) * k, 4.2 * k, Color("#ffcf4a"), true, -1.0, true)
	if est == "luta":                                  # linha (cor) e quanto falta (dourado)
		var p: Vector2 = player.global_position + Vector2(-74, -164)
		_pil(Rect2(p + Vector2(-5, -5), Vector2(158, 31)), Color(0.05, 0.07, 0.06, 0.80))
		_pil(Rect2(p, Vector2(148, 11)), Color(0.20, 0.22, 0.20, 0.9))
		var c := Color("#7fd06a") if _tensao < 0.6 else (Color("#f0c23f") if _tensao < 0.8 else Color("#ea4b32"))
		_pil(Rect2(p, Vector2(maxf(11.0, 148.0 * minf(1.0, _tensao)), 11)), c)
		_pil(Rect2(p + Vector2(0, 15), Vector2(148, 6)), Color(0.20, 0.22, 0.20, 0.9))
		_pil(Rect2(p + Vector2(0, 15), Vector2(maxf(6.0, 148.0 * _ganho), 6)), Color("#e8c46a"))
	if est == "mostra":
		var q := t - _t0
		var k := 1.0 - pow(1.0 - clampf(q / 0.3, 0.0, 1.0), 3.0)
		var p: Vector2 = player.global_position + Vector2(0, -132 - 12.0 * k + sin(t * 3.0) * 2.0)
		var al := clampf((1.5 - q) / 0.25, 0.0, 1.0)
		for i in 3:
			_mundo.draw_circle(p, (24.0 + i * 9.0) * k, Color(1.0, 0.86, 0.45, 0.15 * al), true, -1.0, true)
		var l := 62.0 * k
		_mundo.draw_texture_rect(ms.icone(_achou.ic), Rect2(p - Vector2(l, l) * 0.5, Vector2(l, l)), false, Color(1, 1, 1, al))
		if _achou.ouro:
			_brilha(p, 6, 42.0, al)
