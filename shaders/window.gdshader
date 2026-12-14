shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never;
#include "res://shaders/curtains.gdshaderinc"
uniform vec3 fabric : source_color;
void fragment(){
	vec4 cloth=curtains(UV,fabric,1.08);
	float direct=smoothstep(.08,.27,abs(UV.x-.5));
	float ambient=.07+.03*pow(1.-abs(dot(NORMAL,VIEW)),2.);
	float density=cloth.a*mix(.49,1.,direct);
	ALBEDO=mix(vec3(.71,.48,.28),cloth.rgb*vec3(1.09,.79,.53),density/(ambient+density));
	ALPHA=min(1.,ambient+density);
}
