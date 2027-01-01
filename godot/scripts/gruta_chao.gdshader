shader_type canvas_item;
render_mode unshaded;
// chão das cavernas: a terra batida do acampamento entra pelas juntas das pedras e se espalha; perto da água vira barro molhado
uniform sampler2D terra : repeat_enable, filter_linear_mipmap;
uniform sampler2D onde : filter_linear;
uniform vec2 tam = vec2(10240.0, 7680.0);
uniform float meio = 0.31;                    // brilho médio das pedras deste andar
uniform vec3 tom = vec3(1.0);

void fragment() {
	vec3 f = texture(TEXTURE, UV).rgb;
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 m = texture(onde, p / tam).rg;       // r = barro, g = terra
	if (m.g > 0.03) {
		vec4 t = texture(terra, p / 1700.0);
		float n = t.a * 2.0 - 1.06;
		float junta = clamp((meio - dot(f, vec3(0.3333))) / 0.075, 0.0, 1.0);
		float k = smoothstep(0.0, 1.0, m.g * 1.35) * 1.02 + 0.42 * junta + 0.30 * n - 0.60;
		float a = smoothstep(0.0, 0.20, k) * 0.90;
		float beira = clamp(1.0 - abs(k - 0.05) / 0.10, 0.0, 1.0) * step(0.05, a);
		vec3 c = t.rgb * tom * (1.0 - 0.22 * beira);
		float mo = smoothstep(0.25, 0.75, m.r + 0.22 * n);
		float poca = mo * smoothstep(0.10, 0.34, -n + 0.25 * (m.r - 0.6));
		c = mix(c, c * vec3(0.60, 0.57, 0.56), mo);
		c += vec3(0.055, 0.070, 0.085) * poca;    // brilho molhado nas partes fundas
		f = mix(f, c, a);
	}
	COLOR = vec4(f, 1.0);
}
