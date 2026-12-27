// Janela ou lampião aceso com alguma coisa na frente (poste, bandeira, muro, casa): a luz soma por cima da noite, menos onde o que está na frente cobre.
shader_type canvas_item;
render_mode blend_add, unshaded;
#include "res://scripts/bandeira.gdshaderinc"
uniform int quantos = 0;
uniform sampler2D t0 : filter_linear, repeat_disable;
uniform sampler2D t1 : filter_linear, repeat_disable;
uniform sampler2D t2 : filter_linear, repeat_disable;
uniform sampler2D p0 : filter_linear, repeat_disable;
uniform sampler2D p1 : filter_linear, repeat_disable;
uniform sampler2D p2 : filter_linear, repeat_disable;
uniform vec3 mx[3];          // do lugar no desenho para o UV de cada peça da frente
uniform vec3 my[3];
uniform vec4 pan[3];         // modo do pano (-1 = sem pano), onde prende, fase, até onde o desenho vai (corte)
varying vec2 q;              // relativo à origem do nó, perto do zero
void vertex() { q = VERTEX; }
float cobre(sampler2D t, sampler2D p, int i) {
	vec3 h = vec3(q, 1.0);
	vec2 u = vec2(dot(mx[i], h), dot(my[i], h));
	float a = texture(t, u).a * dentro_pano(u) * step(u.y, pan[i].w);
	if (pan[i].x > -0.5) {
		vec2 v = onda_pano(u, int(pan[i].x + 0.5), pan[i].y, pan[i].z, TIME).xy;
		a = max(a, texture(p, v).a * dentro_pano(v));
	}
	return a;
}
void fragment() {
	float a = 1.0;
	if (quantos > 0) a *= 1.0 - cobre(t0, p0, 0);
	if (quantos > 1) a *= 1.0 - cobre(t1, p1, 1);
	if (quantos > 2) a *= 1.0 - cobre(t2, p2, 2);
	COLOR.a *= a;
}
