shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Y up, Z forward. The same deformation is visible in the shadow and reflection passes.
uniform sampler2D hide_tex : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D coat_normal : hint_normal,filter_linear_mipmap;
uniform int species;
uniform float height;
uniform float stride;
uniform float seed;
uniform vec3 tint;
instance uniform vec4 pose; // cycle in radians, stride amplitude, grazing, head yaw
instance uniform float turning;
instance uniform float affection;
instance uniform vec4 footing; // height at each foot in metres, relative to belly centre
varying vec3 rest;

mat2 turn(float a){
	float c=cos(a), s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex(){
	bool cow=species==0, goat=species==1, dog=species==2, cat=species==3, goose=species==4;
	vec3 p=VERTEX/height;
	rest=p;
	float t=TIME+seed;
	// Vertex masks are painted offline for each breed in tools/animals.py.
	float limb=COLOR.r, neck=COLOR.g, tail=COLOR.b, ear=COLOR.a;
	float walk=pose.y, graze=pose.z;
	if(limb>.0){
		float right=step(.0,p.x), front=goose?1.:step(.0,p.z);
		float u=fract(pose.x/TAU+right*.5+(1.-front)*(dog||cat?.38:.255));
		// During stance the foot moves back at the ground speed. During the
		// recovery stroke the wrist folds and the toe lifts before it swings.
		float stance=goose?.56:.62;
		float recover=clamp((u-stance)/(1.-stance),0.,1.);
		float stroke=stance*(.5+smoothstep(.0,1.,recover))-min(u,stance);
		float rise=sin(PI*recover);
		float ground=mix(mix(footing.z,footing.w,right),mix(footing.x,footing.y,right),front);
		float knee=4.*limb*(1.-limb);
		float flex=(front-.5)*(goose?.052:.153)*knee*rise;
		float travel=stroke*stride/height*walk*limb;
		p.z+=travel*(1.-abs(turning))+walk*flex;
		p.xz+=travel*turning*vec2(rest.z,-rest.x)*1.98;
		p.y+=limb*(ground/height+rise*rise*walk*(goose?.056:(cow?.064:.098)));
	}
	float torso=1.-limb;
	p.y+=torso*(.004*sin(2.17*t)+walk*.012*sin(2.*pose.x-.65));
	p.x+=torso*(goose?.033:.009)*sin(pose.x)*walk;
	if(cat)p.y+=.065*affection*torso*(1.-smoothstep(.07,.38,abs(rest.z)))*smoothstep(.24,.62,rest.y);
	if(tail>.001){
		vec2 base=cow?vec2(.73,-.42):(goat?vec2(.56,-.30):vec2(.55,-.41));
		float wag=dog?.64*sin(t*6.8+tail):(cat?.54*sin(2.*t-tail):.33*sin(2.75*t-tail));
		if(dog)wag=mix(wag,.99*sin(t*12.1+tail),affection);
		if(cat){
			// Raise the tail from its base, preserving its curved tip.
			p.yz=base+turn(-.97*tail*affection)*(p.yz-base);
		}
		mat2 bend=turn(tail*wag);
		if(cow){
			p.xy=vec2(0.,base.x)+bend*(p.xy-vec2(0.,base.x));
			NORMAL.xy=bend*NORMAL.xy;
		}else{
			p.xz=vec2(0.,base.y)+bend*(p.xz-vec2(0.,base.y));
			NORMAL.xz=bend*NORMAL.xz;
		}
	}
	if(neck>.001){
		float twitch=pow(max(0.,sin(t*2.52+sign(p.x))),12.)*sin(t*19.);
		p.z+=ear*twitch*.038;
		p.y-=ear*abs(twitch)*.021;
		vec2 base=cow?vec2(.66,.38):(goat?vec2(.59,.23):(goose?vec2(.47,.213):vec2(.53,.285)));
		float pitch=cow?.91:(goat?1.38:(goose?2.16:1.04));
		float drop=graze*pitch+.021*sin(2.31*t)+.049*walk*sin(2.*pose.x);
		drop-=affection*(.18+.04*sin(t*4.38));
		if(goose)drop+=walk*.113*cos(pose.x*2.);
		mat2 nod=turn(drop*neck);
		mat2 look=turn(-pose.w*neck);
		p.yz=base+nod*(p.yz-base);
		// The throat extends as the nose reaches forward to the grass.
		vec2 stretch=cow?vec2(-.268,.091):(goat?vec2(-.176,.068):
			(goose?vec2(.02,.0):vec2(-.199,.045)));
		p.yz+=neck*graze*stretch;
		p.xz=vec2(0.,base.y)+look*(p.xz-vec2(0.,base.y));
		NORMAL.yz=nod*NORMAL.yz;
		NORMAL.xz=look*NORMAL.xz;
		TANGENT.yz=nod*TANGENT.yz;
		TANGENT.xz=look*TANGENT.xz;
		BINORMAL.yz=nod*BINORMAL.yz;
		BINORMAL.xz=look*BINORMAL.xz;
	}
	VERTEX=p*height;
}

// Layer short tufts over the baked coat, in rest space so they move with
// the skin. Fade the finer layer once it is smaller than a screen pixel.
float hash(vec3 p){
	p=fract(p*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float tufts(vec3 p){
	vec3 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	vec3 o=vec3(0,1,0);
	return mix(mix(mix(hash(i),hash(i+o.yxx),f.x),mix(hash(i+o),hash(i+o.yyx),f.x),f.y),
		mix(mix(hash(i+o.xxy),hash(i+o.yxy),f.x),mix(hash(i+o.xyy),hash(i+1.),f.x),f.y),f.z)-.5;
}
void fragment(){
	vec3 base=texture(hide_tex,UV).rgb;
	vec3 fibres=texture(coat_normal,UV).rgb;
	vec3 coat=vec3(rest.x,rest.y,rest.z-rest.y*.31);
	float clumps=tufts(coat*vec3(32.,18.,39.)+seed);
	float pixel=length(fwidth(rest));
	float grain=tufts(coat*vec3(117.,41.,149.)+clumps)*(1.-smoothstep(.006,.019,pixel));
	float fuzz=tufts(coat*vec3(323.,151.,334.))*(1.-smoothstep(.001,.008,pixel));
	float dirt=1.-smoothstep(.025,.171,rest.y+.04*(fibres.r-.5)+.086*clumps+.021*grain);
	float undercoat=mix(.68,1.,smoothstep(.13,.56,rest.y));
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 fur=base*tint*undercoat;
	fur=mix(fur,fur*vec3(.42,.34,.25)+vec3(.026,.015,.008),dirt*.79);
	float hair=species==4?.44:1.;
	fur*=1.+hair*(.21*clumps+.39*grain+.36*fuzz);
	ALBEDO=fur;
	fibres.xy+=hair*vec2(.107*grain+.19*fuzz,.06*clumps+.09*grain);
	NORMAL_MAP=fibres;
	NORMAL_MAP_DEPTH=.79;
	ROUGHNESS=mix(.785,.46,dirt);
	SPECULAR=.21;
	BACKLIGHT=fur*.074;
	RIM=.18*rim;
	RIM_TINT=.78;
}
