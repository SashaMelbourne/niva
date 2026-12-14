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

// Millimetres from the optical axis of the eyeball in the bind pose.
vec3 eye_colour(vec2 eye){
	float r=length(eye);
	float rays=sin(atan(eye.y,eye.x)*47.)*.5+.5;
	vec3 iris=mix(vec3(.019,.016,.014),vec3(.061,.053,.039),rays*.52+.48*smoothstep(0.,4.,r));
	iris*=1.-.77*smoothstep(4.5,5.6,r);
	iris=mix(vec3(.004,.003,.003),iris,smoothstep(2.2,2.7,r));
	vec3 white=vec3(.34,.318,.29)*(.44+.39*(1.-smoothstep(4.,10.,r)));
	return mix(iris,white,smoothstep(5.5,6.1,r))*(1.-.74*smoothstep(-2.,4.,eye.y));
}

void fragment(){
	vec3 p=texture(colour,UV).rgb;
	vec3 grain=texture(normal_map,UV).rgb;
	float grey=1.-smoothstep(.007,.032,max(p.r,p.b)-min(p.r,p.b));
	float cloth=grey*smoothstep(.011,.026,p.r)*(1.-smoothstep(.12,.21,p.r));
	float shoes=smoothstep(.29,.64,p.g);
	float rough=.88;
	float spec=.21;
	float depth=.9;
	p=mix(p,p*jumper,cloth);
	if(driver){
		// Bind-space coordinates from tools/driver_detail.mjs. Restrict the
		// zipper and the pocket welts to the hoodie's front UV island.
		float x=abs(UV2.x*2.-1.);
		float y=UV2.y*2.;
		float front=step(.49,UV.x)*step(.61,UV.y);
		float collar=step(1.,UV2.x)*(1.-step(1.7,UV2.x));
		float grit=wear(UV*115.)*.63+wear(UV*310.)*.37;
		float denim=1.-smoothstep(.83,.851,y);
		float boots=1.-smoothstep(.105,.142,y);
		float knit=max(collar,cloth*smoothstep(.82,.85,y)*(1.-smoothstep(1.45,1.51,y)));
		float rib=1.-smoothstep(.878,.892,y);
		float graininess=1.-smoothstep(.26,1.1,length(fwidth(UV*1080.)));
		float weave=sin((UV.x+UV.y)*6480.)*graininess;
		vec3 twill=vec3(.105,.117,.069);
		p=mix(p,twill,knit*.73);
		depth-=.47*knit+.26*denim;
		p*=1.+knit*(.23*(grit-.48)+.035*weave-.2*rib-.08*rib*cos(x*1270.)-.13*collar);
		// Metal teeth, tape, pouch edging and its second row of stitching.
		float zip=(1.-smoothstep(.003,.005,x))*knit*front;
		float opening=abs(x-.094+(y-1.015)*.32);
		float welt=(1.-smoothstep(.003,.009,opening))*smoothstep(.925,.95,y)*(1.-smoothstep(1.075,1.11,y));
		p*=1.-knit*front*(.35*welt+.55*(1.-smoothstep(.007,.011,x)));
		p=mix(p,vec3(.169,.146,.114)*(.85+.15*sin(y*1280.)),zip);
		float knee=1.-smoothstep(.0,.17,abs(y-.485));
		vec3 jeans=vec3(.041,.052,.069)*(.86+.34*grit+.29*knee+.04*weave)+p*.09;
		jeans+=vec3(.018,.012,.007)*smoothstep(.51,.81,grit)*(1.-smoothstep(.16,.44,y));
		float pocket=abs(y-.867+.28*x+.64*x*x);
		jeans*=1.-.35*(1.-smoothstep(.002,.006,pocket))*smoothstep(.069,.09,x);
		p=mix(p,jeans,denim);
		vec3 leather=mix(vec3(.022,.012,.008),vec3(.099,.047,.021),grit);
		leather*=.48+.65*shoes;
		leather=mix(vec3(.016,.012,.009),leather,smoothstep(.021,.027,y));
		p=mix(p,leather,boots);
		// The face UV island wraps under the chin and onto the side of the
		// neck. Cut the stubble back along the jaw before reaching the ears.
		vec2 face=UV*2048.-vec2(530.,1908.);
		float jaw=abs(face.x);
		float skin=smoothstep(.045,.15,p.r-p.g)*smoothstep(1.51,1.54,y);
		float cheek=smoothstep(31.,174.,jaw);
		float beard=smoothstep(5.,40.,face.y+cheek*68.+grit*9.);
		beard*=1.-smoothstep(67.-cheek*57.,93.-cheek*50.,face.y);
		beard*=1.-smoothstep(180.,229.,jaw);
		float upper=(1.-smoothstep(5.,18.,abs(face.y+21.-jaw*.17)))*(1.-smoothstep(47.,72.,jaw));
		float hair=max(beard,upper)*smoothstep(8.,20.,length(face*vec2(.28,1.)))*skin;
		float stubble=wear(face*vec2(.89,.46));
		vec2 socket=(vec2(jaw,face.y)-vec2(80.,-122.))/vec2(45.,26.);
		float shade=1.-.13*exp(-dot(socket,socket));
		float lip=1.-smoothstep(.72,1.25,length(face/vec2(62.,16.)));
		float throat=(1.-smoothstep(1.515,1.572,y))*(1.-collar);
		vec3 flesh=mix(p*vec3(.68,.75,.81),vec3(.235,.083,.061),lip*.32);
		flesh=mix(flesh,vec3(.237,.103,.057),throat*.77);
		float lid=exp(-dot(socket,socket)*.78);
		flesh+=vec3(.068,.032,.02)*lid;
		// Subtle crease under each lower lid and warmth across the cheeks.
		float crease=face.y+99.+.005*(jaw-85.)*(jaw-85.);
		flesh*=1.-.26*lid*exp(-.073*crease*crease);
		vec2 blush=(vec2(jaw,face.y)-vec2(131.,-77.))/48.;
		flesh.r+=.029*exp(-dot(blush,blush));
		p=mix(p,flesh*(.94+.08*grit+.035*stubble)*shade*(1.-.23*throat),skin);
		p=mix(p,vec3(.031,.018,.012),hair*(.41+.46*stubble+.09*grit));
		float lash=lid*(1.-smoothstep(-6.,2.,face.y+121.))*smoothstep(1.59,1.63,y);
		p=mix(p,vec3(.18,.083,.041),lash*.41);
		spec+=.09*skin+.12*boots;
		rough-=.24*boots+.27*skin*(1.-hair)+.42*zip;
		if(UV2.x>1.7){
			vec2 eye=vec2((UV2.x-2.)*100.,(y-1.6524)*1000.);
			p=eye_colour(eye);
			rough=.18;
			spec=.48;
			grain=vec3(.5,.5,1.);
		}
		RIM=.25*(knit+denim);
		RIM_TINT=.75;
	}else{
		p=mix(p,p*vec3(.39,.326,.255),shoes);
	}
	ALBEDO=p*1.13;
	NORMAL_MAP=grain;
	NORMAL_MAP_DEPTH=depth;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
