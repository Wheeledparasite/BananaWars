shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Ballistic particles evaluated on the GPU. Each instance is written once:
//   origin = start, X = velocity, Y = (size, end size, gravity),
//   Z = (birth, life, drag). CUSTOM = (floor height, stretch, shape, glow).
uniform sampler2D soft : filter_linear_mipmap;
uniform float clock;
varying flat float shape;
varying flat float power;
varying float age;
float rnd(float n){ return fract(sin(n*91.7)*43758.5453); }
void vertex(){
	vec3 start=MODEL_MATRIX[3].xyz;
	vec3 v=MODEL_MATRIX[0].xyz;
	vec3 size=MODEL_MATRIX[1].xyz;
	vec3 time=MODEL_MATRIX[2].xyz;
	float t=clock-time.x;
	age=t/max(time.y,.001);
	shape=INSTANCE_CUSTOM.z;
	power=INSTANCE_CUSTOM.w;
	if(age<0.||age>=1.){
		POSITION=vec4(0.,0.,-10.,1.);
	} else {
		float k=max(time.z,.001);
		vec3 at=start+v*(1.-exp(-k*t))/k-vec3(0.,.5*size.z*t*t,0.);
		vec3 way=v*exp(-k*t)-vec3(0.,size.z*t,0.);
		if(at.y<INSTANCE_CUSTOM.x){
			at.y=INSTANCE_CUSTOM.x+min(.22,(INSTANCE_CUSTOM.x-at.y)*.14)*abs(sin(t*9.))*(1.-age);
			way=vec3(way.x,.0,way.z)*.3;
		}
		float s=mix(size.x,size.y,age);
		vec3 right=INV_VIEW_MATRIX[0].xyz;
		vec3 up=INV_VIEW_MATRIX[1].xyz;
		vec2 q=VERTEX.xy;
		if(INSTANCE_CUSTOM.y>0.){
			up=normalize(way+vec3(.00001,.00001,.0));
			right=normalize(cross(up,CAMERA_POSITION_WORLD-at));
			q.y*=1.+INSTANCE_CUSTOM.y;
		} else {
			float a=rnd(time.x*13.+start.x+v.z)*6.28+t*(rnd(v.x+start.z)-.5)*(shape>1.5?22.:3.);
			q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q;
			if(shape>1.5) q.x*=.25+.75*abs(cos(t*(6.+8.*rnd(v.y))));
		}
		vec3 p=at+(right*q.x+up*q.y)*s;
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
	}
}
void fragment(){
	float a;
	if(shape<.5) a=texture(soft,UV).a;
	else if(shape<1.5){ float d=length(UV-.5)*2.; a=1.-smoothstep(1.-fwidth(d)*2.,1.,d); }
	else a=1.;
	vec3 c=pow(COLOR.rgb,vec3(2.2));
	if(shape>.5&&shape<1.5) c+=.35*(1.-smoothstep(.0,.35,length(UV-vec2(.36,.34))));
	ALBEDO=c*(1.+power*3.);
	ALPHA=a*COLOR.a*(shape<.5?1.-age*age:1.-smoothstep(.8,1.,age));
}
