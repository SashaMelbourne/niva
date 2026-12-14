shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	float phi=atan(local.x,(local.z-.0015)/1.16);
	float h=UV.x;
	float cuff=1.-smoothstep(.173,.176,h);
	float rib=.5+.5*cos(phi*48.);
	float thread=.5+.5*cos(1760.*h+3.*sin(phi*96.));
	float edge=1.-smoothstep(.0,.003,abs(h-.175));
	vec3 wool=mix(vec3(.061,.015,.008),vec3(.195,.058,.022),.42+.32*rib+.14*thread);
	ALBEDO=wool*(.91+.1*cuff-.51*edge);
	ROUGHNESS=.96;
	SPECULAR=.16;
	RIM=.18;
	RIM_TINT=.72;
}
