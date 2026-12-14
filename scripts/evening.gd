# Small real rooms in the visible gables. All furniture and bones are in
# window coordinates, with the plaster face at X=0 and the floor at Y=0.
extends Node3D
enum { TEA, READING, COOKING }
var activity: int
var rig:=preload("res://scripts/driver_pose.gd").new()
var clock:=0.
var mug:=Node3D.new()
var prop:=Node3D.new()
var glow:=OmniLight3D.new()
var pivot:=Vector3(-.524,.484,-.808)
var detail: Node3D
var mug_lift:=0.
var awake:=true
var palette: Dictionary={}
var cube:=BoxMesh.new()

func _material(color: String,power:=.0) -> StandardMaterial3D:
	var key:=color+str(power)
	if not palette.has(key):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=.71
		if power>0.:
			mat.emission_enabled=true
			mat.emission=Color(color)
			mat.emission_energy_multiplier=power
		palette[key]=mat
	return palette[key]

func _piece(parent: Node3D,mesh: Mesh,p: Vector3,size: Vector3,color: String,power:=.0) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh
	piece.position=p
	piece.scale=size
	piece.material_override=_material(color,power)
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func _box(p: Vector3,size: Vector3,color: String,power:=.0) -> MeshInstance3D:
	return _piece(detail,cube,p,size,color,power)

func _round(parent: Node3D,p: Vector3,size: Vector3,col: String,taper:=1.) -> void:
	var shape:=CylinderMesh.new()
	shape.radial_segments=14
	shape.rings=0
	shape.height=1.
	shape.top_radius=.5*taper
	shape.bottom_radius=.5
	_piece(parent,shape,p,size,col)

func setup(id: int,w: float,h: float,y: float,fabric: String) -> void:
	activity={1:READING,2:TEA,5:COOKING,7:TEA,9:COOKING}[id]
	clock=fmod(1.973*id,6.)
	detail=Node3D.new()
	add_child(detail)
	# Behind the glass a warm wall, picture frame and shelf stay visible
	# while the small props and skinned visitor are culled at street scale.
	detail.position.x=.136
	_piece(self,cube,Vector3(-2.21,1.37,0.),Vector3(.09,2.77,5.32),"d49b64",.93)
	_piece(self,cube,Vector3(-1.131,.024,0.),Vector3(2.28,.092,5.51),"9b593c",.48)
	_piece(self,cube,Vector3(-1.105,1.33,-2.14),Vector3(2.235,2.65,.071),"c08356",.82)
	_box(Vector3(-1.95,.927,-.61),Vector3(.41,.069,2.29),"644732")
	for i in 6:
		_round(detail,Vector3(-1.916,1.063,-1.47+.314*i),Vector3(.149,.22,.141),["bdd1b7","7e6540","b77236"][i%3])
	_box(Vector3(-.946,1.208,-2.068),Vector3(.69,.561,.055),"774b2b")
	_box(Vector3(-.946,1.21,-2.025),Vector3(.589,.465,.05),"cec199")
	# A single layer for glass, sheer lace and side drapes avoids
	# sorting multiple overlapping translucent planes in reflection views.
	var pane:=MeshInstance3D.new()
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(w,h)
	pane.mesh=sheet
	pane.rotation.y=PI*.5
	pane.position=Vector3(.128,y,0.)
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint:=ShaderMaterial.new()
	tint.shader=preload("res://shaders/window.gdshader")
	tint.set_shader_parameter("fabric",Color(fabric))
	pane.material_override=tint
	add_child(pane)
	glow.position=Vector3(-.712,1.903,-.135)
	glow.light_color=Color("ffb55f")
	glow.light_energy=3.48
	glow.omni_range=3.06
	glow.light_specular=.28
	add_child(glow)
	# Table, chair and the objects used during the action.
	var top:=.775 if activity!=COOKING else .891
	_box(Vector3(-.73,top-.034,-.016),Vector3(1.12,.068,.878),"a96b38")
	_box(Vector3(-.706,top,-.077),Vector3(1.048,.024,.715),"cfb583")
	_box(Vector3(-.59,.41,-.887),Vector3(.475,.097,.475),"634833")
	_box(Vector3(-.59,.749,-1.125),Vector3(.478,.654,.074),"774933")
	detail.add_child(mug)
	detail.add_child(prop)
	_round(mug,Vector3.ZERO,Vector3(.111,.129,.114),"f0e2bc",1.14)
	_round(mug,Vector3.UP*.065,Vector3(.101,.004,.101),"56331d")
	_round(mug,Vector3.UP*.018,Vector3(.124,.016,.124),"4a7272")
	var hoop:=TorusMesh.new()
	hoop.outer_radius=.055
	hoop.inner_radius=.036
	hoop.rings=12
	hoop.ring_segments=5
	_piece(mug,hoop,Vector3(.072,0.,0.),Vector3.ONE,"e1dabe").rotation.x=PI*.5
	mug.position=Vector3(-.397,top+.079,-.251)
	if activity==TEA:
		_round(detail,Vector3(-.717,top+.033,-.126),Vector3(.279,.034,.279),"e3dfc5")
		_round(detail,Vector3(-.727,top+.127,.121),Vector3(.207,.182,.207),"8c4830",.64)
		_round(detail,Vector3(-.727,top+.23,.121),Vector3(.156,.035,.156),"633b29")
		_round(detail,Vector3(-.727,top+.257,.121),Vector3(.046,.036,.046),"423229")
	elif activity==READING:
		mug.position.z=.214
		prop.position=Vector3(-.531,.91,-.293)
		prop.rotation.x=-.58
		for s: float in [-1.,1.]:
			var cover:=_piece(prop,cube,Vector3(.111*s,.0,0.),Vector3(.229,.039,.334),"743b28")
			cover.rotation.z=.237*s
			var paper:=_piece(prop,cube,cover.position+Vector3.UP*.03,Vector3(.216,.027,.311),"f3deaf")
			paper.rotation.z=cover.rotation.z
	else:
		pivot=Vector3(-.421,.704,-.764)
		mug.position.z=.193
		_round(detail,Vector3(-.5,top+.123,-.211),Vector3(.372,.222,.372),"6c8882")
		_round(detail,Vector3(-.5,top+.239,-.211),Vector3(.386,.018,.386),"494238")
		_round(prop,Vector3.ZERO,Vector3(.024,.409,.024),"94542f")
		prop.rotation.z=-.164
	if activity!=READING:
		var steam:=MeshInstance3D.new()
		var wisps:=QuadMesh.new()
		wisps.size=Vector2(.162,.221) if activity==TEA else Vector2(.275,.345)
		steam.mesh=wisps
		steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var vapor:=ShaderMaterial.new()
		vapor.shader=preload("res://shaders/steam.gdshader")
		vapor.render_priority=-1
		steam.material_override=vapor
		if activity==TEA:
			mug.add_child(steam)
			steam.position.y=.173
		else:
			detail.add_child(steam)
			steam.position=Vector3(-.5,1.301,-.211)
	rig.setup_model(detail)
	var knit: Vector3={1:Vector3(1.16,3.8,2.93),2:Vector3(5.4,1.13,.77),5:Vector3(1.27,2.91,4.76),
		7:Vector3(3.26,1.1,2.74),9:Vector3(3.88,2.43,1.24)}[id]
	for mesh in rig.model.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override is ShaderMaterial:
			mesh.material_override.set_shader_parameter("jumper",knit)
		else:mesh.visible=false
	rig.model.scale=Vector3.ONE*.93
	rig.model.position=pivot-Vector3.UP*.9381*.93
	_animate()


var elapsed:=0.

func _process(dt: float) -> void:
	clock+=dt
	elapsed+=dt
	if elapsed<1./30.:return
	elapsed=fmod(elapsed,1./30.)
	if awake:_animate()

func set_nearby(close: bool) -> void:
	if close==awake:return
	awake=close
	detail.visible=awake
	glow.visible=awake
	if awake:_animate()

func _animate() -> void:
	var t:=fposmod(clock,8.2)
	rig.bones.reset_bone_poses()
	var rest:=Vector3(-.792,.834,-.317)
	var wrist: Vector3
	var gaze:=.24+.046*sin(clock*1.72)
	var turn:=sin(.92*clock)*.114
	var lean:=.136+.023*sin(clock*2.)
	if activity==TEA:
		mug_lift=smoothstep(.86,2.14,t)-smoothstep(3.,4.47,t)
		var tilt:=smoothstep(2.06,2.55,t)-smoothstep(2.91,3.54,t)
		mug.position=Vector3(-.397,.854,-.251).lerp(Vector3(-.524,1.084,-.556),mug_lift)
		mug.position.y+=.057*sin(PI*mug_lift)
		mug.rotation.x=-.56*tilt
		wrist=mug.position+Vector3(.143,-.03,-.04)
		gaze-=.38*tilt
		turn*=1.-mug_lift
		lean-=.052*tilt
	elif activity==READING:
		var adjust:=smoothstep(4.,4.92,t)-smoothstep(6.23,7.,t)
		prop.position.y=.91+.094*adjust
		prop.rotation.x=-.58-.18*adjust
		wrist=prop.position+Vector3(.218,-.024,-.094)
		rest=prop.position+Vector3(-.214,-.036,-.104)
		gaze=.48-.32*adjust
		turn=.154*sin(2.11*clock)
	else:
		var a:=clock*2.85+.36*sin(clock*1.6)
		prop.position=Vector3(-.5+.09*cos(a),1.236+.014*cos(2.*a),-.211+.094*sin(a))
		prop.rotation.x=.175*sin(a)
		prop.rotation.z=-.235+.165*cos(a)
		wrist=prop.transform*Vector3(.078,.127,-.078)
		rest=Vector3(-.766,1.067,-.322)
		lean=.287+.038*cos(a)
		gaze=.33+.07*sin(clock*1.41)
	rig._rotate("spine",Vector3.RIGHT,lean)
	rig._rotate("neck",Vector3.RIGHT,gaze)
	rig._rotate("head",Vector3.UP,turn)
	var local:=rig.model.transform.affine_inverse()
	for side: int in [1,-1]:
		var suffix:="_L" if side==1 else "_R"
		if activity!=COOKING:
			var foot:=pivot+Vector3(.128*side,.091-pivot.y,.34)
			rig.reach_local("thigh"+suffix,"calf"+suffix,"foot"+suffix,local*foot,Vector3(.1*side,1.,1.))
		var goal:=wrist if side==1 else rest
		rig.reach_local("upperarm"+suffix,"forearm"+suffix,"hand"+suffix,local*goal,Vector3(.58*side,-1.,-.14))
		var direction:=Vector3(-.74*side,.165,.67)
		if side==1 and activity==TEA:direction=mug.position-wrist
		rig._orient(rig.indices["hand"+suffix],direction)
		for digit in ["index","middle","ring","pinky"]:
			for k in range(1,4):
				rig._rotate(digit+"_0"+str(k)+suffix,Vector3.RIGHT,-.65 if side==1 else -.25)
