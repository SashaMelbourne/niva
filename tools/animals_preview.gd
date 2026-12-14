# In-engine camera tour for review, runs at 30 fps.
extends SceneTree
var game
var frame:=0
var snapshots:=OS.get_cmdline_user_args().has("--snapshots")

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	game.zoom=6.1
	root.add_child(game)

func shot(x: float,z: float,span: float,h:=.5) -> void:
	game.photo_center=Vector3(x,game.land.at(x,z)+h,z)
	game.zoom=span
	game.cam.size=span

func centre(start: int,count: int) -> Vector2:
	var mean:=Vector2.ZERO
	for i in range(start,start+count):mean+=game.animals.herd[i].pos
	return mean/count

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var t:=frame/30.
	var car=game.car
	car.auto_drive=true
	if t<3.6:
		var p:=centre(0,2)
		shot(p.x,p.y,3.65+.26*t,.34)
	elif t<6.9:
		var p:=centre(7,3)
		shot(p.x,p.y,5.15+.34*(t-3.6))
	elif t<12.5:
		var k:=smoothstep(7.,12.,t)
		var p:=centre(2,5).lerp(Vector2(car.position.x,car.position.z),.33)
		shot(p.x,p.y,10.81+3.36*k)
		if t>7.6:car.command=Vector2(0.,.54 if t<10.75 else 0.)
	elif t<17.5:
		var k:=smoothstep(12.5,17.5,t)
		var p:=centre(10,4)
		shot(p.x,p.y,10.14-1.68*k,.71)
		if car.speed>.2:car.command=Vector2(0.,-.58)
		else:car.command=Vector2.ZERO
	else:
		if frame==525:
			car.command=Vector2.ZERO
			game._relocate(53.,-52.,.37)
		var k:=smoothstep(17.5,22.,t)
		var p:=centre(21,6)
		shot(p.x,p.y,7.53+.67*k,1.48)
	if snapshots and frame in [48,93,135,189,233,298,361,401,483,559,631]:
		game._shot("tour"+str(frame))
	if t>=21.8 and not game.muted_for_exit:
		game.muted_for_exit=true
		if game.audio:game.audio.silence()
	frame+=1
	return false
