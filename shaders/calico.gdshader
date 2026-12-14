shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int pattern = 0;
varying vec3 local;
void vertex() { local=VERTEX; }

void fragment() {
	vec2 uv = vec2(local.x + local.z * .43, local.y);
	float grain = fract(sin(dot(floor(uv*750.),vec2(23.61,18.43)))*8371.772);
	vec3 dye = vec3(.025,.036,.089);
	if (pattern != 2) {
		vec2 repeat_uv=uv*(pattern==0 ? 21. : 17.);
		repeat_uv.x+=.5*mod(floor(repeat_uv.y),2.);
		vec2 petal=fract(repeat_uv)-.5;
		float t=atan(petal.y,petal.x);
		float edge=length(petal)-.046*cos(t*5.);
		float ink=1.-smoothstep(.115,.155,edge);
		ink*=1.-smoothstep(.006,.021,fwidth(uv.x)+fwidth(uv.y));
		dye=pattern==0 ? mix(vec3(.33,.039,.037),vec3(.73,.46,.31),ink)
			: mix(vec3(.82,.76,.615),vec3(.1,.146,.221),ink);
	}
	ALBEDO=dye*(.9+.2*grain);
	ROUGHNESS=.88;
}
