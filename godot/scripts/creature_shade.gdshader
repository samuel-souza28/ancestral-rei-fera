// gshRecEnd da v508: o bicho dentro da sombra de uma árvore escurece pela cor (8,14,13).
// O quanto vem em 1 - self_modulate.b (o resto da cor do nó não é usado nesses sprites).
shader_type canvas_item;
varying flat vec4 pc;
void vertex() { pc = COLOR; }
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	t.a *= pc.a;
	t.rgb = mix(t.rgb, vec3(8.0, 14.0, 13.0) / 255.0, 1.0 - pc.b);
	COLOR = t;
}
