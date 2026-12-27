# empacota os arquivos de uma lista (origem<tab>res://destino) num pck: godot --headless --script tools/atualizacao.gd -- lista saida.pck
extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var p := PCKPacker.new()
	var e := p.pck_start(a[1])
	for l in FileAccess.get_file_as_string(a[0]).split("\n", false):
		var c := l.split("\t")
		if e == OK:
			e = p.add_file(c[1], c[0])
	if e == OK:
		e = p.flush()
	print("PCK ", e)
	quit(0 if e == OK else 1)
