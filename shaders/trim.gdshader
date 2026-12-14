shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/crush.gdshaderinc"
uniform vec4 tint : source_color;
uniform float metal;
uniform float rough;
uniform vec4 glow : source_color=vec4(0.);
void vertex(){
	crush(VERTEX,NORMAL);
}
void fragment(){
	ALBEDO=tint.rgb;
	METALLIC=metal;
	ROUGHNESS=rough;
	EMISSION=glow.rgb;
}
