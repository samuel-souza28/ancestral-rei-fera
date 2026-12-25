class_name Filme
extends RefCounted
# Filmes do dragão (tools/arte_dragao_filmes.py): os quadros (webp) ficam num arquivo só e são abertos em segundo plano, sempre uns 14 à frente.
# Um quadro nunca é pulado: se o próximo ainda não abriu, `falta` fica verdadeiro e quem manda no relógio espera por ele.
const QPS := 30.0
const FRENTE := 14
var info: Dictionary
var arq := ""
var _dados := PackedByteArray()
var _abre := -1
var tex: ImageTexture = null
var velha: ImageTexture = null
var ret := Rect2()               # lugar do quadro na cena de 1024x576
var velha_r := Rect2()
var img := -1                    # qual imagem está na tela
var velha_img := -1
var troca := 0.0                 # 1 -> 0 enquanto a pose anterior some (só quando a troca não é emendada)
var cena := ""
var falta := false
var _i := -1
var _ped := {}                   # imagem -> tarefa
var _pronto := {}
var _mu := Mutex.new()
var _anel := {}                  # tamanho -> [texturas, vez]: escreve sempre na que não está na tela
var _uso: Array = []


func _init(json: String, bin: String) -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(json))
	arq = bin
	# no celular o arquivo vem comprimido dentro do APK: abre uma vez só, em segundo plano, e recorta da memória
	_abre = WorkerThreadPool.add_task(func(): _dados = FileAccess.get_file_as_bytes(arq))


func indice() -> int:
	return _i


func total(c: String) -> int:
	return info.filmes[c].q.size()


func marca(c: String, m: String) -> int:
	return int(info.filmes[c][m])


# lugar de um quadro na cena de 1024x576
func lugar(c: String, i: int) -> Rect2:
	var q: Array = info.filmes[c].q[clampi(i, 0, total(c) - 1)]
	return Rect2(q[1], q[2], q[3], q[4])


func _le(k: int, a: int, n: int) -> void:
	var im := Image.new()
	if _dados.size() >= a + n:
		im.load_webp_from_buffer(_dados.slice(a, a + n))
		if not im.is_empty():
			im.convert(Image.FORMAT_RGBA8)
	_mu.lock()
	_pronto[k] = im
	_mu.unlock()


func _pede(k: int) -> void:
	if _ped.has(k) or _pronto.has(k) or _ped.size() >= 4:
		return
	var q: Array = info.img[k]
	_ped[k] = WorkerThreadPool.add_task(_le.bind(k, int(q[0]), int(q[1])), true)


func _textura(im: Image) -> ImageTexture:
	var s := im.get_size()
	if not _anel.has(s):
		_anel[s] = [[], 0]
	_uso.erase(s)
	_uso.append(s)
	while _uso.size() > 3:
		_anel.erase(_uso.pop_front())
	var a: Array = _anel[s]
	if a[0].size() < 2:
		a[0].append(ImageTexture.create_from_image(im))
		a[1] = a[0].size() - 1
		return a[0][-1]
	a[1] = 1 - a[1]
	a[0][a[1]].update(im)
	return a[0][a[1]]


# c, i: quadro desta hora; depois: [[cena, quadro], ...] na ordem em que vão aparecer; macia: a pose muda, passa de uma para a outra; forca: não espera mais
func mostra(c: String, i: int, depois: Array, dt: float, macia := false, forca := false) -> void:
	falta = true
	if _abre >= 0:
		if not WorkerThreadPool.is_task_completed(_abre):
			return
		WorkerThreadPool.wait_for_task_completion(_abre)
		_abre = -1
	for k in _ped.keys():
		if WorkerThreadPool.is_task_completed(_ped[k]):
			WorkerThreadPool.wait_for_task_completion(_ped[k])
			_ped.erase(k)
	troca = maxf(0.0, troca - dt / 0.20)
	if troca <= 0.0:
		velha = null
	var quer := {}
	var fila: Array = [int(info.filmes[c].q[i][0])]
	quer[fila[0]] = true
	for d in depois:
		var k := int(info.filmes[d[0]].q[d[1]][0])
		if not quer.has(k):
			quer[k] = true
			fila.append(k)
	var alvo: int = fila[0]
	_mu.lock()
	var im: Image = _pronto.get(alvo)
	if im == null and forca:                     # aparelho sem fôlego: melhor o seguinte que já abriu do que parar
		for d in depois:
			var k := int(info.filmes[d[0]].q[d[1]][0])
			if d[0] == c and _pronto.has(k):
				im = _pronto[k]
				alvo = k
				i = d[1]
				break
	_mu.unlock()
	if alvo == img:
		falta = false
	elif im and not im.is_empty():
		if macia and tex:
			velha = tex
			velha_r = ret
			velha_img = img
			troca = 1.0
			for s in _anel:                          # a que está sumindo não pode ser reescrita
				_anel[s][0].erase(tex)
				_anel[s][1] = 0
		tex = _textura(im)
		img = alvo
		falta = false
	if not falta:
		cena = c
		_i = i
		ret = lugar(c, i)
	for k in fila:
		_pede(k)
	_mu.lock()
	for k in _pronto.keys():
		if not quer.has(k):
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
	_anel.clear()
	_uso.clear()
	_dados = PackedByteArray()
	tex = null
	velha = null
	cena = ""
	img = -1
	_i = -1
