shader_type canvas_item;
render_mode unshaded;
// Muralha de Pedra: a parede inteira sobe de dentro do próprio rastro no chão; as rachaduras de âmbar respiram.
uniform float desce = 0.0;      // quanto ainda está enterrado (fração da altura da textura)
uniform float a = 1.0;
uniform float ambar = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV - vec2(0.0, desce));
	c.a *= texture(TEXTURE, UV).a * step(desce, UV.y) * a;
	float g = smoothstep(0.42, 0.62, c.r - c.b) * smoothstep(0.6, 0.9, c.r);
	c.rgb += vec3(0.55, 0.32, 0.06) * g * ambar;
	COLOR = c;
}
