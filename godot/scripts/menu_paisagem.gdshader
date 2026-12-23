// A paisagem do menu, parada: luz da hora, ar entre nós e as serras, sombra das nuvens (ruído pronto em imagem).
// parte: 0 a pintura toda, 1 a água (só o retângulo do rio), 2 as copas (um quadro por árvore), 3 a névoa do vale
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D mapa : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform int parte = 0;
uniform float t = 0.0;
uniform float noite = 0.0;
uniform float nevoa = 0.2;
uniform vec3 luz = vec3(1.0);
uniform vec3 horiz = vec3(1.0);
uniform vec2 astro = vec2(0.5);
varying vec4 vc;
void vertex() { vc = COLOR; }
vec3 hora(vec3 c, vec2 uv) {
	if (uv.y > 0.5) { c *= 1.0 - 0.26 * (1.0 - noite) * smoothstep(0.50, 0.72, texture(ruido, vec2(uv.x * 0.85 - t * 0.0055, uv.y * 1.6)).b) * smoothstep(0.50, 0.66, uv.y); }
	c = mix(c, vec3(dot(c, vec3(0.30, 0.59, 0.11))), 0.30 * noite) * luz;
	float longe = smoothstep(0.70, 0.50, uv.y) * ((abs(uv.x - 0.834) < 0.024 && uv.y < 0.455) ? 0.0 : 1.0);
	return mix(c, horiz * mix(0.92, 0.55, noite), 0.24 * longe);
}
void fragment() {
	if (parte == 0) {
		vec4 a = texture(TEXTURE, UV);
		COLOR = vec4(hora(a.rgb, UV), a.a);
	} else if (parte == 1) {
		float m = texture(mapa, UV).g;
		vec2 r = texture(ruido, vec2(UV.x * 5.0 + t * 0.012, UV.y * 26.0 - t * 0.085)).rg;
		vec2 s = texture(ruido, vec2(UV.x * 2.6 - t * 0.017, UV.y * 15.0 + t * 0.050)).rg;
		vec3 c = hora(texture(TEXTURE, UV + (vec2(r.r, s.g) - 0.5) * vec2(0.0046, 0.0030)).rgb, UV);
		float d = (UV.x - mix(0.50, astro.x, 0.35)) / 0.05;
		c = mix(c, horiz * mix(0.95, 0.62, noite), 0.26);
		c += mix(vec3(1.0, 0.95, 0.82), vec3(0.62, 0.78, 1.0), noite) * smoothstep(0.30, 0.62, r.g * s.r) * (0.20 + 0.85 * exp(-d * d));
		COLOR = vec4(c, m);
	} else if (parte == 2) {                    // a copa balança; o alfa é a máscara, então o pé fica no lugar
		float m = texture(mapa, UV).b;
		vec2 uv = UV + vec2(vc.r - 0.5, (vc.g - 0.5) * 0.4) * 0.0052 * m;
		uv.x += (texture(ruido, vec2(UV.x * 7.0 - t * 0.055, UV.y * 9.0)).g - 0.5) * 0.0026 * m;
		COLOR = vec4(hora(texture(TEXTURE, uv).rgb, UV), smoothstep(0.02, 0.30, m));
	} else {
		float fx = smoothstep(0.0, 0.40, UV.y) * smoothstep(1.0, 0.55, UV.y);
		float n = texture(ruido, vec2(UV.x * 1.1 - t * 0.0075, UV.y * 0.42 + t * 0.002)).g * 0.6 + texture(ruido, vec2(UV.x * 2.0 - t * 0.013, UV.y * 0.8)).b * 0.4;
		COLOR = vec4(mix(horiz, vec3(1.0), 0.25) * mix(1.0, 0.62, noite), clamp(smoothstep(0.34, 0.76, n) * fx * nevoa, 0.0, 0.85));
	}
}
