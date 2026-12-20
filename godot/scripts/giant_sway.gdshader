// Folhas do angelim gigante (drawGiantTree da v508): faixas de 8 px até sway_y, cada uma deslocada por
// round(A * k * (sin(t*w + y0*.0055) + .35 * sin(t*w*2.3 + 1.7 + y0*.009))), k = .3 + .7 * (1 - meio/sway_y)^1.35.
shader_type canvas_item;
uniform vec2 size = vec2(1216.0, 1272.0);
uniform float sway_y = 750.0;
uniform float amp = 1.6;
uniform float rate = 1.05;
uniform float t = 0.0;
void fragment() {
	float y = floor(UV.y * size.y);
	if (y >= sway_y) {
		COLOR = vec4(0.0);
	} else {
		float y0 = floor(y / 8.0) * 8.0;
		float hh = min(8.0, sway_y - y0);
		float k = 0.3 + 0.7 * pow(1.0 - (y0 + hh / 2.0) / sway_y, 1.35);
		float off = floor(amp * k * (sin(t * rate + y0 * 0.0055) + 0.35 * sin(t * rate * 2.3 + 1.7 + y0 * 0.009)) + 0.5);
		vec2 uv = vec2(UV.x - off / size.x, UV.y);
		COLOR = (uv.x < 0.0 || uv.x > 1.0) ? vec4(0.0) : texture(TEXTURE, uv);
	}
}
