// Chão do bosque: os ladrilhos de 384 px da v508 (grama, folhagem, terra mista),
// trocados por manchas de ruído com borda pontilhada de pixel (sem mistura borrada).
shader_type canvas_item;

uniform sampler2D lush : repeat_enable, filter_nearest;
uniform sampler2D leaf : repeat_enable, filter_nearest;
uniform sampler2D mixt : repeat_enable, filter_nearest;
uniform sampler2D soil : repeat_enable, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 clearing = vec2(1500.0, 1150.0);

varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 uv = wpos / 384.0;
	vec2 pix = floor(wpos / 2.0);           // pontilhado em blocos de 2 px do mundo
	float dither = hash(pix) * 0.12 - 0.06;
	vec4 n = texture(noise, wpos / 2600.0);
	vec4 n2 = texture(noise, wpos / 1100.0 + vec2(0.37, 0.71));
	vec3 col = texture(lush, uv).rgb;
	// folhagem em manchas grandes
	if (n.r + dither > 0.58) {
		col = texture(leaf, uv + vec2(0.5, 0.25)).rgb;
	}
	// terra mista na clareira e em manchas pequenas
	float d = length((wpos - clearing) / vec2(520.0, 390.0));
	float m = (1.0 - d) * 0.9 + (n2.g - 0.5) * 0.7;
	if (m + dither > 0.18 || n2.r + dither > 0.74) {
		col = texture(mixt, uv + vec2(0.25, 0.5)).rgb;
	}
	if (m + dither > 0.78) {
		col = texture(soil, uv).rgb;
	}
	COLOR = vec4(col, 1.0);
}
