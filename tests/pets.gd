# At 30 fps: leave, walk around the Niva through the puddles to the gate,
# greet the dog, get up with E, then visit the cat and leave with movement.
extends SceneTree

var game
var frame:= -94
var failed:=false
var dog_frames:=0
var cat_frames:=0
var max_gap:=0.
var wet:=false
var start: Vector3

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	game.zoom=5.5
	root.add_child(game)

func check(ok: bool, message: String) -> void:
	if not ok:
		if not failed:push_error(message)
		failed=true

func toggle() -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_E
	event.pressed=true
	game._unhandled_input(event)

func walk(keys: Array) -> void:
	for key in ["forward","back","left","right"]:
		if key in keys:Input.action_press(key)
		else:Input.action_release(key)

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var driver=game.driver
	var pet=driver.pet
	if game.land.wave_time>.0:wet=true
	if frame%30==0:
		print("VISIT ",frame," player ",driver.position," nearby ",pet.prompt()," progress ",pet.bend," gap ",pet.pose.reach_error)
	match frame:
		-89:toggle()
		-20:walk(["right"])
		24:walk([])
		32:walk(["left"])
		74:walk([])
		75:walk(["left","back"])
		141:walk(["forward","left"])
		214:walk(["forward","right"])
		265:walk(["forward","left"])
		282:walk([])
		292:
			check(pet.nearby==game.animals.pets[0],"Did not find dog")
			toggle()
		443:toggle()
		474:
			check(pet.state==pet.FREE and not game.animals.pets[0].visiting,"E did not release dog")
			walk(["forward","right"])
		493:walk([])
		505:
			check(pet.nearby==game.animals.pets[1],"Did not find cat")
			toggle()
		675:
			start=driver.position
			walk(["back"])
		725:
			walk([])
			check(pet.state==pet.FREE and driver.position.distance_to(start)>.6,"Walk did not release cat")
			check(dog_frames>64 and cat_frames>64 and max_gap<.085,"Missed coat contact")
			check(not game.animals.pets[1].visiting and game.car.parked,"Cat stuck or car released")
			check(wet and game.land.wave_time<=0. and not game.land.traces.soles.is_empty(),"Missing prints or wake")
			print("CONTACT dog ",dog_frames," cat ",cat_frames," peak ",max_gap," puddles ",wet)
			print("PETS ","FAIL" if failed else "PASS")
			game.muted_for_exit=true
			if game.audio:game.audio.silence()
			if DisplayServer.get_name()=="headless":quit(1 if failed else 0)
	if pet.bend>=1.:
		if pet.target.kind==game.animals.DOG:dog_frames+=1
		else:cat_frames+=1
		max_gap=maxf(max_gap,pet.pose.reach_error)
	game.zoom=5.5-2.67*smoothstep(-54.,-17.,frame)+1.13*smoothstep(52.,98.,frame)+1.48*smoothstep(176.,248.,frame)
	frame+=1
	return false
