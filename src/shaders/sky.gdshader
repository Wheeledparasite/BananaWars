shader_type sky;
float hash(vec2 pos){
	vec3 p=fract(pos.xyx*.1031);
	p+=dot(p,p.yzx+33.3);
	return fract((p.x+p.y)*p.z);
}
float noise2d(vec2 uv){
	vec2 p=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(p),hash(p+vec2(1,0)),f.x),mix(hash(p+vec2(0,1)),hash(p+1.),f.x),f.y);
}
void sky(){
	vec3 d = EYEDIR;
	float h=max(0.,d.y);
	vec3 c=mix(vec3(1.,.747,.50),vec3(.922,.452,.276),smoothstep(.0,.269,h));
	c=mix(c,vec3(.234,.187,.331),smoothstep(.134,.516,h));
	vec2 p=d.xz*2.45/(h+.104);
	float clouds=noise2d(p)*.59+noise2d(2.5*p)*.31+noise2d(8.*p)*.1;
	float edge=smoothstep(.017,.118,h);
	c=mix(c,vec3(.52,.327,.322),smoothstep(.48,.486,clouds)*.37*edge);
	c=mix(c,vec3(.282,.219,.28),smoothstep(.554,.567,clouds)*.66*edge);
	c=mix(c,vec3(.197,.176,.252),smoothstep(.67,.686,clouds)*.49*edge);
	float sun=max(dot(d,normalize(vec3(.173,.26,-.958))),0.);
	c+=vec3(.34,.29,.053)*pow(sun,16.)+vec3(.9,.76,.62)*smoothstep(.994,.9947,sun);
	COLOR=c;
}
