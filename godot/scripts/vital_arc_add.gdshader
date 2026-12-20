// Curva de vida/mana da v508 (vitalV468js): núcleo e luz cortados por uma fatia de ângulo em volta do
// centro do medalhão (wedge), sem cobrir os trilhos de metal da moldura (RAIL).
shader_type canvas_item;
render_mode blend_add;
uniform sampler2D rail : filter_nearest;
uniform vec2 art_size;       // w, h da arte
uniform vec2 center;         // cx, cy: centro do medalhão em px da arte
uniform float a0 = 0.0;      // menor ângulo da fatia
uniform float a1 = 0.0;      // maior ângulo da fatia
uniform float radius = 1.0;
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * art_size - center;
	float a = atan(p.y, p.x);
	if (a < a0) a += 6.2831853;
	if (a < a0) a += 6.2831853;
	bool inside = a <= a1 && length(p) <= radius && a1 > a0;
	float r = texture(rail, UV).a;
	vec4 c = texture(TEXTURE, UV);
	c.a *= alpha * (inside ? 1.0 : 0.0) * (1.0 - r);
	COLOR = c;
}
