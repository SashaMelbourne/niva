# Check street access, the solid walls behind the windows, and prop contact.
extends SceneTree
var game
var failed:=false

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed=true

func _run() -> void:
	var paths=game.animals.paths
	for i in 10:
		var lot: Array=game.land.lots[i]
		var point:=Vector2(lot[0],lot[1])
		var street:=Vector2(-lot[2]*8.74,0.)
		check(not paths.clear(point,false),"Open house "+str(i))
		check(not paths.clear(point+street+Vector2(0.,-3.),false),"Missing fence "+str(i))
		check(paths.clear(point+street+Vector2(0.,3.12),false),"Blocked gate "+str(i))
	var counts: Array[int]=[0,0,0]
	var error:=0.
	for room in game.village.rooms:
		counts[room.activity]+=1
		var rig=room.rig
		room.clock=0.
		room._animate()
		var start: Vector3=room.prop.position
		var table: Vector3=room.mug.position
		if room.activity==room.TEA:
			for n in 60:
				room.clock=n*.085
				room._animate()
				var hand: Vector3=rig.model.transform*rig.bones.get_bone_global_pose(rig.indices.hand_L).origin
				var goal: Vector3=room.mug.position+Vector3(.143,-.03,-.04)
				error=maxf(error,hand.distance_to(goal))
				if n==30:check(room.mug.position.y>table.y+.2,"Tea never reaches face")
			check(room.mug.position.is_equal_approx(table),"Cup did not return to table")
		else:
			room.clock=5.1
			room._animate()
			check(room.prop.position.distance_to(start)>.05,"Stationary book or spoon")
	check(counts==[2,1,2],"Missing evening activities")
	check(error<.028,"Loose cup grip")
	print("rooms=",counts," wrist deviation=",error)
	print("HOUSES ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
