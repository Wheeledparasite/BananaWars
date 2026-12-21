shader_type spatial;
render_mode specular_disabled;
uniform vec4 base : source_color;
uniform bool wood;
varying vec3 local;
float hash(vec2 uv){
	vec3 p=fract(uv.xyx*.1031);
	p+=dot(p,p.yzx+33.3);
	return fract((p.x+p.y)*p.z);
}
void vertex(){local=VERTEX;}
void fragment(){
	vec2 uv=floor((UV+.0123)*vec2(128.,64.));
	float gap=hash(uv);
	float scab=hash(floor(uv*.258));
	float chip=step(.83,mix(scab,gap,.312));
	float streak=hash(vec2(uv.x,floor(uv.y*.063)));
	float k=.86+.127*gap+.19*streak;
	if (wood){
		k*=.806+.27*hash(vec2(floor(uv.x*.07),uv.y));
	}
	vec3 col=base.rgb*k;
	col=mix(col,vec3(.24,.156,.103),chip*.54);
	col*=.74+.26*smoothstep(-.52,-.24,local.y);
	ALBEDO=col;
}
