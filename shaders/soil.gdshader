shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D dirt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap,repeat_enable;
uniform float dug;
uniform float watered;
uniform float planted;
void vertex(){
	vec2 p=VERTEX.xz;
	float furrow=sin(p.x*19.3+.36*sin(p.y*8.6));
	VERTEX.y+=dug*(.035+.026*furrow+.014*sin(p.x*46.+p.y*28.));
	VERTEX.y+=planted*.024*cos(26.*p.y+PI);
}
void fragment(){
	vec3 soil=texture(dirt,UV).rgb;
	vec3 dry=vec3(.132,.082,.042);
	vec3 turned=vec3(.091,.039,.017);
	float damp=smoothstep(.03,.94,watered+soil.r*.22);
	ALBEDO=mix(dry,turned,dug)*(.59+soil.r*4.6)*(1.-.53*damp);
	ROUGHNESS=mix(.96,.588,damp);
	SPECULAR=.26+.29*damp;
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=1.23;
}
