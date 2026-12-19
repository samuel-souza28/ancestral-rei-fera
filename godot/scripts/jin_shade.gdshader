// drawJinShade da v508: o Jin escurece na cor das sombras (8,14,13) conforme está na sombra das árvores.
shader_type canvas_item;
uniform float shade = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, vec3(8.0, 14.0, 13.0) / 255.0, shade);
	COLOR = c;
}
