# All distances are in metres, relative to the standing player's feet.
extends RefCounted

var contact:=Vector3.ZERO
var reach_error:=0.

func _absolute(rig,name: String,basis: Basis) -> void:
	var skeleton: Skeleton3D=rig.bones
	var index: int=rig.indices[name]
	var parent:=skeleton.get_bone_global_pose(skeleton.get_bone_parent(index)).basis
	skeleton.set_bone_pose_rotation(index,(parent.inverse()*basis).orthonormalized().get_rotation_quaternion())

func _palm(rig,sign_side: float,tip: Vector3,direction: Vector3,pole: Vector3) -> void:
	var suffix:="_L" if sign_side>0. else "_R"
	var fingers:=direction.normalized()
	var normal:=Vector3.DOWN.slide(fingers).normalized()
	var wrist:=tip-normal*.024-fingers*.076
	rig.reach_local("upperarm"+suffix,"forearm"+suffix,"hand"+suffix,wrist/rig.SCALE,pole)
	# Roll the forearm with the palm. Local +Y follows the fingers, while
	# mirrored hands have opposite palm normals on their local X axes.
	var palm_x:=normal*sign_side
	var palm:=Basis(palm_x,fingers,palm_x.cross(fingers))
	var lower: Basis=rig.bones.get_bone_global_pose(rig.indices["forearm"+suffix]).basis
	var axis:=lower.y.normalized()
	var roll:=lower.x.signed_angle_to(palm.x.slide(axis).normalized(),axis)
	_absolute(rig,"forearm"+suffix,Basis(axis,.73*roll)*lower)
	_absolute(rig,"hand"+suffix,palm)
	for finger in ["middle","ring","pinky"]:
		rig._rotate(finger+"_01"+suffix,Vector3.RIGHT,-.074)
	rig._rotate("thumb_01"+suffix,Vector3.FORWARD,-.24*sign_side)

func apply(body,animal,side: float,bend: float,seconds: float,dog: bool) -> void:
	var rig=body.rig
	var skeleton: Skeleton3D=rig.bones
	var idle: Array[Quaternion]=rig._rotations()
	var root:=skeleton.get_bone_pose_position(rig.indices.hips)
	skeleton.reset_bone_poses()
	# Stroke with the grain, then lift the hand on the shorter return.
	var t:=fposmod(seconds/(1.46 if dog else 1.28),1.)
	var u:=smoothstep(.0,.62,t)-smoothstep(.62,1.,t)
	var lift:=sin(PI*smoothstep(.62,1.,t))
	var height: float=(.813 if dog else .414)*animal.size
	var along:=lerpf(.31,-.105 if dog else -.224,u)
	# Midline profiles sampled on Dog.glb and Cat.glb, including the arch
	# added in animals.gdshader. Stay just behind the moving ears.
	var back:=.779+.049*smoothstep(.04,.27,along)+.047*smoothstep(.27,.37,along)
	if not dog:
		back=.719+.033*smoothstep(-.1,.22,along)+.145*smoothstep(.206,.35,along)
		back+=.065*(1.-smoothstep(.07,.38,absf(along)))*animal.affection
	contact=animal.mesh.to_global(Vector3(0.,back,along)*height/animal.size)
	var goal: Vector3=body.to_local(contact)
	goal.y+=.058*lift+.085*(1.-smoothstep(.46,1.,bend))
	var breath:=.006*sin(seconds*3.1)
	var hip:=Vector3(side*.022,(.412 if dog else .365)+breath,-.108)
	skeleton.set_bone_pose_position(rig.indices.hips,hip/rig.SCALE)
	rig._rotate("hips",Vector3.RIGHT,.16)
	rig._rotate("spine",Vector3.RIGHT,(.42 if dog else .61)+.055*u)
	rig._rotate("chest",Vector3.RIGHT,.114)
	rig._rotate("neck",Vector3.RIGHT,.035 if dog else .186)
	rig._rotate("head",Vector3.UP,side*(.42-.26*u))
	for s: float in [1.,-1.]:
		var suffix:="_L" if s>0. else "_R"
		var foot:=Vector3(.158*s,.078,-.067 if s==side else .025)
		var ground: Vector3=body.to_global(foot)
		foot.y+=clampf(body.land.at(ground.x,ground.z)-body.position.y,-.06,.06)
		rig.reach_local("thigh"+suffix,"calf"+suffix,"foot"+suffix,foot/rig.SCALE,Vector3(.57*s,.12,1.))
		var rest:=skeleton.get_bone_global_rest(rig.indices["foot"+suffix]).basis
		_absolute(rig,"foot"+suffix,Basis(Vector3.UP,s*.28)*rest)
		if s==side:
			_palm(rig,s,goal,Vector3(.24*s,-.12 if dog else -.24,1.),Vector3(s*.87,-.84,-.63))
		else:
			var knee:=skeleton.get_bone_global_pose(rig.indices["calf"+suffix]).origin
			_palm(rig,s,knee*rig.SCALE+Vector3(.016*s,.064,0.),Vector3(-.26*s,-.43,1.),Vector3(.43*s,-.65,-1.))
	var amount:=smoothstep(.0,1.,bend)
	var reach:=smoothstep(.24,1.,bend)
	skeleton.set_bone_pose_position(rig.indices.hips,root.lerp(hip/rig.SCALE,amount))
	for i in skeleton.get_bone_count():
		var name:=skeleton.get_bone_name(i)
		var limb:=name.begins_with("upperarm") or name.begins_with("forearm") or name.begins_with("hand")
		skeleton.set_bone_pose_rotation(i,idle[i].slerp(skeleton.get_bone_pose_rotation(i),reach if limb else amount))
	var wrist:=skeleton.get_bone_global_pose(rig.indices["hand_L" if side>0. else "hand_R"])
	var hand_center: Vector3=rig.model.to_global(wrist*Vector3(.024*side,.076,0.))
	reach_error=hand_center.distance_to(contact)
