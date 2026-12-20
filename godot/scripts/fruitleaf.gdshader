// Folhagem da frutífera (drawFruitTree): 20 faixas; cada uma desliza pelo balanço da altura dela.
// Na cor do nó: r = fase / 6.28.
shader_type canvas_item;
uniform float strips = 20.0;
uniform float amp = 3.74;       // FRUIT_TREE_W * .022
uniform float width = 170.0;    // largura desenhada (px do mundo)
varying flat vec4 pc;
void vertex() { pc = COLOR; }
void fragment() {
	float ph = pc.r * 6.28;
	float i = floor(UV.y * strips);
	float yrel = (i + 0.5) / strips;
	float k = clamp(1.0 - yrel, 0.0, 1.0);
	float ox = amp * k * (sin(TIME * 0.9 + ph) + 0.25 * sin(TIME * 1.6 + ph * 1.3));
	vec2 uv = vec2(UV.x - ox / width, UV.y);
	COLOR = (uv.x < 0.0 || uv.x > 1.0) ? vec4(0.0) : texture(TEXTURE, uv);
	COLOR.rgb = mix(COLOR.rgb, vec3(8.0, 14.0, 13.0) / 255.0, pc.b);   // gshRecEnd: escurece na sombra das árvores
}
