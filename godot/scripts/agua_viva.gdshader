// Laguinho do jardim: a pintura ondula devagar e o céu cintila na superfície.
shader_type canvas_item;
varying vec4 mo;
void vertex() { mo = COLOR; }
void fragment() {
	float t = TIME;
	vec2 u = UV;
	float a = texture(TEXTURE, UV).a;
	u.x += (sin(u.y * 38.0 + t * 1.6) * 0.010 + sin(u.y * 17.0 - t * 1.1) * 0.008) * a;
	u.y += sin(u.x * 21.0 + t * 1.3) * 0.016 * a;
	vec3 c = texture(TEXTURE, u).rgb;
	float o = sin(u.x * 46.0 + sin(u.y * 24.0 + t) * 2.2 + t * 1.2) * sin(u.y * 58.0 - t * 1.7 + u.x * 9.0);
	c += vec3(0.30, 0.36, 0.34) * smoothstep(0.80, 0.98, o);
	COLOR = vec4(c, a) * mo;
}
