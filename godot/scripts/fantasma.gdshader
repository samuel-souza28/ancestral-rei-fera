shader_type canvas_item;
// o ferreiro fantasma: a arte do vídeo como ela é, só um pouco translúcida; k faz surgir e sumir
uniform float k = 1.0;
void fragment() {
	COLOR.a *= 0.94 * k;
}
