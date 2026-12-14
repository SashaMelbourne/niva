shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

instance uniform vec2 stance;
instance uniform float motion;

void fragment(){
	vec2 p=abs(UV-.5);
	float body=1.-smoothstep(.04,.5,length(p));
	vec2 foot=(p-stance)*vec2(1.,1.94);
	float contact=1.-smoothstep(.018,.138,length(foot));
	ALBEDO=vec3(.009,.007,.004);
	ALPHA=.55*body+(.42-.35*motion)*contact;
}
