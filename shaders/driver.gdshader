shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 jumper=vec3(2.06,2.38,1.67);
uniform bool driver=false;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;

// Soft value noise for worn areas of cotton and denim. UVs follow the skin.
float fiber(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float wear(vec2 uv){
	vec2 p=floor(uv),q=smoothstep(vec2(0.),vec2(1.),fract(uv));
	return mix(mix(fiber(p),fiber(p+vec2(1,0)),q.x),
		mix(fiber(p+vec2(0,1)),fiber(p+vec2(1,1)),q.x),q.y);
}

void fragment(){
	vec3 p=texture(colour,UV).rgb;
	vec3 grain=texture(normal_map,UV).rgb;
	float grey=1.-smoothstep(.007,.032,max(p.r,p.b)-min(p.r,p.b));
	float cloth=grey*smoothstep(.011,.026,p.r)*(1.-smoothstep(.12,.21,p.r));
	float shoes=smoothstep(.29,.64,p.g);
	float rough=.88;
	float spec=.21;
	p=mix(p,p*jumper,cloth);
	if(driver){
		// Bind-space coordinates from tools/driver_detail.mjs. Restrict the
		// zipper and the pocket welts to the hoodie's front UV island.
		float x=abs(UV2.x*2.-1.);
		float y=UV2.y*2.;
		float front=step(.49,UV.x)*step(.61,UV.y);
		float collar=step(1.,UV2.x);
		float grit=wear(UV*115.)*.63+wear(UV*310.)*.37;
		float denim=1.-smoothstep(.83,.851,y);
		float boots=1.-smoothstep(.105,.142,y);
		float knit=max(collar,cloth*smoothstep(.82,.85,y)*(1.-smoothstep(1.45,1.51,y)));
		float rib=1.-smoothstep(.878,.892,y);
		float graininess=1.-smoothstep(.26,1.1,length(fwidth(UV*1080.)));
		float weave=sin((UV.x+UV.y)*6480.)*graininess;
		p=mix(p,vec3(.065,.083,.05),knit*.52);
		p*=1.+knit*(.23*(grit-.48)+.035*weave-.2*rib-.08*rib*cos(x*1270.)-.13*collar);
		// Metal teeth, tape, pouch edging and its second row of stitching.
		float zip=(1.-smoothstep(.003,.005,x))*knit*front;
		float opening=abs(x-.094+(y-1.015)*.32);
		float welt=(1.-smoothstep(.003,.009,opening))*smoothstep(.925,.95,y)*(1.-smoothstep(1.075,1.11,y));
		p*=1.-knit*front*(.35*welt+.55*(1.-smoothstep(.007,.011,x)));
		p=mix(p,vec3(.169,.146,.114)*(.85+.15*sin(y*1280.)),zip);
		float knee=1.-smoothstep(.0,.17,abs(y-.485));
		vec3 jeans=vec3(.034,.045,.066)*(.86+.35*grit+.29*knee+.04*weave)+p*.14;
		jeans+=vec3(.026,.017,.009)*smoothstep(.51,.81,grit)*(1.-smoothstep(.16,.44,y));
		float pocket=abs(y-.867+.28*x+.64*x*x);
		jeans*=1.-.35*(1.-smoothstep(.002,.006,pocket))*smoothstep(.069,.09,x);
		p=mix(p,jeans,denim);
		vec3 leather=mix(vec3(.022,.012,.008),vec3(.099,.047,.021),grit);
		leather*=.48+.65*shoes;
		leather=mix(vec3(.016,.012,.009),leather,smoothstep(.021,.027,y));
		p=mix(p,leather,boots);
		// Narrow, irregular beard edge following the lower jaw of this UV island.
		vec2 face=UV*2048.-vec2(530.,1908.);
		float jaw=abs(face.x);
		float skin=smoothstep(.07,.17,p.r-p.g)*smoothstep(1.525,1.549,y);
		float beard=smoothstep(-15.,12.,face.y+min(76.,.41*jaw)-30.+grit*19.);
		beard*=1.-smoothstep(272.,327.,jaw);
		float upper=(1.-smoothstep(12.,24.,abs(face.y+20.-jaw*.14)))*(1.-smoothstep(51.,80.,jaw));
		float hair=max(beard,upper)*smoothstep(9.,19.,length(face*vec2(.34,1.)))*skin;
		vec2 socket=(vec2(jaw,face.y)-vec2(80.,-124.))/vec2(58.,36.);
		float shade=1.-.39*exp(-dot(socket,socket));
		p=mix(p,p*vec3(.82,.82,.8)*(.91+grit*.14)*shade,skin);
		p=mix(p,vec3(.042,.022,.013)*(.44+grit*1.35),hair);
		spec+=.09*skin+.12*boots;
		rough-=.24*boots+.27*skin*(1.-hair)+.42*zip;
		RIM=.14*(knit+denim);
		RIM_TINT=.75;
	}else{
		p=mix(p,p*vec3(.39,.326,.255),shoes);
	}
	ALBEDO=p*1.13;
	NORMAL_MAP=grain;
	NORMAL_MAP_DEPTH=.9;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
