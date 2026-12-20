// recorte redondo do medalhão (o.arc(32,32,21.5) da v508)
shader_type canvas_item;
void fragment() {
	vec2 p = UV * 64.0 - vec2(32.0);
	if (length(p) > 21.5) discard;
}
