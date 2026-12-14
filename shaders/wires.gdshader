shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform vec3 focus;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 dir=normalize(vec3(.586,.559,.586));
	vec3 r=world-focus;
	float d=length(r-dir*dot(dir,r));
	ALBEDO=vec3(.019,.022,.021);
	ROUGHNESS=.88;
	ALPHA=.095+.72*smoothstep(1.7,4.6,d);
}
