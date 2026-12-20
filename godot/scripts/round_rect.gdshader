shader_type canvas_item;
// cantos arredondados (border-radius) para a imagem do mapa
uniform vec2 size_px = vec2(100.0);
uniform float radius = 24.0;

void fragment() {
	vec4 c = COLOR;   // já é textura × modulate
	vec2 p = UV * size_px;
	vec2 q = abs(p - size_px * 0.5) - (size_px * 0.5 - vec2(radius));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	c.a *= clamp(0.5 - d, 0.0, 1.0);
	COLOR = c;
}
