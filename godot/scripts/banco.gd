extends RefCounted
# O Banco Real (1.5.0): cofre de itens e moedas que rendem juros. Guarda em user://banco.json. O tempo é o do relógio do celular;
# se ele andar para trás nada rende, e uma ausência longa rende no máximo MAX_DIAS.
const ARQ := "user://banco.json"
static var VAGAS := 60          # 80 com o Cofre Pessoal (efeitos.gd)
const TAXA := 0.03               # por dia de verdade
const TETO := 100000             # só as primeiras 100 mil moedas rendem
const MAX_DIAS := 30.0
const MAX := 9999999

static var saldo := 0
static var troco := 0.0          # fração de moeda que ainda não fechou uma inteira
static var t := 0.0              # até quando os juros já foram pagos
static var itens: Array = []
static var titulos: Array = []   # quando cada Título de Poupança vence: devolve 600
static var _lido := false


static func agora() -> float:
	return Time.get_unix_time_from_system()


static func le() -> void:
	if _lido:
		return
	_lido = true
	itens.clear()
	titulos.clear()
	itens.resize(VAGAS)
	t = agora()
	var j = JSON.parse_string(FileAccess.get_file_as_string(ARQ)) if FileAccess.file_exists(ARQ) else null
	if not (j is Dictionary):
		return
	saldo = clampi(int(j.get("saldo", 0)), 0, MAX)
	troco = clampf(float(j.get("troco", 0.0)), 0.0, 1.0)
	t = float(j.get("t", t))
	if j.get("titulos") is Array:
		titulos = j.titulos
	var v = j.get("itens")
	if v is Array:
		for i in mini(VAGAS, v.size()):
			itens[i] = v[i] if Loot._valid(v[i]) else null
			if itens[i] != null and Loot.pocao(itens[i]):
				itens[i].n = clampi(int(itens[i].get("n", 1)), 1, 99)


static func grava() -> bool:
	var f := FileAccess.open(ARQ + ".novo", FileAccess.WRITE)      # escreve ao lado e troca: se o celular desligar no meio, o cofre antigo continua inteiro
	if f == null:
		return false
	f.store_string(JSON.stringify({"saldo": saldo, "troco": troco, "t": t, "itens": itens, "titulos": titulos}))
	f.close()
	return DirAccess.rename_absolute(ARQ + ".novo", ARQ) == OK


# paga os juros até agora e diz quantas moedas entraram
static func rende(quando := -1.0) -> int:
	le()
	var q := agora() if quando < 0.0 else quando
	var dias := clampf((q - t) / 86400.0, 0.0, MAX_DIAS)
	t = q
	var tit := 0
	for x in titulos.duplicate():
		if float(x) <= q:
			titulos.erase(x)
			tit += 600
	if saldo <= 0:
		troco = 0.0
		if tit > 0:
			saldo = tit
			grava()
		return tit
	troco += juros_dia() * dias
	var g := int(floor(troco))
	troco -= g
	saldo = mini(MAX, saldo + g + tit)
	grava()
	return g + tit


static func juros_dia() -> float:
	return mini(saldo, TETO) * TAXA


static func deposita(loot: Loot, n: int) -> int:
	rende()
	n = mini(mini(n, loot.moedas), MAX - saldo)
	if n <= 0:
		return 0
	saldo += n
	if not grava():
		saldo -= n
		return 0
	loot.paga(n)
	return n


static func retira(loot: Loot, n: int) -> int:
	rende()
	n = mini(mini(n, saldo), 9999999 - loot.moedas)
	if n <= 0:
		return 0
	loot.ganha(n)
	saldo -= n
	grava()
	return n


static func quantos() -> int:
	le()
	var n := 0
	for it in itens:
		if it != null:
			n += 1
	return n


# passa um item de um lugar para o outro; poções iguais se juntam
static func _passa(de: Array, i: int, para: Array) -> bool:
	var it = de[i]
	if it == null:
		return false
	if Loot.pocao(it):
		for o in para:
			if o != null and o.k == it.k and int(o.get("n", 1)) + int(it.get("n", 1)) <= 99:
				o.n = int(o.get("n", 1)) + int(it.get("n", 1))
				de[i] = null
				return true
	var j := para.find(null)
	if j < 0:
		return false
	para[j] = it
	de[i] = null
	return true


static func guarda(loot: Loot, i: int) -> bool:
	le()
	if not _passa(loot.bag, i, itens):
		return false
	grava()
	loot.save()
	return true


static func devolve(loot: Loot, i: int) -> bool:
	le()
	if not _passa(itens, i, loot.bag):
		return false
	loot.save()
	grava()
	return true


# tudo o que não é poção nem está marcado com M
static func guarda_tudo(loot: Loot) -> int:
	le()
	var n := 0
	for i in Loot.N:
		var it = loot.bag[i]
		if it != null and not Loot.pocao(it) and not it.get("f", false) and _passa(loot.bag, i, itens):
			n += 1
	if n > 0:
		grava()
		loot.save()
	return n
