// Same padded tiles and rolling window as scripts/tracks.gd.
uniform sampler2DArray wheel_marks : filter_linear, repeat_disable;
uniform vec2 mark_center;
vec4 track_at(vec2 p){
	vec2 key=floor(p*.125);
	vec2 local=key-mark_center;
	if(any(lessThan(local,vec2(-7.)))||any(greaterThanEqual(local,vec2(7.))))return vec4(0.);
	vec2 uv=(fract(p*.125)*256.+2.)/260.;
	vec2 slot=mod(key,14.);
	return textureLod(wheel_marks,vec3(uv,slot.y*14.+slot.x),0.);
}
