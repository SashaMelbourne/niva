shader_type spatial;
render_mode cull_disabled,depth_draw_never,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/crush.gdshaderinc"
uniform vec4 fracture=vec4(0.);
varying vec3 pane;
void vertex(){pane=VERTEX;crush(VERTEX,NORMAL);}
void fragment(){
	vec2 uv=vec2(pane.x+pane.z,pane.y);
	float drip=sin(uv.x*240.+sin(pane.y*11.))*sin(uv.x*94.);
	float dirt=clamp(.17+drip*.045+.39*(1.-smoothstep(1.05,1.235,pane.y)),0.,1.);
	float fresnel=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	// Tinted reflection lobe, with more transmission along the window normal.
	vec3 tint=mix(vec3(.235,.292,.321),vec3(.162,.143,.106),dirt);
	ALBEDO=tint;
	SPECULAR=.91;
	METALLIC=.83;
	ROUGHNESS=.042+.112*dirt;
	CLEARCOAT=.66;
	CLEARCOAT_ROUGHNESS=.075;
	float front=1.-smoothstep(.41,.6,pane.z);
	ALPHA=mix(.56,.306,front)+.15*dirt+.26*fresnel;
	if(fracture.w>.001){
		vec3 delta=pane-fracture.xyz;
		vec2 q=vec2(abs(fracture.x)>.68?delta.z:delta.x,delta.y);
		float d=length(delta);
		float theta=atan(q.y,q.x);
		float bend=.057*sin(d*74.+sin(theta*8.))+.043*sin(d*148.);
		float spokes=abs(sin(theta*6.+bend+sin(theta*5.)*1.35));
		float rings=abs(sin(d*43.+sin(theta*8.)*.61+bend));
		float crack=max(1.-smoothstep(.018,.13,spokes),.61*(1.-smoothstep(.0,.109,rings)));
		crack*=1.-smoothstep(.08,fracture.w,d);
		ALBEDO=mix(ALBEDO,vec3(.62,.67,.71),crack);
		ROUGHNESS+=crack*.49;
		ALPHA=min(1.,ALPHA+crack);
	}
}
