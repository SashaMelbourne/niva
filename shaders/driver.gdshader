shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 jumper=vec3(2.06,2.38,1.67);
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
void fragment(){
	vec3 p=texture(colour,UV).rgb;
	vec3 grain=texture(normal_map,UV).rgb;
	// Separate the charcoal sweatshirt from the blue denim and exposed skin.
	float grey=1.-smoothstep(.007,.032,max(p.r,p.b)-min(p.r,p.b));
	float cloth=grey*smoothstep(.011,.026,p.r)*(1.-smoothstep(.12,.21,p.r));
	float shoes=smoothstep(.29,.64,p.g);
	p=mix(p,p*jumper,cloth);
	p=mix(p,p*vec3(.39,.326,.255),shoes);
	ALBEDO=p*1.13;
	NORMAL_MAP=grain;
	NORMAL_MAP_DEPTH=.79;
	ROUGHNESS=.88;
	SPECULAR=.21;
}
