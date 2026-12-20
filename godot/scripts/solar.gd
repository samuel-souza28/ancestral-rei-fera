# Luz do dia da v508 (solarLightingAtMinute): relógio do aparelho, nascer 5:30 e pôr do sol 17:30
# enquanto o clima real não diz outros horários. Modos: automático, amanhecer, manhã, dia, meio-dia,
# tarde, pôr do sol, crepúsculo e noite (troca suave em 1,5 s).
class_name Solar
extends Node

const MODES := ["auto", "dawn", "morning", "day", "noon", "afternoon", "sunset", "twilight", "night"]

var mode := "auto"
# Luz da engrenagem (lightingEnabled da v510): desligada, some a escuridão da noite, o laranja, o luar,
# os raios de sol e de lua, todas as sombras, reflexos, estrelas na água e as luzes noturnas
static var lighting := true
var sunrise := 330.0
var sunset := 1050.0
var cloud := 0.0          # weatherCloud (0 a 100)
var weather_code := 0
var precip := 0.0         # weatherPrecip (mm)
var wind_speed := 0.0     # windSpeed (km/h)
var wind_direction := 0.0 # windDirection (graus)
var humidity := 0.0
var state := {}
var _from := {}
var _trans_t := -1.0


func _ready() -> void:
	state = at_minute(current_minute())


func current_minute() -> float:
	if mode == "auto":
		var t := Time.get_time_dict_from_system()
		return float(t.hour * 60 + t.minute) + float(t.second) / 60.0
	return minute_for_mode(mode)


func minute_for_mode(m: String) -> float:
	var sr := sunrise
	var ss := sunset
	var span := maxf(60.0, ss - sr)
	var v := 0.0
	match m:
		"dawn": v = sr - 16.0
		"morning": v = sr + span * 0.20
		"day": v = sr + span * 0.43
		"noon": v = sr + span * 0.50
		"afternoon": v = sr + span * 0.76
		"sunset": v = ss - 14.0
		"twilight": v = ss + 22.0
		"night": v = ss + (1440.0 - span) * 0.5
	return fposmod(v, 1440.0)


func set_mode(m: String) -> void:
	if m == mode or not MODES.has(m):
		return
	_from = state.duplicate()
	mode = m
	_trans_t = 0.0


static func _c01(v: float) -> float:
	return clampf(v, 0.0, 1.0)


func at_minute(minute: float) -> Dictionary:
	var span := maxf(60.0, sunset - sunrise)
	var progress := _c01((minute - sunrise) / span)
	var rise := _c01((minute - (sunrise - 55.0)) / 85.0)
	var fall := _c01(((sunset + 55.0) - minute) / 85.0)
	var daylight := minf(rise, fall)
	var elevation := sin(PI * progress)
	var angle := PI - 0.36 - (PI - 0.72) * progress
	var cl := _c01(cloud / 100.0)
	var shadow_scale := 0.48 + 1.14 * (1.0 - elevation)
	var cloud_light := 1.0 - cl * 0.48
	var nightness := _c01(1.0 - daylight)
	var stars := 0.0
	if minute < sunrise + 15.0:
		stars = 1.0 - _c01((minute - (sunrise - 55.0)) / 70.0)
	elif minute > sunset - 10.0:
		stars = _c01((minute - (sunset - 10.0)) / 70.0)
	var dawn_glow := maxf(0.0, 1.0 - absf(minute - (sunrise - 8.0)) / 88.0)
	var dusk_glow := maxf(0.0, 1.0 - absf(minute - (sunset - 8.0)) / 88.0)
	var bad := 0.35 if (weather_code >= 51 and weather_code <= 99) else 1.0
	var night_len := fposmod(sunrise + 1440.0 - sunset, 1440.0)
	if night_len == 0.0:
		night_len = 720.0
	var since := fposmod(minute - sunset + 1440.0, 1440.0)
	var in_night := since <= night_len
	var np := since / night_len if in_night else 0.0
	var moon_arc := sin(PI * np) if in_night else 0.0
	var moon_vis := _c01((nightness - 0.15) / 0.5) * (1.0 - cl * 0.6) if in_night else 0.0
	var ma := PI - 0.36 - (PI - 0.72) * np
	return {
		minute = minute, nightProgress = np, moonArc = moon_arc, moonVisibility = moon_vis,
		progress = progress, elevation = elevation, daylight = daylight, nightness = nightness,
		starVisibility = _c01(stars), shadowX = cos(angle), shadowY = sin(angle), shadowScale = shadow_scale,
		moonShadowX = cos(ma), moonShadowY = sin(ma), moonShadowScale = 0.48 + 1.14 * (1.0 - moon_arc),
		shadowOpacity = daylight * (0.58 + 0.22 * (1.0 - elevation)) * cloud_light,
		ambient = daylight * (1.0 - cl * 0.34), cloud = cl, nightOpacity = 0.42 * (1.0 - daylight),
		warmOpacity = 0.13 * maxf(dawn_glow, dusk_glow) * (1.0 - cl * 0.45),
		sunbeamOpacity = daylight * (1.0 - cl * 0.82) * bad,
	}


func _process(dt: float) -> void:
	var target := at_minute(current_minute())
	if _trans_t >= 0.0:
		_trans_t += dt
		var t := _c01(_trans_t / 1.5)
		var e := t * t * (3.0 - 2.0 * t)
		var out := {}
		for k in target:
			out[k] = lerpf(_from.get(k, target[k]), target[k], e)
		state = out
		if t >= 1.0:
			_trans_t = -1.0
	else:
		state = target
