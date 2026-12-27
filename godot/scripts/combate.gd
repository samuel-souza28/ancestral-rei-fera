# Luta entre gente do jogo (guarda do reino, treino e, mais adiante, invasores). Quem luta entra no campo e responde a: time_c, vivo(), leva(dano, de), raio_c.
# A guarda procura quem é de outro time; o treino usa os mesmos golpes, sem ferir de verdade.
class_name Combate
extends RefCounted

static var campo: Array = []


static func entra(n: Node2D) -> void:
	if not campo.has(n):
		campo.append(n)


static func sai(n: Node2D) -> void:
	campo.erase(n)


static func inimigo_de(n: Node2D, alcance: float) -> Node2D:
	var melhor: Node2D = null
	var d := alcance
	for i in range(campo.size() - 1, -1, -1):
		var q = campo[i]
		if not is_instance_valid(q):
			campo.remove_at(i)
			continue
		if q == n or q.time_c == n.time_c or not q.vivo():
			continue
		var k: float = q.global_position.distance_to(n.global_position)
		if k < d:
			d = k
			melhor = q
	return melhor


# o golpe só acerta quem ainda está na frente e ao alcance quando a lâmina desce
static func golpeia(de: Node2D, em: Node2D, dano: float, alcance: float) -> bool:
	if em == null or not is_instance_valid(em) or not em.vivo():
		return false
	var v: Vector2 = em.global_position - de.global_position
	v.y *= 1.35
	if v.length() > alcance + float(em.raio_c):
		return false
	em.leva(dano, de)
	return true
