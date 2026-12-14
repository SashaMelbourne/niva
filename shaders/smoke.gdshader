shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),
	vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float v=1.-smoothstep(.0,1.,length(p)+.067*sin(19.*p.x+sin(11.*p.y)));
	ALBEDO=vec3(.46,.475,.48);
	ALPHA=v*.14*COLOR.a;
}
