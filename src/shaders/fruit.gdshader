shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.81, 0.02, 1.0);
uniform bool peel = false;
uniform float crease = 1.0;
uniform vec3 flutter = vec3(0.0);
uniform float gloss = 0.27;
varying vec3 local;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1013,.1031,.0973));
	q += dot(q, q.yzx + 32.41);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	if (peel) {
		float loose = max(0.,UV.y-crease);
		VERTEX += flutter * loose * 1.32;
	}
	local = VERTEX;
}

void fragment() {
	vec3 base = tint.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	if (peel) {
		// UVs stay attached to the skin while its crease rolls down.
		float rib = 0.5 + 0.5*cos(UV.x * 12.566);
		float edge = smoothstep(0.43,0.5,abs(UV.x-0.5));
		vec2 p = UV * vec2(26.,67.);
		float strength = hash(floor(p));
		float flecks = smoothstep(.925,.98,strength)*(1.-smoothstep(.025,.122,length(fract(p)-.5)));
		base *= (1.0-0.115*edge-0.044*rib);
		base = mix(base,vec3(.43,.28,.066),flecks*.80);
		base = mix(base,vec3(.66,.73,.14),smoothstep(.915,1.,UV.y)*.6);
		if (!FRONT_FACING) {
			base = mix(base,vec3(1.,.86,.57),.78);
		}
	} else {
		base *= 0.9 + 0.12 * smoothstep(-.45,.46,local.y);
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.);
	ALBEDO = base * vec3(.83,.83,.87);
	EMISSION = (vec3(.15,.22,.27)+base*.11) * rim;
}

void light() {
	float n = dot(NORMAL,LIGHT);
	float key = .12 + .48*smoothstep(-.14,.06,n) + .34*smoothstep(.38,.66,n) + .16*max(n,0.);
	float shine = pow(max(0.,dot(NORMAL, normalize(VIEW+LIGHT))),42.);
	DIFFUSE_LIGHT += ALBEDO * (LIGHT_COLOR/PI) * key * ATTENUATION;
	SPECULAR_LIGHT += LIGHT_COLOR/PI * gloss * smoothstep(.25,.89,shine)*ATTENUATION;
}
