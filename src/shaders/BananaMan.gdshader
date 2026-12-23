shader_type spatial;
uniform sampler2D original : source_color, filter_linear_mipmap;
uniform float peel = 0.0;
uniform float blink = 0.0;
uniform bool hatted = false;
uniform float impact = 0.0;
uniform float shield = 0.0;
uniform float charge = 0.0;
uniform vec3 spark : source_color = vec3(.35,.75,1.);
uniform vec4 team : source_color;
uniform int holes=0;
uniform vec3 marks[4];
varying vec3 coord;
varying float face;
varying float core;
void vertex() {
	coord = VERTEX;
	face = COLOR.r;
	float y = VERTEX.y;
	float edge = 1.93 - 1.93*peel;
	core = smoothstep(edge-.015,edge+.018,y);
	// Tuck the stem under a hat.
	if(hatted && y>1.69) VERTEX = mix(VERTEX,vec3(0.,1.69,.07),smoothstep(1.69,1.74,y));
	if (face > .5) {
		// Keep the source brow and eyeball geometry, with just a blink squash.
		vec3 pivot = vec3(.103*sign(VERTEX.x),.966,.012);
		VERTEX = pivot+(VERTEX-pivot)*vec3(1.17,1.2-.95*blink,1.14);
		VERTEX.z += .027;
	} else {
		float mid = -.194+.603*pow(abs(VERTEX.y-.93),2.);
		VERTEX.z = mix(VERTEX.z,mid,core*.085);
		VERTEX.x *= 1.-core*.088;
		VERTEX.y -= max(0.,VERTEX.y-1.659)*core*.68;
	}
}
vec2 hash2(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1013,.1031,.0973));
	q += dot(q,q.yzx+32.41);
	return fract((q.xx+q.yz)*q.zy);
}
void fragment() {
	vec3 paint = texture(original,UV).rgb;
	float rough = .5;
	vec3 lit = vec3(0.);
	if (face < .5) {
		// Ripe freckles, anti-aliased and placed on the unwrapped skin.
		vec2 tex = vec2(atan(coord.z+.193-.603*pow(abs(coord.y-.93),2.),coord.x)*.261, coord.y)*vec2(9.,10.);
		vec2 cell = floor(tex);
		vec2 r = hash2(cell);
		vec2 off = (fract(tex)-.5-(r-.5)*.5)*vec2(1.7,.95);
		float w = fwidth(length(off));
		float size = mix(.05,.2,fract(r.x*7.3))*step(.62,r.y);
		float freckle = 1.-smoothstep(size-w,size+w,length(off));
		paint *= vec3(1.12,1.,.62);
		paint *= 1.-.2*smoothstep(1.42,1.85,coord.y);
		paint = mix(paint,vec3(.27,.12,.02),freckle*.82*step(.001,size));
		float fibre = .5+.5*sin(coord.x*56.+coord.z*21.);
		vec3 flesh = mix(vec3(.93,.76,.46),vec3(1.,.95,.74),fibre);
		paint = mix(paint,flesh,core);
		rough = mix(.36,.55,core);
		float wound=1.;
		for(int i=0; i<holes; i++) wound=min(wound,length(coord-marks[i]));
		if(wound<.064) discard;
		paint=mix(vec3(.3,.11,.02),paint,smoothstep(.074,.092,wound));
		lit = paint*.09;
	} else {
		rough = .12;
		lit = paint*.12;
	}
	float rim = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.6);
	ALBEDO = paint;
	ROUGHNESS = rough;
	SPECULAR = .5;
	BACKLIGHT = paint*.18*step(face,.5);
	EMISSION = lit+paint*rim*.35+vec3(1.,.32,.12)*impact+team.rgb*shield*(.3+rim*1.6)+spark*charge*(.12+rim*2.4+1.6*smoothstep(.93,1.,sin(coord.y*23.+sin(coord.x*31.+TIME*17.)*2.-TIME*21.)));
}
