shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
#include "res://shaders/crush.gdshaderinc"
uniform bool switched_on=true;
uniform vec2 broken=vec2(0.);
varying vec3 local;
void vertex(){local=VERTEX;crush(VERTEX,NORMAL);}
void fragment(){
	vec2 xy=vec2(abs(local.x)-.556,local.y-.679)/vec2(.093,.098);
	float radius=dot(xy,xy);
	float ridges=sin(local.x*498.);
	float lens=1.-smoothstep(.76,1.,radius);
	NORMAL=normalize(NORMAL+vec3(ridges*.062,sin(local.y*275.)*.013,0.));
	ALBEDO=mix(vec3(.165,.18,.17),vec3(.48,.493,.478),lens)*(.93+.07*ridges);
	ROUGHNESS=.145;
	METALLIC=.48;
	CLEARCOAT=.98;
	CLEARCOAT_ROUGHNESS=.08;
	float hotspot=exp(-radius*3.1);
	vec3 tungsten=vec3(1.,.762,.429);
	bool shattered=(local.x<.0?broken.x:broken.y)>.5;
	if(shattered){
		ALBEDO*=.17+.28*step(.91,sin(atan(xy.y,xy.x)*9.+radius*3.));
		ROUGHNESS=.75;
	}
	EMISSION=switched_on&&!shattered?tungsten*(.38+1.12*lens+4.4*hotspot)*(.93+.075*ridges):vec3(0.);
}
