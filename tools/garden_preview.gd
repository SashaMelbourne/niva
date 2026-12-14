# Recorded from gameplay. Cut between the home and the back yard, then
# advance only the vegetable growing clock near the end of the clip.
extends SceneTree
var frame:=0
var game

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)

func walk(x: float,z: float) -> void:
	for a in ["forward","back","left","right"]:Input.action_release(a)
	var stick:=Vector3(x,0,z).rotated(Vector3.UP,-PI/4.)
	if absf(stick.x)>.01:Input.action_press("left" if stick.x<0. else "right",absf(stick.x))
	if absf(stick.z)>.01:Input.action_press("forward" if stick.z<0. else "back",absf(stick.z))

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var d=game.driver
	var h=d.home
	var garden=d.garden
	var bed=garden.beds[1]
	match frame:
		0:
			if not garden.save_path.is_empty():
				push_error("Use --garden-video for a disposable garden")
				return true
			game.car.hold_for_driver(true)
			d.state=d.WALKING
			d.position=h.threshold+Vector3(1.411,-.466,0.)
			d.rotation.y=-PI/2.
			d.reset_physics_interpolation()
			game.focal=d.position+Vector3.UP*.96
			game.cam.size=8.
			game.zoom=8.
		41:d.action=true
		50:game.zoom=12.
		63:walk(-1.,0.)
		76:walk(0.,-1.)
		146:walk(-1.,0.)
		183:walk(0.,0.)
		188:
			if not h.inside or (d.position-h.position).length()>1.39:push_error("Doorway blocked")
		206:game._shot("interior-overview")
		267:game._shot("icon-corner")
		294:
			h.cross_door(d)
			game.photo_center=Vector3.INF
			d.position=bed.position+Vector3(.302,.046,-.899)
			d.rotation.y=.0
			d.reset_physics_interpolation()
			game.focal=d.position+Vector3.UP*.78
			game.cam.size=6.1
			game.zoom=6.1
		297:game.overlay.visible=true
		320,438,520,684:d.action=true
		418:garden.crop=1
		563:game._shot("watering")
		641:
			if bed.stage!=bed.WET:push_error("Missing irrigation")
			game.zoom=4.78
		756:
			if garden.stores[1]!=1:push_error("No harvest")
			game.muted_for_exit=true
			if game.audio:game.audio.silence()
			print("GARDEN PASS")
	if frame>=208 and frame<294:
		var t:=smoothstep(208.,272.,frame)
		game.zoom=lerpf(9.9,3.98,t)
		game.photo_center=h.position+Vector3(0.,.92,.59).lerp(Vector3(-2.844,1.42,-1.718),t)
	if frame>=641 and frame<681:bed.tick(3.21)
	frame+=1
	return false
