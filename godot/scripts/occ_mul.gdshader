// gshOccAt da v508: mancha radial escura multiplicada sobre o chão (globalAlpha na cor do desenho).
shader_type canvas_item;
render_mode blend_mul, unshaded;
void fragment() {
	vec4 c = COLOR;
	COLOR = vec4(mix(vec3(1.0), c.rgb, c.a), 1.0);
}
