shader_type canvas_item;
render_mode unshaded;
uniform vec2 extent;
void fragment(){
	vec2 uv=(UV-.5)*extent+.5;
	vec2 outside=max(abs(uv-.5)-.5,vec2(0.));
	float d=max(outside.x,outside.y);
	vec2 mirror=1.-abs(1.-abs(uv));
	vec3 col=texture(TEXTURE,mirror).rgb;
	if(d>0.0){
		float r=min(d,.03);
		col=(col+texture(TEXTURE,mirror+vec2(r,r)).rgb+texture(TEXTURE,mirror-vec2(r,r)).rgb+texture(TEXTURE,mirror+vec2(-r,r)).rgb+texture(TEXTURE,mirror+vec2(r,-r)).rgb)*.2;
		col=mix(col,vec3(.045,.023,.16),.93*smoothstep(0.,.095,d));
	}
	COLOR=vec4(col*(1.-.51*smoothstep(.80,1.,UV.y)),COLOR.a);
}
