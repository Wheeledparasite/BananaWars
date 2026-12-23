shader_type spatial;
// Packed beach sand with raked ripples and damp patches.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 light_sand : source_color = vec3(.96,.86,.68);
uniform vec3 dark_sand : source_color = vec3(.84,.68,.5);
uniform float flood = 0.;
uniform vec3 juice : source_color = vec3(1.,.72,.08);
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 p=world.xz;
	float broad=texture(noise,p*.013).r;
	float mid=texture(noise,p*.07).r;
	float grit=texture(noise,p*.9).r;
	float rake=sin((p.y*.8+p.x*.35+mid*3.+broad*9.)*5.);
	vec3 sand=mix(dark_sand,light_sand,smoothstep(.3,.68,broad*.55+mid*.45));
	float near=1.-smoothstep(12.,45.,length(VERTEX));
	sand*=1.+(.035*rake+.16*(grit-.5))*near;
	float wet=smoothstep(.62,.7,broad+(mid-.5)*.12+flood);
	ALBEDO=mix(sand,mix(sand*.55,juice,step(.05,flood)),wet*mix(.55,1.,step(.05,flood)));
	ROUGHNESS=mix(.9,.12,wet);
	SPECULAR=mix(.2,.6,wet);
}
