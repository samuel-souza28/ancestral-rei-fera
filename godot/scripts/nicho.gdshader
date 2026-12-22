// Estante que esconde a porta branca: desliza para a direita sem sair do arco do nicho.
shader_type canvas_item;
uniform float k = 0.0;
void fragment() {
	vec4 c = UV.x >= k ? texture(TEXTURE, vec2(UV.x - k, UV.y)) : vec4(0.0);
	c.rgb *= 1.0 - 0.45 * k;
	COLOR = vec4(c.rgb, c.a * texture(TEXTURE, UV).a);
}
