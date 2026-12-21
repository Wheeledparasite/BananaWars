shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_nearest;
uniform float lines=360.;
uniform bool grain=true;

float hash(vec2 uv) {
	vec3 q = fract(uv.xyx*vec3(.1031,.133,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float luma(vec3 c) {return dot(c,vec3(.212,.71,.078));}
void fragment(){
	vec2 px = SCREEN_PIXEL_SIZE;
	if (lines>.5) {
		px *= max(1.,1./(SCREEN_PIXEL_SIZE.y*lines));
	}
	vec2 p = floor(SCREEN_UV / px);
	vec2 at = (p+.5)*px;
	vec3 c = textureLod(frame,at,0.).rgb;
	// Darken only the shaded side of a high-contrast boundary.
	float y = luma(c);
	float rim = max(luma(textureLod(frame,at+vec2(px.x,0.),0.).rgb),luma(textureLod(frame,at-vec2(px.x,0.),0.).rgb));
	rim = max(rim,max(luma(textureLod(frame,at+vec2(0.,px.y),0.).rgb),luma(textureLod(frame,at-vec2(0.,px.y),0.).rgb)));
	c *= 1.-smoothstep(.125,.38,rim-y)*.48;
	c = mix(vec3(y),c,1.046);
	c = (c-.45)*1.145+.439;
	c = max(c,vec3(.057,.048,.042));
	c += vec3(.027,.016,.032)*(1.-y);
	vec2 edge = (SCREEN_UV-.5)*2.;
	c *= 1.-.112*dot(edge,edge);
	if (grain) {
		c += (hash(p+floor(TIME*17.))-.5)*.056;
		c -= .015*mod(p.y,2.);
	}
	if (lines>.5){
		float order = fract(dot(mod(p,4.),vec2(.5,.75))+.125*floor(mod(p.x,4.)*.5));
		c = floor(c*36.+order)/36.;
	}
	COLOR=vec4(c,1.);
}
