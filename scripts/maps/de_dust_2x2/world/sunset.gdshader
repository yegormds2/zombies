shader_type sky;

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = floor(max(0.0,d.y)*96.0)/96.0;
	vec3 horizon = vec3(1.0,0.62,0.29);
	vec3 dusk = mix(horizon,vec3(0.98,0.32,0.35),smoothstep(0.0,0.33,h));
	dusk = mix(dusk,vec3(0.25,0.13,0.48),smoothstep(0.24,0.69,h));
	float dist = distance(d,normalize(vec3(0.32,0.37,-1.0)));
	dusk += vec3(0.19,0.12,0.04)*exp(-6.0*dist);
	if (dist<0.097 && (d.y>0.34 || fract(d.y*55.0)>0.26)) {
		dusk = vec3(1.0,0.91,0.56);
	}
	COLOR = dusk;
}
