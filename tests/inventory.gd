extends SceneTree

const Inventory=preload("res://scripts/inventory.gd")
const POCKET:=Vector2i(Inventory.POCKETS,0)
const PACK:=Vector2i(Inventory.BACKPACK,0)
var game
var failed:=false
var snapshots:=OS.get_cmdline_user_args().has("--snapshots")

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("_run")

func check(ok: bool,message: String) -> void:
	if not ok:
		push_error(message)
		failed=true

func key(code: Key,echo:=false) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=code
		event.keycode=code
		event.pressed=down
		event.echo=echo
		root.push_input(event,true)

func mouse(button: Button,down: bool) -> void:
	var event:=InputEventMouseButton.new()
	event.position=button.get_global_rect().get_center()
	event.button_index=MOUSE_BUTTON_LEFT
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed=down
	root.push_input(event,true)

func click(button: Button) -> void:
	mouse(button,true)
	mouse(button,false)

func check_portrait(pack: bool,bag: bool) -> void:
	var menu=game.inventory_menu
	var portrait=menu.portrait
	check(portrait.camera.current and portrait.rig.player.current_animation=="idle","Missing live 3D view")
	check(portrait.luggage.backpack.visible==pack and portrait.luggage.bag.visible==bag,"Wrong inventory outfit")
	var area:=Rect2(portrait.ORIGIN,portrait.SIZE)
	for i in menu.markers.size():
		check(area.encloses(menu.markers[i].get_rect()),"Marker outside the character view")
		check(menu.markers[i].get_rect().get_center().is_equal_approx(portrait.pocket(i)),"Incorrect pocket marker")

func drag(source: Button,dest: Button) -> void:
	mouse(source,true)
	var origin:=source.get_global_rect().get_center()
	var delta:=dest.get_global_rect().get_center()-origin
	for step in range(1,5):
		var event:=InputEventMouseMotion.new()
		event.relative=delta*.25
		event.position=origin+event.relative*step
		event.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(event,true)
	mouse(dest,false)

func _run() -> void:
	var menu=game.inventory_menu
	var inv: Inventory=game.driver.inventory
	var driver=game.driver
	for i in 12:await process_frame
	check(inv.rubles==0 and inv.carried==[true,false,false],"Initial balance or bags")
	check(not menu.visible and not paused,"Unexpected pause")
	key(KEY_TAB)
	for i in 3:await process_frame
	check(menu.visible and paused and menu.at_car,"Tab did not open the inventory in the car")
	if not menu.visible:
		quit(1)
		return
	check(menu.cells.size()==4 and menu.actions.size()==2,"Pockets must be the only open storage")
	check(menu.balance.text=="0 ₽","Missing balance")
	check_portrait(false,false)
	var initial: float=menu.portrait.rig.player.current_animation_position
	for rect in menu.REGIONS:
		check(Rect2(Vector2.ZERO,menu.ART.get_size()).encloses(rect),"Item outside atlas")
	var time: float=game.elapsed
	var zoom: float=game.zoom
	var low: bool=game.car.low
	key(KEY_TAB,true)
	key(KEY_SHIFT)
	key(KEY_E)
	key(KEY_MINUS)
	await process_frame
	check(paused and time==game.elapsed and not driver.action and game.zoom==zoom and game.car.low==low,"Input leaked through the menu")
	check(menu.portrait.rig.player.current_animation_position>initial,"Preview animation paused with the world")
	if snapshots:await game._shot("inventory")
	key(KEY_ENTER)
	for i in 2:await process_frame
	check(menu.portrait.glance.x<0. and menu.portrait.glance.y>0.,"Driver did not look at the chosen pocket")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await process_frame
	check(inv.slots[0][1]==Inventory.HOUSE_KEY and inv.slots[0][0]==Inventory.MATCHES,"Keyboard swap")
	click(menu.actions[Inventory.BACKPACK])
	await process_frame
	check(inv.carried[1] and menu.cells.size()==12,"Taking the backpack failed")
	check_portrait(true,false)
	click(menu.cells[POCKET])
	click(menu.cells[PACK])
	await process_frame
	check(inv.slots[0][0]==Inventory.THERMOS and inv.slots[1][0]==Inventory.MATCHES,"Cross-storage swap")
	click(menu.actions[Inventory.BAG])
	for i in 3:await process_frame
	check(menu.cells.size()==16 and inv.carried.all(func(active):return active),"Missing shoulder bag")
	check_portrait(true,true)
	check(root.get_visible_rect().encloses(menu.layout.get_global_rect()),"Inventory does not fit on screen")
	if snapshots:await game._shot("inventory-full")
	drag(menu.cells[Vector2i(Inventory.BAG,0)],menu.markers[3])
	await process_frame
	check(inv.slots[0][3]==Inventory.APPLE and inv.used(2)==0,"Drop onto a pocket on the character")
	click(menu.markers[3])
	click(menu.cells[Vector2i(Inventory.BAG,0)])
	check(inv.slots[0][3]==Inventory.EMPTY and inv.used(2)==1,"Move from a pocket on the character")
	click(menu.actions[Inventory.BACKPACK])
	await process_frame
	check(menu.cells.size()==8 and not inv.carried[1],"Stowed backpack still visible")
	check_portrait(false,true)
	if snapshots:await game._shot("inventory-bag")
	inv.move_item(PACK,POCKET)
	check(inv.slots[1][0]==Inventory.MATCHES,"Stowed backpack contents accessible")
	key(KEY_ESCAPE)
	await process_frame
	check(not paused and not menu.visible,"Esc did not return to play")
	check(menu.portrait.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Hidden 3D view still rendering")
	if snapshots:game.zoom=3.75
	key(KEY_E)
	for i in 75:await process_frame
	check(driver.state==driver.WALKING and driver.at_car(),"No access from the driver's door")
	check(driver.luggage.bag.is_visible_in_tree() and not driver.luggage.backpack.visible,"Wrong equipment on foot")
	if snapshots:await game._shot("inventory-character")
	key(KEY_TAB)
	await process_frame
	click(menu.actions[Inventory.BACKPACK])
	await process_frame
	check(inv.slots[1][0]==Inventory.MATCHES and inv.carried[1],"Lost contents on retrieval")
	click(menu.actions[Inventory.BAG])
	key(KEY_TAB)
	check(not paused and not menu.visible,"Tab did not close the inventory")
	Input.action_press("right")
	for i in 42:await process_frame
	Input.action_release("right")
	check(driver.luggage.backpack.is_visible_in_tree() and not driver.luggage.bag.visible,"Equipment was not updated")
	key(KEY_TAB)
	await process_frame
	check(not menu.at_car and menu.actions.is_empty() and menu.cells.size()==12,"Access to the car from a distance")
	inv.toggle(Inventory.BAG,driver.at_car())
	inv.toggle(Inventory.POCKETS,true)
	check(inv.carried==[true,true,false] and inv.rubles==0,"Unexpected change in carried items or money")
	if snapshots:await game._shot("inventory-walk")
	key(KEY_TAB)
	print("INVENTORY ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
