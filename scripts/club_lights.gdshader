shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D atlas : source_color, filter_nearest;
uniform float beat;
uniform float pulse;
varying vec2 location;

void vertex() {
	location = VERTEX.xz;
}

void fragment() {
	vec3 base = texture(atlas,UV).rgb;
	if (UV.y > 0.2) {
		// Alternate the two lines of the marquee, then sweep across the lettering.
		vec2 local = UV * vec2(8.0,5.0) - vec2(2.0,1.0);
		float line = step(0.5,local.y);
		float accent = step(0.5,mod(floor(beat)+line,2.0));
		float shine = 1.0-smoothstep(0.0,0.18,abs(local.x-fract(beat/4.0)*1.5+0.25));
		ALBEDO = base*(0.65+0.35*accent+0.45*pulse) + vec3(shine*max(base.r,base.g)*0.74);
	} else {
		vec2 p = floor(location)-vec2(16.0,15.0);
		float mode = mod(floor(beat/8.0),4.0);
		float lane = p.x+p.y;
		if (mode==1.0) { lane = max(abs(p.x),abs(p.y)); }
		if (mode==2.0) { lane = 2.0*mod(p.x+p.y,2.0)+floor(beat/2.0); }
		if (mode==3.0) { lane = floor(atan(p.y+0.01,p.x+0.01)*1.91); }
		float stripe = mod(lane-floor(beat),4.0);
		vec3 tint = mix(vec3(0.10,0.92,1.0),vec3(1.0,0.045,0.42),step(2.0,stripe));
		tint = mix(tint,vec3(0.51,0.18,1.0),mod(stripe,2.0)*0.8);
		float shine = (1.0-step(1.0,stripe))*pulse;
		ALBEDO = base*tint*(0.52+0.22*pulse+shine) + tint*0.36*shine;
	}
}
