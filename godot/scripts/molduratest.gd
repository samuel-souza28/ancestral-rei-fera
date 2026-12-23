extends Node
# --molduratest=pasta: a árvore e as cinco molduras das maestrias, dormindo, tocadas e aprendidas, em vários instantes da animação.
var pasta := ""
var m: Node


func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_jpg(pasta + "/" + n + ".jpg", 0.95)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	await get_tree().create_timer(5.0).timeout
	while not m.hud_node.visible:
		await get_tree().process_frame
	var P: Passivas = Passivas.current
	var guarda: Array = P.tidas.keys()
	P.tidas.clear()
	var inv: InvUi = m.hud_node.inv
	inv.open_atr()
	inv.abre_arvore()
	var A: ArvoreUi = inv.arvore
	await get_tree().create_timer(0.6).timeout
	A.set_process(false)
	A.modulate.a = 1.0
	for k in 60:
		A._process(0.05)
	await _foto("0_dormindo")
	for r in ["m", "f", "a", "k", "s"]:
		for i in 4:
			P.tidas[r + str(i + 1)] = true
	for k in 60:
		A._process(0.05)
	await _foto("0_meio")
	A._alvo_cam = null
	A.z = 1.3
	for id in Passivas.LISTA:
		P.tidas[id] = true
	for l in [["M", -330, -160], ["F", -330, 160], ["A", 330, -160], ["K", 330, 160]]:
		A.cam = Vector2(l[1], l[2])
		for q in 6:
			A._process(0.11)
		await _foto("l_" + l[0])
	A.cam = Vector2.ZERO
	A._alvo_z = A._z_todo()
	A._alvo_cam = Vector2.ZERO
	for k in 60:
		A._process(0.05)
	await _foto("1_todas")
	for id in ArvoreUi.MOLDURAS + ["jin"]:
		A._alvo_cam = null
		A.z = 1.7
		A.cam = A._pos.get(id, Vector2.ZERO)
		A.t = 6.4
		for q in 64:
			A._process(1.0 / 15.0)
			await _foto("z_%s_%02d" % [id, q])
	P.tidas.clear()
	for k in guarda:
		P.tidas[k] = true
	print("FIM molduras")
	get_tree().quit()
