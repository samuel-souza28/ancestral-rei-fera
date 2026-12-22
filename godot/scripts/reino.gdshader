// Paisagem do reino vista do mirante: o rio e o mar cintilam (máscara em agua, recortada na margem) e sombras de nuvem passam devagar.
shader_type canvas_item;
uniform sampler2D agua : filter_linear, repeat_enable;
uniform float sol = 1.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec4 ag = texture(agua, UV);          // R água, G e B a fase da correnteza (cosseno e seno), que desce o rio
	if (ag.r > 0.05) {
		vec2 px = UV / TEXTURE_PIXEL_SIZE;
		vec2 f = ag.gb * 2.0 - 1.0;
		float w = TIME * 1.9;
		float corre = f.x * cos(w) + f.y * sin(w);              // cos(fase - w): ondas que andam rio abaixo
		float perto = clamp(px.y / 330.0, 0.15, 1.0);
		float a = smoothstep(0.35, 0.95, ag.r);
		c.rgb += a * smoothstep(0.25, 1.0, corre) * mix(0.05, 0.11, perto) * vec3(0.85, 1.0, 1.05) * sol;
		c.rgb -= a * smoothstep(0.35, 1.0, -corre) * 0.045 * sol;
		// centelhas: só onde o ponto inteiro cai dentro da água
		vec2 cel = mix(vec2(4.6, 2.6), vec2(8.0, 4.4), perto);
		vec2 g = px / cel;
		vec2 k = floor(g);
		float h1 = h(k);
		vec2 meio = (k + vec2(0.35 + 0.3 * h(k + 7.0), 0.5)) * cel;
		float dentro = min(min(texture(agua, (meio + vec2(-cel.x * 0.32, 0.0)) * TEXTURE_PIXEL_SIZE).r, texture(agua, (meio + vec2(cel.x * 0.32, 0.0)) * TEXTURE_PIXEL_SIZE).r),
			min(texture(agua, (meio + vec2(0.0, -cel.y * 0.3)) * TEXTURE_PIXEL_SIZE).r, texture(agua, (meio + vec2(0.0, cel.y * 0.3)) * TEXTURE_PIXEL_SIZE).r));
		if (dentro > 0.6 && h1 > 0.5) {
			vec2 d = (px - meio) / cel;
			float pt = 1.0 - smoothstep(0.05, 0.32, length(d * vec2(1.0, 1.25)));
			float b = pow(0.5 + 0.5 * sin(TIME * (0.8 + h1 * 1.5) + h1 * 40.0), 16.0);
			c.rgb += b * pt * 0.75 * vec3(0.95, 1.0, 1.0) * sol;
		}
	}
	vec2 n = UV * vec2(7.0, 5.0) + vec2(TIME * 0.02, 0.0);
	float s = sin(n.x * 2.1 + sin(n.y * 3.0) * 1.3) * sin(n.y * 2.7 + sin(n.x * 1.7) * 1.1);
	c.rgb *= 1.0 - 0.13 * smoothstep(0.35, 0.8, s) * sol;
	COLOR = c;
}
