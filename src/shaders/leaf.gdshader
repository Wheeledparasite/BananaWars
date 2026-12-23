shader_type spatial;
render_mode cull_disabled;
// Two-sided foliage with a slow breeze and light passing through the blade.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
vec3 to_linear(vec3 c){ return mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(.04045,c)); }
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=sin(TIME*1.3+world.x*.31+world.z*.23)*.09+sin(TIME*2.7+world.z*.9)*.03;
	VERTEX.xz+=sway*smoothstep(0.,1.,UV.y);
}
void fragment(){
	vec3 base=to_linear(COLOR.rgb);
	base*=.72+.6*texture(noise,world.xz*.11).r;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=base;
	BACKLIGHT=base*.55;
	ROUGHNESS=.62;
	SPECULAR=.3;
}
