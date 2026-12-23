shader_type spatial;
render_mode cull_disabled;
// A curling wall of juice. U runs along the crest, V from the back foot over
// the lip. The foot follows five ground samples taken across the front.
uniform vec4 tint : source_color = vec4(1.,.8,.1,1.);
uniform float wide = 3.;
uniform float height = 2.6;
uniform float lift[5];
varying vec2 at;
varying float foam;
void vertex(){
	at=vec2(UV.x*wide,UV.y);
	float edge=1.-pow(abs(UV.x),4.);
	float tall=height*edge*(.86+.1*sin(at.x*1.9+TIME*9.)+.07*sin(at.x*4.3-TIME*13.));
	float slot=clamp((UV.x*.5+.5)*4.,0.,3.999);
	int i=int(slot);
	float ground=mix(lift[i],lift[i+1],fract(slot));
	VERTEX=vec3(at.x,ground+VERTEX.y*tall-.25,VERTEX.z*tall*.8+abs(UV.x)*abs(UV.x)*wide*.35);
	NORMAL=normalize(vec3(UV.x*.5,NORMAL.y,NORMAL.z));
	foam=smoothstep(.55,.95,VERTEX.y/max(height,.01)-ground/max(height,.01));
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float streak=sin(at.x*5.+sin(at.y*7.+TIME*4.)*1.4)*.5+.5;
	float bubble=sin(at.x*11.+TIME*6.)*sin(at.y*27.-TIME*19.);
	float froth=smoothstep(.45,.6,foam+bubble*.2);
	vec3 deep=tint.rgb*vec3(.8,.5,.4);
	ALBEDO=mix(mix(deep,tint.rgb,clamp(at.y*.8+streak*.35,0.,1.)),vec3(1.,.98,.9),froth);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.5);
	EMISSION=tint.rgb*(.22+.55*rim)+vec3(.25)*froth;
	ROUGHNESS=mix(.08,.5,froth);
	SPECULAR=.7;
}
