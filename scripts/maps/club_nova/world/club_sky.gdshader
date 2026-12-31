shader_type sky;

uniform bool launch = false;
uniform float fracture = 0.0;
uniform bool lunar = false;
uniform bool transit = false;
uniform sampler2D wisps : repeat_enable, filter_linear;

// A stereographic star map avoids a seam at the horizon and a pinch overhead.
vec3 stars(vec3 ray, float t) {
	vec2 uv = ray.xz / (1.0 + abs(ray.y)) * 22.0;
	vec3 h = fract(floor(uv).xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	h = fract((h.xxy + h.yzz) * h.zyx);
	vec2 d = abs(fract(uv) - 0.15 - 0.70 * h.xy);
	float flicker = 0.65 + 0.35 * sin(t * (1.0 + h.y * 2.3) + 54.0 * h.x);
	float size = (0.058 + 0.064 * h.z) / (1.0 + max(0.0, ray.y));
	float glow = 1.0 - smoothstep(0.012, size, length(d));
	if (h.z > 0.93) {
		glow += (1.0 - smoothstep(0.0, 0.036, min(d.x,d.y)))
			* (1.0 - smoothstep(0.0, 0.20 * flicker, max(d.x,d.y)));
	}
	vec3 tint = mix(vec3(0.48,0.75,1.0), vec3(1.0,0.84,0.76), h.x);
	return tint * glow * flicker * smoothstep(0.21, 0.66, h.z);
}

vec3 moonlight(vec3 col, vec3 ray, float t) {
	vec3 axis = normalize(vec3(1.0, 0.46 + 0.038*sin(t*0.041), -0.13 + 0.18*sin(t*0.025)));
	if (launch || fracture>0.0) {
		axis = normalize(vec3(1.0,0.58,-0.20));
	}
	float radius = 0.13;
	if (fracture>0.0) {
		float blast = length(ray-axis);
		col += vec3(1.0,0.45,0.15)*exp(-8.0*blast)*sin(fracture*3.14159)*5.0;
		col += vec3(1.0,0.4,0.3)*exp(-100.0*abs(blast-0.65*fracture))*(1.0-fracture);
		vec3 right=normalize(cross(axis,vec3(0.0,1.0,0.0)));
		vec3 up=cross(right,axis);
		col+=vec3(0.56,0.09,0.06)*fracture*exp(-34.0*blast*blast);
		for(int i=0;i<21;i++){
			float a = float(i)*2.4;
			vec3 drift=right*sin(a)+up*cos(a);
			vec3 diff = ray-normalize(axis+drift*fracture*(0.075+0.27*fract(a)));
			diff+=0.23*right*dot(diff,up);
			float r0 = length(diff)/(.015+.038*fract(3.61*a));
			if (r0<1.0) { col = mix(vec3(.27,.09,.18),vec3(1.0,.87,.62),step(0.0,diff.y+diff.z)); }
		}
		if(fracture>0.34){return col;}
	}
	float r = length(ray - axis) / radius;
	float halo = 0.92 + 0.08 * sin(1.1*t);
	col += vec3(0.49,0.21,0.51) * halo * exp(-0.74*r*r);
	col += vec3(0.53,0.38,0.24) * exp(-5.0*abs(r-1.0));
	if (r < 1.0) {
		vec3 right = normalize(cross(axis,vec3(0.0,1.0,0.0)));
		vec2 p = vec2(dot(ray,right),dot(ray,cross(right,axis))) / radius;
		p = floor(p*24.0)/24.0;
		vec3 disc = mix(vec3(1.0,0.60,0.58),vec3(1.0,0.98,0.81),0.5+0.5*p.y);
		float dust = texture(wisps,p*0.24+0.5).r;
		disc -= vec3(0.02,0.10,0.065) * step(0.60,dust);
		disc -= vec3(0.02,0.08,0.04) * step(0.70,dust);
		col = mix(disc,vec3(1.0,0.97,0.86),smoothstep(0.91,1.0,r));
	}
	return col;
}

vec3 night(vec3 ray, float t) {
	float h = max(ray.y,0.0);
	vec3 dusk = mix(vec3(0.88,0.22,0.46), vec3(0.25,0.076,0.45), smoothstep(0.0,0.38,h));
	vec3 col = mix(dusk,vec3(0.028,0.025,0.145),smoothstep(0.20,0.91,h));
	col += stars(ray,t) * smoothstep(0.04,0.27,h);
	col = moonlight(col,ray,t);

	// Two horizontal layers at different speeds. Sample on a pixel grid.
	vec2 plane = ray.xz / (h+0.16);
	vec2 uv = floor(plane*86.0)/86.0;
	float high = texture(wisps,uv*0.18+vec2(t*0.002,0.0)).r;
	float low = texture(wisps,uv*0.12+vec2(t*0.005,0.47)).r;
	float cover = (1.0-smoothstep(0.37,0.87,h))*smoothstep(0.0,0.12,h);
	float edge = smoothstep(0.52,0.565,low) - smoothstep(0.57,0.60,low);
	vec3 cloud = mix(vec3(0.37,0.13,0.44), vec3(0.10,0.047,0.26), smoothstep(0.04,0.53,h));
	col = mix(col, cloud+vec3(0.18,0.046,0.14), cover*0.40*smoothstep(0.55,0.69,high));
	col = mix(col, cloud+vec3(0.39,0.13,0.18)*edge, cover*0.76*smoothstep(0.51,0.60,low));
	return col;
}

vec3 planet(vec3 c,vec3 ray,vec3 pos,float size,vec3 tint,bool earth,float t){
	vec3 diff = (ray-normalize(pos))/size;
	float r=length(diff);
	if(r<1.0){
		float shade=sqrt(1.0-r*r);
		vec3 p=floor(diff*65.0)/65.0;
		float n=texture(wisps,p.xy*0.5+vec2(t*0.003,0.0)+p.z*0.3).r;
		vec3 color=tint;
		if(earth){
			color=mix(color,vec3(0.23,0.84,0.59),step(0.53,n));
			color=mix(color,vec3(0.89,0.98,1.0),step(0.65,n+sin(p.y*25.0)*0.07));
		}else{
			color+=0.2*sin(15.0*p.y+n*3.0);
		}
		c=color*clamp(shade+p.y*0.7-p.x*0.32,0.12,1.0)+tint*pow(r,10.0);
	}
	return c+0.18*tint*exp(-10.0*abs(1.0-r));
}

vec3 fleet(vec3 c,vec3 ray,float t){
	for (int i=0;i<5;i++){
		float a=float(i)*1.25+t*(0.15+0.027*float(i));
		vec3 dir=normalize(vec3(cos(a),0.32+0.13*sin(a*3.0+float(i)),sin(a)));
		vec3 q=(ray-dir)/(0.032+0.014*sin(a));
		float h=length(q.xz);
		if(h<1.0 && abs(q.y)<0.18*(1.0-h*h)){ c = q.y<0.0 ? vec3(0.23,0.13,0.47) : vec3(0.71,0.67,0.95); }
		if(length(vec2(h,q.y*1.4))<0.5 && q.y>0.08){c=vec3(0.3,0.96,1.0);}
		if(h<0.95 && abs(q.y)<0.05 && sin(h*19.0+t*7.0)>0.0){c=vec3(1.0,0.33,0.5);}
	}
	return c;
}

vec3 space(vec3 ray,float t){
	vec3 col = vec3(0.018,0.012,0.080);
	float dust=texture(wisps,ray.xy*0.5+ray.z*0.31).r;
	col+=vec3(0.20,0.085,0.36)*dust*exp(-4.0*abs(ray.y+ray.x*0.4-0.42));
	col+=stars(ray,t)*1.6+stars(ray.zyx,t*0.4)*0.65;
	if(!transit){col=planet(col,ray,vec3(-0.65,0.52,-1.0),0.21,vec3(0.09,0.42,1.0),true,t);}
	col=planet(col,ray,vec3(0.82,0.35,-1.0),0.11,vec3(1.0,0.35,0.17),false,t);
	col=planet(col,ray,vec3(-0.42,0.24,1.0),0.16,vec3(0.55,0.39,1.0),false,t);
	return fleet(col,ray,t);
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = vec3(0.07,0.04,0.16);
	} else {
		if(lunar){ COLOR = space(EYEDIR,TIME); }
		else{
			COLOR = night(EYEDIR,TIME);
			if(fracture>0.9){COLOR=fleet(COLOR,EYEDIR,TIME);}
		}
	}
}
