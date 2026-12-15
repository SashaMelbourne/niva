# Exercise the long and short routes with simulated steering, actual tyres and fuel.
extends SceneTree
var game
var a
var car
var fail:=false

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--guest-garden"):
		quit(2)
		return
	set_meta("survival",true)
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	go.call_deferred()

func go() -> void:
	await process_frame
	a=game.life
	car=game.car
	a.s.trust=2
	for route in [true,false]:
		await drive(route)
	print("FREIGHT ","FAIL" if fail else "PASS")
	quit(1 if fail else 0)

func drive(detour: bool) -> void:
	car.hold_for_driver(true)
	var start:=Vector3(-.2,a.d.land.at(0,3)+.69,3.)
	car.transform=Transform3D(Basis.IDENTITY,start)
	car.reset_physics_interpolation()
	car.auto_drive=true
	car.low=false
	car.command=Vector2.ZERO
	a.s.flags.clear()
	a.s.cargo=0.
	a.day=2 if detour else 3
	a.s.minute=420.
	a.s.fuel=6.
	if not detour:a.s.wheels.fill(1.)
	for f in 6:await physics_frame
	var q: Dictionary=a.quote("load")
	if q.lock!="":
		push_error(q.lock)
		fail=true
		return
	a.finish_order(q)
	a.sync_world()
	car.hold_for_driver(false)
	var road: PackedVector2Array=a.roads.long_way if detour else a.roads.short
	var hit: float=car.damage.total_work
	var reached:=false
	var from:=0
	for i in 14500:
		await physics_frame
		var p:=Vector2(car.position.x,car.position.z)
		var dist:=INF
		for j in range(from,mini(from+14,road.size())):
			if p.distance_to(road[j])<dist:
				dist=p.distance_to(road[j])
				from=j
		var target:=road[mini(from+3,road.size()-1)]
		var goal: Vector3=Vector3(target.x,car.position.y,target.y)-car.position
		var yaw: float=(-car.basis.z).signed_angle_to(goal.normalized(),Vector3.UP)
		car.low=not detour and p.x>3 and p.x<96
		var speed:=maxf(2.4,6.6-absf(yaw)*8.)
		if from>=road.size()-4:speed=2.2
		car.command=Vector2(clampf(yaw*1.72,-1.,1.),clampf((speed-car.speed)*.34,-.54,.5 if car.low else .92))
		if car.damage.total_work>hit:
			print("HIT ",p," ",car.damage.total_work-hit," cargo ",a.s.cargo)
			hit=car.damage.total_work
		if i%1200==0:print("PROGRESS ",i," ",p," ",from," ",car.speed," fuel ",a.s.fuel)
		if p.distance_to(road[-1])<2.8:
			reached=true
			break
		if a.s.fuel<=0.:break
	car.command=Vector2.ZERO
	car.hold_for_driver(true)
	var unload: Dictionary=a.quote("unload")
	var ok: bool=reached and unload.lock=="" and unload.pay>480 and a.s.fuel<5. and a.s.fuel>0. and a.s.cargo>0. and car.tread<(.72 if detour else 1.)
	print("RESULT detour ",detour," reached ",reached," paid ",unload.pay," fuel used ",6.-a.s.fuel," tyres ",car.tread," pos ",car.position," lock ",unload.lock)
	if ok:a.finish_order(unload)
	else:fail=true
