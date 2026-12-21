shader_type canvas_item;
render_mode unshaded;
// Key the flat grey in the original pixel drawings at display time.
void fragment(){
	vec4 art=texture(TEXTURE,UV);
	float sat=max(art.r,max(art.g,art.b))-min(art.r,min(art.g,art.b));
	float a=step(.13,sat)+1.-step(.22,art.r);
	COLOR=vec4(mix(vec3(.35,.24,.063),vec3(1.,.904,.572),art.r),min(a,1.)*art.a);
}
