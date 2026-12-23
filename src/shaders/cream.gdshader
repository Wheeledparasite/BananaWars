shader_type spatial;
// Terrain. Colour comes from the vertices. A distance field marks the syrup,
// so its edge stays crisp and its flow lines hug every bend.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D runs : repeat_disable, filter_linear;
uniform vec4 span = vec4(-98.,-66.,197.,133.);
uniform vec3 syrup : source_color = vec3(.42,.13,.03);
uniform vec3 syrup_lit : source_color = vec3(.93,.47,.07);
uniform float ridge = 1.;
uniform float flood = 0.;
varying vec3 world;
varying vec3 up;
vec3 to_linear(vec3 c){ return mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(.04045,c)); }
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up=NORMAL;
}
void fragment(){
	vec3 base=to_linear(COLOR.rgb);
	vec2 p=world.xz;
	float away=length(VERTEX);
	float n=texture(noise,p*.035).r;
	float fine=texture(noise,p*.14+n*.2).r;
	// Scoop marks: soft furrows that follow the height of the hill.
	float furrow=texture(noise,vec2(world.y*.33+n*.7,(p.x+p.y)*.012)).r;
	base*=.84+.24*n+.16*furrow*ridge;
	base*=mix(vec3(.9,.86,.97),vec3(1.),smoothstep(.72,.98,up.y));
	vec2 field=texture(runs,(p-span.xy+.5)/span.zw).rg;
	float d=field.r+(fine-.5)*.09-flood*3.;
	float glass=field.g*(1.-step(d,1.));
	float w=fwidth(d)+.01;
	float wet=1.-smoothstep(1.-w,1.+w,d);
	float lip=(1.-smoothstep(1.,1.2,d))*(1.-wet);
	// Long streaks: noise stretched along the run, sliding downhill.
	float along=texture(noise,vec2(d*.42,(p.x*.013+p.y*.011)+world.y*.03+TIME*.02)).r;
	float swirl=texture(noise,vec2(p.x*.021+world.y*.02,p.y*.021+TIME*.012)).r;
	float body=smoothstep(.3,.75,along*.6+swirl*.4);
	vec3 glaze=mix(syrup,syrup_lit,body*.8);
	glaze=mix(glaze,syrup_lit*1.15,smoothstep(.72,.97,d)*.7);
	vec3 pane=base*vec3(.72,.86,1.12);
	ALBEDO=mix(mix(base*(1.-lip*.32),pane,glass),glaze,wet);
	float shine=max(wet,glass);
	ROUGHNESS=mix(.5+.15*fine,.06,shine);
	SPECULAR=mix(.35,.7,shine);
	float bump=(fine+furrow*.8*ridge)*(1.-shine)*.5+(body*.12+smoothstep(.55,1.,d)*-.5)*wet;
	NORMAL=normalize(NORMAL-vec3(dFdx(bump),dFdy(bump),0.)*2.*(1.-smoothstep(20.,70.,away)));
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.5);
	EMISSION=glaze*wet*.1+ALBEDO*rim*.1;
}
