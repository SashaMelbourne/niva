# Render every property from the gameplay camera for visual review.
extends SceneTree
var game
var frame:=0
var prefix:="house"
var shots: Array=[]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/houses"))
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("_plan")

func _plan() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prefix="):prefix=arg.trim_prefix("--prefix=")
	shots.append([game.car.position,16.,"road"])
	for i in game.land.lots.size():
		var lot: Array=game.land.lots[i]
		var point:=Vector3(lot[0],game.land.at(lot[0],lot[1]),lot[1])
		shots.append([point+Vector3(-1.7,1.3,0.),22.,str(i)])
		if i in [0,2,3,7,9]:
			shots.append([point+Vector3(2.4,2.4,1.1),11.2,"close"+str(i)])
		if i in [0,1,6]:shots.append([point+Vector3(9.*float(lot[2]),1.,0.),13.5,"yard"+str(i)])

	if OS.get_cmdline_user_args().has("--rooms"):shots.clear()
	for i in game.village.rooms.size():
		var room=game.village.rooms[i]
		shots.append([room.position+Vector3(.14,1.48,0.),2.79,"room"+str(i)])
		shots.append([room.position+Vector3(.14,1.48,0.),6.11,"lit"+str(i)])
	if OS.get_cmdline_user_args().has("--walk-up"):
		shots.clear()
		game.car.hold_for_driver(true)
		game.driver.state=game.driver.WALKING
		for i in [1,4,0]:
			var room=game.village.rooms[i]
			for k in [0,1]:
				shots.append([Vector3.INF,5.25 if k==0 else 3.75,"walk"+str(i)+str(k),room.position])

func _process(_dt: float) -> bool:
	if shots.is_empty():return false
	if frame/9>=shots.size():return true
	var shot: Array=shots[frame/9]
	if frame%9==0:
		if shot.size()>3:
			var spot: Vector3=shot[3]+Vector3(1.05,0.,.04)
			spot.y=game.land.at(spot.x,spot.z)
			game.driver.position=spot
			game.driver.rotation.y=-PI*.5
			game.driver.reset_physics_interpolation()
			game.focal=spot+Vector3.UP*.86
		game.photo_center=shot[0]
		game.zoom=shot[1]
		game.cam.size=shot[1]
	if frame%9==7:game._shot("houses/"+prefix+shot[2])
	frame+=1
	return false
