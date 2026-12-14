# Tools and pose share the player's local frame (+Z forward).
extends "res://scripts/kit.gd"
var spade:=Node3D.new()
var can:=Node3D.new()
var spray:=MultiMeshInstance3D.new()
const SPOUT:=Vector3(0.,.196,.454)
const GRIP:=Vector3(0.,.211,0.)

func build() -> void:
	setup()
	material.set_shader_parameter("focus",Vector3(200,0,200))
	add_child(spade)
	add_child(can)
	var first:=get_child_count()
	rod(Vector3(0,.189,0),Vector3(0,1.219,0),.021,"b39264",15)
	box(Vector3(0.,.122,0.),Vector3(.191,.25,.023),"646663",2)
	for s in [-1.,1.]:
		box(Vector3(.096*s,.15,.016),Vector3(.018,.19,.04),"626461",2)
	rod(Vector3(0.,.122,.016),Vector3(0.,.316,.012),.029,"484840")
	flush()
	for part in get_children().slice(first):part.reparent(spade,false)
	first=get_child_count()
	rod(Vector3.DOWN*.118,Vector3.UP*.115,.148,"729787")
	for y in [-.106,.108]:rod(Vector3.UP*y,Vector3.UP*(y+.017),.155,"486c63")
	rod(Vector3(0.,-.052,.094),SPOUT,.032,"728c84")
	rod(SPOUT-Vector3(0,.008,.01),SPOUT+Vector3(0,.009,.014),.066,"98a3a2")
	for s in [-1.,1.]:
		rod(Vector3(.112*s,.052,0),GRIP+Vector3(.111*s,0,0),.017,"46695c")
	rod(GRIP-Vector3(.122,0,0),GRIP+Vector3(.122,0,0),.022,"794e2b")
	flush()
	for part in get_children().slice(first):part.reparent(can,false)
	var drops:=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	var bead:=SphereMesh.new()
	bead.radial_segments=5
	bead.rings=2
	var water:=StandardMaterial3D.new()
	water.albedo_color=Color("82acbf")
	water.roughness=.13
	water.emission_enabled=true
	water.emission=Color("567e92")
	water.emission_energy_multiplier=.42
	bead.material=water
	drops.mesh=bead
	drops.instance_count=68
	spray.multimesh=drops
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	visible=false

func _water(t: float) -> void:
	var start:=can.transform*SPOUT
	for i in spray.multimesh.instance_count:
		var u:=fposmod(t*3.48+i*.294,1.)
		var p:=start+Vector3(.103*cos(7.*i)*u,-.041*u-(start.y-.126)*u*u,.127*u+.083*sin(3.*i)*u)
		var rot:=Basis(Vector3.RIGHT,-.21)
		spray.multimesh.set_instance_transform(i,Transform3D(rot.scaled_local(Vector3(.009,.013+.015*u,.009)),p))

func apply(player,stage: int,t: float,duration: float) -> void:
	var rig=player.rig
	var blend:=smoothstep(.0,.41,t)*(1.-smoothstep(duration-.44,duration,t))
	visible=blend>.11
	var work:=clampf((t-.36)/(duration-.76),0.,1.)
	var swing:=work*TAU*2.
	var down:=.5-.5*cos(swing)
	var digging:=stage==0
	var pouring:=stage==2
	var close:=not digging and not pouring
	var hip:=Vector3(0.,.396 if close else (.796-.115*down if digging else .833),-.102)
	var idle: Array[Quaternion]=rig._rotations()
	var skeleton: Skeleton3D=rig.bones
	var root:=skeleton.get_bone_pose_position(rig.indices.hips)
	skeleton.reset_bone_poses()
	skeleton.set_bone_pose_position(rig.indices.hips,hip/rig.SCALE)
	rig._rotate("hips",Vector3.RIGHT,.105)
	rig._rotate("spine",Vector3.RIGHT,.66 if close else (.27+.41*down if digging else .241))
	rig._rotate("chest",Vector3.RIGHT,.106)
	rig._rotate("neck",Vector3.RIGHT,.285)
	rig._rotate("head",Vector3.UP,.16*sin(swing))
	spade.visible=digging
	can.visible=pouring
	var arc: float=(work-.5)*.49
	var tilt:=smoothstep(.01,.19,work)-smoothstep(.81,.99,work)
	spray.visible=pouring and tilt>.44
	if digging:
		spade.position=Vector3(arc,.341-.325*down,.727+.059*sin(swing))
		spade.rotation.x=-.37-.185*sin(swing)
	elif pouring:
		can.position=Vector3(arc,.672-.066*tilt,.399)
		can.rotation.x=.843*tilt
		if spray.visible:_water(t)
	for s: float in [1.,-1.]:
		var suffix:="_L" if s>0. else "_R"
		var foot:=Vector3(.154*s,.078,.081*s)
		rig.reach_local("thigh"+suffix,"calf"+suffix,"foot"+suffix,foot/rig.SCALE,Vector3(.53*s,.17,1.))
		var goal: Vector3
		if digging:
			goal=spade.transform*Vector3(.062*s,.615 if s>0. else 1.033,-.023)
		elif pouring:
			goal=can.transform*(GRIP+Vector3(.073,.056,-.015) if s>0. else Vector3(-.133,.008,-.094))
		else:
			goal=Vector3(.168*sin(swing),.326+.109*(1.-down),.637+.061*down) if s>0. else Vector3(-.206,.471,.325)
		rig.reach_local("upperarm"+suffix,"forearm"+suffix,"hand"+suffix,goal/rig.SCALE,Vector3(.72*s,-.912,-.73))
		rig._orient(rig.indices["hand"+suffix],Vector3(-.594*s,-.33 if not close else -.68,.75))
		for digit in ["index","middle","ring","pinky"]:
			for k in range(1,4):rig._rotate(digit+"_0"+str(k)+suffix,Vector3.RIGHT,-.27 if close else -.704)
	skeleton.set_bone_pose_position(rig.indices.hips,root.lerp(hip/rig.SCALE,blend))
	for i in skeleton.get_bone_count():
		skeleton.set_bone_pose_rotation(i,idle[i].slerp(skeleton.get_bone_pose_rotation(i),blend))
