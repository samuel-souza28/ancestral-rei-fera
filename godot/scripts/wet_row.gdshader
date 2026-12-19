// Linhas do pé do Jin espelhadas na água (drawPlayer da v508, 8 linhas): já com a tinta azul da parte submersa.
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, vec3(34.0, 104.0, 136.0) / 255.0, 0.68);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
