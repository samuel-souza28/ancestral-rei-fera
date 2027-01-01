class_name GameAudio
extends Node
# Áudio da v508 (bloco "áudio v182"): música em sequência por clima de jogo (menu, floresta, noite,
# chuva, combate) com pausa de 3 s entre as faixas e fade de entrada/saída; efeitos sintetizados
# como no Web Audio (ruído marrom filtrado, tons com rampa exponencial) passando por um limitador;
# água em laço contínuo com volume pela distância do rio; pássaros de dia, grilos à noite, sapos/patos
# perto da água, passos e farfalhar das árvores.

const SR := 22050
const SND_MENU := ["journeyA", "journeyB"]    # The Noble Dawn (takes A e B), do Samuel: menu inicial (1.2.2)
const SND_FOREST := ["autumnA", "autumnB"]
const SND_NIGHT_MUS := ["nightA", "nightB"]
const SND_RAIN_MUS := ["rainA", "rainB"]
const SND_TORRE := ["torreA", "torreB"]    # Luminous Exploration (takes A e B), do Samuel: só no pico da Torre
const SND_REINO := ["reinoA", "reinoB"]    # The Noble Town (takes A e B), do Samuel: Reino Nobre, de dia e de noite
const SND_REINO_NOITE := ["reinoNoiteA", "reinoNoiteB"]    # Moonlit Medieval Lullaby (takes A e B), do Samuel: a cidade de noite
const SND_TAVERNA := ["tavernaA", "tavernaB", "tavernaC", "tavernaD"]    # do Samuel, Bar do Magno: A Toast to the Road, The Last Round Before Dawn (1.2.5), The Inn's Best Dance A e B (1.2.6)
const SND_CATARATA := ["catarataA", "catarataB"]    # Crystal Falls (takes A e B), do Samuel: Catarata de Cristal e caverna
const SND_COGU := ["bosquecoguA", "bosquecoguB"]      # Turquoise Fungal Magic (takes A e B), do Samuel: Bosque de Cogumelos, 3o andar
const SND_GRUTA := ["grutaA", "grutaB"]    # Amber Depths (takes A e B), do Samuel: Cavernas de Âmbar
const SND_COMBAT_MUS := ["combatA", "combatB"]
const SND_GAP := 3.0
const MUSIC_VOL := 0.6

static var current: GameAudio = null
var sfx_level := 1.0
var music_level := 1.0
var ingame := false
var main: Node = null            # main.gd (mundo), para o audioFrame
var _tracks := {}                # nome -> {p: AudioStreamPlayer, v, fade_from, fade_to, fade_t, fade_dur, then}
var _seq = null                  # {keys, i, stopped, timer, cur, playing, gap}
var _mood := "forest"
var _tav_i := 0
# jukebox do Bar do Magno (1.2.7): "" = a lista do bar; uma faixa (ex. "reinoA") = escolhida; "aleatorio"; "desligada"
var juke := ""
const JUKE := [["journeyA", "journeyB", "The Noble Dawn", "Menu"], ["autumnA", "autumnB", "Autumn Woodland", "Bosque de dia"],
	["nightA", "nightB", "Night Forest Serenity", "Bosque à noite"], ["rainA", "rainB", "Amber Rainforest", "Bosque na chuva"],
	["combatA", "combatB", "Amber Woodfront", "Luta"], ["torreA", "torreB", "Luminous Exploration", "Pico da Torre"],
	["catarataA", "catarataB", "Crystal Falls", "Catarata de Cristal"], ["grutaA", "grutaB", "Amber Depths", "Cavernas de Âmbar"], ["bosquecoguA", "bosquecoguB", "Turquoise Fungal Magic", "Bosque de Cogumelos"], ["reinoA", "reinoB", "The Noble Town", "Reino Nobre"],
	["reinoNoiteA", "reinoNoiteB", "Moonlit Medieval Lullaby", "Reino à noite"], ["tavernaA", "tavernaB", "A Toast to the Road", "Bar do Magno"],
	["tavernaC", "tavernaD", "The Inn's Best Dance", "Bar do Magno"], ["tavernaB", "tavernaA", "The Last Round Before Dawn", "Bar do Magno"]]
var fight_check: Callable          # treino com o Lobo (e o Besouro): trilha de combate
var _mus_night := false
var _torre_i := 0
var _noise := PackedFloat32Array()
var _pool: Array[AudioStreamPlayer] = []
var _pool_i := 0
var _water: AudioStreamPlayer
var _water_v := 0.0
var dentro := ""                # sala do interior da Torre
var _gru_i := 0
var _cat_i := 0
var _reino_i := 0
var na_poca := false             # pé na água rasa da caverna
var no_pico := false             # pico da Torre: vento no lugar dos bichos e do rio
var _vento: AudioStreamPlayer
var _vento_v := 0.0
var _sfx_bus := -1
var _music_bus := -1
var _clock := 0.0
var _pending: Array = []         # [hora, Callable] (setTimeout dos efeitos)
# audioFrame
var _air := false
var _px := 0.0
var _py := 0.0
var _pe := -1                    # último pé que encostou
var _next_bird := 0.0
var _next_cricket := 0.0
var _next_frog := 0.0
var _next_rustle := 0.0
var _solar_t := 0.0
var _day := 1.0
var _night := 0.0
var _inited := false


func _ready() -> void:
	current = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_bus = _bus("SFX")
	_music_bus = _bus("Musica")
	# limitador do Web Audio (threshold -10, knee 6, ratio 8, attack 3 ms, release 200 ms)
	var lim := AudioEffectCompressor.new()
	lim.threshold = -10.0
	lim.ratio = 8.0
	lim.attack_us = 3000.0
	lim.release_ms = 200.0
	AudioServer.add_bus_effect(_sfx_bus, lim)
	set_sfx(sfx_level)
	set_music(music_level)
	# ruído marrom normalizado de 2 s (SND_NOISE)
	var n := SR * 2
	_noise.resize(n)
	var last := 0.0
	var peak := 0.0
	for i in n:
		last = (last + 0.02 * (randf() * 2.0 - 1.0)) / 1.02
		_noise[i] = last
		peak = maxf(peak, absf(last))
	for i in n:
		_noise[i] = _noise[i] / maxf(peak, 1e-6) * 0.8
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	# água: laço do ruído passando por um passa-baixa de 650 Hz, mudo longe do rio
	var w := _filter_loop(650.0, 1.0)
	_water = AudioStreamPlayer.new()
	_water.bus = "SFX"
	_water.stream = _wav(w, true)
	_water.volume_db = -80.0
	add_child(_water)
	_vento = AudioStreamPlayer.new()
	_vento.bus = "SFX"
	_vento.volume_db = -80.0
	add_child(_vento)
	_load_files.call_deferred()
	_howl_task = WorkerThreadPool.add_task(_howl_build.bind(_howl_data), false, "uivo")


func _bus(name: String) -> int:
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, "Master")
	return i


func set_sfx(v: float) -> void:
	sfx_level = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(maxf(0.0001, 0.7 * sfx_level)))
	AudioServer.set_bus_mute(_sfx_bus, sfx_level <= 0.0)


func set_music(v: float) -> void:
	music_level = clampf(v, 0.0, 1.0)
	for k in _tracks:
		_apply_vol(_tracks[k])


# ---------- música ----------
func _track(key: String) -> Dictionary:
	if _tracks.has(key):
		return _tracks[key]
	var p := AudioStreamPlayer.new()
	p.bus = "Musica"
	var st = load("res://assets/music/%s.mp3" % key)
	if st is AudioStreamMP3:
		st.loop = false
	p.stream = st
	add_child(p)
	var t := {"key": key, "p": p, "v": 0.0, "fade_t": -1.0}
	p.finished.connect(_on_track_end.bind(key))
	_tracks[key] = t
	_apply_vol(t)
	return t


func _apply_vol(t: Dictionary) -> void:
	var v := clampf(float(t.v) * music_level, 0.0, 1.0)
	t.p.volume_db = linear_to_db(maxf(v, 0.00001))


func _fade(t: Dictionary, to: float, secs: float, then := Callable()) -> void:
	t.fade_from = t.v
	t.fade_to = to
	t.fade_dur = maxf(0.05, secs)
	t.fade_t = 0.0
	t.then = then


# sequência: faixa → pausa de SND_GAP segundos → próxima, em laço
func mus_seq(keys: Array, gap := SND_GAP) -> void:
	var old = _seq
	if old:
		old.stopped = true
		if old.cur != "":
			var ot: Dictionary = _tracks[old.cur]
			_fade(ot, 0.0, 0.9, func(): ot.p.stop())
	_seq = {"keys": keys, "i": 0, "stopped": false, "timer": -1.0, "cur": "", "playing": false, "gap": gap}
	_step_seq(_seq)


func _step_seq(seq: Dictionary) -> void:
	if seq.stopped:
		return
	var key: String = seq.keys[seq.i % seq.keys.size()]
	var t := _track(key)
	seq.cur = key
	seq.playing = true
	var live: bool = t.p.playing
	if not live:
		t.v = 0.0
		_apply_vol(t)
		t.p.play()
		_fade(t, MUSIC_VOL, 1.2)
	elif float(t.v) < MUSIC_VOL - 0.01:
		_fade(t, MUSIC_VOL, 0.8)


func _on_track_end(key: String) -> void:
	var seq = _seq
	if seq == null or seq.stopped or seq.cur != key:
		return
	seq.playing = false
	seq.i += 1
	seq.timer = seq.gap


# abertura: a primeira faixa do menu começa com o logo (fade até 0,6 em passos de 0,02 a cada 50 ms)
func start_menu() -> void:
	if ingame:
		return
	if _seq and not _seq.stopped and _seq.keys == SND_MENU:
		return
	mus_seq(SND_MENU)


func on_game_start() -> void:
	ingame = true
	_mood = "forest"
	_inited = false
	mus_seq(SND_FOREST)


func on_back_to_menu() -> void:
	ingame = false
	_vento.stop()
	_vento_v = 0.0
	_water_v = 0.0
	_water.stop()
	start_menu()


# ---------- efeitos ----------
func _wav(data: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(data.size() * 2)
	for i in data.size():
		b.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = b
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size()
	return w


func _play(data: PackedFloat32Array) -> void:
	if sfx_level <= 0.0:
		return
	_play_stream(_wav(data))


# coeficientes do BiquadFilter do Web Audio (lowpass: Q em dB; bandpass: Q direto)
static func _coef(type: String, f: float, q: float) -> Array:
	var w0 := TAU * clampf(f, 10.0, SR * 0.49) / SR
	var cs := cos(w0)
	var sn := sin(w0)
	var b0: float
	var b1: float
	var b2: float
	var a0: float
	var a1: float
	var a2: float
	if type == "bandpass":
		var alpha := sn / (2.0 * maxf(q, 0.0001))
		b0 = alpha
		b1 = 0.0
		b2 = -alpha
		a0 = 1.0 + alpha
		a1 = -2.0 * cs
		a2 = 1.0 - alpha
	else:
		var qq := pow(10.0, q / 20.0)
		var alpha := sn / (2.0 * qq)
		b0 = (1.0 - cs) / 2.0
		b1 = 1.0 - cs
		b2 = (1.0 - cs) / 2.0
		a0 = 1.0 + alpha
		a1 = -2.0 * cs
		a2 = 1.0 - alpha
	return [b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0]


func _filter_loop(f: float, q: float) -> PackedFloat32Array:
	var n := _noise.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var c := _coef("lowpass", f, q)
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for pass_i in 2:
		for i in n:
			var x := _noise[i]
			var y: float = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2
			x2 = x1
			x1 = x
			y2 = y1
			y1 = y
			if pass_i == 1:
				out[i] = y
	return out


static func _env(t: float, dur: float, vol: float, atk: float) -> float:
	# setValueAtTime(.0001) → rampa exponencial até vol em atk → rampa exponencial até .0001 em dur
	if t < atk:
		return 0.0001 * pow(vol / 0.0001, t / atk)
	if t < dur:
		return vol * pow(0.0001 / vol, (t - atk) / maxf(0.0001, dur - atk))
	return 0.0001


# sndHit: ruído filtrado com a frequência em rampa exponencial
# sons gerados guardados por parâmetro (até 3 variações cada): gerar amostra a amostra em GDScript
# custa alguns ms no celular, e em combate o mesmo som se repete muito
var _synth_cache := {}
func _cached(key: String) -> bool:
	if sfx_level <= 0.0:
		return true
	var L: Array = _synth_cache.get(key, [])
	if L.size() >= 3:
		_play_stream(L[randi() % L.size()])
		return true
	return false


func _store(key: String, data: PackedFloat32Array) -> void:
	var w := _wav(data)
	var L: Array = _synth_cache.get(key, [])
	L.append(w)
	_synth_cache[key] = L
	_play_stream(w)


func _play_stream(w: AudioStream, vol_db := 0.0, pitch := 1.0) -> void:
	var p := _pool[_pool_i]
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = w
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


# sfxFile: sons do pacote PUNCH90 da v508 (OGG), um sorteado do grupo, volume min(1,v)*.55, rate .94-1.06
var _sfx_files := {}
func file(group: String, v := 1.0, rate := 0.0) -> bool:
	if _sfx_files.is_empty():
		_load_files()
	var L: Array = _sfx_files.get(group, [])
	if L.is_empty():
		return false
	if sfx_level <= 0.0:
		return true
	var g := minf(1.0, v) * 0.55
	if g <= 0.0001:
		return true
	_play_stream(L[randi() % L.size()], linear_to_db(g), rate if rate > 0.0 else 0.94 + randf() * 0.12)
	return true


func _load_files() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx_files.json"))
	for g in j:
		var L: Array = []
		for f in j[g]:
			L.append(load("res://assets/sfx/" + f))
		_sfx_files[g] = L


# ---------- passos (tools/sons_passos.py: pacote da Nebula Audio) ----------
var _passos := {}                # grupo -> sons
var _saco := {}                  # grupo -> sorteio sem repetir
var _chao := []                  # [larg, alt, bits] do Bosque e das Cataratas: 1 = grama


func _le_passos() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/passos.json"))
	for g in j:
		_passos[g] = j[g].map(func(f): return load("res://assets/sfx/passos/" + f))
	var b := FileAccess.get_file_as_bytes("res://data/passos_chao.bin")
	var o := 0
	for k in 2:
		var w := b.decode_u16(o)
		var h := b.decode_u16(o + 2)
		var n := (w * h + 7) / 8
		_chao.append([w, h, b.slice(o + 4, o + 4 + n)])
		o += 4 + n


func _grama(k: int, x: float, y: float) -> bool:
	if _chao.is_empty():
		_le_passos()
	var c: Array = _chao[k]
	var cx := int(floor(x / 16.0))
	var cy := int(floor(y / 16.0))
	if cx < 0 or cy < 0 or cx >= int(c[0]) or cy >= int(c[1]):
		return true
	var i := cy * int(c[0]) + cx
	return (c[2][i >> 3] >> (i & 7)) & 1 == 1


# em que o Jin está pisando
func piso() -> String:
	var player: Node2D = main.get_node("YSort/Jin")
	var p: Vector2 = player.global_position
	if na_poca or player.get("_wet"):
		return "agua"
	match dentro:
		"salao", "caverna", "gruta1", "gruta2", "gruta3", "gruta4", "gruta5", "cabana": return "pedra"
		"lab": return "madeira"
		"jardim", "colina": return "grama"
		"reino": return main.torre.interior.cidade.piso(p)
		"loja": return str(main.torre.interior.loja.s.get("piso", "madeira"))
		"catarata":
			var q := Interior.na_arte("catarata", p)
			if Geometry2D.is_point_in_polygon(q, PackedVector2Array(Catarata.PONTE)):
				return "madeira"
			var d := p - Interior.SALAS.catarata[0]
			return "grama" if _grama(1, d.x, d.y) else "terra"
	if main.torre and main.torre.ativo:
		return "neve" if main.mountains.level == 3 else "pedra"
	if main.river and main.river.foot_zone(p.x, p.y) == 5 and main.river.zone_at(p.x, p.y) != 5:
		return "madeira"           # ponte e tronco caído
	return "grama" if _grama(0, p.x, p.y + 1024.0) else "terra"


# jeito: "anda", "corre" ou "cai"
func _pisa(jeito: String) -> void:
	if _passos.is_empty():
		_le_passos()
	if sfx_level <= 0.0:
		return
	var onde := piso()
	var db := {"anda": -10.0, "corre": -8.0, "cai": -6.0}[jeito] as float
	if onde == "agua":
		hit(0.16 if jeito != "cai" else 0.24, 0.065 if jeito == "anda" else 0.10, randf_range(1100, 1700), 420, 1.6, "bandpass")
		onde = "terra"
		db -= 7.0
	var g := onde + "_" + jeito if onde in ["grama", "terra"] else onde
	toca_passo(g, db)


var passos_dados := 0
func toca_passo(g: String, db: float, tom := 1.0) -> void:
	passos_dados += 1
	if _passos.is_empty():
		_le_passos()
	var s: Array = _saco.get(g, [])
	if s.is_empty():
		s = range(_passos[g].size())
		s.shuffle()
	_play_stream(_passos[g][s.pop_back()], db + randf_range(-1.8, 1.0), tom * randf_range(0.94, 1.06))
	_saco[g] = s


# sfxGate: no máximo `mx` sons da categoria tocando, com `gap` s entre eles
var _gates := {}
func gate(cat: String, mx: int, gap: float, dur: float) -> bool:
	var now := _clock
	var G: Dictionary = _gates.get(cat, {"t": -9.0, "e": []})
	_gates[cat] = G
	var e: Array = G.e.filter(func(x): return x > now)
	G.e = e
	if e.size() >= mx or now - float(G.t) < gap:
		return false
	G.t = now
	e.append(now + dur)
	return true


func hit(dur: float, vol: float, f0: float, f1: float, q: float, type := "bandpass") -> void:
	var ck := "h%.3f|%.3f|%d|%d|%.2f|%s" % [dur, vol, int(f0), int(f1), q, type]
	if _cached(ck):
		return
	var n := int((dur + 0.05) * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var off := int(randf() * 1.5 * SR)
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var atk := minf(0.015, dur * 0.25)
	var c: Array = []
	var f1c := maxf(20.0, f1)
	for i in n:
		var t := float(i) / SR
		if i % 32 == 0:
			var f := f0 * pow(f1c / f0, minf(1.0, t / dur))
			c = _coef(type, f, q)
		var x := _noise[(off + i) % _noise.size()]
		var y: float = c[0] * x + c[1] * x1 + c[2] * x2 - c[3] * y1 - c[4] * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		out[i] = y * _env(t, dur, vol, atk)
	_store(ck, out)


# sndTone: oscilador com a frequência em rampa exponencial
func tone(f0: float, f1: float, dur: float, vol: float, type := "sine") -> void:
	var ck := "t%d|%d|%.3f|%.3f|%s" % [int(f0), int(f1), dur, vol, type]
	if _cached(ck):
		return
	var n := int((dur + 0.05) * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var atk := minf(0.02, dur * 0.25)
	var f1c := maxf(20.0, f1)
	for i in n:
		var t := float(i) / SR
		var f := f0 * pow(f1c / f0, minf(1.0, t / dur))
		ph = fmod(ph + f / SR, 1.0)
		var s := 0.0
		match type:
			"sine": s = sin(ph * TAU)
			"square": s = 1.0 if ph < 0.5 else -1.0
			"sawtooth": s = 2.0 * ph - 1.0
			_: s = 4.0 * absf(ph - 0.5) - 1.0
		out[i] = s * _env(t, dur, vol, atk)
	_store(ck, out)


# sfxLoboHowl: 3 parciais (seno, triângulo ×2, seno ×3) 330 -> 540 Hz em .55 s, 540 até 1,4 s, 400 Hz em 2,6 s,
# vibrato de 5,2 Hz (±7 Hz), envelope até .22, passa-baixa 1700 Hz e eco de 230 ms (realimentação .32). Gerado uma vez.
var _howl_w: AudioStreamWAV = null
var _howl_data := {}
var _howl_task := -1
func howl() -> void:
	if sfx_level <= 0.0:
		return
	if _howl_w == null and _howl_task >= 0 and WorkerThreadPool.is_task_completed(_howl_task):
		WorkerThreadPool.wait_for_task_completion(_howl_task)
		_howl_task = -1
		_howl_w = _wav(_howl_data.out)
	if _howl_w != null:
		_play_stream(_howl_w)


static func _howl_build(res: Dictionary) -> void:
	if true:
		var dur := 2.6
		var n := int((dur + 1.6) * SR)
		var out := PackedFloat32Array()
		out.resize(n)
		var ph := [0.0, 0.0, 0.0]
		var parts := [[1.0, "sine", 0.55], [2.0, "tri", 0.12], [3.0, "sine", 0.05]]
		for i in int(dur * SR):
			var t := float(i) / SR
			var f := 330.0
			if t < 0.55:
				f = 330.0 * pow(540.0 / 330.0, t / 0.55)
			elif t < 1.4:
				f = 540.0
			else:
				f = 540.0 * pow(400.0 / 540.0, (t - 1.4) / (dur - 1.4))
			var vib := 7.0 * sin(TAU * 5.2 * t)
			var g := 0.0001
			if t < 0.35:
				g = 0.0001 * pow(0.22 / 0.0001, t / 0.35)
			elif t < 1.6:
				g = 0.22
			else:
				g = 0.22 * pow(0.0001 / 0.22, (t - 1.6) / (dur - 1.6))
			var sm := 0.0
			for k in 3:
				var p: Array = parts[k]
				ph[k] = fmod(ph[k] + (f * p[0] + vib) / SR, 1.0)
				var w: float = sin(ph[k] * TAU) if p[1] == "sine" else 4.0 * absf(ph[k] - 0.5) - 1.0
				sm += w * p[2]
			out[i] = sm * g
		# passa-baixa de 1 polo em 1700 Hz e eco
		var a := exp(-TAU * 1700.0 / SR)
		var y := 0.0
		for i in n:
			y = (1.0 - a) * out[i] + a * y
			out[i] = y
		var d := int(0.23 * SR)
		for i in range(d, n):
			out[i] += out[i - d] * 0.32
		res.out = out


func cricket(vol: float) -> void:
	var n := int((4 * 0.038 + 0.03) * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in 5:
		var s0 := int(k * 0.038 * SR)
		for i in int(0.03 * SR):
			var t := float(i) / SR
			var e := 0.0001 * pow(vol / 0.0001, t / 0.004) if t < 0.004 else (vol * pow(0.0001 / vol, (t - 0.004) / 0.020) if t < 0.024 else 0.0001)
			if s0 + i < n:
				out[s0 + i] += sin(TAU * 4100.0 * t) * e
	_play(out)


func grilo_hop(dist: float) -> void:
	if not ingame or dist > 220.0:
		return
	hit(0.035, 0.010 * (1.0 - dist / 240.0), 2600, 1700, 2.2, "bandpass")


func bird() -> void:
	tone(randf_range(2100, 2800), randf_range(2900, 3600), 0.11, 0.035, "sine")
	_later(0.14, func(): tone(randf_range(2600, 3200), randf_range(2200, 2700), 0.08, 0.025, "sine"))


func quack() -> void:
	tone(430, 250, 0.16, 0.02, "triangle")
	_later(0.22, func(): tone(400, 230, 0.14, 0.015, "triangle"))


func _later(secs: float, cb: Callable) -> void:
	_pending.append([_clock + secs, cb])


func _process(dt: float) -> void:
	_clock += dt
	for t in _tracks.values():
		if float(t.fade_t) >= 0.0:
			t.fade_t += dt
			var k := minf(1.0, float(t.fade_t) / float(t.fade_dur))
			t.v = lerpf(t.fade_from, t.fade_to, k)
			_apply_vol(t)
			if k >= 1.0:
				t.fade_t = -1.0
				var cb: Callable = t.then
				if cb.is_valid():
					cb.call()
	if _seq and not _seq.stopped and not _seq.playing and _seq.timer >= 0.0:
		_seq.timer -= dt
		if _seq.timer < 0.0:
			_step_seq(_seq)
	var i := 0
	while i < _pending.size():
		if _clock >= _pending[i][0]:
			var cb: Callable = _pending[i][1]
			_pending.remove_at(i)
			if ingame:
				cb.call()
		else:
			i += 1
	if ingame:
		_frame(dt)


# audioFrame, a cada quadro do jogo
func _frame(dt: float) -> void:
	if main == null or main.process_mode == Node.PROCESS_MODE_DISABLED:
		return
	var player: Node2D = main.get_node_or_null("YSort/Jin")
	if player == null:
		return
	var now := _clock
	if not _inited:
		_inited = true
		_px = player.position.x
		_py = player.position.y
		if not _water.playing:
			_water.play()
	var airborne: bool = player.jump_z > 0.0 or player.jump_v > 0.0
	if _air and not airborne:
		_pisa("cai")
	_air = airborne
	var dx := player.position.x - _px
	var dy := player.position.y - _py
	_px = player.position.x
	_py = player.position.y
	if player.moving and not airborne:
		# o som sai quando o pé encosta no chão na animação (dois contatos por ciclo)
		var fase: float = (player.run_phase - 0.11) if player.running else (player.walk_phase - 0.33)
		var pe := int(floor(fposmod(fase, 1.0) * 2.0))
		if pe != _pe and _pe >= 0 and Vector2(dx, dy).length() > 0.05:
			_pisa("corre" if player.running else "anda")
		_pe = pe
		if now >= _next_rustle:
			for t in main.visible_trees:
				if Vector2(float(t.x) - player.position.x, float(t.y) - player.position.y).length_squared() < 70.0 * 70.0:
					hit(0.22, 0.02, 1400, 700, 1.2, "bandpass")
					_next_rustle = now + randf_range(0.45, 0.9)
					break
	else:
		_pe = -1 if not player.moving else _pe
	var solar = main.solar
	if now >= _solar_t and solar:
		_solar_t = now + 0.5
		_day = float(solar.state.get("daylight", 1.0))
		_night = float(solar.state.get("nightness", 0.0))
		# trilha: combate > chuva > noite > floresta; noite entra acima de 0,6 e sai abaixo de 0,35
		_mus_night = _night >= 0.35 if _mus_night else _night > 0.6
		var rain: bool = (solar.weather_code >= 51 and solar.weather_code <= 99) or solar.precip >= 0.2
		var fight: bool = (fight_check.is_valid() and bool(fight_check.call())) or (Dragao.current != null and Dragao.current.lutando())
		var mood := "combat" if fight else "taverna" if _na_taverna() else ("reino_noite" if _mus_night else "reino") if dentro in ["reino", "loja"] else ("cogu" if dentro == "gruta3" else "gruta" if dentro.begins_with("gruta") or dentro == "cabana" else "catarata" if dentro in ["catarata", "caverna"] else "pico") if no_pico else ("rain" if rain else ("night" if _mus_night else "forest"))
		if mood != _mood:
			if _mood == "taverna":
				juke = ""
			_mood = mood
			if mood == "combat":
				mus_seq(SND_COMBAT_MUS, 0.0)
			elif mood == "catarata":                # cada visita começa pela outra faixa
				var l := SND_CATARATA.duplicate()
				if _cat_i % 2 == 1:
					l.reverse()
				_cat_i += 1
				mus_seq(l, 1.0)
			elif mood == "gruta" or mood == "cogu":
				var l := (SND_GRUTA if mood == "gruta" else SND_COGU).duplicate()
				if _gru_i % 2 == 1:
					l.reverse()
				_gru_i += 1
				mus_seq(l, 1.0)
			elif mood == "taverna" and juke != "":
				_juke_aplica()
			elif mood == "taverna":                 # cada visita ao bar começa pela faixa seguinte
				var l := SND_TAVERNA.duplicate()
				for k in _tav_i % l.size():
					l.push_back(l.pop_front())
				_tav_i += 1
				mus_seq(l, 1.0)
			elif mood == "reino" or mood == "reino_noite":
				var l := (SND_REINO if mood == "reino" else SND_REINO_NOITE).duplicate()
				if _reino_i % 2 == 1:
					l.reverse()
				_reino_i += 1
				mus_seq(l, 1.0)
			elif mood == "pico":
				# cada visita começa pela outra faixa; as duas se revezam enquanto ele estiver lá
				var l := SND_TORRE.duplicate()
				if _torre_i % 2 == 1:
					l.reverse()
				_torre_i += 1
				mus_seq(l, 1.0)
			elif mood == "rain":
				mus_seq(SND_RAIN_MUS, 0.5)
			else:
				mus_seq(SND_NIGHT_MUS if mood == "night" else SND_FOREST)
	# vento do pico: sopra em rajadas, mais forte perto da Torre
	if no_pico and _vento.stream == null:
		_vento.stream = _wav(_filter_loop(420.0, 3.0), true)
	var raj := 0.55 + 0.30 * sin(now * 0.31) + 0.15 * sin(now * 0.83 + 1.0)
	var alt := clampf(1.0 - (player.position.y - 2300.0) / 1600.0, 0.45, 1.0)
	_vento_v += ((0.11 * raj * alt * (1.0 if dentro == "" else ({"catarata": 0.18, "lab": 0.22, "jardim": 0.30, "colina": 0.9, "reino": 0.12, "loja": 0.0}.get(dentro, 0.0))) if no_pico else 0.0) - _vento_v) * (1.0 - exp(-dt / 0.8))
	if _vento.stream:
		if _vento_v > 0.001 and not _vento.playing:
			_vento.play()
		elif _vento_v <= 0.001 and _vento.playing and not no_pico:
			_vento.stop()
		_vento.volume_db = linear_to_db(maxf(_vento_v, 0.00001))
		_vento.pitch_scale = 0.9 + 0.22 * raj
	if dentro == "catarata" or dentro == "caverna":       # o ronco da queda cresce perto dela
		var q := Interior.na_arte(dentro, player.position)
		var longe := q.distance_to(Vector2(1300, 740) if dentro == "catarata" else Vector2(170, 800)) / (1500.0 if dentro == "catarata" else 1900.0)
		_water_v += ((0.20 if dentro == "catarata" else 0.11) * pow(clampf(1.12 - longe, 0.10, 1.0), 1.6) - _water_v) * (1.0 - exp(-dt / 0.5))
		_water.pitch_scale = 0.72
		_water.volume_db = linear_to_db(maxf(_water_v, 0.00001))
		return
	_water.pitch_scale = 1.0
	if no_pico:
		_water_v = 0.0
		_water.volume_db = -80.0
		return
	# água: volume pela proximidade do rio
	var z: int = main.river.zone_at(player.position.x, player.position.y) if main.river else 99
	var near := 1.0 if z <= 4 else (0.6 if z == 5 else (0.25 if z == 6 else 0.0))
	_water_v += (0.035 * near - _water_v) * (1.0 - exp(-dt / 0.3))
	_water.volume_db = linear_to_db(maxf(_water_v, 0.00001))
	if near > 0.0 and now >= _next_frog:
		quack()
		_next_frog = now + randf_range(6, 14)
	if _day > 0.35 and now >= _next_bird:
		bird()
		_next_bird = now + randf_range(2.5, 8)
	if _night > 0.4 and now >= _next_cricket:
		cricket(0.004 + 0.003 * _night)
		_next_cricket = now + randf_range(0.6, 1.4)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		for t in _tracks.values():
			t.p.stream_paused = true
		_water.stream_paused = true
		_vento.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		for t in _tracks.values():
			t.p.stream_paused = false
		_water.stream_paused = false
		_vento.stream_paused = false


# dentro do Bar do Magno (a taverna da guilda)
func _na_taverna() -> bool:
	if dentro != "loja" or main == null or main.torre == null or main.torre.interior == null:
		return false
	var lj = main.torre.interior.get("loja")
	return lj != null and str(lj.nome) == "guilda_bar_frente"


# ---------- jukebox do bar ----------
# toca o que foi escolhido: a faixa e depois o outro take da mesma música, em laço; "aleatorio" sorteia todas
func juke_escolhe(k: String) -> void:
	juke = k
	if _mood == "taverna":
		_juke_aplica()


func juke_tocando() -> String:            # a faixa que está tocando agora ("" = nada)
	if _seq == null or _seq.stopped or not _seq.playing:
		return ""
	return str(_seq.cur)


func _juke_aplica() -> void:
	if juke == "desligada":
		var old = _seq
		if old and not old.stopped:
			old.stopped = true
			if old.cur != "":
				var ot: Dictionary = _tracks[old.cur]
				_fade(ot, 0.0, 0.7, func(): ot.p.stop())
		return
	if juke == "aleatorio":
		var l: Array = []
		for m in JUKE:
			if not l.has(m[0]):
				l.append(m[0])
			if not l.has(m[1]):
				l.append(m[1])
		l.shuffle()
		mus_seq(l, 1.0)
		return
	var par := juke
	for m in JUKE:
		if m[0] == juke:
			par = m[1]
	if _seq and not _seq.stopped and _seq.cur == juke and _seq.playing:
		return                                   # já está tocando
	mus_seq([juke, par] if par != juke else [juke], 1.0)
