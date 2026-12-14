# Fixed-camera pass over the two pools just outside the house.
extends SceneTree
var game
var frame:=0
var peak:=0.

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	game.zoom=8.6
	root.add_child(game)

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	if frame==0:
		game.car.auto_drive=true
		game._relocate(-1.54,1.9,PI)
		game.cam.size=8.6
		game.cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	frame+=1
	game.car.command=Vector2(0.,.66 if frame>21 else 0.)
	peak=maxf(peak,game.car.wake_left)
	if frame in [20,85,96,109,153]:
		game._shot("pool"+str(frame))
		print("POOL ",frame," pos=",game.car.position," wake=",game.car.wake_left)
	if frame==165:
		print("POOL WAKE ",peak)
		quit(0 if peak>.5 else 1)
	return false
