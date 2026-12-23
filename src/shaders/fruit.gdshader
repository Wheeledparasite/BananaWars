shader_type spatial;
render_mode cull_disabled;
// Loose banana skin. The inside of the peel is pale and slightly translucent.
uniform vec4 tint : source_color = vec4(1.0, 0.81, 0.02, 1.0);
uniform bool peel = false;
uniform float gloss = 0.27;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec3 base = tint.rgb;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (peel) {
		float edge = smoothstep(0.4,0.5,abs(UV.x-0.5));
		base *= 1.0-.1*edge-.035*(.5+.5*cos(UV.x*12.566));
		base = mix(base,vec3(.42,.5,.06),smoothstep(.93,1.,UV.y)*.6);
		if (!FRONT_FACING) base = mix(base,vec3(1.,.88,.62),.82);
	} else {
		base *= .92+.1*smoothstep(-.45,.46,local.y);
	}
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO = base;
	BACKLIGHT = base*.25;
	ROUGHNESS = .6-gloss;
	SPECULAR = .45;
	EMISSION = base*(.05+rim*.22);
}
