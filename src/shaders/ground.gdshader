shader_type spatial;
render_mode specular_disabled;
uniform bool timber = false;
uniform vec4 wood_color : source_color;

varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
float grid_hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1013,.1031,.0973));
	q += dot(q, q.yzx + 32.41);
	return fract((q.x + q.y) * q.z);
}
float value_noise(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	f = f*f*(3.0-2.0*f);
	return mix(mix(grid_hash(cell),grid_hash(cell+vec2(1.,0.)),f.x),
		mix(grid_hash(cell+vec2(0.,1.)),grid_hash(cell+vec2(1.)),f.x),f.y);
}
void fragment() {
	vec2 p = world.xz;
	if (timber) {
		float grain = value_noise(p*vec2(1.2,5.3));
		float stripes = value_noise(p*vec2(1.6,41.0)+grain*2.73);
		float boards = abs(fract(p.y/.84+.5)-.5);
		float seam = smoothstep(.456,.49,boards);
		float line = fract(p.x/5.4 + floor(p.y/.84+.5)*.429);
		ALBEDO = wood_color.rgb * (.62+.13*grain+.16*stripes-.26*seam-.26*step(.994,line));
	} else {
		float n = value_noise(p*.71);
		float dune = value_noise(p*.23+3.0);
		float ripple = abs(fract((p.y*.8 + p.x*.38 + n*.42 + dune*2.)*3.34)-.5);
		float grit = (grid_hash(floor(p*33.))-.5)*(1.-smoothstep(6.,19.,length(VERTEX)));
		vec3 sand = mix(vec3(.497,.36,.247), vec3(.856,.707,.496),dune*.54+n*.46);
		float wash = smoothstep(.36,.47,ripple)*smoothstep(.31,.75,n);
		float fade = max(smoothstep(14.4,18.,abs(p.x)),smoothstep(12.,15.,abs(p.y)));
		sand *= .96 + grit*.23 + wash*.056 + .088*(value_noise(p*9.1)-.5) - .15*fade;
		ALBEDO = sand;
	}
}
