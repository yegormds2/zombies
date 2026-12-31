shader_type spatial;
render_mode unshaded, cull_disabled;

// One panel per building. Height is measured down from the antenna tip.
float random_id(vec2 v) {
	vec3 p = fract(v.xyx * vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

vec3 facade(vec2 uv, float id, float t) {
	float floor_no = floor(uv.y*3.6);
	vec2 windows = vec2(uv.x * (3.0+mod(id,3.0)),uv.y*3.6);
	vec2 cell = floor(windows);
	vec2 pane = fract(windows);
	float seed = random_id(cell + vec2(id, 0.0));
	float style = random_id(vec2(id,2.0));
	vec3 neon = mix(vec3(0.09,0.87,1.0),vec3(1.0,0.14,0.53),step(0.53,style));
	vec3 wall = mix(vec3(0.055,0.045,0.16), vec3(0.17,0.063,0.26),style);
	wall += vec3(0.068,0.025,0.065)*(1.0-uv.x);
	if (uv.x<0.055 && style>0.63) {
		float chase = fract(t*0.28+floor_no*0.09+style);
		return neon * (0.22+0.63*smoothstep(0.65,1.0,chase));
	}
	if (uv.y<0.055) {
		return neon*(0.4+0.24*style);
	}
	if (pane.x<0.21 || pane.x>0.81 || pane.y<0.31 || pane.y>0.79) {
		return wall;
	}
	// Each apartment changes on its own schedule, with a short fade.
	float cycle = t*(0.085+seed*0.16)+seed*72.0;
	float a = step(0.58,random_id(vec2(seed*99.0,floor(cycle))));
	float b = step(0.58,random_id(vec2(seed*99.0,floor(cycle)+1.0)));
	float light = mix(a,b,smoothstep(0.91,1.0,fract(cycle)));
	vec3 lamp = mix(neon,vec3(1.0,0.69,0.30),step(0.57,seed));
	return mix(wall+vec3(0.053,0.03,0.088),lamp,light*(0.48+0.46*seed));
}

void fragment() {
	vec2 p = UV;
	float id = floor(UV2.x+0.5);
	float style = random_id(vec2(id,5.0));
	if (p.y<0.56) {
		float x = abs(p.x-0.5);
		float tip = 0.065;
		if (style>0.54 && x<0.054 && abs(p.y-tip)<0.057) {
			float blink = smoothstep(0.52,0.97,sin(TIME*3.3+id));
			ALBEDO = vec3(1.0,0.07,0.24)*(0.24+0.76*blink);
		} else if ((style>0.54 && x<0.025 && p.y>tip) || (style>0.21 && x<0.24 && p.y>0.40)) {
			ALBEDO = vec3(0.11,0.042,0.19);
		} else {
			discard;
		}
	} else {
		ALBEDO = facade(vec2(p.x,p.y-0.56),id,TIME);
	}
}
