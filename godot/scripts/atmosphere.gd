# Desenha as camadas de luz da v508 numa camada de tela entre o mundo e os botões.
class_name Atmosphere
extends CanvasLayer

var solar: Solar
var sky_fx: Node = null     # deriva das nuvens e cobertura suavizada (SkyFx)
var view := Rect2()
const SKY_STOPS := [0.0, 0.15, 0.25, 0.3, 0.7, 1.0]
var _sky_tex: Array[Texture2D] = []
var player: Node2D
var fire: Node = null       # FireMagic (TORCH do Ignis)
var feral: Node = null
var cam_zoom := 0.7
var acima := false          # acima das nuvens (pico da Torre): sem véu de céu coberto
var dentro := 0             # 1: salão da Torre (penumbra fixa, sem céu); 2: laboratório sob a cúpula; 3: caverna dos cristais; 4: catarata (raios de sol mais fracos sobre a água)
var _rect: ColorRect
var _mat: ShaderMaterial


var _vp: SubViewport
var _view: TextureRect
var _conta := 0
var nevoa := 0.0                 # quanto há de névoa agora (a cidade usa para o halo dos lampiões)
var lugar_de_nevoa := true       # Bosque, Reino Nobre e Catarata; salas, caverna e o alto da Torre não
var _corre := 0.0
var _tinha := false
var folga := true                # reinotest SO=peso compara com e sem
var _onde := Vector2.INF
var veu_fundo: ShaderMaterial    # pico da Torre: véu que tira do fundo a luz do Ignis (torre.gd)
const RES := 0.25            # a v508 desenha estas camadas em meia resolução; gradientes suaves aguentam 1/4


func _ready() -> void:
	layer = 1
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/atmosphere.gdshader")
	_mat.set_shader_parameter("ruido", load("res://assets/menu/vivo/ruido.png"))
	_rect.material = _mat
	_vp.add_child(_rect)
	_view = TextureRect.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.texture = _vp.get_texture()
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_view.material = cm
	add_child(_view)


func _process(dt: float) -> void:
	if solar == null:
		return
	_nevoa(dt)
	var s: Dictionary = solar.state
	var vp := get_viewport()
	var screen := vp.get_visible_rect().size
	var small := Vector2i(maxi(8, int(screen.x * RES)), maxi(8, int(screen.y * RES)))
	# luz do céu: muda devagar e fica presa à tela, então de dia basta um quadro em cada três; à noite acompanha a câmera, porque o clarão da tocha anda com o Jin
	_conta += 1
	var onde: Vector2 = vp.get_canvas_transform().origin
	var noite := float(s.nightness) > 0.02 or dentro != 0 or nevoa > 0.0
	if not folga or _vp.size != small or _conta % (2 if noite else 3) == 0 or (noite and onde != _onde):
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_onde = onde
	if _vp.size != small:
		_vp.size = small
		_rect.size = Vector2(small)
	var vs := screen / cam_zoom
	_mat.set_shader_parameter("view_size", vs)
	if player:
		var sp: Vector2 = vp.get_canvas_transform() * player.global_position
		_mat.set_shader_parameter("player_pos", sp / cam_zoom)
	# drawAtmosphere da v510 só desenha com a Luz ligada; o céu coberto (drawSkyCover) continua
	var lit := Solar.lighting
	var esc: float = minf(s.nightness, 0.60) if dentro == 2 else (0.42 if dentro == 1 else (0.34 if dentro == 3 else (0.80 * s.nightness if dentro == 5 else (0.24 if dentro == 6 else (0.0 if dentro == 7 else s.nightness)))))     # nas salas da Torre há velas
	_mat.set_shader_parameter("nightness", esc if lit else 0.0)
	_torch_dark(vp)
	if acima and veu_fundo:
		for n in ["view_size", "nightness", "th0", "th1", "th2", "th3", "th4", "th5", "th6", "th7"]:
			veu_fundo.set_shader_parameter(n, _mat.get_shader_parameter(n))
	_mat.set_shader_parameter("warm", s.warmOpacity if lit else 0.0)
	_mat.set_shader_parameter("ambient", s.ambient if lit else 0.0)
	_mat.set_shader_parameter("progress", s.progress)
	_mat.set_shader_parameter("elevation", s.elevation)
	_mat.set_shader_parameter("moon_vis", s.moonVisibility if lit else 0.0)
	_mat.set_shader_parameter("night_progress", s.nightProgress)
	_mat.set_shader_parameter("cloud", s.cloud)
	_sky_cover(screen)
	if dentro == 1 or dentro == 3 or dentro == 5 or dentro >= 6:
		for n in ["warm", "ambient", "moon_vis", "beam_op"]:
			_mat.set_shader_parameter(n, 0.0)
		return
	# drawSunbeams: opacidade min(1, raios * (.42 + .58 * ambiente)); inclinação acompanha o sol
	_mat.set_shader_parameter("beam_op", minf(1.0, s.sunbeamOpacity * (0.42 + 0.58 * s.ambient)) * (0.38 if dentro == 4 else 1.0) if lit else 0.0)
	_mat.set_shader_parameter("beam_phase", -0.30 + s.progress * 0.60)


# horários do Samuel: leve às 18h, mais forte às 19h, intensa das 21h às 5h, leve de novo às 6h e some às 6h30
const NEVOA := [[0.0, 1.0], [5.0, 1.0], [5.9, 0.32], [6.05, 0.30], [6.5, 0.0], [18.0, 0.0], [18.2, 0.30], [18.85, 0.33], [19.1, 0.54], [20.6, 0.60], [21.05, 1.0], [24.0, 1.0]]
static func nevoa_da_hora(h: float) -> float:
	for i in NEVOA.size() - 1:
		if h <= NEVOA[i + 1][0]:
			return lerpf(NEVOA[i][1], NEVOA[i + 1][1], smoothstep(0.0, 1.0, (h - NEVOA[i][0]) / (NEVOA[i + 1][0] - NEVOA[i][0])))
	return 1.0


func _nevoa(dt: float) -> void:
	var alvo := nevoa_da_hora(Rotina.hora(solar)) if lugar_de_nevoa else 0.0
	nevoa = (move_toward(nevoa, alvo, dt * 0.35) if _tinha else alvo) if lugar_de_nevoa else 0.0      # trocou a hora no menu: ela chega e vai embora aos poucos
	_tinha = lugar_de_nevoa
	_mat.set_shader_parameter("nevoa", nevoa)
	if nevoa <= 0.0:
		return
	_corre += minf(dt, 0.1)
	var o := view.position
	_mat.set_shader_parameter("nevoa_noite", clampf(float(solar.state.nightness) * 1.1, 0.0, 1.0) if Solar.lighting else 0.0)
	_mat.set_shader_parameter("nv1", _volta(o * Vector2(1.0, 1.7) / 1150.0 + Vector2(-0.0120, 0.0030) * _corre))
	_mat.set_shader_parameter("nv2", _volta(o * Vector2(1.0, 1.5) / 520.0 + Vector2(0.0160, -0.0050) * _corre))
	_mat.set_shader_parameter("nv3", _volta(o * Vector2(1.0, 1.3) / 3100.0 + Vector2(-0.0020, 0.0010) * _corre))


func _volta(q: Vector2) -> Vector2:
	return Vector2(fposmod(q.x, 1.0), fposmod(q.y, 1.0))


# drawSkyCover (celular): cobertura suavizada escolhe o par de texturas e o peso (em 24 passos)
func _sky_cover(screen: Vector2) -> void:
	var c: float = sky_fx.cover_shown if sky_fx and sky_fx.cover_shown >= 0.0 else clampf(float(solar.state.get("cloud", 0.0)), 0.0, 1.0)
	var A := 0.32 * pow(c, 0.8)
	if acima:
		A = 0.0
	_mat.set_shader_parameter("sky_alpha", A if A > 0.01 else 0.0)
	if A <= 0.01:
		return
	if _sky_tex.is_empty():
		for i in 6:
			_sky_tex.append(load("res://assets/clouds/sky_%d.png" % i))
	var i := 0
	while i < SKY_STOPS.size() - 2 and c > SKY_STOPS[i + 1]:
		i += 1
	var f := clampf((c - SKY_STOPS[i]) / (SKY_STOPS[i + 1] - SKY_STOPS[i]), 0.0, 1.0)
	var q := roundf(f * 24.0) / 24.0
	var ta := _sky_tex[i]
	var tb := _sky_tex[i + 1]
	if q >= 1.0:
		ta = tb
		q = 0.0
	var tile := float(ta.get_width()) * 1.3
	var drift: Vector2 = sky_fx.drift if sky_fx else Vector2.ZERO
	var cx := roundf(view.position.x)
	var cy := roundf(view.position.y)
	var ox := fposmod((drift.x - cx * 1.1) * cam_zoom, tile)
	var oy := fposmod((drift.y - cy * 1.1) * cam_zoom, tile)
	_mat.set_shader_parameter("sky_a", ta)
	_mat.set_shader_parameter("sky_b", tb)
	_mat.set_shader_parameter("sky_q", q)
	_mat.set_shader_parameter("sky_off", Vector2(ox, oy))
	_mat.set_shader_parameter("sky_tile", tile)
	_mat.set_shader_parameter("screen_pts", screen)


# luzes do equipamento: o leão ou a aura do corpo vale mais que a das peças; a duplicata tem a sua
var leao = null
var duplicata = null
var anc = null
var lut = null
func extra_luz() -> Array:
	var f: Array = anc.luzes() if anc else []
	if f.is_empty() and lut:
		f = lut.luzes()
	if not f.is_empty():
		return f
	var a: Array = leao.luzes() if leao else []
	if a.is_empty() and player.roupa:
		a = player.roupa.luzes()
	return a + (duplicata.luzes() if duplicata else [])


# torchDark: buracos na escuridão em volta do Jin, à frente dele e em volta da chama do Ignis
func _torch_dark(vp: Viewport) -> void:
	var ls: Array = fire.luzes() + extra_luz() + fire.luz_fixa if fire and player and Solar.lighting else []      # [ponto no mundo, raio, força]
	for i in 5:
		var h := Vector4.ZERO
		if i < ls.size():
			var q: Vector2 = vp.get_canvas_transform() * (ls[i][0] as Vector2) / cam_zoom
			h = Vector4(q.x, q.y, ls[i][1], ls[i][2])
		_mat.set_shader_parameter("th%d" % (i + 3), h)
	var k: float = fire.brilho() if fire else 0.0
	if k <= 0.01 or player == null or not Solar.lighting:
		for n in ["th0", "th1", "th2"]:
			_mat.set_shader_parameter(n, Vector4.ZERO)
		return
	var t := Time.get_ticks_msec() * 0.001
	var fl := 1.0 + 0.035 * sin(t * 13.0) + 0.025 * sin(t * 7.3)
	var fk := 1.15 if (feral and feral.feral) else 1.0
	var d: Vector2 = FireMagic.FIRE_DIR[player.dir]
	var ct := vp.get_canvas_transform()
	var P: Vector2 = player.global_position - Vector2(0, float(player.jump_z))
	var pp := ct * P / cam_zoom
	var tp := ct * Vector2(fire.torch.x, fire.torch.y - fire.torch.z) / cam_zoom
	_mat.set_shader_parameter("th0", Vector4(pp.x, pp.y - 40.0 * fk, 175.0 * k * fl * fk, 0.9 * k))
	_mat.set_shader_parameter("th1", Vector4(pp.x + d.x * 120.0 * fk, pp.y - 12.0 + d.y * 85.0 * fk, 150.0 * k * fl * fk, 0.78 * k))
	_mat.set_shader_parameter("th2", Vector4(tp.x, tp.y, 70.0 * k * fl, 0.6 * k))
