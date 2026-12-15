# A montage of isolated gameplay takes. No access to player saves.
extends SceneTree
var game
var a
var title:=""
var detail:=""
var canvas:=Control.new()
var score:=AudioStreamPlayer.new()
var layer:=CanvasLayer.new()
var seq:=0
var frame:=0
var failed:=false

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--guest-garden"):
		quit(2)
		return
	set_meta("survival",true)
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	layer.layer=10
	layer.process_mode=Node.PROCESS_MODE_ALWAYS
	root.add_child(layer)
	layer.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(paint)
	root.add_child(score)
	score.process_mode=Node.PROCESS_MODE_ALWAYS
	score.stream=preload("res://assets/sounds/lights.ogg")
	score.volume_db=-20.
	score.play.call_deferred()
	run.call_deferred()

func paint() -> void:
	if title=="":return
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("0f2c26ed")
	style.set_corner_radius_all(11)
	canvas.draw_style_box(style,Rect2(28,26,447,95))
	canvas.draw_rect(Rect2(28,39,4,69),Color("f1bc72"))
	canvas.draw_string(ThemeDB.fallback_font,Vector2(53,66),title,HORIZONTAL_ALIGNMENT_LEFT,405,23,Color("f9f0e2"))
	canvas.draw_string(ThemeDB.fallback_font,Vector2(53,97),detail,HORIZONTAL_ALIGNMENT_LEFT,405,15,Color("eac186"))

func caption(t: String,line: String) -> void:
	title=t
	detail=line
	canvas.queue_redraw()
	print("SHOT ",frame," ",t)
	seq+=1

func show(n: int) -> void:
	for i in n:
		await process_frame
		frame+=1
		if i==floori(n*.68) and n>=38:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/sv-film%d.png"%seq)

func visit(i: int,span: float) -> void:
	var p: Vector3=a.location(i)
	var indoor: bool=i in a.HOME
	if not indoor:p.y=a.d.land.at(p.x,p.z)
	a.walk_at(p+Vector3.UP*.021,"home" if indoor else "street",a.heading(i))
	a.ttl=0.
	a.d.home.scan(a.d)
	a.d.shop.scan(a.d)
	a.garden.scan(a.d)
	a.scan()
	game.zoom=span
	game.cam.size=span
	game.focal=p+Vector3.UP*.91
	await show(3)

func action(i: int,id: String,t: String,line: String) -> void:
	caption(t,line)
	await visit(i,5.25)
	var q: Dictionary=a.quote(id)
	a.option=a.WORK[i].find(id)
	a.interact()
	if a.task!=id:
		push_error("Missing "+id+" "+q.lock)
		failed=true
		return
	await show(ceili(a.task_seconds()*30.)+16)

func book(i: int,n: int) -> void:
	caption("","")
	a.open_book(i)
	await show(n)
	a.close_journal()

func run() -> void:
	await process_frame
	a=game.life
	a.s.goal=-1
	a.selected=7
	game.zoom=13.8
	game.cam.size=13.8
	caption("Нива   /   Свой дом","БЕРЁЗОВКА      •      ВЫЖИВАНИЕ      /      0.3.0")
	await show(68)
	await book(0,83)
	await action(7,"mow","На первый ремонт","Покос у Зои     /     480 ₽ и два тюка сена")
	a.finish_order(a.quote("drink"))
	await action(6,"house","Утеплить окна","Следующая растопка потребует меньше дров")
	await action(0,"heat","Растопить печь","Одно полено до утра")
	await action(0,"porridge","Горячий обед","Гречка и пол-литра воды из фляги")
	await action(5,"feed","Вечером у коз","Один тюк сена сегодня, литр молока завтра")
	a.finish_order(a.quote("breed"))
	await action(12,"fill","У колонки","Ведро для огорода, фляга для себя")
	await book(2,64)
	a.finish_order(a.quote("drink"))
	a.finish_order(a.quote("bread"))
	if a.s.minute<1020:a.finish_order(a.quote("wait"))
	await book(1,82)
	await action(2,"sleep","Первая ночь","Утром станет ясно, хватило ли тепла и еды")
	await action(5,"milk","Утро под дождём","Молоко можно выпить или сдать в лавку")
	await action(4,"sellmilk","Свой доход","Два дня помощи открывают рейсы в сельпо")
	a.s.built.rack=true
	a.sync_world()
	await action(4,"load","Первый рейс","Багажник на крыше добавляет к заказу 180 ₽")
	await book(4,70)
	caption("По кольцу в сельпо","Дождь, старые шины и груз на крыше")
	var car=a.car
	a.d.state=a.d.DRIVING
	a.d.collision_mask=1
	a.d.luggage.visible=false
	a.d.progress=0.
	a.d.rig.pose(0.,0.,0.)
	car.transform=Transform3D(Basis.IDENTITY,Vector3(0,.71,3.))
	car.reset_physics_interpolation()
	car.hold_for_driver(false)
	car.auto_drive=true
	car.command=Vector2(0.,.58)
	game.zoom=10.4
	game.cam.size=10.4
	game.focal=car.position
	a.ttl=0.
	await show(123)
	car.auto_drive=false
	car.command=Vector2.ZERO
	car.hold_for_driver(true)
	var park: Vector3=a.location(14)+Vector3(-4.52,0.,.39)
	park.y=game.land.at(park.x,park.z)+.603
	car.transform=Transform3D(Basis(Vector3.UP,-.27),park)
	car.reset_physics_interpolation()
	await action(14,"unload","У склада Валентины","Сдать ящики до шести вечера")
	a.day=16
	a.s.minute=523.
	a.s.goal=-1
	a.s.strength=82.
	a.s.food=84.
	a.s.water=90.
	a.sync_world()
	await action(7,"snow","Зима в Берёзовке","Соседи платят за расчистку снега")
	a.day=45
	a.s.minute=1080.
	a.sync_world()
	await action(16,"catch","Вечер на пруду","Летний улов пойдёт на уху")
	score.stop()
	game.audio.silence()
	game.animals.silence()
	game.muted_for_exit=true
	await show(5)
	print("SURVIVAL FILM ",frame," FAIL" if failed else " PASS")
	quit(1 if failed else 0)
