extends Control
# Uma barra do Diário (progresso, XP, cartões pequenos) desenhada pelo shader assets/ui/barra.gdshader.
# Sem class_name: entra por preload. Só existe com a tela aberta; fechou, some junto.
const SHADER := preload("res://assets/ui/barra.gdshader")
const CORES := {
	"ambar": [Color("#ffe39a"), Color("#f2b33d"), Color("#a8620f")],
	"verde": [Color("#c9ff9e"), Color("#52c25a"), Color("#1f6b34")],
}
const PAD := 10.0

var valor := 0.0          # o que aparece agora
var extra := 0.0          # fim da parte listrada (0 a 1)
var pronta := 0.0
var clarao := 0.0
var _alvo := -1.0
var _alvo_extra := 0.0
var _tw: Tween
var _pronta_alvo := 0.0
var _mat: ShaderMaterial
var usado := true         # a tela marca a cada quadro; a que não foi usada some
var _preso := false       # durante a recompensa a animação manda


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("semente", randf() * 10.0)
	material = _mat


func cor(k: String) -> void:
	var c: Array = CORES[k]
	_mat.set_shader_parameter("claro", c[0])
	_mat.set_shader_parameter("meio", c[1])
	_mat.set_shader_parameter("escuro", c[2])


# r: onde fica a barra (sem a folga). k: valor alvo; mais: o que a missão vai dar (fração)
func poe(r: Rect2, k: float, mais := 0.0, ok := false) -> void:
	usado = true
	position = r.position - Vector2(PAD, PAD)
	size = r.size + Vector2(PAD, PAD) * 2.0
	k = clampf(k, 0.0, 1.0)
	_alvo_extra = clampf(k + mais, 0.0, 1.0) if mais > 0.0 else 0.0
	_pronta_alvo = 1.0 if ok else 0.0
	if _preso:
		return
	if _alvo < 0.0:                               # abriu: enche do zero, rápido no começo e parando suave
		_alvo = k
		_anima(0.0, k, 0.6)
	elif absf(k - _alvo) > 0.0005:                # trocou de missão: desliza do valor antigo para o novo
		_alvo = k
		_anima(valor, k, 0.45)


func _anima(de: float, para: float, dur: float) -> void:
	if _tw:
		_tw.kill()
	valor = de
	_tw = create_tween()
	_tw.tween_property(self, "valor", para, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# recompensa: a parte listrada enche e vira XP; se passou do nível, completa, brilha e recomeça com o que sobrou
func recebe(de: float, mais: float, subiu: bool, sobra: float) -> void:
	if _tw:
		_tw.kill()
	_preso = true
	_alvo = sobra if subiu else clampf(de + mais, 0.0, 1.0)
	valor = de
	extra = clampf(de + mais, 0.0, 1.0)
	_alvo_extra = extra
	_tw = create_tween()
	_tw.tween_interval(0.35)
	if subiu:
		_tw.tween_property(self, "valor", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_tw.tween_property(self, "clarao", 1.0, 0.10)
		_tw.tween_callback(func(): _alvo_extra = 0.0; extra = 0.0)
		_tw.tween_property(self, "clarao", 0.0, 0.45)
		_tw.tween_property(self, "valor", 0.0, 0.25).set_ease(Tween.EASE_IN)
		_tw.tween_property(self, "valor", sobra, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_tw.tween_property(self, "valor", clampf(de + mais, 0.0, 1.0), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_tw.tween_callback(func(): _alvo_extra = 0.0; extra = 0.0)
		_tw.tween_property(self, "clarao", 1.0, 0.10)
		_tw.tween_property(self, "clarao", 0.0, 0.45)


func _process(dt: float) -> void:
	extra = move_toward(extra, maxf(_alvo_extra, valor) if _alvo_extra > 0.0 else 0.0, dt * 1.5)
	pronta = move_toward(pronta, _pronta_alvo, dt * 3.0)
	_mat.set_shader_parameter("tam", size)
	_mat.set_shader_parameter("pad", PAD)
	_mat.set_shader_parameter("borda", clampf(size.y * 0.06, 1.2, 2.2))
	_mat.set_shader_parameter("valor", valor)
	_mat.set_shader_parameter("extra", extra)
	_mat.set_shader_parameter("pronta", pronta)
	_mat.set_shader_parameter("clarao", clarao)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
