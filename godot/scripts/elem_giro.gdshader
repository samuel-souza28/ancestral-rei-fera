shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Redemoinho: a pintura do ícone aberta em volta do olho (agua_giro.png) gira, afunda e espuma.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform sampler2D giro : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float k = 1.0;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.5)) * 2.0;
	float r = length(d);
	float g = atan(d.y, d.x) / TAU;
	float n = texture(ruido, UV * 1.4 + vec2(t * 0.05, -t * 0.03)).r - 0.5;
	float n2 = texture(ruido, vec2(g * 2.0 - t * 0.5, r * 0.8 + t * 0.16)).r - 0.5;
	float rr = clamp(pow(r, 0.92) + n * 0.05 + n2 * 0.05, 0.02, 0.98);
	vec3 a = texture(giro, vec2(g - t * 0.34, rr)).rgb;
	vec3 b = texture(giro, vec2(g - t * 0.62 + 0.37, clamp(rr * 0.92 + 0.03, 0.02, 0.98))).rgb;
	vec3 c = max(a * mix(0.75, 1.0, smoothstep(0.2, 0.7, r)), b * mix(1.0, 0.55, smoothstep(0.25, 0.8, r)));
	c *= mix(0.22, 1.12, smoothstep(0.02, 0.34, r));
	float on = sin(g * TAU * 3.0 - r * 10.0 - t * 7.0);                 // cristas que descem para o olho
	c += vec3(0.20, 0.30, 0.32) * smoothstep(0.72, 1.0, on) * smoothstep(0.15, 0.5, r) * smoothstep(1.0, 0.7, r);
	float borda = r + n * 0.20 + n2 * 0.08;
	float al = smoothstep(1.0, 0.86, borda);
	c = mix(c, vec3(0.88, 0.97, 1.0), smoothstep(0.80, 0.90, borda) * smoothstep(1.0, 0.92, borda) * 0.75);     // espuma na beirada
	al *= k * mix(0.96, 0.90, r);
	COLOR = vec4(min(c, vec3(1.0)) * al, al);
}
