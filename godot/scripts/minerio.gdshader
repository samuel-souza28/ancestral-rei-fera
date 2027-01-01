shader_type canvas_item;
// o minério se desfaz dentro da Albi: corrói em pedacinhos, com a beirada acesa na cor dele
uniform float k = 0.0;
uniform vec3 cor = vec3(1.0, 0.8, 0.4);
uniform float brilho = 0.0;
varying vec2 lp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ru(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec4 c = COLOR;
	if (k > 0.0) {
		float n = ru(lp * 0.045) * 0.62 + ru(lp * 0.11 + 7.0) * 0.38;
		float s = n - (k * 1.16 - 0.10);
		c.a *= smoothstep(0.0, 0.035, s);
		c.rgb = mix(cor * 1.5, c.rgb, smoothstep(0.02, 0.16, s));
	}
	c.rgb += brilho * 0.35 * cor * c.a;
	COLOR = c;
}
