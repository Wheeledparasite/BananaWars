shader_type spatial;
render_mode unshaded;
varying vec2 xz;
void vertex() {
	xz = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	vec2 p = xz + sin(xz.yx*1.41 + TIME*.834)*.226;
	float swell = sin(p.y*4.18+TIME*.82) + sin((p.x+p.y)*1.6-TIME*.37) + sin(p.x*2.97+TIME*.31);
	vec3 water = mix(vec3(.052,.376,.569),vec3(.078,.758,.779),.5+.5*sin(p.x*.145+p.y*.234));
	float foam = smoothstep(2.3,2.58,swell);
	ALBEDO = mix(water,vec3(.738,.991,.923),foam);
}
