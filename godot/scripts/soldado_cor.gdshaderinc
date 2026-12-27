const vec3 LUM = vec3(0.299, 0.587, 0.114);
// túnica e aço na cor da patente (m.r = túnica, m.g = aço)
vec3 cor_da_patente(vec3 c, vec2 m, vec4 tunica, vec4 aco) {
	float l = dot(c, LUM);
	c = mix(c, min(aco.rgb * (l / max(0.01, dot(aco.rgb, LUM))) * 1.05, vec3(1.0)), m.g * aco.a);
	float lt = dot(tunica.rgb, LUM);
	return mix(c, min(tunica.rgb * (l / max(0.01, lt)) * pow(max(lt, 0.001) / 0.298, 0.85), vec3(1.0)), m.r * tunica.a);
}
