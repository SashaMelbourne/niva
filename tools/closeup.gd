# Recorded from the game scene, with the regular driving demonstration.
extends SceneTree

var game
var time:=0.

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	game.zoom=5.1
	root.add_child(game)

func _process(delta: float) -> bool:
	time+=delta
	if not game.is_node_ready():return false
	game.zoom=lerpf(5.1,14.7,smoothstep(4.0,8.0,time))-7.2*smoothstep(11.,14.65,time)
	if time>=14.8 and not game.muted_for_exit:
		game.muted_for_exit=true
		game.audio.silence()
	return false
