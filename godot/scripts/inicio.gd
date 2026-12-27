# Primeiro passo do jogo: se há uma atualização pequena instalada (scripts/atualiza.gd), ela entra por cima dos arquivos do APK antes de qualquer outra coisa.
# Não usar aqui nenhum nome de classe do jogo: o que este arquivo carregar não pode mais ser trocado pela atualização.
extends Node


func _ready() -> void:
	_poe_atualizacao()
	get_tree().change_scene_to_file.call_deferred("res://game.tscn")


func _poe_atualizacao() -> void:
	const PCK := "user://atualizacao.pck"
	const TENTA := "user://atualizacao_abrindo"
	if not FileAccess.file_exists(PCK):
		return
	var f := FileAccess.open(PCK, FileAccess.READ)
	if f == null or f.get_buffer(8).get_string_from_ascii() != "RFUP0001":
		return
	var j = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	f.close()
	var base = JSON.parse_string(FileAccess.get_file_as_string("res://data/base.json"))
	if not j is Dictionary or int(j.get("base", 0)) != int(base.codigo):      # APK novo: a atualização antiga não serve mais
		DirAccess.remove_absolute(PCK)
		return
	var vezes := int(FileAccess.get_file_as_string(TENTA)) if FileAccess.file_exists(TENTA) else 0
	if vezes >= 2:                                 # duas aberturas sem chegar ao menu: o jogo volta sozinho ao APK
		DirAccess.rename_absolute(PCK, "user://atualizacao_com_defeito.pck")
		DirAccess.remove_absolute(TENTA)
		return
	var t := FileAccess.open(TENTA, FileAccess.WRITE)
	t.store_string(str(vezes + 1))
	t.close()
	if ProjectSettings.load_resource_pack(PCK, true, 4096):
		Engine.set_meta("atualizacao", str(j.versao))
