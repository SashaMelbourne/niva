shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled;

// A tapered sheet inside the stove. Combustion fronts travel up from the logs.
float hash_flame(vec2 v) {
	return fract(sin(dot(mod(v,271.),vec2(17.231,67.1)))*1539.712);
}
float noise_flame(vec2 v) {
	vec2 i=floor(v);
	vec2 f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash_flame(i),hash_flame(i+vec2(1.,0.)),f.x),
	           mix(hash_flame(i+vec2(0.,1.)),hash_flame(i+vec2(1.)),f.x),f.y);
}
void fragment(){
	float h=1.-UV.y;
	float t=TIME*2.7;
	vec2 q=vec2(UV.x*6.6,h*2.41-t);
	q.x+=h*(noise_flame(q*.62+vec2(t*.48,0.))-.5)*2.1;
	float hot=.67*noise_flame(q)+.26*noise_flame(q*2.43)+.07*noise_flame(q*5.2);
	float wall=smoothstep(.26,.51,abs(UV.x-.5));
	float fuel=hot-.76*h-.38*wall;
	vec3 red=vec3(1.,.049,.003), gold=vec3(1.4,.51,.04);
	ALBEDO=mix(red,gold,smoothstep(.04,.31,fuel))+vec3(.75,.68,.26)*smoothstep(.41,.6,fuel);
	ALPHA=smoothstep(-.043,.093,fuel)*smoothstep(.0,.13,h)*(1.-wall)*(1.-smoothstep(.82,1.,h));
}
