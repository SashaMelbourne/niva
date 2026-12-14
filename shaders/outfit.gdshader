shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform bool trim=false;
uniform vec3 shell=vec3(.058,.093,.076);

float fibre(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	vec3 p=texture(colour,UV).rgb;
	vec3 grain=texture(normal_map,UV).rgb;
	float x=abs(UV2.x-.5);
	float y=UV2.y*2.;
	float jacket=smoothstep(.022,.11,p.r-p.g*1.72);
	float weave=fibre(floor(UV*2048.));
	float front=smoothstep(.91,.97,y);
	float rough=.8;
	if(trim){
		bool cuff=UV.y>1.5;
		float h=UV.y-(cuff?2.:0.);
		float rib=sin(UV.x*TAU*(cuff?54.:112.));
		p=shell*(cuff ? .36+.06*rib : .84+.17*h);
		p*=.89+.15*weave;
		p*=1.-.53*smoothstep(.69,.91,h);
		p*=1.-.34*(1.-smoothstep(.0,.026,abs(h-.48)));
		x=abs(UV.x-.5)>.25 ? .61*min(UV.x,1.-UV.x) : 1.;
		front=cuff ? 0. : 1.;
		y=1.41+.153*h;
		rough=.87;
		grain=vec3(.5,.5,1.);
	}else{
		vec3 dyed=shell*(.28+1.33*p.r)*(.89+weave*.19);
		p=mix(p,dyed,jacket);
		rough-=jacket*.12;
	}
	float tape=1.-smoothstep(.006,.009,x);
	float teeth=1.-smoothstep(.0016,.0034,x);
	vec3 zip=mix(vec3(.016,.019,.016),vec3(.13,.109,.074)*(.8+.19*cos(y*1190.)),teeth);
	p=mix(p,zip,tape*front);
	ALBEDO=p;
	ROUGHNESS=rough;
	SPECULAR=.26;
	NORMAL_MAP=grain;
	NORMAL_MAP_DEPTH=.74;
	RIM=.18;
	RIM_TINT=.87;
}
