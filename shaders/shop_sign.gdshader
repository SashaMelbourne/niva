shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D print_map : source_color, filter_linear_mipmap_anisotropic;
#include "res://shaders/cutaway.gdshaderinc"

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	fade_obstacles(FRAGCOORD.xy);
	vec4 color=texture(print_map,UV);
	ALBEDO=color.rgb*1.52;
	ALPHA=color.a;
}
