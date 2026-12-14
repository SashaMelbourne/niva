# Local walkthrough. Start with one shift paid and shorten only the delivery wait.
extends SceneTree
var frame:=0
var game

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)

func walk(x: float,z: float) -> void:
	for a in ["forward","back","left","right"]:Input.action_release(a)
	var stick:=Vector3(x,0,z).rotated(Vector3.UP,-PI/4.)
	if absf(stick.x)>.01:Input.action_press("left" if stick.x<0. else "right",absf(stick.x))
	if absf(stick.z)>.01:Input.action_press("forward" if stick.z<0. else "back",absf(stick.z))


func key(code: Key) -> void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var d=game.driver
	var shop=d.shop
	var menu=game.trade_menu
	match frame:
		0:
			if not menu.trade.path.is_empty():
				push_error("A disposable wallet is required")
				return true
			game._relocate(105.4,-64.,1.36)
			game.zoom=11.2
			game.cam.size=11.2
			game.photo_center=shop.position+Vector3(-1.7,1.58,1.)
			menu.trade.pay_wage()
			d.inventory.toggle(d.inventory.BACKPACK,true)
		15:
			game.car.hold_for_driver(true)
			d.state=d.WALKING
			d.luggage.visible=true
			d.position=shop.position+Vector3(-8.57,-.3,.07)
			d.rotation.y=PI*.5
			d.reset_physics_interpolation()
		12:game._shot("shop-street")
		36:walk(1.,0.)
		76:walk(0.,0.)
		84:
			game.photo_center=Vector3.INF
			d.action=true
			game.zoom=8.5
		127:
			if not shop.inside:push_error("Door is blocked")
			walk(1.,0.)
		173:walk(0.,0.)
		184:game._shot("shop-hall")
		193:d.action=true
		225:game._shot("shop-valentina")
		236:key(KEY_ENTER)
		276:key(KEY_ESCAPE)
		294:key(KEY_P)
		321,331,341:key(KEY_DOWN)
		352:game._shot("shop-catalog")
		362:key(KEY_ENTER)
		390:
			key(KEY_ESCAPE)
			walk(1.,0.)
			game.zoom=6.7
		421:
			game.overlay.visible=true
			menu.trade.advance(45.)
		464:walk(0.,0.)
		479:d.action=true
		515:game._shot("shop-wb")
		525:key(KEY_ENTER)
		566:
			key(KEY_ESCAPE)
			if not menu.trade.orders.is_empty() or d.inventory.rubles!=190 or d.inventory.slots[1].find(d.inventory.WB+3)<0:
				push_error("Wrong payment or missing parcel")
			else:print("SHOP PASS")
			game.muted_for_exit=true
			if game.audio:game.audio.silence()
	if frame>=36 and frame<84:
		var t:=smoothstep(36.,84.,frame)
		game.photo_center=shop.position+Vector3(-1.7,1.58,1.).lerp(Vector3(-4.65,1.48,.94),t)
		game.zoom=lerpf(11.2,8.35,t)
	frame+=1
	return false
