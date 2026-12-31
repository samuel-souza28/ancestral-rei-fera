shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Areia Movediça: a pintura do ícone (aberta em volta do buraco, terra_areia.png) gira e escorre para o meio.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform sampler2D areia : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float k = 1.0;
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float r = length(d);
	float g = atan(d.y, d.x) / TAU;
	float n = texture(ruido, UV * 1.3 + vec2(t * 0.02, 0.0)).r - 0.5;
	float dentro = pow(clamp(r, 0.0, 1.0), 0.80);
	vec3 a = texture(areia, vec2(g * 3.0 - t * 0.26 - r * 1.7, clamp(dentro + n * 0.04, 0.02, 0.98))).rgb;
	vec3 b = texture(areia, vec2(g * 3.0 - t * 0.52 - r * 2.6, clamp(dentro * 0.86 + 0.06, 0.02, 0.98))).rgb;
	vec3 c = mix(b, a, smoothstep(0.25, 0.75, r));
	c *= mix(0.16, 1.0, smoothstep(0.03, 0.36, r));                  // o buraco
	c *= 0.92 + 0.30 * smoothstep(0.35, 0.62, r) * (0.5 + 0.5 * sin(g * TAU * 2.0 + r * 9.0 + t * 2.2)) * 0.6;
	float al = smoothstep(1.0, 0.80, r + n * 0.22) * k;
	COLOR = vec4(c * al, al);
}
