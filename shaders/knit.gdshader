shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	// Knit is measured around the cap, with a folded brim above the brow.
	float phi=atan(local.x,(local.z+.006)/1.263);
	float h=local.y-.015-.247*(local.z+.006);
	float cuff=1.-smoothstep(.107,.114,h);
	float rib=.5+.5*cos(phi*36.);
	float thread=.5+.5*cos(1500.*h+3.*sin(phi*72.));
	float edge=1.-smoothstep(.0,.004,abs(h-.111));
	vec3 wool=mix(vec3(.103,.030,.017),vec3(.236,.079,.036),.35+.44*rib+.14*thread);
	ALBEDO=wool*(.82+.13*cuff-.51*edge);
	float label=max(abs(phi-.63)*.098-.019,abs(h-.085)-.014);
	if(label<.0){
		float seam=smoothstep(-.003,-.002,label);
		ALBEDO=mix(vec3(.32,.174,.071),vec3(.08,.034,.016),seam);
	}
	ROUGHNESS=.96;
	SPECULAR=.16;
	RIM=.18;
	RIM_TINT=.72;
}
