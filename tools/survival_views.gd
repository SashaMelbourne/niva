# Capture the real UI and world without accessing either player's slot.
extends SceneTree
var game
var a

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--guest-garden"):
		quit(2)
		return
	set_meta("survival",true)
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	go.call_deferred()

func shot(label: String,n:=15) -> void:
	for i in n:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	print("CHECK ",label," ",img.get_size()," ",img.save_png("res://build/sv-"+label+".png"))

func visit(i: int) -> void:
	var p: Vector3=a.location(i)
	var indoor: bool=i in a.HOME
	if not indoor:p.y=a.d.land.at(p.x,p.z)+.03
	a.walk_at(p,"home" if indoor else "street",a.heading(i))
	game.zoom=7.6 if indoor else 9.2
	game.cam.size=game.zoom
	game.focal=p+Vector3.UP*.9
	for j in 3:await physics_frame
	print("CHECK ",i," ",a.nearby," ",a.d.position)

func go() -> void:
	await shot("start",35)
	a=game.life
	for i in 5:
		a.open_book(i)
		await shot("page"+str(i),3)
		a.close_journal()
	await visit(12)
	await shot("water")
	await visit(7)
	await shot("zoya")
	a.interact()
	await shot("mow",83)
	a.stop_task()
	a.day=2
	a.s.minute=1080.
	a.sync_world()
	await visit(4)
	await shot("rain",47)
	await visit(0)
	a.fire=1
	a.sync_world()
	await shot("stove",35)
	await visit(2)
	await shot("bed")
	a.day=16
	a.s.minute=660.
	a.sync_world()
	await visit(5)
	await shot("snow",98)
	a.s.built={"garage":true,"bath":true,"tank":true,"rack":true,"greenhouse":true,"rug":true,"radio":true}
	a.s.attached=true
	a.s.cargo=1.
	a.day=45
	a.sync_world()
	await visit(9)
	await shot("cart",30)
	await visit(17)
	await shot("yard")
	await visit(14)
	await shot("store")
	await visit(16)
	a.interact()
	await shot("fish",39)
	game.audio.silence()
	game.animals.silence()
	game.muted_for_exit=true
	for i in 8:await process_frame
	quit()
