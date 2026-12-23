shader_type canvas_item;
render_mode unshaded;
// Final grade: speed lines, a flash for big magic and an optional retro filter.
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float lines=0.;
uniform bool grain=false;
uniform float rush=0.;
uniform float flash=0.;
uniform vec3 flash_tint : source_color = vec3(.7,.9,1.);
uniform float grey=0.;
float hash(vec2 uv) {
	vec3 q = fract(uv.xyx*vec3(.1031,.133,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 q=(uv-.5)*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	if(lines>.5){
		vec2 px=SCREEN_PIXEL_SIZE*max(1.,1./(SCREEN_PIXEL_SIZE.y*lines));
		uv=(floor(uv/px)+.5)*px;
	}
	vec3 c=textureLod(frame,uv,0.).rgb;
	float r=length(q);
	if(rush>.01){
		// Split the colour slightly at the edge and streak it towards the centre.
		vec2 pull=q*rush*.014*smoothstep(.25,.9,r);
		pull.x*=SCREEN_PIXEL_SIZE.x/SCREEN_PIXEL_SIZE.y;
		c.r=textureLod(frame,uv+pull,0.).r;
		c.b=textureLod(frame,uv-pull,0.).b;
		float angle=atan(q.y,q.x)*22.;
		float ray=hash(vec2(floor(angle),floor(TIME*22.)));
		float gap=abs(fract(angle)-.5)*2.;
		float streak=step(.8,ray)*smoothstep(.9,.0,gap)*smoothstep(.52+.3*hash(vec2(ray,3.)),1.05,r+.12*rush);
		c=mix(c,vec3(1.),streak*rush*.55);
	}
	c=mix(c,vec3(dot(c,vec3(.25,.65,.1)))*vec3(.82,.9,1.06),grey);
	c*=1.-.1*smoothstep(.45,1.05,r);
	c=mix(c,flash_tint,flash);
	if(grain) c+=(hash(uv*911.+floor(TIME*17.))-.5)*.04;
	if(lines>.5) c=floor(c*30.+hash(floor(uv/SCREEN_PIXEL_SIZE)))/30.;
	COLOR=vec4(c,1.);
}
