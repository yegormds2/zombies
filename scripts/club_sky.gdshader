shader_type sky;

uniform sampler2D wisps : repeat_enable, filter_linear;

// A stereographic star map avoids a seam at the horizon and a pinch overhead.
vec3 stars(vec3 ray, float t) {
	vec2 uv = ray.xz / (1.0 + max(ray.y, 0.0)) * 22.0;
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
	float radius = 0.13;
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

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = vec3(0.07,0.04,0.16);
	} else {
		COLOR = night(EYEDIR,TIME);
	}
}
