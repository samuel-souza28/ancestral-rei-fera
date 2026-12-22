// Rio antigo sumindo onde começa o rio novo (rio_agua.gdshader)
shader_type canvas_item;
uniform vec4 faixa = vec4(250.0, 480.0, 2120.0, 2400.0);
uniform bool agua = false;
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float n = smoothstep(faixa.x, faixa.y, w.x) * (1.0 - smoothstep(faixa.z, faixa.w, w.x));
	COLOR.a *= agua ? 1.0 - smoothstep(0.7, 1.0, n) : 1.0 - n;
}
