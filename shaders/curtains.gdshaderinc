// Room panes and distant windows use the same fabric in window UV space.
// RGB is the reflected fabric colour, alpha is the covered part of the glass.
vec4 curtains(vec2 uv,vec3 fabric,float opening){
	float y=uv.y;
	float center=abs(uv.x-.5);
	float hem=.85+.023*cos(uv.x*TAU*7.);
	float scallop=.133+.044*cos((uv.x-.5)*TAU*3.);
	float width=.37-.14*opening;
	float pinch=exp(-19.*(y-.64)*(y-.64));
	float spread=width*(1.-.56*pinch-.20*y)+.005*sin(y*13.);
	float side=(.5-center)/spread;
	float aa=max(.001,fwidth(y));
	float thread=1.-smoothstep(.007,.012+aa,abs(y-hem));
	thread+=1.-smoothstep(.006,.011+aa,abs(y-hem+.056));
	thread+=1.-smoothstep(.005,.012+aa,abs(y-scallop));
	// Embroidered flowers on a fine net with a scalloped border.
	vec2 p=uv*vec2(8.,11.);
	p.x+=.5*mod(floor(p.y),2.);
	vec2 cell=fract(p)-.5;
	float r=length(cell);
	float petal=.205+.076*cos(atan(cell.y,cell.x+.00001)*5.);
	float flower=(1.-smoothstep(.022,.069,abs(r-petal)))+.77*(1.-smoothstep(.04,.115,r));
	float border=1.-smoothstep(.015,.061,abs(y-hem+.116));
	float weave=sin(uv.x*186.+.73*sin(9.*y))*sin(y*224.);
	float fine=1.-smoothstep(.003,.019,aa);
	float folds=.5+.5*cos(uv.x*TAU*11.+sin(y*5.+uv.x*21.)*.74);
	float lace=.127+.105*folds+.036*weave*fine+flower*(.136+.59*border)*fine+.5*thread;
	lace+=.28*(1.-smoothstep(scallop-aa,scallop+aa,y));
	lace*=1.-.89*smoothstep(hem,hem+.018,y);
	float pleat=TAU*(side*3.93+.126*sin(side*11.+y*4.));
	float light=.72+.27*sin(pleat)+.12*sin(2.*pleat-.6);
	float tie=pinch*(1.-smoothstep(.014,.028+aa,abs(y-.64-.024*side)));
	vec3 velvet=mix(fabric*light,vec3(.76,.49,.204),tie*.79);
	velvet*=.74+.26*smoothstep(.0,.11,y);
	vec3 voile=vec3(.977,.922,.784)*(.71+.29*folds);
	float edge=smoothstep(.5-spread-aa,.5-spread+aa,center);
	return vec4(mix(voile,velvet,edge),mix(clamp(lace,0.,.88),1.,edge));
}
