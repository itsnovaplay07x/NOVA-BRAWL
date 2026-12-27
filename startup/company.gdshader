shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec3 p=texture(TEXTURE,UV).rgb;
	float coverage=1.0-smoothstep(0.04,0.98,p.r);
	float accent=smoothstep(0.32,0.75,p.g-p.r);
	COLOR=vec4(mix(vec3(1.),vec3(.01,.89,.83),accent),COLOR.a*coverage*step(UV.y,.843));
}
