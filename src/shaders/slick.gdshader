shader_type spatial;
render_mode depth_draw_never;
// Juice on the floor: an implicit union of the same segments used for trips.
uniform vec4 tint : source_color;
uniform vec4 segments[80];
uniform float widths[80];
uniform int count;
uniform vec4 area = vec4(0.,0.,1.,1.);
varying vec2 pos;
void vertex(){
	pos=area.xy+UV*area.zw;
}
float field(vec2 p){
	float d=20.;
	for(int i=0;i<count;i++){
		vec2 a=segments[i].xy;
		vec2 v=segments[i].zw-a;
		vec2 q=p-a;
		float l=length(q-v*clamp(dot(q,v)/max(dot(v,v),.00001),0.,1.))-widths[i];
		// Smooth minimum, so neighbouring splashes pull together like liquid.
		float h=clamp(.5+.5*(d-l)/.28,0.,1.);
		d=mix(d,l,h)-.28*h*(1.-h);
	}
	float t=TIME*.55;
	return d+.05*sin(p.x*5.+sin(p.y*3.)+t)+.04*cos(p.y*6.+p.x*2.-t);
}
void fragment(){
	float d=field(pos);
	float w=fwidth(d);
	float body=1.-smoothstep(-w,w,d);
	if(body<.01) discard;
	float dome=smoothstep(0.,-.2,d);
	vec2 slope=vec2(dFdx(d),dFdy(d))/max(w,.0001);
	NORMAL=normalize(NORMAL+vec3(slope*(1.-dome)*.8,0.));
	vec3 deep=tint.rgb*vec3(.72,.5,.42);
	ALBEDO=mix(deep,tint.rgb,smoothstep(-.02,-.17,d));
	EMISSION=tint.rgb*(.22+.2*(1.-dome));
	ROUGHNESS=.06;
	SPECULAR=.7;
	ALPHA=body*.94;
	// Lean towards the camera so soft ground never swallows the puddle.
	DEPTH=FRAGCOORD.z+.0012*FRAGCOORD.z;
}
