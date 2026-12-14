// Stable in object space. Flecks turn with the tyre and stay on the
// door panels when driving away from the mud.
float soil_hash(vec3 p){
	p=fract(p*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float soil_noise(vec3 p){
	vec3 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	vec3 o=vec3(0,1,0);
	return mix(mix(mix(soil_hash(i),soil_hash(i+o.yxx),f.x),mix(soil_hash(i+o),soil_hash(i+o.yyx),f.x),f.y),
	mix(mix(soil_hash(i+o.xxy),soil_hash(i+o.yxy),f.x),mix(soil_hash(i+o.xyy),soil_hash(i+1.),f.x),f.y),f.z);
}
vec3 mud_color(float wetness,float fine,float broad){
	vec3 dirt=mix(vec3(.179,.119,.074),vec3(.064,.037,.021),wetness);
	return dirt*(.40+.78*fine+.45*broad);
}
