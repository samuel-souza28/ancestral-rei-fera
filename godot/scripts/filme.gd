class_name Filme
extends RefCounted
# Animação grande lida aos poucos: os quadros (webp) ficam num arquivo só e são abertos em segundo plano, poucos de cada vez.
# Num aparelho lento ela pula quadros em vez de travar. Só duas texturas na memória (a atual e a anterior, para a passagem macia).
var info: Dictionary
var arq := ""
var _dados := PackedByteArray()
var _abre := -1
var tex: ImageTexture = null
var velha: ImageTexture = null
var ret := Rect2()               # lugar da cena na tela de 1024x576 do vídeo
var velha_r := Rect2()
var troca := 0.0                 # 1 -> 0 enquanto a cena anterior some
var cena := ""
var _i := -1
var _ped := {}                   # chave -> tarefa
var _pronto := {}
var _mu := Mutex.new()


func _init(json: String, bin: String) -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(json))
	arq = bin
	# no celular o arquivo vem comprimido dentro do APK: abre uma vez só, em segundo plano, e recorta da memória
	_abre = WorkerThreadPool.add_task(func(): _dados = FileAccess.get_file_as_bytes(arq))


func total(c: String) -> int:
	return info.cenas[c].q.size()


func _le(k: String, a: int, n: int) -> void:
	var im := Image.new()
	if _dados.size() >= a + n:
		im.load_webp_from_buffer(_dados.slice(a, a + n))
		if not im.is_empty():
			im.convert(Image.FORMAT_RGBA8)
	_mu.lock()
	_pronto[k] = im
	_mu.unlock()


func _pede(c: String, i: int) -> void:
	var k := "%s/%d" % [c, i]
	if _ped.has(k) or _pronto.has(k) or _ped.size() >= 3 or i < 0 or i >= total(c):
		return
	var q: Array = info.cenas[c].q[i]
	_ped[k] = WorkerThreadPool.add_task(_le.bind(k, int(q[0]), int(q[1])), true)


# quer: quadro desta hora; depois: os próximos (na ordem em que vão aparecer)
func mostra(c: String, i: int, depois: Array, dt: float) -> void:
	if _abre >= 0:
		if not WorkerThreadPool.is_task_completed(_abre):
			return
		WorkerThreadPool.wait_for_task_completion(_abre)
		_abre = -1
	for k in _ped.keys():
		if WorkerThreadPool.is_task_completed(_ped[k]):
			WorkerThreadPool.wait_for_task_completion(_ped[k])
			_ped.erase(k)
	troca = maxf(0.0, troca - dt / 0.22)
	if c == cena and i == _i:
		pass
	else:
		_mu.lock()
		var k := "%s/%d" % [c, i]
		var im: Image = _pronto.get(k)
		if im == null and c == cena:                 # o da hora ainda não abriu: usa o mais perto que já está pronto
			for d in depois:
				im = _pronto.get("%s/%d" % [c, d])
				if im:
					i = d
					break
		_mu.unlock()
		if im and not im.is_empty():
			if c != cena:
				var v := velha
				velha = tex
				velha_r = ret
				tex = v
				var q: Array = info.cenas[c].r            # cada cena tem o seu recorte (asas abertas ocupam mais)
				ret = Rect2(q[0], q[1], q[2], q[3])
				troca = 1.0 if velha else 0.0
			if tex == null or tex.get_width() != im.get_width() or tex.get_height() != im.get_height():
				tex = ImageTexture.create_from_image(im)
			else:
				tex.update(im)
			cena = c
			_i = i
		else:
			_pede(c, i)
	for d in depois:
		_pede(c, d)
	_mu.lock()
	for k in _pronto.keys():
		var p: PackedStringArray = k.split("/")
		if p[0] != c or (int(p[1]) != i and not depois.has(int(p[1]))):
			_pronto.erase(k)
	_mu.unlock()


func fecha() -> void:
	if _abre >= 0:
		WorkerThreadPool.wait_for_task_completion(_abre)
		_abre = -1
	for k in _ped:
		WorkerThreadPool.wait_for_task_completion(_ped[k])
	_ped.clear()
	_pronto.clear()
	_dados = PackedByteArray()
	tex = null
	velha = null
	cena = ""
	_i = -1
