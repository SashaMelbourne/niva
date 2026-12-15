shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/traces.gdshaderinc"
uniform sampler2D yard : filter_linear,repeat_disable;
uniform sampler2D altitude : filter_linear,repeat_disable;
uniform sampler2D tracks : filter_linear_mipmap,repeat_disable;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D gravel : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D gravel_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mud : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mud_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D leaves : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D reflection : source_color,filter_linear_mipmap,repeat_disable;
uniform mat4 body_to_local;
uniform vec3 to_sun;
uniform float water_level;
uniform float pixel_scale;
uniform vec4 wake[16];
uniform bool rippling;
uniform bool walking_in_water;
uniform bool on_foot;
uniform float snow_cover=0.;
uniform float shovel_x=-500.;
uniform float rainfall=0.;
uniform vec4 shoe_left;
uniform vec4 shoe_right;
uniform float crouch;

float shoe_shade(vec2 p,vec4 shoe){
	vec2 delta=p-shoe.xy;
	vec2 axis=shoe.zw-shoe.xy;
	float u=clamp(dot(delta,axis)/max(.001,dot(axis,axis)),-.24,1.22);
	return 1.-smoothstep(.02,.155,length(delta-axis*u));
}
uniform vec4 foot_waves[4];
uniform sampler2DArray shoe_marks : filter_nearest, repeat_disable;

// Returns sole pressure, carried moisture and the world-space rim normal.
vec4 print_at(vec2 p,float pixel){
	vec2 key=floor(p*.125);
	vec2 local=key-mark_center;
	if(any(lessThan(local,vec2(-7.)))||any(greaterThanEqual(local,vec2(7.))))return vec4(0.);
	vec2 slot=mod(key,14.);
	vec4 data=textureLod(shoe_marks,vec3(fract(p*.125),slot.y*14.+slot.x),0.);
	if(data.a<.001)return vec4(0.);
	float encoded=round(data.a*255.);
	float wet=(mod(encoded,128.)-1.)/126.;
	float side=encoded>127.?1.:-1.;
	vec2 axis=vec2(cos(data.b*TAU),sin(data.b*TAU));
	vec2 cross_axis=side*vec2(axis.y,-axis.x);
	vec2 delta=(fract(p*16.)-.5)/16.-(data.rg-.5)*.5;
	vec2 q=vec2(dot(delta,cross_axis),dot(delta,axis));
	// Rounded toe, narrow arch and a separate heel block.
	q.x+=.009*smoothstep(-.05,.10,q.y);
	float arch=1.-smoothstep(.0,.072,abs(q.y+.031));
	vec2 toe=(q-vec2(.014*arch,.049))/vec2(.058-.012*arch,.095);
	vec2 heel=(q-vec2(.001,-.092))/vec2(.046,.054);
	vec2 segment=length(toe)<length(heel)?toe:heel;
	float edge=pow(pow(abs(segment.x),2.35)+pow(abs(segment.y),2.35),1./2.35);
	edge+=.09*sin(182.*q.y)*smoothstep(.66,.92,edge);
	float cut=1.-smoothstep(.88-pixel*7.,1.02+pixel*7.,edge);
	float ridges=abs(fract((q.y+abs(q.x)*.46)*43.)-.5);
	float grip=mix(.72,.24+.76*smoothstep(.08,.22,ridges),1.-smoothstep(.006,.021,pixel));
	grip=mix(grip,1.,smoothstep(.67,.81,edge));
	vec2 rim=(cross_axis*segment.x+axis*segment.y)*smoothstep(.64,.94,edge)*cut;
	return vec4(cut*grip,wet,rim);
}

vec2 step_waves(vec2 p){
	vec2 ripple=vec2(0.);
	for(int k=0;k<4;k++){
		vec2 offset=p-foot_waves[k].xy;
		float radius=length(offset);
		float age=foot_waves[k].z;
		float wave=radius-.038-age*.71;
		float strength=foot_waves[k].w*(1.-smoothstep(.08,1.14,age));
		float crest=cos(60.*wave)*(1.-smoothstep(.01,.17,abs(wave)));
		float echo=cos(73.*wave)*(1.-smoothstep(.00,.09,abs(wave+.175)));
		ripple+=strength*(crest+.48*echo)*offset/max(.033,radius);
	}
	return ripple;
}

vec2 wheel_waves(vec2 p){
	vec2 ripple=vec2(0.);
	for(int k=0;k<16;k++){
		vec2 offset=p-wake[k].xy;
		float d=length(offset);
		float age=wake[k].z;
		float wave=d-.10-age*1.38;
		float strength=wake[k].w*(1.-smoothstep(.0,.68,age))*(1.-smoothstep(.03,.24,abs(wave)));
		ripple+=strength*cos(wave*41.)*offset/max(.05,d);
	}
	return ripple;
}
varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
float height_at(vec2 xz){
	return textureLod(altitude,(xz*2.0+440.5)/881.,0.).r;
}
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p=world.xz;
	world.y=height_at(p);
	VERTEX.y=world.y;
	vec2 k=vec2(.5,0.);
	NORMAL=normalize(vec3(height_at(p-k)-height_at(p+k),1.,height_at(p-k.yx)-height_at(p+k.yx)));
	TANGENT=normalize(vec3(1.,-NORMAL.x/NORMAL.y,0.));
	BINORMAL=normalize(cross(NORMAL,TANGENT));
}
void fragment() {
	vec2 p=world.xz;
	float large=noise(p*.089);
	float mid=noise(p*.67);
	float grit=noise(p*11.5);
	vec2 jitter=vec2(grit-.5,noise(p*6.2)-.5);
	vec4 s=texture(tracks,(p+jitter*.17)/440.+.5);
	float road=smoothstep(.03,.93,s.r+(grit-.5)*.24);
	vec2 worn=textureLod(yard,(p+jitter*.33)/440.+.5,.0).rg;
	road=max(road,worn.r*(.81+.19*mid));
	float rut=s.g*road;
	float mire=max(s.b,rut*.77);
	// Sample standing water in world space at a fixed mip level. Neither
	// wheel imprints nor the camera zoom can drain a puddle.
	float water=textureLod(tracks,(p+jitter*.17)/440.+.5,0.).a;
	float pool=smoothstep(.37,.71,water+.27*(grit-.5)+.22*(mid-.5));
	vec2 ripple=vec2(0.);
	if(rippling && pool>.01)ripple=wheel_waves(p);
	if(walking_in_water && pool>.01)ripple+=step_waves(p);

	vec2 g=p/3.15;
	vec2 d=p/3.77;
	vec2 f=p/2.39;
	float autumn=smoothstep(.39,.71,mid*.55+large*.32+grit*.13);
	vec3 turf=texture(grass,g).rgb*vec3(.41,.5,.386);
	turf=mix(turf,texture(leaves,p/2.65).rgb*.8,autumn*.83);
	turf*=mix(vec3(.59,.66,.55),vec3(.99,.97,.85),large);
	vec3 clay=texture(mud,f).rgb*vec3(.89,.81,.72);
	vec3 dry=texture(gravel,d).rgb*vec3(.59,.53,.45);
	vec3 soil=mix(dry,clay,.33+.63*mire);
	soil*=1.-rut*.29-s.b*.16;
	vec3 albedo=mix(turf,soil,road);
	albedo*=(.74+.28*mid+.15*grit)*(1.-.53*worn.g);
	float damp=clamp(s.b*.8+rut*.4+mid*.17,0.,1.);
	vec3 detail=mix(texture(grass_n,g).xyz,mix(texture(gravel_n,d).xyz,texture(mud_n,f).xyz,mire),road);
	// The contact map carries tyre imprints, transferred clay, rut depth
	// and crushed vegetation independently of the pre-baked road masks.
	vec2 hit=p+jitter*.031;
	vec4 mark=track_at(hit);
	if(mark.a>.001){
		float pad=mark.a;
		float cut=mark.b;
		float tread=mark.r;
		float slick=mark.g;
		float torn=clamp(slick*.68+cut*1.09+tread*(.13+.59*mire),0.,1.);
		vec3 exposed=clay*mix(vec3(.64,.62,.59),vec3(.28,.29,.30),mire);
		albedo=mix(albedo,exposed,torn);
		albedo*=1.-(.105+.065*(1.-road))*pad-.19*tread-.11*cut;
		vec2 dx=vec2(.03125,0.);
		vec4 slope_x=track_at(hit-dx)-track_at(hit+dx);
		vec4 slope_z=track_at(hit-dx.yx)-track_at(hit+dx.yx);
		vec4 relief=vec4(.17,0.,1.02,.079);
		vec2 gradient=vec2(dot(slope_x,relief),-dot(slope_z,relief));
		detail.xy=mix(detail.xy,vec2(.5),pad*.29)-clamp(gradient,vec2(-.37),vec2(.37));
		damp=max(damp,clamp(slick*.86+pad*.26+cut,.0,1.));
		pool=max(pool,smoothstep(.38,.94,cut)*(.24+.43*s.b));
	}
	vec4 shoe=print_at(p+jitter*.012,max(fwidth(p.x),fwidth(p.y)));
	if(shoe.x>.001){
		float pressed=shoe.x*(1.-.84*mark.r)*(1.-.85*pool);
		float darkness=(.36+.32*shoe.y+.12*mire+.11*(1.-road))*(1.15-.4*grit);
		albedo*=1.-pressed*darkness;
		damp=mix(damp,max(damp,.34+.43*shoe.y),pressed);
		detail.xy=mix(detail.xy,vec2(.5),pressed*.57)+shoe.zw*vec2(.17,-.17);
	}
	NORMAL_MAP=mix(detail,vec3(vec2(.5)+ripple*.13,1.),pool*.97);
	NORMAL_MAP_DEPTH=.67;
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y-(world.y-water_level)*pixel_scale);
	uv+=(detail.xy-.5)*mix(.022,.006,pool)+jitter*.0016+ripple*.012;
	vec3 refl=texture(reflection,clamp(uv,vec2(.002),vec2(.998))).rgb;
	float fresnel=.14+.46*pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	ALBEDO=mix(albedo,albedo*.18+vec3(.018,.021,.022),pool);
	// The mirrored view already includes the vehicle. Do not mask it
	// again with the car's ground-contact ambient occlusion.
	EMISSION=(refl*fresnel+vec3(.018,.024,.030)+vec3(.051,.062,.07)*length(ripple))*pool;
	ROUGHNESS=mix(.88-.57*damp,.075+.115*length(ripple),pool);
	SPECULAR=(.32+.12*damp-.29*pool)*(1.-.24*shoe.x*(1.-pool));
	// Analytic contact occlusion for the underbody and tyre patches. Preserve
	// direct lighting from the scene's shadow maps on the surrounding terrain.
	vec3 local=(body_to_local*vec4(world,1.)).xyz;
	vec2 q=abs(local.xz);
	vec2 edge=q-vec2(.55,1.43);
	float dist=length(max(edge,vec2(0.)))+min(max(edge.x,edge.y),0.)-.13;
	float belly=(1.-smoothstep(-.2,.57,dist))*(1.-smoothstep(.67,1.08,-local.y));
	vec2 tread=(q-vec2(.653,1.1))/vec2(.21,.36);
	float patch=(1.-smoothstep(.13,1.18,length(tread)))*(1.-smoothstep(.77,1.02,-local.y));
	float contact=1.-max(belly*.78,patch*.95);
	// Low-frequency occlusion from the car blocking the sunward part of
	// the sky. Height and offset include the local road slope and body roll.
	vec3 light_dir=(body_to_local*vec4(to_sun,0.)).xyz;
	vec2 slope=light_dir.xz/max(.22,light_dir.y);
	vec2 sill=abs(local.xz+slope*(.013-local.y)-vec2(0.,.09))-vec2(.7,1.596);
	vec2 cabin=abs(local.xz+slope*(.8-local.y)-vec2(0.,.623))-vec2(.536,.753);
	float body_mask=length(max(sill,vec2(0.)))+min(max(sill.x,sill.y),0.)-.10;
	float roof_mask=length(max(cabin,vec2(0.)))+min(max(cabin.x,cabin.y),0.)-.18;
	float penumbra=min(smoothstep(-.21,.26,body_mask),smoothstep(-.28,.34,roof_mask));
	contact*=mix(.67,1.,penumbra);
	ALBEDO*=mix(.80,1.,penumbra);
	if(on_foot){
		float shade=max(shoe_shade(p,shoe_left),shoe_shade(p,shoe_right));
		vec2 middle=(shoe_left.xy+shoe_right.xy)*.5;
		float body=(1.-smoothstep(.0,.56,distance(p,middle)))*(.14+.34*crouch);
		float shadow=(1.-.56*shade)*(1.-body);
		ALBEDO*=shadow;
		EMISSION*=mix(1.,shadow,.54);
		contact*=shadow;
	}
	ALBEDO*=1.-rainfall*.17;
	ROUGHNESS*=1.-rainfall*.25;
	float powder=clamp(snow_cover*(1.-.54*road-.23*worn.r-1.6*rut-.84*shoe.x)*( .84+.18*grit),0.,1.);
	if(p.x>5.47 && p.x<shovel_x){
		powder*=mix(.12,1.,smoothstep(.41,.69,abs(p.y+10.36)+.11*grit));
	}
	ALBEDO=mix(ALBEDO,vec3(.69,.78,.85)*(.76+.26*mid)*contact,powder);
	AO=(1.-.22*rut)*contact*(1.-.69*worn.g)*(1.-.29*shoe.x*(1.-pool));
	AO_LIGHT_AFFECT=.26;

}
