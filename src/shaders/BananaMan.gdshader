shader_type spatial;
render_mode specular_disabled;
uniform sampler2D original : source_color, filter_nearest;
uniform float peel = 0.0;
uniform float blink = 0.0;
uniform float impact = 0.0;
uniform float shield = 0.0;
uniform vec4 team : source_color;
uniform int holes=0;
uniform vec3 marks[4];
varying vec3 coord;
varying float face;
varying float core;
varying vec3 world_n;
void vertex() {
	coord = VERTEX;
	face = COLOR.r;
	float y = VERTEX.y;
	float edge = 1.93 - 1.93*peel;
	core = smoothstep(edge-.015,edge+.018,y);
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
	world_n = MODEL_NORMAL_MATRIX*NORMAL;
}
float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1013,.1031,.0973));
	q += dot(q,q.yzx+32.41);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	vec3 paint = texture(original,UV).rgb;
	if (face < .5) {
		vec2 tex = vec2(atan(coord.z+.193-.603*pow(abs(coord.y-.93),2.),coord.x)*.261, coord.y)*vec2(7.4,8.7);
		float dirt = hash(floor(tex));
		vec2 center = fract(tex)-.5;
		float bruise = (1.-smoothstep(.12,.28,length(center*vec2(1.5,.86))))*step(.866,dirt);
		float specs = step(.981,hash(floor(tex*5.8)));
		paint *= vec3(1.08,.94,.71)*(1.-.29*smoothstep(1.42,1.85,coord.y));
		paint = mix(paint,vec3(.246,.119,.024),max(bruise*.76,specs*.58));
		vec3 flesh = mix(vec3(.92,.731,.434),vec3(1.,.963,.72),.5+.5*sin(coord.x*56.+coord.z*21.));
		paint = mix(paint,flesh,core);
		float wound=1.;
		for(int i=0; i<holes; i++){
			wound=min(wound,length(coord-marks[i]));
		}
		if(wound<.064) discard;
		paint=mix(vec3(.196,.072,.015),paint,smoothstep(.076,.09,wound));
		if(wound>.088 && wound<.103) paint=vec3(.96,.55,.057);
		float edge = 1.-clamp(dot(VIEW,NORMAL),0.,1.);
		paint *= 1.-.68*smoothstep(.74,.98,edge);
	}
	float key = dot(normalize(world_n),normalize(vec3(.61,.49,.58)));
	float light = .55+.31*step(-.16,key)+.17*step(.46,key);
	ALBEDO = paint*.66;
	EMISSION = paint*light*.41+vec3(.64,.29,.12)*impact+team.rgb*shield*.47;
}
