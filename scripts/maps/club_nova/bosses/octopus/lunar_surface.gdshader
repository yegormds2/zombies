shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 tint : source_color;
uniform int style;
varying vec3 world;
varying vec3 axis;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash(vec2 p){
	vec3 h=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
void fragment(){
	vec3 c=tint.rgb;
	float light=clamp(dot(axis,normalize(vec3(-0.6,0.87,0.41))),0.0,1.0);
	if(style==1){
		vec2 p=floor(world.xz*15.0)/15.0;
		float dust=hash(p)+hash(floor(p*3.0))*0.4;
		vec2 tile=floor(p/5.0);
		vec2 q=fract(p/5.0)-vec2(0.3+hash(tile)*0.4,0.3+hash(tile.yx+22.0)*0.4);
		q.y*=1.3;
		float r=length(q)/(0.04+hash(tile+7.0)*0.23);
		c*=0.77+floor(dust*4.0)*0.065;
		if(r<1.0){ c*=0.67+0.22*sign(q.x-q.y); }
		else if(r<1.13){ c*=1.27; }
	}
	if(style==2){
		vec2 p=abs(axis.y)>0.6 ? world.xz : vec2(world.x+world.z,world.y);
		vec2 d=abs(fract(p/2.0)-0.5);
		c*=max(d.x,d.y)>0.488?0.42:1.0;
		if(min(d.x,d.y)>0.445){c*=1.6;}
	}
	if(style==3 || style==4){
		vec2 p=floor(UV*vec2(180.0,90.0));
		float h=sin(p.x*0.25+sin(p.y*0.24)*2.0)+cos(p.y*0.33+p.x*0.14)+hash(floor(p/3.0));
		if(style==3){
			c=mix(c,vec3(0.15,0.82,0.53),step(1.13,h));
			c=mix(c,vec3(0.85,0.97,1.0),step(2.2,h+hash(p)*0.6));
		}else{c*=0.66+0.12*floor(h+hash(p));}
		c+=vec3(0.32,0.67,0.85)*pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
	}
	ALBEDO=c*(style==0?1.0:0.55+light*0.55);
}
