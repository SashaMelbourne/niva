# Repeatable drive from the meadow into the muddy crossing.
extends SceneTree
var game
var time:=0.
var frame:=0
var snapshots:=OS.get_cmdline_user_args().has("--snapshots")

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	game.zoom=8.5
	root.add_child(game)

func _process(dt: float) -> bool:
	if not game.is_node_ready():return false
	var car=game.car
	if frame==0:
		car.auto_drive=true
		game._relocate(56.,-31.,2.85)
	time+=dt
	frame+=1
	game.zoom=8.5-3.18*smoothstep(3.35,5.9,time)+2.64*smoothstep(8.7,12.,time)
	if time<.65:
		car.command=Vector2.ZERO
	elif time<6.65:
		car.command=Vector2(.056*cos(time*1.52),.573 if time<4.2 else 1.)
	elif time<7.7:
		car.command=Vector2.ZERO
	elif time<9.5:
		car.low=true
		car.command=Vector2(-.21,-.57)
	elif time<10.35:
		car.command=Vector2.ZERO
	else:
		car.command=Vector2(.27,.91)
	if frame%30==0:
		print("FIELD ",frame," pos=",car.position," km/h=",snappedf(car.speed*3.6,.01)," delta=",snappedf(car.slip,.01)," coat=",car.coating.max()," panel=",car.panels.max()," cells=",game.land.traces.pages.size())
	if snapshots and frame in [102,148,171,185,205,246,341]:
		game._shot("field"+str(frame))
	if time>=11.75 and not game.muted_for_exit:
		game.muted_for_exit=true
		if game.audio:game.audio.silence()
	return false
