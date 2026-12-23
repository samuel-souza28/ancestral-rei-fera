// Passivas ainda fechadas: sem cor e na penumbra.
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	COLOR = vec4(mix(vec3(l), c.rgb, 0.14) * vec3(0.64, 0.69, 0.71), c.a);
}
