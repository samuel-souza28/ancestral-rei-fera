shader_type canvas_item;
render_mode unshaded;
// pedra da borda que passa na frente de quem está atrás dela: a mesma arte do bloco, com a mesma luz pintada do andar
uniform sampler2D luz : filter_linear;
uniform vec2 origem = vec2(0.0);
uniform vec2 tam = vec2(10240.0, 7680.0);
varying vec2 w;
void vertex() { w = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - origem) / tam; }
void fragment() { COLOR = texture(TEXTURE, UV); COLOR.rgb *= texture(luz, w).rgb; }
