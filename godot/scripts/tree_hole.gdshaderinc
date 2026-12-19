// Copa transparente em volta do Jin (canopyFadeLevel + drawTreeFaded da v508).
// jin_hole: x,y = centro no mundo, z = raio. O quanto a árvore some vem no alfa da cor do nó
// (modulate do nó da árvore = 1 - fade * 0.5), para não precisar de um material por árvore.
global uniform vec4 jin_hole;
varying vec2 th_wpos;
varying flat float th_fade;
#define TH_VERTEX th_wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; th_fade = clamp((1.0 - COLOR.a) * 2.0, 0.0, 1.0);
float th_keep() {
	if (th_fade < 0.004 || jin_hole.z <= 0.0) return 1.0;
	vec2 d = (th_wpos - jin_hole.xy) / vec2(jin_hole.z, jin_hole.z * 1.35);
	float t = clamp((length(d) - 0.12) / 0.88, 0.0, 1.0);
	float e = t < 0.55 ? mix(0.62, 0.46, t / 0.55) : mix(0.46, 0.0, (t - 0.55) / 0.45);
	return 1.0 - e * th_fade;
}
