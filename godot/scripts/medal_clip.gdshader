// recorte redondo do medalhão (a moldura cobre a borda)
shader_type canvas_item;
void fragment() {
	vec2 p = UV * 64.0 - vec2(32.0);
	if (length(p) > 23.0) discard;
}
