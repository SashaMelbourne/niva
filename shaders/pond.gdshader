shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D reflection : source_color,filter_linear,repeat_disable;
uniform sampler2D ripples : hint_normal,filter_linear_mipmap,repeat_enable;
uniform int bird_count;
uniform vec4 birds[11];
uniform float water_level;
uniform float pixel_scale;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 p=world.xz;
	float shore=length((p-vec2(56.,-72.))/vec2(22.,14.))+.07*sin(p.y*.35)+.045*cos(p.x*.66);
	if(shore>1.025)discard;
	vec2 a=texture(ripples,p*vec2(.14,.46)+vec2(.017,.032)*TIME).rg;
	vec2 b=texture(ripples,p*vec2(-.21,.38)-vec2(.008,.022)*TIME).rg;
	vec2 wave=a+b-1.;
	// Small bow waves and a V-shaped wake, aligned with the swimming bird.
	for(int k=0;k<bird_count;k++){
		vec2 delta=p-birds[k].xy;
		float d=length(delta);
		if(d>2.6)continue;
		vec2 vel=birds[k].zw;
		float speed=length(vel);
		vec2 axis=vel/max(.001,speed);
		float back=-dot(axis,delta);
		float lateral=dot(delta,vec2(axis.y,-axis.x));
		float ring=sin(28.*d-TIME*6.4)*exp(-d*3.1);
		float wake=abs(lateral)-.35*back-.09;
		float trail=sin(wake*33.)*exp(-abs(wake)*6.)*smoothstep(.0,.29,back)*(1.-smoothstep(.4,2.52,back));
		wave+=delta/max(d,.01)*.32*ring+vec2(axis.y,-axis.x)*sign(lateral)*trail*speed;
	}
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y-(world.y-water_level)*pixel_scale);
	vec3 refl=texture(reflection,clamp(uv+wave*vec2(.016,.043),vec2(.001),vec2(.999))).rgb;
	float f=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	NORMAL_MAP=vec3(.5+.13*wave.x,.5+.13*wave.y,1.);
	ROUGHNESS=.12;
	SPECULAR=.14;
	ALBEDO=vec3(.026,.039,.037);
	EMISSION=refl*(.29+f*.55)*vec3(.81,.93,.97);
}
