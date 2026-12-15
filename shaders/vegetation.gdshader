shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/traces.gdshaderinc"
#include "res://shaders/cutaway.gdshaderinc"
uniform sampler2D concrete_tex : source_color,filter_linear_mipmap,repeat_enable;
uniform vec4 mowing_rect;
uniform float snow_cover=0.;
uniform float summer=0.;
uniform float mown_x = -500.;
void vertex(){
	kind=INSTANCE_CUSTOM.x;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(kind==9.){
		vec2 root=(MODEL_MATRIX*vec4(UV.x,0.,UV.y,1.)).xz;
		float pressed=track_at(root).a;
		if(root.x>mowing_rect.x && root.y>mowing_rect.y && root.x<min(mowing_rect.z,mown_x) && root.y<mowing_rect.w){
			VERTEX.y*=.09;
		}
		VERTEX.xz+=(VERTEX.xz-UV)*pressed*.78;
		VERTEX.y-=max(VERTEX.y,0.)*pressed*.93;
	}
	float gust=.04*sin(TIME*1.6+world.x*.54+world.z*.19)+.032*sin(TIME*2.35+world.z*.45);
	VERTEX.x+=gust*clamp(VERTEX.y,0.,.5);
}
void fragment(){
	fade_obstacles(FRAGCOORD.xy);
	vec3 tint=COLOR.rgb;
	vec3 surf=tint;
	float grain=texture(concrete_tex,world.xz*.19+world.y*.31).r;
	if(kind==8.){
		float blot=hash(floor(world.xz*4.1+floor(world.y*11.)));
		vec3 bark=mix(vec3(.069,.055,.041),tint,smoothstep(.017,.095,UV.x));
		surf=bark*mix(.17,1.09,smoothstep(.13,.25,blot))*(.82+.37*grain);
	}else{
		surf*=1.28+grain*.68;
		BACKLIGHT=surf*.31;
	}
	ALBEDO=mix(surf*mix(vec3(1.),vec3(.69,1.31,.72),summer*step(8.5,kind)),vec3(.51,.61,.7),snow_cover*.73);
	ROUGHNESS=.79;
	SPECULAR=.26;
}
