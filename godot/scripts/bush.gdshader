// drawBush da v508: o arbusto balança com o vento em faixas de 12 linhas da arte; a base fica presa
// e o topo anda mais (deslocamento inteiro em px da tela). Células de 316 x 311 numa folha 4 x 4.
// Na cor do nó: r = fase (0..1 de uma volta), g = 1 balança / 0 parado.
shader_type canvas_item;
uniform vec2 sheet = vec2(1263.0, 1246.0);
uniform vec2 cell = vec2(316.0, 311.0);
uniform float dest_w = 79.2;
varying flat vec4 pc;
void vertex() { pc = COLOR; }
void fragment() {
	vec2 px = UV * sheet;
	float row = floor(px.y / cell.y);
	float col = floor(px.x / cell.x);
	float sy = px.y - row * cell.y;
	float s0 = floor(sy / 12.0) * 12.0;
	float f = 1.0 - s0 / cell.y;
	float off = pc.g > 0.5 ? floor(1.6 * f * f * sin(TIME * 1.4 + pc.r * 6.2831853) + 0.5) : 0.0;
	float sx = px.x - off * cell.x / dest_w;
	if (sx < col * cell.x || sx >= (col + 1.0) * cell.x) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texture(TEXTURE, vec2(sx, px.y) / sheet);
	}
	COLOR.rgb = mix(COLOR.rgb, vec3(8.0, 14.0, 13.0) / 255.0, pc.b);   // gshRecEnd: escurece na sombra das árvores
}
