# Atualização pequena: o jogador escolhe o arquivo ReiFera-x.y.z.pck que recebeu; se a assinatura e o conteúdo conferem, ele é guardado e entra na próxima abertura (scripts/inicio.gd).
# Arquivo: "RFUP0001", tamanho do json, json {versao, base, tam, sha256}, assinatura, e o pacote a partir do byte 4096. Feito por tools/atualizacao.py.
class_name Atualiza
extends RefCounted

const PCK := "user://atualizacao.pck"


static func versao() -> String:
	return str(Engine.get_meta("atualizacao")) if Engine.has_meta("atualizacao") else str(ProjectSettings.get_setting("application/config/version"))


# chegou ao menu: a atualização funciona
static func abriu_bem() -> void:
	if FileAccess.file_exists("user://atualizacao_abrindo"):
		DirAccess.remove_absolute("user://atualizacao_abrindo")


static func escolhe(diz: Callable) -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		diz.call("Este aparelho não deixou abrir a lista de arquivos.", false)
		return
	DisplayServer.file_dialog_show("Escolha a atualização", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(), func(ok: bool, q: PackedStringArray, _i: int):
		if ok and not q.is_empty():
			instala.call_deferred(q[0], diz))


# devolve "" se deu certo, ou o motivo
static func instala(caminho: String, diz: Callable) -> void:
	diz.call("Conferindo a atualização…", false)
	var m := Engine.get_main_loop() as SceneTree
	await m.process_frame
	await m.process_frame
	var r := _copia(caminho)
	if r.begins_with("!"):
		diz.call(r.substr(1), false)
	else:
		diz.call("Atualização %s pronta! Toque em Fechar o jogo e abra de novo." % r, true)


static func _copia(caminho: String) -> String:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return "!Não consegui abrir esse arquivo."
	if f.get_length() < 5000 or f.get_buffer(8).get_string_from_ascii() != "RFUP0001":
		return "!Esse arquivo não é uma atualização do Rei Fera."
	var n := f.get_32()
	if n < 20 or n > 2000:
		return "!Esse arquivo não é uma atualização do Rei Fera."
	var bruto := f.get_buffer(n)
	var assina := f.get_buffer(256)
	var chave := CryptoKey.new()
	if chave.load_from_string(FileAccess.get_file_as_string("res://data/atualiza_pub.txt"), true) != OK:
		return "!Não consegui conferir a assinatura."
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bruto)
	if not Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), assina, chave):
		return "!A assinatura não confere. O arquivo pode ter chegado incompleto."
	var j = JSON.parse_string(bruto.get_string_from_utf8())
	var base = JSON.parse_string(FileAccess.get_file_as_string("res://data/base.json"))
	if int(j.base) != int(base.codigo):
		return "!Essa atualização é para outra versão do jogo. Instale antes o APK mais novo."
	if f.get_length() != 4096 + int(j.tam):
		return "!O arquivo chegou incompleto. Baixe de novo."
	var novo := PCK + ".novo"
	var s := FileAccess.open(novo, FileAccess.WRITE)
	if s == null:
		return "!Falta espaço no aparelho."
	f.seek(0)
	s.store_buffer(f.get_buffer(4096))
	h = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	var falta := int(j.tam)
	while falta > 0:
		var b := f.get_buffer(mini(falta, 1 << 20))
		if b.is_empty():
			break
		h.update(b)
		s.store_buffer(b)
		falta -= b.size()
	var certo := s.get_error() == OK
	s.close()
	if falta > 0 or not certo or h.finish().hex_encode() != str(j.sha256):
		DirAccess.remove_absolute(novo)
		return "!O arquivo chegou com defeito, ou falta espaço. Baixe de novo."
	if FileAccess.file_exists(PCK):
		DirAccess.remove_absolute(PCK)
	if DirAccess.rename_absolute(novo, PCK) != OK:
		return "!Não consegui guardar a atualização."
	abriu_bem()
	return str(j.versao)
