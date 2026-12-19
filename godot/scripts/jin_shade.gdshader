// drawJinShade da v508: o Jin escurece na cor das sombras (8,14,13) conforme está na sombra das árvores.
// Dentro d'água (zona 3), a parte abaixo da linha da água (WET_LINE_UP = 17 px acima do pé) recebe
// a tinta azul rgba(34,104,136,.68) por cima (drawPlayer da v508). wet_y é a linha em coordenadas do
// próprio sprite, para valer também no reflexo espelhado.
shader_type canvas_item;
uniform float shade = 0.0;
uniform float wet_y = 1e9;
varying float ly;
void vertex() { ly = VERTEX.y; }
void fragment() {
	vec4 c = COLOR;   // no fragment, COLOR já vem com a textura vezes a cor do nó
	if (ly >= wet_y) c.rgb = mix(c.rgb, vec3(34.0, 104.0, 136.0) / 255.0, 0.68);
	c.rgb = mix(c.rgb, vec3(8.0, 14.0, 13.0) / 255.0, shade);
	COLOR = c;
}
