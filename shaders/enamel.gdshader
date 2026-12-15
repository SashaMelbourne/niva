shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/soil.gdshaderinc"
#include "res://shaders/crush.gdshaderinc"
uniform int mark_count=0;
uniform bool repainted=false;
uniform vec4 mark_start[24];
uniform vec4 mark_end[24];
varying float crush_depth;
uniform vec4 wheel_dirt=vec4(0.);
uniform float fresh_mud=0.;
uniform vec3 paint : source_color=vec3(.877,.841,.724);
uniform sampler2D sky_view : source_color, filter_linear, repeat_disable;
uniform vec3 capture_origin;
uniform mat3 capture_axes;
uniform float span=10.;
varying vec3 panel_world;
varying vec3 pos;
varying vec3 surface_normal;
void vertex(){
	pos=VERTEX;
	crush(VERTEX,NORMAL);
	crush_depth=length(VERTEX-pos);
	panel_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface_normal=NORMAL;
}
void fragment(){
	vec3 p=pos;
	float grit=soil_noise(p*112.);
	float chip=soil_noise(p*28.)*.56+grit*.44;
	float flake=.55*soil_noise(p*6.)+.29*chip+.16*soil_noise(p*2.7);
	float arch=abs(length(vec2(abs(p.z)-1.10,p.y-.377))-.43);
	float edge=max(1.-smoothstep(.0,.13,arch),1.-smoothstep(.38,.66,p.y))*smoothstep(.7,.82,abs(p.x));
	float seam=1.-smoothstep(.0,.055,min(abs(p.z-.488),abs(p.z+.544)));
	float streak=soil_noise(p*vec3(33.,2.8,37.));
	float wear=flake+.17*edge+.09*seam+.065*streak;
	float holes=1.-smoothstep(.0,.1,length(vec2(abs(p.z)-.524,(p.y-.483)*1.44)));
	holes+=1.-smoothstep(.0,.113,length(vec2(abs(p.z)-1.297,(p.y-.789)*1.76)));
	holes*=smoothstep(.71,.804,abs(p.x));
	wear+=holes*.37;
	if(repainted){
		wear*=.59;
		holes=0.;
	}
	if((wear>.87 && edge>.34) || (holes+.62*chip>.91)) discard;
	float rust=smoothstep(.647,.681,wear);
	float crust=smoothstep(.618,.653,wear);
	vec3 patina=mix(vec3(.047,.016,.006),vec3(.34,.103,.028),grit*.56+.44*streak);
	patina*=1.-smoothstep(.68,.89,wear)*.76;
	vec3 base=paint*(.87+.22*soil_noise(p*2.))*(.92+.19*chip);
	base=mix(base,vec3(.315,.272,.211),crust);
	base=mix(base,patina,rust);
	// Project each abrasion onto its own panel in undeformed body space.
	float scratch=.0;
	for(int i=0;i<mark_count;i++){
		vec3 a=mark_start[i].xyz;
		vec3 segment=mark_end[i].xyz-a;
		bool side=abs(a.x)>.69 && (abs(a.z)<1.52 || abs(segment.z)>abs(segment.x));
		vec3 rel=p-a;
		float depth=abs(side?rel.x:rel.z);
		if(depth>.248)continue;
		vec2 q=vec2(side?rel.z:rel.x,rel.y);
		vec2 s=vec2(side?segment.z:segment.x,segment.y);
		q.y+=.007*sin(q.x*19.+mark_start[i].w)+.021*(grit-.5);
		vec2 residual=q-s*clamp(dot(q,s)/max(dot(s,s),.00001),0.,1.);
		float w=mark_end[i].w;
		float stripe=1.-smoothstep(.003,w,length(residual));
		stripe=max(stripe,.72*(1.-smoothstep(.002,w*.61,length(residual-vec2(.0,.041)))));
		scratch=max(scratch,stripe*(.72+.28*grit));
	}
	float crushed=smoothstep(.018,.195,crush_depth);
	scratch=max(scratch,crushed*smoothstep(.48,.69,chip+grit*.17));
	base=mix(base,mix(vec3(.026,.019,.016),vec3(.35,.34,.31),smoothstep(.61,.92,scratch)),smoothstep(.16,.76,scratch));
	float dust=(1.-smoothstep(.38,.96,p.y+.17*chip))*(.17+.46*streak);
	// Polished high points catch the sky. Pitting kills the varnish before the paint flakes.
	float up=smoothstep(.22,.91,surface_normal.y);
	// Per-arch coating. The lower doors catch the fan thrown rearwards
	// by the front wheels. Individual flecks reach above the belt line.
	vec2 side_dirt=mix(wheel_dirt.xz,wheel_dirt.yw,smoothstep(-.2,.2,p.x));
	float fan=exp(-abs(p.z+1.10)*mix(2.5,.57,step(-1.1,p.z)));
	float tail=exp(-abs(p.z-1.10)*1.17);
	float spray=min(1.,fan*side_dirt.x+tail*side_dirt.y*.83);
	float exterior=smoothstep(.56,.74,abs(p.x));
	float load=mix(max(side_dirt.x,side_dirt.y)*.45,spray,exterior);
	float dots=soil_noise(p*62.);
	float blobs=soil_noise((p+vec3(.0,p.z*.29,0.))*vec3(21.,24.,16.));
	float line=1.-smoothstep(.34,1.08,p.y+.13*(streak-.5));
	float mask=(load*.83+spray*.37+line*.24)*(.55+.55*line);
	float spatter=smoothstep(.864,.966,mask+.57*dots+.34*blobs+.26*grit-.345);
	spatter*=smoothstep(.015,.22,load)*(1.-smoothstep(.86,1.128,p.y));
	float oxidation=max(max(crust,dust),spatter);
	oxidation=max(oxidation,scratch*.86);
	float wet=(.58+.32*up+.10*soil_noise(p*5.))*(1.-oxidation);
	float crease=1.-smoothstep(.0,.018,abs(p.y-.858));
	float arch_shade=(1.-smoothstep(.305,.474,length(vec2(abs(p.z)-1.10,p.y-.378))))*smoothstep(.655,.769,abs(p.x));
	float shade=max(arch_shade,crease*.54);
	AO=1.-.7*shade;
	AO_LIGHT_AFFECT=.32;
	ALBEDO=mix(base,vec3(.132,.093,.062)*(.55+grit),dust)*(.824+.076*up);
	ROUGHNESS=mix(.34-.175*wet+.046*streak,.918,oxidation);
	SPECULAR=.54+.17*wet;
	METALLIC=mix(.095*(1.-rust),.81,scratch);
	// Project curved hood and roof normals into a local reflection of the real
	// street. Blend into the cube probe around vertical panels and silhouettes.
	vec3 world_normal=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec3 reflected=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	vec3 ray=capture_axes*reflected;
	vec3 origin=capture_axes*(panel_world-capture_origin);
	vec2 uv=.5+(origin.xy+ray.xy*(6.4+origin.z)/max(.4,-ray.z))*vec2(1.,-1.)/span;
	float coverage=1.-smoothstep(.38,.49,max(abs(uv.x-.5),abs(uv.y-.5)));
	coverage*=smoothstep(.69,.97,-ray.z)*smoothstep(.65,.94,world_normal.y);
	vec3 reflected_sky=texture(sky_view,uv).rgb;
	float gloss=wet*wet*coverage;
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	float film=(.155+f*.42)*gloss;
	ALBEDO*=1.-film*.83;
	EMISSION=reflected_sky*film*(1.-shade*.76);
	ALBEDO=mix(ALBEDO,mud_color(fresh_mud,grit,blobs)*1.46,spatter);
	ROUGHNESS=mix(ROUGHNESS,.89-.6*fresh_mud+.064*grit,spatter);
	METALLIC*=1.-spatter;
	CLEARCOAT=wet*.96+spatter*fresh_mud*.52;
	CLEARCOAT_ROUGHNESS=.07+.085*flake+.43*oxidation;
	NORMAL=normalize(NORMAL+vec3(grit-.5,chip-.5,0.)*(.003+.27*rust+.39*spatter));
}
