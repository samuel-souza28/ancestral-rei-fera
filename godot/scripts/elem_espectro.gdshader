shader_type canvas_item;
render_mode unshaded;
// Serpente de Fogo: espírito de fogo. O corpo é meio transparente, com véus que sobem e veios em brasa correndo por dentro.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = COLOR;
	float a = texture(ruido, wp * vec2(0.0042, 0.0034) + vec2(t * 0.03, t * 0.20)).r;
	float b = texture(ruido, wp * vec2(0.0105, 0.0080) + vec2(-t * 0.05, t * 0.42)).r;
	float f = a * 0.6 + b * 0.4;
	float veu = smoothstep(0.34, 0.66, f);
	float cor = step(0.02, c.r + c.g);                      // a sombra (preta) não entra na brasa
	c.a *= mix(0.58, 0.92, veu);
	c.rgb = mix(c.rgb, c.rgb * 1.06 + vec3(0.05, 0.015, 0.0), cor);
	c.rgb += vec3(1.0, 0.46, 0.10) * pow(smoothstep(0.52, 0.80, f), 2.0) * 0.50 * cor;
	COLOR = c;
}
