shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex(){
	// Upright wisps even as the mug tilts.
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],vec4(0.,1.,0.,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float y=1.-UV.y;
	float x=UV.x-.5;
	float t=TIME*2.7;
	float trail=x-.13*y*sin(9.*y-t)-.053*sin(14.*y-t*.85);
	float w=.037+.15*y;
	float density=exp(-trail*trail/(w*w))+.6*exp(-pow(abs((trail+.135)/w),2.));
	ALBEDO=vec3(1.,.853,.674);
	ALPHA=.21*density*smoothstep(0.,.11,y)*(1.-smoothstep(.18,.98,y));
}
