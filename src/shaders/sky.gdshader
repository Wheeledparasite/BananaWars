shader_type sky;
// Painted gradient with soft lit clouds. Each arena supplies its own palette.
uniform vec3 zenith : source_color = vec3(.16,.42,.86);
uniform vec3 middle : source_color = vec3(.47,.76,.97);
uniform vec3 horizon : source_color = vec3(1.,.9,.8);
uniform vec3 below : source_color = vec3(.62,.8,.92);
uniform vec3 cloud_lit : source_color = vec3(1.,.98,.95);
uniform vec3 cloud_dim : source_color = vec3(.7,.76,.93);
uniform vec3 sun_tint : source_color = vec3(1.,.93,.75);
uniform vec3 sun_way = vec3(.4,.5,-.7);
uniform float cover = .5;
uniform float stars = 0.;
uniform float aurora = 0.;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

float puff(vec2 p){
	return texture(noise,p).r*.62+texture(noise,p*2.3+.31).r*.27+texture(noise,p*6.1+.17).r*.11;
}
void sky(){
	vec3 d=EYEDIR;
	float h=d.y;
	vec3 c=mix(horizon,middle,smoothstep(.0,.2,h));
	c=mix(c,zenith,smoothstep(.12,.8,h));
	c=mix(c,mix(horizon,below,.75),smoothstep(0.,-.22,h));
	float sun=max(dot(d,normalize(sun_way)),0.);
	c+=sun_tint*(.24*pow(sun,7.)+.5*pow(sun,60.));
	if(h>.005){
		vec2 p=d.xz/(h+.17)*.085;
		float n=puff(p);
		float lit=puff(p+normalize(sun_way.xz)*.022);
		float mask=smoothstep(1.-cover,1.-cover+.17,n)*smoothstep(.015,.17,h);
		vec3 shade=mix(cloud_dim,cloud_lit,clamp((n-lit)*5.+.62,0.,1.));
		shade+=sun_tint*pow(sun,12.)*.3;
		c=mix(c,shade,mask*.9);
		if(stars>0.){
			vec2 q=d.xz/(h+.45)*46.;
			vec2 cell=floor(q);
			float r=fract(sin(dot(cell,vec2(127.1,311.7)))*43758.5453);
			vec2 spot=fract(q)-.5-(vec2(fract(r*17.),fract(r*91.))-.5)*.7;
			c+=vec3(1.,.95,.88)*step(.9,r)*smoothstep(.09,.0,length(spot))*stars*(1.-mask)*smoothstep(.1,.5,h);
		}
		if(aurora>0.){
			float band=texture(noise,vec2(p.x*1.4,p.y*.23)).r;
			float veil=smoothstep(.47,.6,band)*smoothstep(.75,.6,band)*smoothstep(.12,.4,h)*smoothstep(.95,.5,h);
			c+=mix(vec3(.1,.9,.7),vec3(.65,.25,.95),smoothstep(.2,.7,h))*veil*aurora;
		}
	}
	if(!AT_CUBEMAP_PASS) c+=sun_tint*smoothstep(.9975,.9985,sun)*2.2;
	COLOR=c;
}
