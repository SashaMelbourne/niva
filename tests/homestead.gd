# Play through the yard on foot. Only the initial placement and the passage
# of crop growing time are accelerated. Never read or overwrite a real save.
extends SceneTree
var game
var driver
var garden
var home
var failed:=false

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("_run")

func check(ok: bool,reason: String) -> void:
	if not ok:
		push_error(reason)
		failed=true

func key(code: Key) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.pressed=down
		e.physical_keycode=code
		e.keycode=code
		root.push_input(e,true)

func wait_frames(n: int) -> void:
	for i in n:await physics_frame

func walk(x: float,z: float) -> void:
	var goal: Vector3=Vector3(x,0.,z)+home.position
	var direction: Vector3=(goal-driver.position).slide(Vector3.UP)
	var limit:=ceili((direction.length()/1.48+1.5)*120.)
	for i in limit:
		direction=(goal-driver.position).slide(Vector3.UP)
		if direction.length()<.128:break
		var stick:=direction.normalized().rotated(Vector3.UP,-PI/4)
		for a in ["left","right","forward","back"]:Input.action_release(a)
		Input.action_press("right" if stick.x>=0. else "left",absf(stick.x))
		Input.action_press("back" if stick.z>=0. else "forward",absf(stick.z))
		await physics_frame
	for a in ["left","right","forward","back"]:Input.action_release(a)
	await wait_frames(22)
	check((goal-driver.position).slide(Vector3.UP).length()<.24,"Blocked at "+str(driver.position-home.position)+" going to "+str(Vector2(x,z)))

func work(bed,expected: int) -> void:
	key(KEY_E)
	await wait_frames(5)
	check(garden.target==bed,"Did not work on selected bed")
	key(KEY_E)
	for i in 740:
		if not garden.target:break
		await physics_frame
	check(bed.stage==expected and not garden.target,"Unexpected stage "+str(bed.stage))

func _run() -> void:
	driver=game.driver
	garden=driver.garden
	home=driver.home
	check(garden.save_path.is_empty(),"Test requires --guest-garden")
	if failed:
		quit(1)
		return
	garden.save_path="res://build/garden-test.cfg"
	game.car.hold_for_driver(true)
	driver.state=driver.WALKING
	driver.position=home.position+Vector3(9.8,-.4,3.18)
	driver.reset_physics_interpolation()
	await wait_frames(28)
	await walk(5.58,3.2)
	await walk(5.42,4.23)
	check(home.near,"Missing entrance prompt")
	key(KEY_E)
	await wait_frames(21)
	check(home.inside and home.visible and not home.shell.visible,"House did not open")
	await walk(2.56,4.1)
	await walk(2.56,.64)
	await walk(.34,.32)
	check(driver.is_on_floor() and absf(driver.position.y-home.position.y)<.06,"Wrong interior floor")
	key(KEY_E)
	await wait_frames(4)
	check(home.inside,"Exited through a wall")
	await walk(2.56,.65)
	await walk(2.56,4.21)
	await walk(3.28,4.21)
	key(KEY_E)
	await wait_frames(22)
	check(not home.inside and home.shell.visible and driver.collision_mask==5,"Could not leave house")
	print("HOME door and floor ",not failed)
	await walk(5.33,6.83)
	await walk(-4.21,6.83)
	await walk(-6.19,4.06)
	await walk(-9.65,3.98)
	var bed=garden.beds[1]
	check(garden.nearby==bed,"Missing bed prompt")
	await work(bed,bed.DUG)
	key(KEY_2)
	await work(bed,bed.SOWN)
	check(bed.crop==1 and bed.marker.visible,"Missing beet marker")
	bed.tick(999.)
	check(bed.stage==bed.SOWN,"Dry crops grew")
	await work(bed,bed.WET)
	key(KEY_E)
	await wait_frames(6)
	check(not garden.target and bed.remaining>115.,"Skipped growth interval")
	bed.stage=bed.FALLOW
	garden.restore()
	check(bed.stage==bed.WET and bed.crop==1,"Lost watering on reload")
	bed.tick(122.)
	check(bed.stage==bed.RIPE and bed.plants.visible,"Mature plants missing")
	await work(bed,bed.FALLOW)
	garden.stores[1]=0
	garden.restore()
	check(garden.stores==[0,1,0] and bed.stage==bed.FALLOW,"Harvest or replanting failed")
	check(garden.beds[0].stage==0 and garden.beds[2].stage==0,"Worked on another bed")
	print("HOMESTEAD ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
