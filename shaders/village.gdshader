shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/traces.gdshaderinc"
uniform sampler2D planks : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D timber_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D iron : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D iron_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D concrete_tex : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D bark_tex : source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 focus;
varying vec3 world;
varying vec2 tile;
varying flat float kind;
float hash(vec2 p){
	vec3 v=fract(p.xyx*vec3(.103,.116,.143));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.z)*v.y);
}
void vertex() {
	kind=INSTANCE_CUSTOM.x;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec2 dims=abs(NORMAL.y)>.8?span.xz:(abs(NORMAL.z)>.8?span.xy:span.zy);
	tile=UV*dims/2.5;
	if(kind==9.){
		vec2 root=(MODEL_MATRIX*vec4(UV.x,0.,UV.y,1.)).xz;
		float pressed=track_at(root).a;
		VERTEX.xz+=(VERTEX.xz-UV)*pressed*.78;
		VERTEX.y-=max(VERTEX.y,0.)*pressed*.93;
	}
	if(kind==8.||kind==9.){
		float gust=.04*sin(TIME*1.6+world.x*.54+world.z*.19)+.032*sin(TIME*2.35+world.z*.45);
		VERTEX.x+=gust*clamp(VERTEX.y,0.,.5);
	}
}
void fragment(){
	vec3 dir=normalize(vec3(.586,.559,.586));
	vec3 r=world-focus;
	float d=length(r-dir*dot(dir,r));
	float fade=smoothstep(1.67,2.87,d);
	if(dot(dir,r)>1.65 && fade<1. && hash(floor(FRAGCOORD.xy))>fade)discard;
	vec3 tint=COLOR.rgb;
	vec3 surf=tint;
	float rough=.79;
	float spec=.26;
	float grain=texture(concrete_tex,world.xz*.19+world.y*.31).r;
	if(kind==1.){
		vec3 tex=texture(planks,tile).rgb;
		surf*=mix(vec3(.36),tex*4.18,.79);
		NORMAL_MAP=texture(timber_n,tile).rgb;
		NORMAL_MAP_DEPTH=.73;
	} else if(kind==2.){
		vec3 tex=texture(iron,tile*1.32).rgb;
		float rust=clamp((tex.r-tex.g)*2.7,.0,.81);
		surf=mix(tint*(.48+tex.r*2.47),tex*.78,rust);
		NORMAL_MAP=texture(iron_n,tile*1.32).rgb;
		NORMAL_MAP_DEPTH=.86;
		rough=.46+rust*.42;
		METALLIC=.28;
	} else if(kind==3.){
		surf*=texture(concrete_tex,tile).rgb*2.7;
	} else if(kind==4.){
		float blot=hash(floor(world.xz*4.+floor(world.y*13.)));
		surf*=mix(.28,1.14,smoothstep(.08,.27,blot))*(.87+.34*grain);
	} else if(kind==5.){
		EMISSION=tint*(3.25+.41*sin(37.*(world.x+world.z)))*(.74+.26*smoothstep(1.13,2.4,world.y));
		rough=.23;
	} else if(kind==6.){
		rough=.135;
		spec=.66;
		METALLIC=.43;
	} else if(kind==7.){
		surf*=.41+texture(bark_tex,tile).r*3.1;
	} else if(kind==8.){
		float blot=hash(floor(world.xz*4.1+floor(world.y*11.)));
		vec3 bark=mix(vec3(.069,.055,.041),tint,smoothstep(.017,.095,UV.x));
		surf=bark*mix(.17,1.09,smoothstep(.13,.25,blot))*(.82+.37*grain);
	} else if(kind==9.){
		surf*=1.28+grain*.68;
		BACKLIGHT=surf*.31;
	} else{
		surf*=.77+grain*.61;
	}
	ALBEDO=surf;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
