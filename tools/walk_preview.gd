# Close-up of normal input, footfalls and the handoff from the car rig.
extends SceneTree

var game
var frame:=0
var start: Vector3

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	game.zoom=4.2
	root.add_child(game)

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var driver=game.driver
	match frame:
		5:driver.action=true
		82:
			start=driver.position
			Input.action_press("right")
		145:Input.action_press("back")
		179:Input.action_release("right")
		212:Input.action_release("back")
		242:
			if not driver.on_foot() or start.distance_to(driver.position)<4.:
				push_error("Walk blocked")
				return true
			Input.action_press("left")
		301:Input.action_press("forward")
		340:Input.action_release("left")
		390:Input.action_release("forward")
		409:
			game.muted_for_exit=true
			if game.audio:game.audio.silence()
			print("WALK PASS")
	game.zoom=4.2-1.6*smoothstep(29.,81.,frame)-.36*smoothstep(143.,195.,frame)+1.5*smoothstep(287.,401.,frame)
	frame+=1
	return false
