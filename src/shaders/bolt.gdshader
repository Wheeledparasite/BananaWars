shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// One strip of unit length bent into lightning on the GPU. UV.x runs along the
// arc, UV.y across it. COLOR.r selects a strand, so forks share the mesh.
uniform vec3 from;
uniform vec3 to;
uniform vec3 tint : source_color = vec3(.35,.75,1.);
uniform float width = .1;
uniform float jag = .5;
uniform float fade = 1.;
uniform float seed = 0.;
uniform float sag = 0.;
varying vec2 at;
varying float strand;
float rnd(float n){ return fract(sin(n*127.1)*43758.5453)*2.-1.; }
vec3 path(float t,float tick,float id){
	vec3 way=to-from;
	float len=length(way);
	vec3 f=way/max(len,.001);
	vec3 a=normalize(abs(f.y)<.95?cross(f,vec3(0.,1.,0.)):cross(f,vec3(1.,0.,0.)));
	vec3 b=cross(f,a);
	float s=seed+tick*13.7+id*31.3;
	// Three octaves of angular noise, pinned at both ends of the main strand.
	vec2 off=vec2(0.);
	float amp=1.;
	float freq=5.;
	for(int i=0;i<3;i++){
		float k=t*freq;
		float c=floor(k);
		float u=fract(k);
		off+=amp*mix(vec2(rnd(c+s),rnd(c+s+57.)),vec2(rnd(c+1.+s),rnd(c+1.+s+57.)),u);
		amp*=.5;
		freq*=2.2;
	}
	float pin=sin(t*3.14159);
	float loose=step(.5,id);
	float start=loose*(.15+.55*fract(id*.37+seed));
	float run=mix(t,start+t*.28,loose);
	pin=mix(pin,t,loose);
	float reach=jag*min(1.5,.3+len*.09);
	vec3 p=from+way*run+(a*off.x+b*off.y)*pin*reach*mix(1.,1.5,loose);
	if(loose>.5) p+=(a*sin(start*40.)+b*cos(start*40.))*reach*.0;
	p.y-=sag*sin(run*3.14159);
	return p;
}
void vertex(){
	float tick=floor(TIME*26.);
	float id=floor(COLOR.r*8.+.5);
	vec3 p=path(UV.x,tick,id);
	vec3 q=path(UV.x+.01,tick,id);
	vec3 way=normalize(q-p+vec3(.00001));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 side=normalize(cross(way,eye));
	float thin=mix(1.,.5*(1.-UV.x),step(.5,id));
	p+=side*(UV.y-.5)*width*8.*thin;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
	at=UV;
	strand=id;
}
void fragment(){
	float d=abs(at.y-.5)*2.;
	float core=smoothstep(.17,.06,d);
	float halo=pow(max(0.,1.-d),3.);
	float flick=.75+.25*rnd(floor(TIME*40.)+strand);
	ALBEDO=(vec3(1.,1.,1.)*core*3.4+tint*halo*1.7)*flick*fade;
	ALPHA=clamp((core+halo)*fade,0.,1.);
}
