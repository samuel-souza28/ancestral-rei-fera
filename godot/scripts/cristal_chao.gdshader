shader_type canvas_item;
render_mode unshaded;
// Salões de Cristal: placas de cristal polido entram entre as pedras; devolvem as luzes do salão em riscos compridos e um brilho corre por elas conforme o Jin anda
uniform sampler2D terra : repeat_enable, filter_linear_mipmap;      // placas; alfa = junta
uniform sampler2D fase : repeat_enable, filter_nearest;                // um número por placa
uniform sampler2D onde : filter_linear;
uniform sampler2D luz : filter_linear;
uniform vec2 tam = vec2(10240.0, 7680.0);
uniform vec2 olho = vec2(0.0);
uniform float meio = 0.31;
uniform vec3 tom = vec3(1.0);

void fragment() {
	vec3 f = texture(TEXTURE, UV).rgb;
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float m = texture(onde, p / tam).g;
	if (m > 0.03) {
		vec4 t = texture(terra, p / vec2(1180.0, 930.0));
		float fa = texture(fase, p / vec2(1180.0, 930.0)).r;
		float junta = smoothstep(0.37, 0.95, t.a);
		float lasca = dot(f, vec3(0.3333)) - meio;
		float k = smoothstep(0.0, 1.0, m * 1.30) - 0.46 + lasca * 1.1 + (fa - 0.5) * 0.10;
		float a = smoothstep(0.0, 0.10, k);
		float beira = clamp(1.0 - abs(k - 0.03) / 0.07, 0.0, 1.0) * step(0.02, a);
		vec3 c = mix(vec3(dot(t.rgb, vec3(0.3, 0.5, 0.2))), t.rgb, 0.58) * tom;
		vec3 l = texture(luz, (p - vec2(0.0, 70.0)) / tam).rgb * 0.5 + texture(luz, (p - vec2(0.0, 150.0)) / tam).rgb * 0.3 + texture(luz, (p - vec2(0.0, 260.0)) / tam).rgb * 0.2;
		float fo = max(0.0, dot(l, vec3(0.3333)) - 0.42);
		float risco = 0.55 + 0.45 * sin(p.x * 0.085 + fa * 21.0);                  // a luz desce em riscos, quebrada em cada placa
		c += l * fo * risco * 0.50 * (1.0 - junta);
		vec2 d = (p - olho * 0.55);
		float b = pow(max(0.0, sin(dot(d, vec2(0.0052, 0.0088)) + fa * 19.0)), 26.0);
		c += vec3(0.55, 0.80, 1.0) * b * 0.26 * (1.0 - junta);
		c = mix(c, vec3(0.80, 0.94, 1.0) * 0.62, beira * 0.55);
		f = mix(f, c, a * 0.94);
	}
	COLOR = vec4(f, 1.0);
}
