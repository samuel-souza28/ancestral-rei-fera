// Bandeiras do reino. De parede: o pano balança a partir da vara. De mastro: a onda corre do mastro para a ponta.
shader_type canvas_item;
uniform bool mastro = false;
varying vec4 mo;
varying float fase;
uniform vec2 jin = vec2(-99999.0);
varying vec2 w;
void vertex() { mo = COLOR; w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; fase = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x * 0.021 + (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y * 0.013; }
void fragment() {
	vec2 u = UV;
	float raj = 0.65 + 0.35 * sin(TIME * 0.6 + fase * 0.3);
	float luz = 0.0;
	if (mastro) {
		float k = smoothstep(0.13, 1.0, u.x) * step(u.y, 0.62);
		float o = u.x * 9.0 - TIME * 4.6 + fase;
		u.y += sin(o) * 0.030 * k * raj;
		luz = cos(o) * 0.13 * k;
	} else {
		float k = smoothstep(0.10, 1.0, u.y);
		float o = TIME * 1.7 + fase + u.y * 3.2;
		u.x += (sin(o) * 0.030 + sin(TIME * 2.9 + fase * 2.0 + u.y * 6.0) * 0.010) * k * raj;
		luz = sin(u.x * 7.0 + o) * 0.07 * k;
	}
	vec4 c = texture(TEXTURE, u);
	c.rgb *= 1.0 + luz;
	float f = clamp((1.0 - mo.a) / 0.6, 0.0, 1.0);
	c.a *= 1.0 - 0.86 * f * (1.0 - smoothstep(0.55, 1.0, length((w - jin + vec2(0.0, 52.0)) / vec2(118.0, 132.0))));
	COLOR = c;
}
