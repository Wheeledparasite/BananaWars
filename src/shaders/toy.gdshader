shader_type spatial;
// One finish shader for every baked prop, gun and building. Vertex colour
// carries the paint. Vertex alpha selects the finish (see Art.gd).
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 face;
varying flat int kind;

vec3 to_linear(vec3 c){ return mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(.04045,c)); }

float cloud(vec3 p,vec3 n,float s){
	vec3 w=abs(n);
	w/=w.x+w.y+w.z;
	return texture(noise,p.zy*s).r*w.x+texture(noise,p.xz*s).r*w.y+texture(noise,p.xy*s).r*w.z;
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	kind=int(COLOR.a*16.);
}
void fragment(){
	vec3 base=to_linear(COLOR.rgb);
	float soft=cloud(world,face,.09);
	float rough=.58;
	float metal=0.;
	float spec=.45;
	vec3 lit=vec3(0.);
	if(kind==1){
		float grain=texture(noise,UV*vec2(.07,1.3)+.13).r;
		float ring=texture(noise,UV*vec2(.03,.42)).r;
		base*=.72+.36*grain+.24*ring;
		rough=.72;
	} else if(kind==2){
		base*=.86+.28*soft;
		float worn_edge=smoothstep(.62,.78,texture(noise,world.xy*.21+world.zz*.17).r);
		base=mix(base,base*.55+.02,worn_edge*.35);
		rough=.38+.2*soft;
		metal=.25;
		spec=.6;
	} else if(kind==3){
		rough=.13;
		spec=.65;
	} else if(kind==4){
		lit=base*2.6;
	} else if(kind==5){
		float v=cloud(world+soft*1.6,face,.055);
		float vein=1.-smoothstep(.0,.045,abs(v-.5));
		base*=.95+.1*soft;
		base=mix(base,base*vec3(.68,.72,.84),vein*.55);
		rough=.24;
		spec=.55;
	} else if(kind==6){
		vec2 g=abs(fract(vec2(UV.x+UV.y,UV.x-UV.y)*1.25)-.5);
		float ridge=smoothstep(.31,.45,max(g.x,g.y));
		base*=mix(.62,1.12,ridge)*(.86+.25*soft);
		rough=.7;
	} else if(kind==7){
		float s=fract((UV.x+UV.y)*.9);
		float w=fwidth((UV.x+UV.y)*.9);
		base=mix(base,vec3(.95,.93,.9),smoothstep(.5-w,.5+w,s)*(1.-smoothstep(1.-w,1.,s)));
		rough=.16;
		spec=.6;
	} else if(kind==8){
		base*=.94+.14*soft;
		rough=.42;
		lit=base*.06;
	} else if(kind==9){
		base*=.9+.2*soft;
		rough=.2;
		metal=.82;
		spec=.7;
		lit=base*.1;
	} else if(kind==10){
		float tuft=cloud(world,face,.6);
		base*=.74+.5*tuft*soft*2.;
		rough=.9;
		spec=.2;
	} else if(kind==11){
		base*=.78+.42*soft;
		rough=.85;
		spec=.3;
	} else {
		base*=.93+.14*soft;
	}
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	ALBEDO=base;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=spec;
	EMISSION=lit+base*rim*.16;
}
