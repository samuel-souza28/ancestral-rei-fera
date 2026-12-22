// Pico da Torre: com o Ignis aceso, o véu da noite abre um clarão em volta do Jin (atmosphere.gdshader). A paisagem ao fundo está longe
// demais para receber essa luz: este véu, entre o fundo e a pedra, devolve a ela exatamente a escuridão que o clarão tirou.
shader_type canvas_item;
render_mode unshaded;
uniform vec2 view_size = vec2(1124.0, 548.0);
uniform float nightness = 0.0;
uniform vec4 th0 = vec4(0.0);
uniform vec4 th1 = vec4(0.0);
uniform vec4 th2 = vec4(0.0);
uniform vec4 th3 = vec4(0.0);
uniform vec4 th4 = vec4(0.0);
uniform vec4 th5 = vec4(0.0);
uniform vec4 th6 = vec4(0.0);
uniform vec4 th7 = vec4(0.0);

float torch_hole(vec2 p, vec4 h) {
	if (h.w <= 0.0 || h.z <= 0.0) return 0.0;
	float t = length(p - h.xy) / h.z;
	float g = t < 0.5 ? mix(1.0, 0.72, t / 0.5) : (t < 0.8 ? mix(0.72, 0.3, (t - 0.5) / 0.3) : (t < 1.0 ? mix(0.3, 0.0, (t - 0.8) / 0.2) : 0.0));
	return g * h.w;
}

void fragment() {
	vec2 p = SCREEN_UV * view_size;
	float a = 0.80 * nightness;
	float b = a * (1.0 - torch_hole(p, th0)) * (1.0 - torch_hole(p, th1)) * (1.0 - torch_hole(p, th2));
	b *= (1.0 - torch_hole(p, th3)) * (1.0 - torch_hole(p, th4)) * (1.0 - torch_hole(p, th5)) * (1.0 - torch_hole(p, th6)) * (1.0 - torch_hole(p, th7));
	COLOR = vec4(vec3(5.0, 12.0, 29.0) / 255.0, 1.0 - (1.0 - a) / (1.0 - b));
}
