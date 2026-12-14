# Play through the shop using real inputs with an isolated wallet.
extends SceneTree
var game
var driver
var shop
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
	var goal: Vector3=Vector3(x,0.,z)+shop.position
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
	check((goal-driver.position).slide(Vector3.UP).length()<.24,"Blocked at "+str(driver.position-shop.position))

func _run() -> void:
	driver=game.driver
	shop=driver.shop
	var menu=game.trade_menu
	var trade=menu.trade
	var inv=driver.inventory
	check(trade.path.is_empty(),"Use --guest-garden for disposable saves")
	if failed:
		quit(1)
		return
	trade.path="res://build/test-shop.cfg"
	await wait_frames(40)
	key(KEY_P)
	check(menu.visible and game.car.parked,"Phone unavailable while stopped")
	key(KEY_ENTER)
	check(trade.orders.is_empty() and inv.rubles==0,"Order accepted without funds")
	key(KEY_ESCAPE)
	check(not menu.visible and not game.car.parked,"Car not released")
	game.car.hold_for_driver(true)
	driver.state=driver.WALKING
	driver.position=shop.position+Vector3(-8.1,-.28,0.)
	driver.reset_physics_interpolation()
	await wait_frames(38)
	await walk(-6.55,0.)
	check(shop.near,"Missing entrance prompt")
	key(KEY_E)
	await wait_frames(18)
	check(shop.inside and shop.visible and not shop.shell.visible,"Entrance failed")
	check(not driver.at_car() and driver.is_on_floor(),"Wrong interior physics")
	await walk(-1.36,.38)
	key(KEY_E)
	await wait_frames(9)
	check(menu.visible and menu.mode==trade.SHOP,"Cannot approach the shopkeeper")
	key(KEY_ENTER)
	check(inv.used(0)==3,"Free food")
	key(KEY_UP)
	key(KEY_ENTER)
	await wait_frames(505)
	check(inv.rubles==350,"Unpaid shift")
	key(KEY_ENTER)
	check(inv.rubles==305 and inv.slots[0][3]==inv.FIRST_GOOD,"Sale failed")
	key(KEY_ENTER)
	check(inv.rubles==305,"Paid for an item with full pockets")
	key(KEY_ESCAPE)
	key(KEY_P)
	for i in 3:key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_ENTER)
	var gloves: int=inv.WB+3
	check(inv.rubles==190 and trade.orders.size()==1 and trade.orders.has(gloves),"Duplicate or missing order")
	key(KEY_ESCAPE)
	var copy=preload("res://scripts/trade.gd").new()
	var restored=preload("res://scripts/inventory.gd").new()
	copy.setup(restored,trade.path)
	check(restored.slots==inv.slots and restored.rubles==190 and copy.orders.has(gloves),"Incomplete save")
	await walk(2.4,.15)
	key(KEY_E)
	await wait_frames(8)
	check(menu.mode==trade.PICKUP,"Wrong counter")
	key(KEY_ENTER)
	check(trade.orders.size()==1 and not shop.parcels[0].visible,"Early collection")
	trade.advance(46.)
	key(KEY_ENTER)
	check(trade.ready_count()==1 and shop.parcels[0].visible,"Lost parcel")
	key(KEY_ESCAPE)
	key(KEY_TAB)
	await process_frame
	var bag=game.inventory_menu
	check(bag.visible and not bag.at_car,"Luggage accessible through the shop wall")
	bag.cells[Vector2i(0,3)].pressed.emit()
	key(KEY_F)
	key(KEY_TAB)
	await process_frame
	check(inv.used(0)==3,"Did not use food")
	key(KEY_E)
	await wait_frames(6)
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(trade.orders.is_empty() and not shop.parcels[0].visible,"Pickup failed")
	check(inv.slots[0].count(gloves)==1 and inv.rubles==190,"Double payment or duplication")
	key(KEY_ESCAPE)
	copy.restore()
	check(copy.orders.is_empty() and restored.slots==inv.slots,"Parcel persisted after pickup")
	await walk(3.71,.56)
	key(KEY_E)
	await wait_frames(15)
	check(not shop.inside and shop.shell.visible and driver.collision_mask==5,"Shop exit failed")
	check(driver.position.x>shop.position.x+6.,"Wrong exit")
	print("SHOP ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
