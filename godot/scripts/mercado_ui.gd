extends "res://scripts/loja_ui.gd"
# As lojas do Reino Nobre: o rosto do dono à esquerda e a prateleira dele à direita (itens_loja.gd). Tela da mochila, modo "mercado".
const CONTENTE := {"dalia": "Leva com carinho!", "otto": "Coma enquanto está quente!", "brena": "Boa escolha. Use bem.", "zaira": "Hehe... Não derrame.", "serena": "Ela combina com você.",
	"fausto": "Ficou um primor!", "magno": "Bom proveito!", "iris": "Carimbado! É seu."}
var loja := ""
var _rostos := {}
var _alegre := false


func de(l: String) -> void:
	super.abre()
	if l != loja:
		item = ""
	loja = l
	quantos = 1
	certeza = false
	var q: String = Itens.LOJAS[l].dono
	_rostos = {"a": load("res://assets/retratos/%s_alegre.png" % q), "n": load("res://assets/retratos/%s_satisfeito.png" % q)}


func _comprou(_k: String, _n: int) -> void:
	_diz(CONTENTE[Itens.LOJAS[loja].dono])


func desenha(vs: Vector2) -> void:
	var W := minf(640.0, vs.x - 20.0)
	var H := 296.0
	var P := Vector2(roundf((vs.x - W) / 2.0), roundf((vs.y - H) / 2.0))
	var pr := Rect2(P, Vector2(W, H))
	ui._hit(pr, "panel")
	ui._panel(pr, Itens.LOJAS[loja].n, 13 * TZ, Color("#f1d58b"), 19.0, 0.08, false)
	var x0 := P.x + 25.0
	var y0 := P.y + 31.0
	var fim := P.y + H - 23.0
	var cw := 122.0
	var falando := msg != "" and ui._clock - msg_t < 4.0
	var tx: Texture2D = _rostos.a if falando else _rostos.n
	var k := minf((cw - 10.0) / tx.get_width(), 146.0 / tx.get_height())
	var tm := tx.get_size() * k
	ui.root.draw_texture_rect(tx, Rect2(Vector2(x0 + (cw - 8.0 - tm.x) / 2.0, y0 + 128.0 - tm.y), tm), false)
	var dz: Array = Itens.LOJAS[loja].diz
	_paragrafo(msg if falando else dz[_fala % dz.size()], Rect2(x0, y0 + 136.0, cw - 8.0, 62), 9, Color("#f1d58b"))
	var din: String = BancoN.n(loot.moedas)
	var dw := ui._tw(din, 13)
	var mx := x0 + (cw - 8.0 - dw - 28.0) / 2.0
	ui.moeda(Rect2(mx, fim - 30.0, 24, 24))
	_txt(din, mx + 28.0, fim - 30.5, 25, 13, Color("#ffdf8a"))
	var x := x0 + cw + 8.0
	ui.root.draw_line(Vector2(x - 7.0, y0), Vector2(x - 7.0, fim), Color(OURO, 0.3), 1.0)
	_prateleira(Rect2(x, y0 + 2.0, P.x + W - 25.0 - x, fim - y0 - 2.0), loja)


func clica(id: String) -> void:
	_clica_prateleira(id)
