shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Fogo pintado que se mexe: o que fica perto da raiz (a pedra do meteoro, a ponta da lança) quase não muda; dali para trás a chama corre, se estica e se desfia.
// A cor do vértice traz: r = semente, a = presença.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform vec2 tam = vec2(270.0, 280.0);
uniform vec2 dir = vec2(0.7, -0.7);     // para onde a chama corre, em pixels
uniform vec2 raiz = vec2(74.0, 205.0);
uniform float r0 = 50.0;
uniform float r1 = 230.0;
uniform float forca = 1.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec2 p = UV * tam;
	float s = vc.r * 9.0;
	vec2 lado = vec2(-dir.y, dir.x);
	float ao = dot(p - raiz, dir), at = dot(p - raiz, lado);
	float h = smoothstep(r0, r1, length(p - raiz));
	vec2 n1 = vec2(ao * 0.0021 - t * 1.05 + s, at * 0.0050 + s * 0.4);
	vec2 n2 = vec2(ao * 0.0052 - t * 1.90 - s, at * 0.0105 + 0.3);
	float a = texture(ruido, n1).r - 0.5;
	float b = texture(ruido, n2).r - 0.5;
	float c1 = texture(ruido, n1.yx * 1.3 + vec2(0.4, -t * 0.7)).r - 0.5;
	float m = 0.10 + 0.90 * h;
	vec2 q = p - dir * (a * 78.0 + b * 26.0) * m * forca + lado * (c1 * 60.0 + b * 26.0 + 5.0 * sin(ao * 0.035 - t * 17.0 + s)) * m * forca;
	vec4 c = texture(TEXTURE, clamp(q / tam, 0.002, 0.998));
	float come = smoothstep(-0.34, 0.02, b * 0.7 + a * 0.6 + 0.42 - h * 0.62);      // pedaços da cauda se soltam
	c.a *= mix(1.0, come, smoothstep(0.05, 0.6, h)) * vc.a;
	c.rgb *= 1.0 + (0.55 * b + 0.10 * sin(t * 31.0 + s)) * (0.25 + 0.75 * h);
	COLOR = vec4(min(c.rgb, vec3(1.0)) * c.a, c.a);
}
