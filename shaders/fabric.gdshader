shader_type spatial;
render_mode diffuse_burley;
uniform vec3 textile : source_color;
varying vec3 cabin_pos;
varying vec3 n;
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.103,.116,.147));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.z)*a.y);
}
float noise(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
void vertex(){cabin_pos=VERTEX;n=NORMAL;}
void fragment(){
	vec2 uv=vec2(cabin_pos.x+cabin_pos.y*.23,cabin_pos.z+cabin_pos.y*.93);
	float grit=noise(uv*315.);
	float stain=noise(uv*9.)*.58+noise(uv*61.)*.28+grit*.14;
	float threads=sin(uv.x*935.)*sin(uv.y*1241.);
	float wear=smoothstep(.57,.74,stain);
	vec3 old=textile*(.46+.76*stain+grit*.25+threads*.06);
	ALBEDO=mix(old,vec3(.28,.225,.146),wear*.46+max(0.,n.y)*grit*.21);
	ROUGHNESS=.88+grit*.1;
	SPECULAR=.19;
	NORMAL=normalize(NORMAL+vec3(grit-.5,0.,threads*.5)*.11);
}
