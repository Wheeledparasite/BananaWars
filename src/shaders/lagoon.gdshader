shader_type spatial;
render_mode specular_schlick_ggx;
// Stylised water. Two scrolling noise layers bend the normal and draw caustics.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(.02,.33,.56);
uniform vec3 shallow : source_color = vec3(.1,.78,.8);
uniform float flow = 0.;
uniform float glow = 0.;
uniform vec2 grain = vec2(.09);
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 p=mix(world.xz*.024,UV*grain,step(.001,abs(flow)));
	vec2 drift=vec2(0.,TIME*flow);
	float a=texture(noise,p*1.7+drift+TIME*vec2(.011,.007)).r;
	float b=texture(noise,p*2.9+drift*1.3-TIME*vec2(.008,.013)).r;
	float ripple=abs(a-b);
	float line=1.-smoothstep(.006,.042,ripple);
	float far=smoothstep(30.,120.,length(VERTEX));
	vec3 water=mix(deep,shallow,smoothstep(.35,.7,a*.6+b*.4));
	ALBEDO=mix(water,vec3(.86,1.,.97),line*.6*(1.-far*.75));
	vec2 slope=vec2(dFdx(a+b),dFdy(a+b))*2.2*(1.-far);
	NORMAL=normalize(NORMAL+vec3(slope,0.));
	ROUGHNESS=.09+.2*far;
	SPECULAR=.62;
	EMISSION=ALBEDO*(.1+glow);
}
