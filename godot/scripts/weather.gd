# Clima real da v508 (requestWeather / fetchWeather): a posição do aparelho (localização do Android;
# sem ela, a última posição salva neste aparelho; sem nada, clima offline = céu limpo e sem vento) e
# o tempo atual do Open-Meteo, buscado de novo a cada 10 minutos.
# Também aceita os modos manuais da v508 (WEATHER_PRESETS) para testes: --weather=chuva-forte etc.
class_name Weather
extends Node

const PRESETS := {
	"calmo": {"code": 0, "cloud": 10, "wind": 4, "precip": 0.0, "hum": 50},
	"nublado": {"code": 3, "cloud": 95, "wind": 8, "precip": 0.0, "hum": 80},
	"neblina": {"code": 45, "cloud": 100, "wind": 3, "precip": 0.0, "hum": 96},
	"vento-fraco": {"code": 1, "cloud": 35, "wind": 12, "precip": 0.0, "hum": 60},
	"vento-forte": {"code": 2, "cloud": 70, "wind": 40, "precip": 0.0, "hum": 65},
	"chuva-fraca": {"code": 61, "cloud": 80, "wind": 10, "precip": 0.6, "hum": 85},
	"chuva-forte": {"code": 65, "cloud": 95, "wind": 22, "precip": 3.0, "hum": 92},
	"tempestade": {"code": 95, "cloud": 100, "wind": 45, "precip": 6.0, "hum": 95},
}
const POS_FILE := "user://ultima_posicao.json"
const PERM := "android.permission.ACCESS_COARSE_LOCATION"
const PERM_FINE := "android.permission.ACCESS_FINE_LOCATION"

var solar: Solar
var override := "auto"
var state_text := "Aguardando Open-Meteo"
var lat := 0.0
var lon := 0.0
var has_pos := false
var _http: HTTPRequest
var _timer: Timer
var _asked_perm := false
var _fix_cb = null                # callback Java guardado enquanto o Android procura a posição
var _fix_timer: Timer
var accuracy := -1.0              # precisão da última posição, em metros
var reason := ""                  # por que está offline (aparece no mapa)
var _fails := 0                   # falhas seguidas do Open-Meteo: tenta de novo em 30 s, 3 vezes
var connection := "online"
var extra = null                  # window.weatherExtra: {elev, temp, code, wind, hum, outlook[], tz, off}
const WMO := {0: "Céu limpo", 1: "Quase limpo", 2: "Parcialmente nublado", 3: "Nublado", 45: "Neblina", 48: "Neblina", 51: "Garoa fraca", 53: "Garoa", 55: "Garoa forte", 56: "Garoa congelante", 57: "Garoa congelante", 61: "Chuva fraca", 63: "Chuva", 65: "Chuva forte", 66: "Chuva congelante", 67: "Chuva congelante forte", 71: "Neve fraca", 73: "Neve", 75: "Neve forte", 77: "Grãos de neve", 80: "Pancadas fracas", 81: "Pancadas de chuva", 82: "Pancadas fortes", 85: "Pancadas de neve", 86: "Pancadas de neve fortes", 95: "Trovoada", 96: "Trovoada com granizo", 99: "Trovoada forte"}


static func wmo_label(c: int) -> String:
	return WMO.get(c, "Tempo variável")


# hora local no fuso do clima (sem clima: a hora do aparelho)
func hour_text() -> String:
	var t := Time.get_unix_time_from_system()
	if extra != null:
		t += float(extra.off)
	else:
		t += Time.get_time_zone_from_system().bias * 60.0
	var d := Time.get_datetime_dict_from_unix_time(int(t))
	return "%02d:%02d" % [d.hour, d.minute]


func _ready() -> void:
	# continua buscando posição e clima com o mundo parado (tela inicial, configurações): antes a busca
	# começava ao abrir o jogo e ficava congelada atrás do menu até perder a conexão
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_http.request_completed.connect(_on_weather)
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(fetch)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weather="):
			override = a.substr(10)
	get_tree().on_request_permissions_result.connect(_on_perm)
	# posição atual de verdade (GPS/rede), não só a última que o Android guardou: a cada 2 minutos
	_fix_timer = Timer.new()
	_fix_timer.wait_time = 10.0       # até a 1ª posição; depois a cada 2 minutos
	add_child(_fix_timer)
	_fix_timer.timeout.connect(_fresh_fix)
	_fix_timer.start()
	if override != "auto":
		apply_preset(override)
		return
	request_weather()


# botão Clima da engrenagem (cycleWeatherMode): Automático volta a buscar o tempo real
func set_override(key: String) -> void:
	override = key
	if key == "auto":
		state_text = "Open-Meteo · sincronizando"
		fetch()
	else:
		apply_preset(key)


# Conexão Online/Offline (setConnectionMode)
func set_connection(m: String) -> void:
	if (m != "online" and m != "offline") or m == connection:
		return
	connection = m
	_timer.stop()
	if m == "offline":
		_http.cancel_request()
		offline()
		if override != "auto":
			apply_preset(override)
	else:
		request_weather()


func apply_preset(key: String) -> void:
	var p: Dictionary = PRESETS.get(key, {})
	if p.is_empty():
		return
	_set_wx(int(p.code), float(p.cloud), float(p.wind), 90.0, float(p.precip), float(p.hum))
	state_text = "Manual · " + key


func _set_wx(code: int, cloud: float, wind: float, wdir: float, precip: float, hum: float) -> void:
	if solar == null:
		return
	solar.weather_code = code
	solar.cloud = clampf(cloud, 0.0, 100.0)
	solar.wind_speed = maxf(0.0, wind)
	solar.wind_direction = wdir
	solar.precip = maxf(0.0, precip)
	solar.humidity = hum


func offline() -> void:
	extra = null
	state_text = "Clima local · modo offline"
	if connection == "offline":
		reason = ""
	_set_wx(0, 0.0, 0.0, 0.0, 0.0, 0.0)


# ---------- posição ----------
func request_weather() -> void:
	if connection == "offline":
		offline()
		return
	state_text = "Open-Meteo · localizando…"
	if OS.get_name() == "Android":
		var gp := OS.get_granted_permissions()
		var granted := PERM in gp or PERM_FINE in gp
		# localização precisa: o Android 12+ só mostra a escolha "precisa/aproximada" se as duas permissões
		# forem pedidas juntas; pedir só a fina é ignorado. request_permissions pede todas do APK de uma vez.
		if not (PERM_FINE in gp) and not _asked_perm:
			_asked_perm = true
			OS.request_permissions()   # as respostas chegam em _on_perm
		if not granted:
			reason = "sem permissão de localização"
		if granted:
			var p := _android_location()
			if p != Vector2.INF:
				use_pos(p.x, p.y)
			else:
				_fallback()
			_fresh_fix()
			return
	_fallback()


func _granted() -> bool:
	var gp := OS.get_granted_permissions()
	return PERM in gp or PERM_FINE in gp


func _on_perm(permission: String, granted: bool) -> void:
	if (permission != PERM and permission != PERM_FINE) or connection == "offline":
		return
	if not granted:
		if not _granted():
			reason = "sem permissão de localização"
		return
	reason = ""
	var p := _android_location()
	if p != Vector2.INF and (not has_pos or state_text.find("offline") >= 0):
		use_pos(p.x, p.y)
	_fresh_fix()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and connection != "offline":
		_fresh_fix()


# pede ao Android uma posição nova (getCurrentLocation: GPS/fused, com o aparelho em uso), sem esperar
func _fresh_fix() -> void:
	if OS.get_name() != "Android" or connection == "offline" or not _granted():
		return
	# a última posição guardada pelo Android também conta (outro app pode ter ligado o GPS)
	var last := _android_location()
	if last != Vector2.INF:
		_apply_fix(last.x, last.y, -1.0)
	elif not has_pos:
		reason = "o Android ainda não entregou a posição (GPS ligado?)"
		state_text = "Clima local · procurando sua localização"
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var rt = Engine.get_singleton("AndroidRuntime")
	var ctx = rt.getApplicationContext() if rt.has_method("getApplicationContext") else rt.getActivity()
	if ctx == null:
		return
	var lm = ctx.getSystemService("location")
	if lm == null:
		return
	var fine := PERM_FINE in OS.get_granted_permissions()
	var prov := ""
	for pv in (["fused", "gps", "network"] if fine else ["network", "fused"]):
		if lm.isProviderEnabled(pv):
			prov = pv
			break
	if prov == "":
		return
	var exe = ctx.getMainExecutor()
	if exe == null:
		return
	_fix_cb = JavaClassWrapper.create_sam_callback("java.util.function.Consumer", _on_fix_java)
	if _fix_cb == null:
		return
	lm.getCurrentLocation(prov, null, exe, _fix_cb)


# chega pela linha do Android: só lê os números e passa para o jogo no próximo quadro
func _on_fix_java(loc) -> void:
	if loc == null:
		return
	var la := float(loc.getLatitude())
	var lo := float(loc.getLongitude())
	var acc := float(loc.getAccuracy()) if loc.hasAccuracy() else -1.0
	_apply_fix.call_deferred(la, lo, acc)


func _apply_fix(la: float, lo: float, acc: float) -> void:
	if not is_finite(la) or not is_finite(lo) or (la == 0.0 and lo == 0.0) or connection == "offline":
		return
	if acc >= 0.0:
		accuracy = acc
	if _fix_timer.wait_time < 120.0:
		_fix_timer.wait_time = 120.0
	# andou pouco: só corrige a posição mostrada; andou mais de 2 km: busca o clima de novo
	var moved := _dist_m(lat, lon, la, lo)
	if has_pos and moved < 2000.0:
		lat = la
		lon = lo
		_save_pos()
		return
	use_pos(la, lo)


static func _dist_m(a1: float, o1: float, a2: float, o2: float) -> float:
	var k := PI / 180.0
	var x := (o2 - o1) * k * cos((a1 + a2) * 0.5 * k)
	var y := (a2 - a1) * k
	return sqrt(x * x + y * y) * 6371000.0


func _fallback() -> void:
	var p := _saved_pos()
	if p != Vector2.INF:
		use_pos(p.x, p.y)
	else:
		if reason == "":
			reason = "sem localização"
		offline()


# última posição conhecida pelo Android (rede, passiva ou GPS), sem ligar o GPS
func _android_location() -> Vector2:
	if not Engine.has_singleton("AndroidRuntime"):
		return Vector2.INF
	var rt = Engine.get_singleton("AndroidRuntime")
	var ctx = rt.getApplicationContext() if rt.has_method("getApplicationContext") else rt.getActivity()
	if ctx == null:
		return Vector2.INF
	var lm = ctx.getSystemService("location")
	if lm == null:
		return Vector2.INF
	# a mais nova; se duas forem de menos de 2 minutos de diferença, a mais precisa
	var best = null
	for prov in ["gps", "fused", "network", "passive"]:
		if not lm.isProviderEnabled(prov) and prov != "passive":
			continue
		var loc = lm.getLastKnownLocation(prov)
		if loc == null:
			continue
		if best == null:
			best = loc
			continue
		var dt := (int(loc.getTime()) - int(best.getTime())) / 1000.0
		if dt > 120.0 or (absf(dt) <= 120.0 and float(loc.getAccuracy()) < float(best.getAccuracy())):
			best = loc
	if best == null:
		return Vector2.INF
	var la := float(best.getLatitude())
	var lo := float(best.getLongitude())
	if not is_finite(la) or not is_finite(lo) or (la == 0.0 and lo == 0.0):
		return Vector2.INF
	return Vector2(la, lo)


func _saved_pos() -> Vector2:
	if not FileAccess.file_exists(POS_FILE):
		return Vector2.INF
	var d = JSON.parse_string(FileAccess.open(POS_FILE, FileAccess.READ).get_as_text())
	if d is Dictionary and d.has("lat") and d.has("lon"):
		return Vector2(float(d.lat), float(d.lon))
	return Vector2.INF


func use_pos(la: float, lo: float) -> void:
	has_pos = true
	lat = la
	lon = lo
	_save_pos()
	fetch()


func _save_pos() -> void:
	var f := FileAccess.open(POS_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lat": snappedf(lat, 0.000001), "lon": snappedf(lon, 0.000001), "t": Time.get_unix_time_from_system()}))


# ---------- Open-Meteo ----------
func fetch() -> void:
	_timer.stop()
	if connection == "offline":
		offline()
		if override != "auto":
			apply_preset(override)
		return
	if not has_pos:
		offline()
		return
	state_text = "Open-Meteo · sincronizando"
	var url := "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&current=weather_code,cloud_cover,wind_speed_10m,wind_direction_10m,precipitation,relative_humidity_2m,temperature_2m&hourly=weather_code,temperature_2m&timezone=auto" % [lat, lon]
	_http.cancel_request()
	var err := _http.request(url)
	if err != OK:
		_failed("não deu para abrir a conexão (erro %d)" % err)


const RESULT_TXT := {1: "resposta incompleta", 2: "sem conexão", 3: "sem internet (endereço não encontrado)",
	4: "sem conexão com o servidor", 5: "erro de segurança (TLS)", 8: "resposta grande demais", 13: "o servidor demorou demais"}


func _failed(why: String) -> void:
	reason = why
	_fails += 1
	if override == "auto":
		offline()
	_timer.start(30.0 if _fails <= 3 else 600.0)


func _on_weather(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_failed(RESULT_TXT.get(result, "falha na conexão (%d)" % result))
		return
	if code != 200:
		_failed("o Open-Meteo respondeu %d" % code)
		return
	var d = JSON.parse_string(body.get_string_from_utf8())
	if not (d is Dictionary) or not d.has("current"):
		_failed("resposta do Open-Meteo sem dados")
		return
	_fails = 0
	reason = ""
	_timer.start(600.0)
	var c: Dictionary = d.current
	_set_wx(int(c.get("weather_code", 0)), float(c.get("cloud_cover", 0)), float(c.get("wind_speed_10m", 0.0)),
		float(c.get("wind_direction_10m", 0.0)), float(c.get("precipitation", 0.0)), float(c.get("relative_humidity_2m", 0.0)))
	state_text = "Open-Meteo · sua localização"
	extra = _build_extra(d, c)
	if override != "auto":
		apply_preset(override)


# buildWeatherExtra: altitude, temperatura e as 3 próximas horas
func _build_extra(d: Dictionary, c: Dictionary) -> Dictionary:
	var off := float(d.get("utc_offset_seconds", 0))
	var out := {"elev": d.get("elevation"), "temp": float(c.get("temperature_2m", 0.0)), "code": int(c.get("weather_code", 0)),
		"wind": float(c.get("wind_speed_10m", 0.0)), "hum": float(c.get("relative_humidity_2m", 0.0)), "outlook": [],
		"tz": str(d.get("timezone", "")), "off": off}
	var h = d.get("hourly")
	if h is Dictionary and h.has("time"):
		var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system() + off))
		var key := "%04d-%02d-%02dT%02d" % [now.year, now.month, now.day, now.hour]
		var times: Array = h.time
		var i := -1
		for k in times.size():
			if str(times[k]).begins_with(key):
				i = k
				break
		if i >= 0:
			for k in range(1, 4):
				if i + k < times.size():
					out.outlook.append({"t": str(times[i + k]).substr(11, 5), "temp": float(h.temperature_2m[i + k]), "code": int(h.weather_code[i + k])})
	return out
