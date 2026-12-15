# Capture the same physical routes as tests/freight.gd. No access to player slots.
# godot --path . --resolution 2560x1440 --write-movie build/freight.avi --fixed-fps 30 --script res://tools/freight_film.gd -- --guest-garden --survival
extends "res://tests/freight.gd"

const PAPER:=Color("fff3dc")
const GOLD:=Color("ffca80")
const GREEN:=Color("79ddba")
const RATE:=2.5
var layer:=CanvasLayer.new()
var canvas:=Control.new()
var stage:=-1
var frames:=0
var receipts: Array=[]
var moving:=false
var score:=AudioStreamPlayer.new()

func go() -> void:
	await process_frame
	a=game.life
	car=game.car
	if not a.survival or a.trade.path!="":
		quit(2)
		return
	Engine.max_physics_steps_per_frame=16
	layer.layer=9
	root.add_child(layer)
	layer.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(paint)
	root.add_child(score)
	score.stream=preload("res://assets/sounds/platform.ogg")
	score.volume_db=-18.
	score.stream.loop=true
	if not game.headless:score.play()
	game.elapsed=16.
	a.s.trust=2
	game.cam.size=12.
	for i in 2:
		stage=i
		print("CHAPTER ",frames," route ",stage)
		game.zoom=12.
		game.focal=Vector3(0,.66,3.)
		a.s.goal=-1
		a.stock.rubles=0
		a.s.strength=95.
		a.s.food=85.
		a.s.water=86.
		moving=true
		Engine.time_scale=RATE
		await drive(i==0)
		Engine.time_scale=1.
		moving=false
		if fail:break
		receipts.append([6.-a.s.fuel,roundi(car.tread*100.),a.stock.rubles])
		a.s.goal=-1
		a.sync_world()
		print("ARRIVED ",frames," ",receipts.back())
		for j in (73 if i==0 else 126):await process_frame
	score.stop()
	score.stream=null
	if game.audio:
		game.audio.silence()
		game.muted_for_exit=true
		game.animals.silence()
	for i in 5:await process_frame
	print("FREIGHT FILM ","FAIL" if fail else "PASS"," frames ",frames)
	quit(1 if fail else 0)

func _process(_dt: float) -> bool:
	if stage>=0:
		frames+=1
		canvas.queue_redraw()
		if moving:
			var p: Vector3=car.position
			var focus:=smoothstep(8.,34.,p.x)*(1.-smoothstep(72.,96.,p.x))
			game.zoom=lerpf(12.,8.5,focus) if stage==1 else 12.+1.2*focus
	return false

func panel(rect: Rect2) -> void:
	var shape:=StyleBoxFlat.new()
	shape.bg_color=Color("102923ed")
	shape.set_corner_radius_all(13)
	canvas.draw_style_box(shape,rect)

func label(x: float,y: float,caption: String,sz: int,c:=PAPER) -> void:
	canvas.draw_string(ThemeDB.fallback_font,Vector2(x,y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func pin(p: Vector2) -> Vector2:
	return Vector2(414,101)+p.rotated(PI*.25)*.76

func paint() -> void:
	if stage<0:return
	panel(Rect2(27,24,526,168))
	label(50,56,"Б Е Р Ё З О В К А    /    Р Е Й С   0%d"%(stage+1),14,GOLD)
	label(49,95,"По кольцу в дождь" if stage==0 else "Через колею",26)
	label(50,127,"Шины 72%   ·   обычная передача" if stage==0 else "Новые шины   ·   пониженная в грязи",15)
	label(50,165,"Расход  %.2f л     /     ×2,5"%(6.-a.s.fuel) if moving else "Заказ сдан   ·   +%d ₽"%a.stock.rubles,17,GREEN)
	for route in [0,1]:
		var points:=PackedVector2Array()
		for coord in (a.roads.long_way if route==0 else a.roads.short):points.append(pin(coord))
		canvas.draw_polyline(points,GREEN if stage==route else Color("4a655d"),2.6,true)
		canvas.draw_circle(points[-1],4.,PAPER,true,-1,true)
	var here:=pin(a.roads.xy(car.position))
	canvas.draw_circle(here,8.,Color("112721"),true,-1,true)
	canvas.draw_circle(here,5.,GOLD,true,-1,true)
	if not moving and receipts.size()==2:
		var y:=canvas.size.y-194
		panel(Rect2(27,y,595,163))
		label(50,y+32,"ДВА РЕЙСА   /   ИТОГИ",15,GOLD)
		label(50,y+65,"Путь                 Бензин        Протектор к финишу        Оплата",16)
		for j in 2:
			var v: Array=receipts[j]
			var row:=y+100+j*36
			label(50,row,["Кольцо","Колея"][j],18)
			label(174,row,"%.2f л"%v[0],18,GREEN)
			label(350,row,"%d%%"%v[1],18)
			label(522,row,"%d ₽"%v[2],18,GOLD)
