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

func _test() -> void:
	bones=model.find_children("*","Skeleton3D",true,false)[0]
	player=model.find_children("*","AnimationPlayer",true,false)[0]
	var has_fabric_uv:=false
	var eye_vertices:=[0,0]
	for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var arrays:=node.mesh.surface_get_arrays(0)
		if arrays[Mesh.ARRAY_BONES]!=null and arrays[Mesh.ARRAY_TEX_UV2]!=null:
			has_fabric_uv=arrays[Mesh.ARRAY_TEX_UV2].size()==arrays[Mesh.ARRAY_VERTEX].size()
			for i in arrays[Mesh.ARRAY_TEX_UV2].size():
				if arrays[Mesh.ARRAY_TEX_UV2][i].x>1.7:
					eye_vertices[int(arrays[Mesh.ARRAY_VERTEX][i].x>0.)]+=1
	check(has_fabric_uv,"Driver clothing lost its bind-space UVs")
	check(eye_vertices[0]>0 and eye_vertices[1]>0,"Missing iris coordinates")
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
