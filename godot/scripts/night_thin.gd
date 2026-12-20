class_name NightThin
# thinNightAnimals da v508: com nightness >= .5 só 35% dos bichos aparecem (insetos, aves e morcegos,
# grilos, coelhos e esquilos). Cada bicho ganha um número na 1ª noite em que aparece e fica (ou some)
# sempre o mesmo: fração de número × 0,618… abaixo de .35.
const KEEP := 0.35
static var _next := 1


static func on(solar) -> bool:
	return solar != null and float(solar.state.get("nightness", 0.0)) >= 0.5


static func keep(d: Dictionary) -> bool:
	if not d.has("wid"):
		d.wid = _next
		_next += 1
	return fposmod(float(d.wid) * 0.6180339887, 1.0) < KEEP
