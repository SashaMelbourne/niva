shader_type spatial;
render_mode cull_disabled, diffuse_burley;

float grain(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	vec3 base=COLOR.rgb;
	float brass=smoothstep(.35,.47,base.r);
	float d=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
	float fading=1.-smoothstep(.0,.175,d);
	float noise=grain(floor(UV*113.));
	float fibers=(noise-.5)*(1.-smoothstep(.007,.03,length(fwidth(UV))));
	float seam=(1.-smoothstep(.005,.014,abs(d-.086)))*step(.32,fract((UV.x+UV.y)*32.));
	ALBEDO=base*(.87+.34*fibers+.34*fading+.51*seam);
	ROUGHNESS=mix(.79+.12*fibers,.38,brass);
	METALLIC=brass*.72;
}
