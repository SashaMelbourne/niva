# Sample both arms on the imported mesh, including the loop boundary.
extends SceneTree

var model:=preload("res://assets/models/Driver.glb").instantiate()
var bones: Skeleton3D
var player: AnimationPlayer
var failed:=false

func _initialize() -> void:
	root.add_child(model)
	call_deferred("_test")

func point(name: String) -> Vector3:
	return bones.get_bone_global_pose(bones.find_bone(name)).origin

func check(ok: bool, message: String) -> void:
	if not ok and not failed:
		push_error(message)
		failed=true

func check_cap(cap: MeshInstance3D,vertices: PackedVector3Array) -> void:
	# Measure the folded edge relative to the head joint, independent of the pose.
	var brim:=[INF,INF]
	var forehead:=INF
	for vertex in vertices:
		var p: Vector3=cap.transform*vertex
		if absf(p.z)<.012 and absf(p.x)>.08:
			var side:=int(p.x>0.)
			brim[side]=minf(brim[side],p.y)
		if p.z>.095 and absf(p.x)<.012:forehead=minf(forehead,p.y)
	check(absf(brim[0]-brim[1])<.003,"Cap tilted to one side")
	check(brim[0]>.01 and brim[0]<.03,"Brim should cover the tops of the ears")
	check(forehead>.055 and forehead<.08,"Brim should sit above the eyebrows")

func _test() -> void:
	bones=model.find_children("*","Skeleton3D",true,false)[0]
	player=model.find_children("*","AnimationPlayer",true,false)[0]
	var parts: Dictionary={}
	for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var arrays:=node.mesh.surface_get_arrays(0)
		var part:=node.mesh.surface_get_material(0).resource_name
		parts[part]=node
		check(arrays[Mesh.ARRAY_TEX_UV].size()==arrays[Mesh.ARRAY_VERTEX].size(),"Missing UVs on "+part)
		if part=="Шерсть":
			check(node.get_parent() is BoneAttachment3D and node.get_parent().bone_name=="head","Cap detached from head")
			check_cap(node,arrays[Mesh.ARRAY_VERTEX])
		else:
			check(node.skin!=null and arrays[Mesh.ARRAY_BONES]!=null,"Missing skin on "+part)
		if part=="Outfit":
			check(arrays[Mesh.ARRAY_TEX_UV2]!=null,"Missing jacket seam coordinates")
		if part=="Face":
			check(arrays[Mesh.ARRAY_INDEX].size()/3<50000,"Head mesh is not optimized")
	check(parts.has_all(["Hands","Face","Outfit","Trim","Шерсть"]),"Incomplete driver mesh")
	for clip in ["idle","walk"]:
		player.play(clip)
		var frames:=roundi(player.current_animation_length*30.)
		for side in ["_L","_R"]:
			var first:=Vector3.ZERO
			var prev:=Vector3.ZERO
			var front:=-INF
			var rear:=INF
			var opposite:=0.
			for i in range(frames+1):
				player.seek(i/30.,true)
				var hand:=point("hand"+side)
				var wrist:=hand-point("hips")
				var elbow:=point("forearm"+side)
				var bend:=(elbow-point("upperarm"+side)).angle_to(hand-elbow)
				check(absf(wrist.x)<.32 and wrist.y<.03,"Wrist too high or far from hip")
				check(bend>.09 and bend<.98,"Elbow locked or folded")
				var knuckle:=point("index_01"+side)
				var middle:=point("index_02"+side)
				var fingertip:=point("index_03"+side)
				check((middle-knuckle).angle_to(fingertip-middle)>.38,"Fingers straight")
				if i==0:first=hand
				else:check(hand.distance_to(prev)<.05,"Hand jumped between frames")
				prev=hand
				front=maxf(front,wrist.z)
				rear=minf(rear,wrist.z)
				opposite+=wrist.z*(point("foot"+side)-point("hips")).z
			check(first.distance_to(prev)<.003,"Open loop")
			if clip=="walk":
				check(front-rear>.16 and opposite<0.,"Arm swing out of phase")
			else:
				check(front-rear<.08,"Hands swinging while standing")
				var stance:=point("foot_L").x-point("foot_R").x
				check(stance>.22 and stance<.39,"Idle feet too close together or spread apart")
	print("GAIT ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
