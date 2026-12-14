shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/soil.gdshaderinc"
uniform vec3 underlying : source_color;
uniform float metal;
uniform float original_roughness;
instance uniform vec3 soil_state=vec3(0.);
varying vec3 pos;
void vertex(){pos=VERTEX/vec3(.81,.913,.913);}
void fragment(){
	float grit=soil_noise(pos*148.);
	float lumps=soil_noise(pos*31.);
	float broad=soil_noise(pos*10.4);
	float radius=length(pos.yz);
	float shoulder=smoothstep(.15,.32,radius);
	float splash=mix(max(soil_state.x*.83,soil_state.z),soil_state.x,smoothstep(.213,.32,radius))*(.67+.55*shoulder);
	float contact=smoothstep(.288,.331,radius);
	float layer=smoothstep(.78,.964,splash+.28*broad+.34*lumps+.18*grit);
	float wet=soil_state.y;
	float shine=max(layer*wet,wet*contact);
	ALBEDO=mix(underlying*(1.-.33*wet),mud_color(wet,grit,broad),layer);
	METALLIC=metal*(1.-layer);
	ROUGHNESS=mix(mix(original_roughness,.87,layer),.27+.11*grit,shine);
	SPECULAR=.43+.19*shine;
	CLEARCOAT=shine*.64;
	CLEARCOAT_ROUGHNESS=.14+.1*lumps;
	NORMAL=normalize(NORMAL+vec3(grit-.5,lumps-.5,0.)*(.018+layer*.34));
}
