shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform vec4 tint : source_color;
uniform vec4 segments[80];
uniform float widths[80];
uniform int count;
varying vec2 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	float d=20.;
	for(int i=0;i<count;i++){
		vec2 a=segments[i].xy;
		vec2 v=segments[i].zw-a;
		vec2 q=pos-a;
		float l=length(q-v*clamp(dot(q,v)/max(dot(v,v),.00001),0.,1.))-widths[i];
		d=min(l,d);
	}
	float t=TIME*1.4;
	d+=.046*sin(pos.x*8.+sin(pos.y*5.)+t*.4)+.039*cos(pos.y*9.+pos.x*3.)+.026*sin(pos.x*17.-pos.y*12.);
	if(d>0.) discard;
	float shine=1.-smoothstep(.027,.052,abs(d+.152+.026*sin(pos.y*12.+t)));
	shine*=smoothstep(-.24,.3,sin(pos.x*3.3+pos.y*4.42+t));
	vec3 hue=tint.rgb*(.91+.14*cos(pos.y*6.3+pos.x*3.77+t*.5));
	vec3 juice=mix(hue,tint.rgb*.39,smoothstep(-.14,-.047,d));
	juice=mix(juice,vec3(.107,.069,.038),smoothstep(-.043,-.016,d));
	ALBEDO=mix(juice,vec3(1.,.994,.873),shine*.9);
	ALPHA=.95;
}
