class_name GameSettings
extends RefCounted
# Configurações da v508 (engrenagem / Opções do menu), guardadas no aparelho como o localStorage da versão HTML.

const FILE := "user://configuracoes.json"
const SAVE_FILE := "user://jogo_salvo.json"   # GAME_SAVE_KEY 'ancestral_rei_fera_save_v1'

var time_mode := "auto"
var zoom := 0.7
var fullscreen := true          # v487: ligada por padrão no celular
var water_anim := true
var tree_anim := true
var plant_anim := true
var connection := "online"
var weather := "auto"           # não fica salvo na v508 (volta para Automático ao abrir)
var debug := false
var q_trees := "auto"
var q_motion := "auto"
var q_water := "auto"
var q_pixels := "auto"
var light := true
var feixe := 0
var sfx := 100
var music := 100


func load_file() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not (d is Dictionary):
		return
	for k in ["time_mode", "connection", "q_trees", "q_motion", "q_water", "q_pixels"]:
		if d.has(k):
			set(k, str(d[k]))
	for k in ["fullscreen", "water_anim", "tree_anim", "plant_anim", "debug", "light"]:
		if d.has(k):
			set(k, bool(d[k]))
	for k in ["feixe", "sfx", "music"]:
		if d.has(k):
			set(k, int(d[k]))
	if d.has("zoom"):
		zoom = float(d.zoom)


func save_file() -> void:
	var d := {}
	for k in ["time_mode", "zoom", "fullscreen", "water_anim", "tree_anim", "plant_anim", "connection", "debug",
			"q_trees", "q_motion", "q_water", "q_pixels", "light", "feixe", "sfx", "music"]:
		d[k] = get(k)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_FILE)


const MAPA := 22               # muda quando as montanhas mudam de forma


static func save_game(x: float, y: float, dir: int) -> void:
	var f := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"x": roundi(x), "y": roundi(y), "dir": dir, "mapa": MAPA}))


static func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_FILE):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE))
	return d if d is Dictionary else {}


static func clear_game() -> void:
	if FileAccess.file_exists(SAVE_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_FILE))
	if FileAccess.file_exists("user://missoes.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://missoes.json"))
	if FileAccess.file_exists("user://torre.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://torre.json"))
