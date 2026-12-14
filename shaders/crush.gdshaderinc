uniform int dent_count=0;
uniform vec4 dent_centres[12]; // xyz and outer radius
uniform vec4 dent_push[12]; // displacement and half-width of contact patch

vec3 folded_panel(vec3 p){
	vec3 shift=vec3(0.);
	for(int i=0;i<dent_count;i++){
		vec3 push=dent_push[i].xyz;
		float span=dent_push[i].w;
		vec3 across=cross(push,vec3(0.,1.,0.));
		across/=max(.0001,length(across));
		vec3 d=p-dent_centres[i].xyz;
		d-=across*clamp(dot(d,across),-span,span);
		d.y*=.82;
		float r=length(d)/dent_centres[i].w;
		float weight=1.-smoothstep(.0,1.,r);
		shift+=push*weight;
		// Buckled bonnet edges and quarter panels wrinkle across the impact.
		float wave=sin(16.*r+1.48*sin(p.x*6.+p.z*4.));
		shift.y+=length(push)*r*weight*.48*wave;
		shift+=push*r*weight*wave*.18;
	}
	return shift*min(1.,.39/max(.0001,length(shift)));
}

vec3 crush_offset(vec3 p){
	// Keep the lettering, frame and metal sheet on the same bent plane.
	if(p.z< -1.70 && abs(p.x)<.267 && p.y<.59){
		vec3 left=folded_panel(vec3(-.257,.51,-1.72));
		vec3 right=folded_panel(vec3(.257,.51,-1.72));
		return mix(left,right,(p.x+.257)/.514);
	}
	return folded_panel(p);
}

void crush(inout vec3 p,inout vec3 n){
	if(dent_count==0)return;
	vec3 tangent=normalize(cross(n,abs(n.y)<.9?vec3(0.,1.,0.):vec3(1.,0.,0.)))*.008;
	vec3 side=cross(n,tangent);
	vec3 shift=crush_offset(p);
	// Recompute the normal in the deformed tangent plane for paint reflections.
	vec3 a=tangent+crush_offset(p+tangent)-shift;
	vec3 b=side+crush_offset(p+side)-shift;
	n=normalize(cross(a,b));
	p+=shift;
}
