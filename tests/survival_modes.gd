# Check real input propagation through paused layers and a round trip between modes.
extends SceneTree
var game
var failed:=false

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--guest-garden"):
		quit(2)
		return
	set_meta("survival",true)
	change_scene_to_file("res://main.tscn")

func _process(_dt: float) -> bool:
	if not game and current_scene:
		game=current_scene
		run.call_deferred()
	return false

func key(code: int) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=true
	root.push_input(event)
	event=event.duplicate()
	event.pressed=false
	root.push_input(event)

func check(ok: bool,reason: String) -> void:
	if not ok:
		failed=true
		push_error("FAIL "+reason)

func run() -> void:
	game=true
	for i in 12:await process_frame
	var a=current_scene.life
	check(a.survival and a.trade.path=="","survival slot")
	if not a.journal:key(KEY_J)
	check(paused and a.journal,"open menu")
	key(KEY_G)
	check(paused and a.page_id==4,"map")
	key(KEY_SPACE)
	check(a.s.detour,"outer road")
	key(KEY_G)
	check(not paused and not a.journal,"unpause")
	if current_scene.overlay:
		key(KEY_F1)
		check(paused and current_scene.overlay.help,"help")
		key(KEY_ESCAPE)
		check(not paused and not current_scene.overlay.help,"leave help")
		key(KEY_TAB)
		check(paused and current_scene.inventory_menu.visible,"inventory")
		key(KEY_F)
		check(not paused and a.s.flask==2,"drink through inventory")
	key(KEY_ESCAPE)
	check(paused and a.page_id==3,"pause screen")
	key(KEY_F8)
	for i in 10:await process_frame
	check(not paused and not current_scene.survival and current_scene.life.trade.path=="","walk")
	key(KEY_F8)
	for i in 10:await process_frame
	check(current_scene.survival and current_scene.life.trade.path=="","return to survival")
	print("MODES ","FAIL" if failed else "PASS")
	if current_scene.audio:
		current_scene.muted_for_exit=true
		current_scene.audio.silence()
		current_scene.animals.silence()
	for i in 6:await process_frame
	quit(1 if failed else 0)
