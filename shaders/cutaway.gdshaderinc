uniform vec3 focus;
uniform float cutaway_scale = 1.0;
varying vec3 world;
varying flat float kind;
float hash(vec2 p){
	vec3 v=fract(p.xyx*vec3(.103,.116,.143));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.z)*v.y);
}
void fade_obstacles(vec2 pixel){
	vec3 dir=normalize(vec3(.586,.559,.586));
	vec3 r=world-focus;
	float d=length(r-dir*dot(dir,r));
	float fade=smoothstep(1.67*cutaway_scale,2.87*cutaway_scale,d);
	if(dot(dir,r)>1.65 && fade<1. && hash(floor(pixel))>fade)discard;
}
