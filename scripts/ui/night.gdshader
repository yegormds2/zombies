shader_type canvas_item;
uniform sampler2D palms : source_color, filter_nearest;

void fragment() {
	vec2 px = floor(UV*vec2(480.0,270.0));
	vec2 uv = UV;
	float t = TIME;
	float moon = distance(px,vec2(352.0,109.0));
	if (px.y>=190.0) {
		float wave = sin(px.y*1.46+t*2.3)+sin(px.y*0.47-t*1.65);
		uv.x += round(wave*(1.1+0.04*(px.y-190.0)))/480.0;
	}
	vec3 col = texture(TEXTURE,uv).rgb;
	float seed = dot(px,vec2(31.7,53.3));
	if (px.y>=190.0) {
		float path = 1.0-smoothstep(7.0,49.0,abs(px.x-352.0+sin(t+px.y*0.21)*6.0));
		float ripple = pow(0.5+0.5*sin(px.y*2.27+t*3.0+sin(px.x*0.16+t)),5.0);
		col += vec3(0.48,0.24,0.16)*ripple*path+vec3(0.04,0.01,0.085)*ripple;
	} else if (moon<66.0 && col.r>0.94 && col.g>0.11) {
		col += vec3(0.0,0.10,0.09)*sin(t*1.7+px.y*0.054);
		col += vec3(0.08,0.2,0.15)*(1.0-smoothstep(0.0,6.0,abs(mod(t*18.0,160.0)+30.0-px.y)));
	} else if (px.y<121.0 && moon>65.0 && col.b>0.5 && col.r>0.3) {
		col *= 0.85+0.52*sin(seed+t*2.5);
	} else if (px.y>90.0 && (col.r>0.88 || col.b>0.69)) {
		col *= 0.76+0.24*sin(floor(px.x*0.25)*53.0+px.y+t*1.8);
	}
	float wind = sin(t*1.5+px.x*0.016)*3.6+sin(t*3.4+px.y*0.18)*0.84;
	float sway = 1.0-smoothstep(px.x<320.0 ? 130.0 : 60.0,270.0,px.y);
	vec2 offset = vec2(round(wind*sway),round(sway*1.3*sin(t*2.0+px.x*0.08)));
	vec4 silhouette = texture(palms,UV+offset/vec2(480.0,270.0));
	col = mix(col,silhouette.rgb,silhouette.a);
	float fade = 0.13+0.87*pow(min(1.0,px.x/228.0),4.0);
	COLOR = vec4(mix(vec3(0.027,0.02,0.102),col,fade),1.0);
}
