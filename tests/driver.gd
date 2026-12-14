# Repeatable at 30 frames per second. Exercises the same E, steering and
# walking controls as play. Optional snapshots are for the review film.
extends SceneTree
var game
var frame:=0
var failed:=false
var parked_at: Vector3
var first_step: Vector3
var obstacle: StaticBody3D
var snapshots:=OS.get_cmdline_user_args().has("--snapshots")

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	game.zoom=4.8
	root.add_child(game)
	if OS.get_cmdline_user_args().has("--driver-video"):
		frame=-79

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed=true

func toggle() -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_E
	event.pressed=true
	game._unhandled_input(event)

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var driver=game.driver
	var car=game.car
	if frame==2 and DisplayServer.get_name()=="headless":
		obstacle=StaticBody3D.new()
		var shape:=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(.32,1.8,.32)
		obstacle.add_child(shape)
		obstacle.position=car.to_global(Vector3(-1.37,.26,.48))
		root.add_child(obstacle)
	if frame==6 and obstacle:toggle()
	if frame==12 and obstacle:
		check(driver.state==driver.DRIVING and not car.parked,"Exited through an obstacle")
		obstacle.queue_free()
	if frame<0:
		if frame== -79:
			game.car.auto_drive=true
			game._inspect_car(true)
			game.zoom=3.12
			game.cam.size=game.zoom
			game.pitch=deg_to_rad(61.)
		car.command=Vector2(.58*sin((frame+79)*TAU/57.),0.) if frame< -22 else Vector2.ZERO
		if frame== -22:game._inspect_car(false)
		if frame== -1:car.auto_drive=false
		if snapshots and frame== -50:game._shot("driverSeated")
		frame+=1
		return false
	if frame==18:
		check(driver.state==driver.DRIVING,"No driver at startup")
		parked_at=car.position
		toggle()
	if frame==43:
		check(car.parked and driver.state==driver.LEAVING and car.door.rotation.y< -1.,"Door did not open")
	if frame==92:
		check(driver.state==driver.WALKING and not car.motor_on,"Walking unavailable")
		check(driver.near_door() and is_zero_approx(car.door.rotation.y),"Bad landing")
		first_step=driver.position
		Input.action_press("right")
	if frame==132:
		Input.action_release("right")
		check(driver.position.distance_to(first_step)>1.35,"Walk blocked")
		toggle()
	if frame==145:
		check(driver.state==driver.WALKING,"Entered from a distance")
		Input.action_press("left")
	if frame==184:Input.action_release("left")
	if frame==195:
		check(car.position.distance_to(parked_at)<.08,"Unattended car moved")
		check(driver.near_door(),"Failed to walk back")
		toggle()
	if frame==273:
		check(driver.state==driver.DRIVING and car.motor_on and not car.parked,"Cannot re-enter")
		check(is_zero_approx(car.door.rotation.y),"Door left open")
		Input.action_press("forward")
	if frame==320:
		check(car.speed>1.3,"Car did not drive")
		toggle()
	if frame==350:
		Input.action_release("forward")
		check(driver.state==driver.DRIVING,"Got out of moving vehicle")
		print("DRIVER ","FAIL" if failed else "PASS")
		if not snapshots:quit(1 if failed else 0)
	if frame>94:game.zoom=4.8+2.18*smoothstep(94.,135.,frame)-2.38*smoothstep(145.,195.,frame)+5.18*smoothstep(270.,339.,frame)
	if snapshots and frame in [12,35,46,54,61,72,89,116,139,168,198,231,251,280,322]:
		game._shot("driver"+str(frame))
	if frame%15==0 and frame<281:print("PLAYER ",frame," state=",driver.state," pos=",driver.position," near=",driver.near_door()," door=",car.door.rotation.y)
	if frame==355:
		game.muted_for_exit=true
		if game.audio:game.audio.silence()
	frame+=1
	return false
