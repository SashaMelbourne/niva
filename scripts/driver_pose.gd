# Character coordinates face +Z. All contact targets below are measured from
# the road in the Niva's local frame, so the grip follows the physical wheel.
extends RefCounted

const SCALE:=.948
const HIP:=Vector3(-.351,.668,.303)
const STAND:=Vector3(-1.37,0.,.476)
var model: Node3D
var bones: Skeleton3D
var player: AnimationPlayer
var indices: Dictionary={}
var car
var time:=0.
var approach_yaw:=PI*1.5
var standing: Array[Quaternion]=[]
var boarding: Array[Quaternion]=[]
var idle_root:=Vector3.ZERO
var boarding_root:=Vector3.ZERO

func setup(vehicle) -> void:
	car=vehicle
	setup_model(vehicle,true)

func setup_model(parent: Node,is_driver:=false) -> void:
	var scene:=preload("res://assets/models/Driver.glb") if is_driver else preload("res://assets/models/Resident.glb")
	model=scene.instantiate()
	parent.add_child(model)
	bones=model.find_children("*","Skeleton3D",true,false)[0]
	player=model.find_children("*","AnimationPlayer",true,false)[0]
	for clip in ["idle","walk"]:
		player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	for i in bones.get_bone_count():indices[bones.get_bone_name(i)]=i
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.extra_cull_margin=1.6
		mesh.layers=4|8 if is_driver else 4
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var mat:=mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if not is_driver and mat.albedo_texture:
			var clothes:=ShaderMaterial.new()
			clothes.shader=preload("res://shaders/driver.gdshader")
			clothes.set_shader_parameter("colour",mat.albedo_texture)
			clothes.set_shader_parameter("normal_map",mat.normal_texture)
			mesh.material_override=clothes
		elif mat.resource_name in ["Outfit","Trim"]:
			var outfit:=ShaderMaterial.new()
			outfit.shader=preload("res://shaders/outfit.gdshader")
			outfit.set_shader_parameter("colour",mat.albedo_texture)
			outfit.set_shader_parameter("normal_map",mat.normal_texture)
			outfit.set_shader_parameter("trim",mat.resource_name=="Trim")
			mesh.material_override=outfit
		elif mat.resource_name in ["Face","Hands"]:
			if mat.resource_name=="Face":mesh.lod_bias=8.
			var skin:=mat.duplicate() as StandardMaterial3D
			skin.albedo_color=Color("dfd5d0") if mat.resource_name=="Face" else Color("fff7f2")
			skin.roughness=.91
			skin.metallic=0.
			skin.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mesh.material_override=skin
		elif is_driver and mat.resource_name=="Шерсть":
			var cap:=ShaderMaterial.new()
			cap.shader=preload("res://shaders/knit.gdshader")
			mesh.material_override=cap
	# Advance with the body in physics time so shoe contacts and sounds agree.
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("idle")
	player.advance(0.)
	standing=_rotations()
	idle_root=bones.get_bone_pose_position(indices.hips)
	player.stop()
	bones.reset_bone_poses()

func _rotations() -> Array[Quaternion]:
	var result: Array[Quaternion]=[]
	for i in bones.get_bone_count():result.append(bones.get_bone_pose_rotation(i))
	return result

func walk(body: CharacterBody3D,dt: float) -> bool:
	if model.get_parent()!=body:
		model.reparent(body,false)
		model.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*SCALE),Vector3.ZERO)
		model.reset_physics_interpolation()
		player.play("idle")
		player.advance(0.)
	var speed:=body.velocity.slide(Vector3.UP).length()
	var clip:="walk" if speed>.13 else "idle"
	if player.current_animation!=clip:
		player.play(clip,.18)
		if clip=="walk":player.seek(.31)
	# Two strides in 2.7 s at the retargeted scale.
	player.speed_scale=clampf(speed/.93,.47,1.8) if clip=="walk" else 1.
	var before:=_footfall()
	player.advance(dt)
	return clip=="walk" and before!=_footfall()

func shoe_contact(suffix: String) -> Vector4:
	var ankle:=model.to_global(bones.get_bone_global_pose(indices["foot"+suffix]).origin)
	var toe:=model.to_global(bones.get_bone_global_pose(indices["toe"+suffix]).origin)
	return Vector4(ankle.x,ankle.z,toe.x,toe.z)

func print_step(land) -> bool:
	var left:=_footfall()%2==0
	var suffix:="_L" if left else "_R"
	var shoe:=shoe_contact(suffix)
	var forward:=Vector2(shoe.z-shoe.x,shoe.w-shoe.y).normalized()
	return land.step_at(Vector2(shoe.x,shoe.y)+forward*.056,forward,left)

func _footfall() -> int:
	return floori(4.*player.current_animation_position/player.current_animation_length)

func _rotate(name: String,axis: Vector3,angle: float) -> void:
	var i: int=indices[name]
	bones.set_bone_pose_rotation(i,bones.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(axis,angle))

func _orient(index: int,axis: Vector3) -> void:
	var rest:=bones.get_bone_global_rest(index).basis
	var aligned:=Basis(Quaternion(rest.y.normalized(),axis.normalized()))*rest
	var parent:=bones.get_bone_global_pose(bones.get_bone_parent(index)).basis
	bones.set_bone_pose_rotation(index,(parent.inverse()*aligned).orthonormalized().get_rotation_quaternion())

# Two-link inverse kinematics. Keep elbows below the wrists and knees above
# the pedals, preserving the original upper and lower bone lengths.
func _reach(a: String,b: String,c: String,goal: Vector3,pole: Vector3) -> void:
	var target: Vector3=model.transform.affine_inverse()*(goal-Vector3.UP*car.LIFT)
	reach_local(a,b,c,target,pole)

func reach_local(a: String,b: String,c: String,target: Vector3,pole: Vector3) -> void:
	var upper: int=indices[a]
	var lower: int=indices[b]
	var end: int=indices[c]
	var root:=bones.get_bone_global_pose(upper).origin
	var forward:=(target-root).normalized()
	var l1:=bones.get_bone_rest(lower).origin.length()
	var l2:=bones.get_bone_rest(end).origin.length()
	var d:=clampf(root.distance_to(target),absf(l1-l2)+.001,l1+l2-.001)
	var projection:=(l1*l1-l2*l2+d*d)/(2.*d)
	var side:=pole.slide(forward).normalized()
	var joint:=forward*projection+side*sqrt(maxf(.0,l1*l1-projection*projection))
	_orient(upper,joint)
	_orient(lower,forward*d-joint)
	if c.begins_with("foot"):
		var basis:=bones.get_bone_global_pose(lower).basis.inverse()*bones.get_bone_global_rest(end).basis
		bones.set_bone_pose_rotation(end,basis.orthonormalized().get_rotation_quaternion())

func pose(u: float,ground: float,dt: float) -> void:
	if model.get_parent()!=car:
		boarding=_rotations()
		boarding_root=bones.get_bone_pose_position(indices.hips)
		player.stop()
		model.reparent(car,false)
		model.reset_physics_interpolation()
	time+=dt
	bones.reset_bone_poses()
	var pivot:=smoothstep(.19,.62,u)
	var step_out:=smoothstep(.29,.807,u)
	var rise:=smoothstep(.57,.846,u)
	var crouch:=sin(PI*smoothstep(.15,.83,u))
	var hip:=HIP.lerp(STAND+Vector3.UP*HIP.y,step_out)
	hip.y=lerpf(HIP.y,ground+.9381*SCALE,rise)+.004*sin(2.27*time)
	hip.z-=crouch*.102
	var yaw:=lerp_angle(PI+.5*PI*pivot,approach_yaw,smoothstep(.71,1.,u))
	var orientation:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*SCALE)
	model.transform=Transform3D(orientation,hip-orientation*bones.get_bone_global_rest(indices.hips).origin-Vector3.UP*car.LIFT)
	_rotate("spine",Vector3.RIGHT,.15+.62*crouch-.15*rise)
	_rotate("chest",Vector3.RIGHT,.075*crouch)
	_rotate("neck",Vector3.RIGHT,-.118-.23*crouch+.1*rise)
	_rotate("head",Vector3.UP,car.steering*.41*(1.-pivot)+.34*sin(PI*pivot)+.037*sin(time*1.35))
	for sign_side: int in [1,-1]:
		var suffix:="_L" if sign_side==1 else "_R"
		var left:=sign_side==1
		var pedal:=Vector3(-.348-.108*sign_side,.5,-.344+.027*car.drive)
		var step_t:=smoothstep(.215,.66,u) if left else smoothstep(.44,.84,u)
		var planted:=STAND+Vector3(.116*sign_side,ground+.081,.015).rotated(Vector3.UP,yaw)
		var heel:=pedal.lerp(planted,step_t)
		heel.y+=sin(step_t*PI)*.157
		_reach("thigh"+suffix,"calf"+suffix,"foot"+suffix,heel,Vector3(.16*sign_side,1.,1.))
		var grip: Vector3=car.COLUMN+car.steering_wheel.basis*Vector3(-.164*sign_side,.046,-.034)
		var wrist:=grip+Vector3(0.,-.015,.051)
		var at_side:=hip+orientation*Vector3(.255*sign_side,-.035,.059)
		if left:
			var pull: Vector3=car.HINGE+car.door.basis*(Vector3(-.68,.842,.091)-car.HINGE)
			wrist=wrist.lerp(pull,smoothstep(.0,.174,u)).lerp(at_side,smoothstep(.59,.987,u))
		else:
			wrist=wrist.lerp(at_side,smoothstep(.318,.796,u))
		_reach("upperarm"+suffix,"forearm"+suffix,"hand"+suffix,wrist,Vector3(.47*sign_side,-1.,-.24))
		var grip_amount:=1.-smoothstep(.0 if left else .28,.18 if left else .56,u)
		if grip_amount>0.:
			_orient(indices["hand"+suffix],Vector3(-.23*sign_side,.24,1.))
			for digit in ["index","middle","ring","pinky"]:
				for k in range(1,4):
					_rotate(digit+"_0"+str(k)+suffix,Vector3.RIGHT,-.83*grip_amount)
		if grip_amount<1.:
			for digit in ["index","middle","ring","pinky","thumb"]:
				for k in range(1,4):
					var i: int=indices[digit+"_0"+str(k)+suffix]
					bones.set_bone_pose_rotation(i,bones.get_bone_pose_rotation(i).slerp(standing[i],1.-grip_amount))

	# Carry the actual last walking pose into boarding. On exit, ease into
	# the first idle frame before handing the skeleton to the clip player.
	if u>.8:
		var weight:=smoothstep(.8,1.,u)
		var target:=standing if boarding.is_empty() else boarding
		var root:=idle_root if boarding.is_empty() else boarding_root
		bones.set_bone_pose_position(indices.hips,bones.get_bone_pose_position(indices.hips).lerp(root,weight))
		for i in bones.get_bone_count():
			bones.set_bone_pose_rotation(i,bones.get_bone_pose_rotation(i).slerp(target[i],weight))
	elif not boarding.is_empty():
		boarding.clear()
