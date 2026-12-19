// globalCompositeOperation = 'multiply' com globalAlpha do Canvas: escurece o que está embaixo pela cor da imagem.
shader_type canvas_item;
render_mode blend_mul, unshaded;
uniform float amount = 0.42;
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(mix(vec3(1.0), t.rgb, amount * t.a), 1.0);
}
