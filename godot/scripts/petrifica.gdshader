shader_type canvas_item;
// Luvas de Âmbar: o bicho vira pedra, com veios de âmbar acesos nas rachaduras
uniform float quanto = 1.0;
uniform float t = 0.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 p = mix(vec3(0.13, 0.10, 0.08), vec3(0.78, 0.70, 0.57), smoothstep(0.02, 0.85, l));
	// rachaduras: bordas de células
	vec2 q = UV / TEXTURE_PIXEL_SIZE / 13.0;
	vec2 i = floor(q);
	vec2 f = fract(q);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + vec2(h(i + g), h(i + g + 7.3)) - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	float r = 1.0 - smoothstep(0.02, 0.13, d2 - d1);
	float a = step(0.45, h(i + 3.1)) * (0.75 + 0.25 * sin(t * 5.0 + i.x));
	p = mix(p * (1.0 - 0.55 * r), vec3(1.0, 0.70, 0.24), r * a);
	COLOR = vec4(p, c.a * quanto) * vc;
}
