#include "res://shaders/curtains.gdshaderinc"
uniform sampler2D planks : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D timber_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D iron : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D iron_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D concrete_tex : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D bark_tex : source_color,filter_linear_mipmap,repeat_enable;
#include "res://shaders/cutaway.gdshaderinc"
varying vec2 tile;
void vertex() {
	kind=INSTANCE_CUSTOM.x;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec2 dims=abs(NORMAL.y)>.8?span.xz:(abs(NORMAL.z)>.8?span.xy:span.zy);
	tile=UV*dims/2.5;
	// BoxMesh uses an atlas. Recover a full 0..1 span for each wall.
#ifdef OLD_HOUSE
	if(kind>=28.){
		tile=abs(NORMAL.y)>.8?VERTEX.xz:(abs(NORMAL.z)>.8?VERTEX.xy:VERTEX.zy);
		if(kind==29.&&abs(NORMAL.x)>.8)tile=tile.yx;
		if(kind!=29.&&kind!=32.)tile*=dims;
	}else
#endif
	if(kind>=22.&&kind<=27.){
		tile=vec2(.5+(abs(NORMAL.z)>.8?VERTEX.x:VERTEX.z),.5-VERTEX.y);
	}else if(kind==14.||kind==16.||kind==19.){
		vec2 local=abs(NORMAL.y)>.8?VERTEX.xz:(abs(NORMAL.z)>.8?VERTEX.xy:VERTEX.zy);
		tile=(local+.5)*dims/2.5;
	}
	if(kind==20.){
		kind=round(UV2.x);
		tile=UV/2.5;
	}
}
void fragment(){
	fade_obstacles(FRAGCOORD.xy);
	vec3 tint=COLOR.rgb;
	vec3 surf=tint;
	float rough=.79;
	float spec=.26;
	float grain=texture(concrete_tex,world.xz*.19+world.y*.31).r;
	if(kind==21.){
		// Rusty chain link. Keep a little coverage at distance without moiré.
		vec2 m=tile*2.5;
		vec2 lattice=(m.x+vec2(m.y,-m.y)*.71)*10.15;
		vec2 links=abs(fract(lattice)-.5);
		float edge=min(links.x,links.y);
		float coverage=mix(1.-smoothstep(.012,.065,edge),.119,smoothstep(.15,.55,fwidth(lattice.x)));
		if(hash(floor(FRAGCOORD.xy))>coverage)discard;
		surf=mix(tint,vec3(.143,.071,.036),grain);
		METALLIC=.37;
	}else if(kind==11.||kind==12.){
		// Slate lap joints, galvanized standing seams and damp north slopes.
		vec2 m=tile*2.5;
		float slate=kind==11.?1.:0.;
		float period=mix(.56,.148,slate);
		float phase=m.x/period;
		float rib=sin(phase*TAU);
		float joint=abs(fract(phase)-.5);
		float line=1.-smoothstep(.0,.032,joint);
		float course=fract(m.y/1.53);
		float wear=hash(floor(m/vec2(mix(.56,1.036,slate),1.53)));
		float streak=texture(iron,m*vec2(.34,.14)).r;
		float mottling=texture(concrete_tex,m*.27).r;
		float patches=smoothstep(.22,.57,streak*.67+mottling*.43+.15*wear);
		float rust=mix(patches,.11*patches,slate);
		surf=mix(tint,vec3(.20,.068,.025),rust*.85);
		surf*=.63+.21*wear+.65*mottling+.38*streak;
		float moss=smoothstep(.34,.59,texture(concrete_tex,world.xz*.107).r*.9+grain*.47);
		surf=mix(surf,surf*vec3(.52,.56,.34),moss*slate);
		surf*=1.-.24*line*(1.-slate)-.11*slate*cos(phase*TAU);
		surf*=1.-slate*.37*(1.-smoothstep(.0,.036,course));
		float far=1.-smoothstep(.22,.94,fwidth(phase));
		float relief=mix(line*sign(fract(phase)-.5)*.49,rib*.245,slate);
		NORMAL_MAP=vec3(.5+relief*far,.5+slate*.13*(1.-smoothstep(.0,.047,course)),1.);
		NORMAL_MAP_DEPTH=.93;
		rough=mix(.38+.45*rust,.75,slate);
		METALLIC=.37*(1.-slate)*(1.-rust);
	}else if(kind==13.){
		vec2 q=tile*vec2(9.7,30.);
		q.x+=.5*mod(floor(q.y),2.);
		float shade=hash(floor(q));
		vec2 seam=abs(fract(q)-.5);
		float mortar=smoothstep(.423,.493,max(seam.y,.5-(.5-seam.x)*2.76));
		surf=mix(tint*(.63+.62*shade),vec3(.36,.323,.26),mortar*.67)*(.62+grain*.92);
		rough=.94;
	}else if(kind==14.||kind==16.||kind==15.){
		vec2 uv=kind==16.?tile.yx:tile;
		float board=uv.y*15.;
		vec3 tex=texture(planks,uv).rgb;
		float chip=texture(concrete_tex,uv*.84).r;
		float blemish=smoothstep(.34,.61,chip+.1*hash(vec2(floor(board),1.)));
		vec3 paint=mix(tint,vec3(.179,.133,.086),blemish*.68);
		surf=paint*(.52+tex.r*2.86+.84*grain);
		if(kind==15.){
			surf=tint*(.63+tex.r*2.61+.82*grain);
		}else{
			surf*=.91+.14*hash(vec2(floor(board),.701))-.235*(1.-smoothstep(0.,.095,fract(board)));
		}
		vec2 xy=texture(timber_n,uv).xy;
		NORMAL_MAP=vec3(kind==16.?xy.yx:xy,1.);
		NORMAL_MAP_DEPTH=.61;
	}else if(kind==17.){
		float flute=.08*cos(UV.x*161.);
		surf=tint*(.63+grain*.54+flute);
		rough=.29;
		spec=.72;
		METALLIC=.27;
		BACKLIGHT=surf*.43;
	}else if(kind==18.){
		surf=tint*(.58+texture(concrete_tex,world.xz*.87).r*1.07);
		rough=.81;
	}else if(kind==19.){
		float phase=tile.x*TAU*16.;
		surf=tint*(.75+.77*grain-.13*cos(phase));
		NORMAL_MAP=vec3(.5+.18*sin(phase),.5,1.);
		rough=.48;
		METALLIC=.21;
#ifdef OLD_HOUSE
	}else if(kind==32.){
		float dirt=texture(iron,vec2(world.x+world.z,world.y)*.87).r;
		float grime=texture(concrete_tex,world.zy*.53+world.xx*.29).r;
		float soot=1.-smoothstep(.17,.48,abs(tile.x)+.33*dirt-.17*grain);
		soot*=smoothstep(.04,.31,tile.y)*(.39+.47*dirt);
		surf*=mix(.57+grime*.72-.26*dirt,.14,soot);
	}else if(kind==33.){
		float stripe=fract(tile.y*5.2);
		surf=mix(tint,vec3(.243,.101,.056),step(.71,stripe));
		surf=mix(surf,vec3(.31,.296,.203),step(.89,stripe));
		surf*=.68+grain*.59+.162*sin(149.*tile.y);
	}else if(kind==28.){
		vec2 motif=tile*vec2(4.,3.);
		motif.x+=.5*mod(floor(motif.y),2.);
		vec2 a=abs(fract(motif)-.5);
		float pattern=1.-smoothstep(.017,.041,abs(a.x+a.y-.29));
		float stripe=cos(tile.x*TAU*8.);
		surf*=vec3(1.,.945,.862)*(.61+grain*.84-.23*pattern+.061*stripe);
	}else if(kind==29.){
		vec2 q=abs(tile);
		float edge=max(q.x,q.y);
		float diamond=abs(tile.x)+abs(fract(tile.y*3.+.5)-.5)*.705;
		float line=abs(fract(diamond*9.)-.5);
		float braid=1.-smoothstep(.065,.14,line);
		surf=mix(tint,vec3(.69,.45,.219),braid*.64);
		if(edge>.394)surf=mix(vec3(.073,.123,.114),vec3(.57,.426,.239),step(.0,sin(edge*252.)));
		surf*=.56+grain*.94+.093*sin(tile.y*631.);
		rough=.99;
	}else if(kind==31.){
		vec2 checked=step(vec2(.5),fract(tile*6.));
		surf=mix(tint,vec3(.81,.727,.563),.318*(checked.x+checked.y))*(.71+.77*grain);
		rough=.94;
#endif
	}else if(kind>=22.&&kind<=27.){
		bool lit=kind<25.;
		vec4 drape=curtains(tile,tint,.22+.31*mod(kind-22.,3.));
		surf=mix(vec3(.027,.043,.055),drape.rgb*.28,drape.a);
		if(lit){
			vec3 glow=vec3(1.96,1.054,.373)*(.58+.42*(1.-tile.y));
			EMISSION=glow*mix(vec3(1.),drape.rgb*.84,drape.a);
		}else{
			surf*=.59+.42*(1.-tile.y);
			EMISSION=surf*.092;
		}
		rough=.18+.19*grain;
		spec=.53;
	}else if(kind==1.){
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
		float curtain=smoothstep(.17,.30,abs(UV.x-.5)+.1*(1.-UV.y));
		float pleat=.87+.13*sin(88.*UV.x);
		float light=mix(2.42,(1.27+.32*grain)*pleat,curtain);
		EMISSION=tint*light*(.42+.58*smoothstep(.0,.47,1.-UV.y));
		rough=.23;
	} else if(kind==6.){
		float pane=texture(concrete_tex,tile+world.y*.014).r;
		surf*=.52+pane*.63+.36*(1.-UV.y);
		rough=.109+.135*pane;
		spec=.66;
		METALLIC=.43;
	} else if(kind==7.){
		surf*=.41+texture(bark_tex,tile).r*3.1;
	} else{
		surf*=.77+grain*.61;
	}
#ifdef OLD_HOUSE
	// Damp moving up the skirting, old limewash and patches of torn paper.
	vec2 wall=vec2(world.x+world.z,world.y);
	float stain=texture(concrete_tex,wall*.47).r;
	float fleck=texture(iron,wall*vec2(.81,.443)).r;
	float damp=smoothstep(.22,.62,stain*.55+fleck*.55+.21*grain);
	if(kind==28.){
		float runs=texture(concrete_tex,wall*vec2(1.87,.143)).r;
		float moisture=1.-smoothstep(.67,1.44,world.y+.23*sin(wall.x*7.)-.73*fleck);
		float leak=smoothstep(1.9,3.06,world.y+.34*stain)*smoothstep(.14,.43,runs+fleck*.22);
		float edge=stain*.56+fleck*.58+.237*grain+.146*moisture+.097*leak;
		float peeled=smoothstep(.371,.398,edge);
		surf=mix(surf,vec3(.211,.158,.085)*(.58+stain),peeled);
		surf*=1.-.65*max(moisture,max(leak,damp));
	}else if(kind==29.||kind==31.||kind==33.){
		surf=mix(surf,vec3(.166,.128,.073),.13+.39*damp)*(.52+.66*grain);
	}else if(kind==1.){
		float wear=texture(concrete_tex,world.xz*.19).r;
		surf=mix(surf,vec3(.189,.155,.106),smoothstep(.16,.53,wear)*.62);
	}
	float dust=.053+.26*damp;
	surf=mix(surf,vec3(.112,.101,.079),dust);
	surf*=.79+.41*grain;
	rough=max(.72,rough);
#endif
	ALBEDO=surf;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
