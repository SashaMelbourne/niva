# Accelerated simulation with the Niva parked by the house.
extends SceneTree

var game
var failed:=false

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		if not failed:push_error(message)
		failed=true

func _run() -> void:
	var animals=game.animals
	var walkers: Array=[]
	var origins: Array[Vector2]=[]
	var ranges: Array[float]=[]
	var water_changes:=0
	var spread:=0.
	var clearance:=100.
	for a in animals.herd:
		if a.kind<animals.DOG:continue
		walkers.append(a)
		origins.append(a.pos)
		ranges.append(0.)
	var car:=Vector2(game.car.position.x,game.car.position.z)
	var shore:=Vector2(58.,-54.)
	var lake:=Vector2(59.,-67.)
	check(animals.paths.route(shore,lake,false).is_empty(),"Pet route into water")
	check(not animals.paths.route(shore,lake,true).is_empty(),"No route between shore and pond")
	check(not animals.paths.clear(Vector2(-13.,0.),true),"House is walkable")
	check(not animals.paths.clear(Vector2(-4.26,-1.),false),"Fence is walkable")
	check(animals.paths.clear(Vector2(-4.26,3.),false),"Gate blocked")
	for tick in 4800:
		var floating:=0
		for a in walkers:
			if a.swimming:floating+=1
		animals._process(1./16.)
		var current:=0
		for i in walkers.size():
			var a=walkers[i]
			if a.swimming:
				current+=1
				check(animals.paths.by_pond(a.pos),"Swimming on dry ground")
			check(animals.paths.clear(a.pos,a.kind==animals.GOOSE),"Blocked cell at "+str(a.pos))
			if a.leader:spread=maxf(spread,a.pos.distance_to(a.leader.pos))
			clearance=minf(clearance,car.distance_to(a.pos))
			ranges[i]=maxf(ranges[i],a.pos.distance_to(origins[i]))
		water_changes+=absi(current-floating)
		if tick%480==0:
			var positions: Array[Vector2i]=[]
			for a in walkers:
				if not a.leader:positions.append(Vector2i(a.pos.round()))
			print("SECONDS ",tick/16.," leaders ",positions," swimming ",current)
	print("DISTANCES ",PackedFloat32Array(ranges)," shore ",water_changes," max flock spread ",spread," car distance ",clearance)
	for r in ranges:check(r>10.,"Animal did not leave its starting area")
	check(clearance>2.,"Animal on the parked car")
	check(spread<9.,"Separated flock")
	check(water_changes>0,"Geese never crossed the shoreline")
	print("ROAMING ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
