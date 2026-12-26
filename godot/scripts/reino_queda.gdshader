// Fitas de água caindo na fonte. UV.x atravessa a fita, UV.y é o tempo de queda (0 sai, 1 bate). COLOR: r sorte, g comprimento, b força.
shader_type canvas_item;
uniform sampler2D ruido : filter_linear, repeat_enable;
varying vec3 k;
void vertex() {
	k = COLOR.rgb;
	VERTEX.x += (sin(TIME * 2.6 + k.r * 40.0 + UV.y * 4.0) * 2.4 + sin(TIME * 5.3 + k.r * 17.0 + UV.y * 7.0) * 1.1) * UV.y;
}
void fragment() {
	float f = UV.y;
	float x = UV.x - 0.5;
	float cai = f * f * 0.55 + f * 0.45;               // a água acelera: o desenho estica para baixo
	float comp = k.g * 3.0;
	float r1 = texture(ruido, vec2(UV.x * 0.13 + k.r * 7.0, cai * comp * 0.34 - TIME * 0.62)).r;
	float r2 = texture(ruido, vec2(UV.x * 0.27 + k.r * 3.0 + 0.5, cai * comp * 0.75 - TIME * 1.05)).r;
	float fio = r1 * 0.6 + r2 * 0.4;
	float borda = 0.5 - 0.16 * f * smoothstep(0.35, 0.65, r1);
	float corpo = 1.0 - smoothstep(borda - 0.20, borda, abs(x));
	float rasga = smoothstep(0.50, 1.0, f) * 0.95;      // embaixo ela se abre em gotas
	float a = corpo * mix(0.80, smoothstep(0.38, 0.58, fio), rasga);
	a *= smoothstep(0.0, 0.05, f) * (1.0 - smoothstep(0.94, 1.0, f));
	float luz = smoothstep(0.50, 0.70, fio);
	float beira = smoothstep(0.16, 0.42, abs(x));
	vec3 c = mix(vec3(0.42, 0.76, 0.90), vec3(0.66, 0.90, 0.98), beira);
	c = mix(c, vec3(1.0), luz * 0.80 + 0.25 * exp(-x * x * 60.0 - 0.0) * (1.0 - f));
	COLOR = vec4(c, a * mix(0.62, 0.92, luz) * k.b);
}
