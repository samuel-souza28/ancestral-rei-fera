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

var solar: Solar
var override := "auto"
var state_text := "Aguardando Open-Meteo"
var lat := 0.0
var lon := 0.0
var has_pos := false
var _http: HTTPRequest
var _timer: Timer
var _asked_perm := false
var connection := "online"


func _ready() -> void:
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
	state_text = "Clima local · modo offline"
	_set_wx(0, 0.0, 0.0, 0.0, 0.0, 0.0)


# ---------- posição ----------
func request_weather() -> void:
	if connection == "offline":
		offline()
		return
	state_text = "Open-Meteo · localizando…"
	if OS.get_name() == "Android":
		var granted := PERM in OS.get_granted_permissions()
		if not granted and not _asked_perm:
			_asked_perm = true
			OS.request_permission(PERM)   # a resposta chega em _on_perm
			_fallback()
			return
		if granted:
			var p := _android_location()
			if p != Vector2.INF:
				use_pos(p.x, p.y)
				return
	_fallback()


func _on_perm(permission: String, granted: bool) -> void:
	if permission != PERM or not granted or connection == "offline":
		return
	var p := _android_location()
	if p != Vector2.INF and (not has_pos or state_text.find("offline") >= 0):
		use_pos(p.x, p.y)


func _fallback() -> void:
	var p := _saved_pos()
	if p != Vector2.INF:
		use_pos(p.x, p.y)
	else:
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
	var best = null
	for prov in ["network", "passive", "gps", "fused"]:
		var loc = lm.getLastKnownLocation(prov)
		if loc == null:
			continue
		if best == null or int(loc.getTime()) > int(best.getTime()):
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
	var f := FileAccess.open(POS_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lat": snappedf(la, 0.001), "lon": snappedf(lo, 0.001), "t": Time.get_unix_time_from_system()}))
	fetch()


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
	var url := "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&current=weather_code,cloud_cover,wind_speed_10m,wind_direction_10m,precipitation,relative_humidity_2m,temperature_2m&hourly=weather_code,temperature_2m&timezone=auto" % [lat, lon]
	_http.cancel_request()
	if _http.request(url) != OK:
		if override == "auto":
			offline()
		_timer.start(600.0)


func _on_weather(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_timer.start(600.0)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if override == "auto":
			offline()
		return
	var d = JSON.parse_string(body.get_string_from_utf8())
	if not (d is Dictionary) or not d.has("current"):
		if override == "auto":
			offline()
		return
	var c: Dictionary = d.current
	_set_wx(int(c.get("weather_code", 0)), float(c.get("cloud_cover", 0)), float(c.get("wind_speed_10m", 0.0)),
		float(c.get("wind_direction_10m", 0.0)), float(c.get("precipitation", 0.0)), float(c.get("relative_humidity_2m", 0.0)))
	state_text = "Open-Meteo · sua localização"
	if override != "auto":
		apply_preset(override)
