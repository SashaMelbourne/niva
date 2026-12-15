extends Node

const Yard=preload("res://scripts/farmyard.gd")
const Bed=preload("res://scripts/bed.gd")
const DEST:=["Печка","Стол у окна","Кровать","Огород","Овощная лавка","Козлятник","Ремонт дома","Лужайка Зои","Соседский забор","Ремонт Нивы","Дровник","Водительская дверь"]
const SALE:=[160,210,135]
const GRAIN:=35
const ACTIONS:={
	"heat":["Растопить печь",1.9,0,1],"cook":["Приготовить обед",2.9,0,0],
	"sit":["Посидеть за столом",0.,0,0],"read":["Почитать дневник",0.,0,0],
	"sleep":["Спать до утра",3.3,0,0],"sell":["Продать весь урожай",1.5,0,0],
	"feed":["Покормить коз",2.1,0,4],"breed":["Оставить пару вместе",1.7,0,3],
	"milk":["Продать молоко",1.4,0,0],"kid":["Продать козлёнка",1.5,0,0],
	"house":["Починить окно и стены",3.3,240,14],"mow":["Скосить траву",5.2,0,16],
	"fence":["Починить забор",3.1,0,11],"body":["Выправить кузов и фары",3.6,210,12],
	"tires":["Заменить шины",3.4,320,9],"plugs":["Заменить свечи",2.7,145,5],
	"wood":["Наколоть дров",3.4,0,9]}
const OPTIONS:=[["heat","cook"],["sit","read"],["sleep"],[],["sell"],["feed","breed","milk","kid"],["house"],["mow"],["fence"],["body","tires","plugs"],["wood"],[]]
const DIARY:=[
	["14 октября","Нашёл под старыми газетами ключ от сарая. На бирке папиным почерком выведено «север». Всё детство думал, что это от лодки."],
	["15 октября","Спросил у Зои. Хохотала, пока ставила чайник. Оказывается, «Севером» отец называл старый холодильник под лестницей."],
	["16 октября","Замок щёлкнул сразу. Внутри лежали две катушки лески, коробка ёлочных игрушек и кассета. На ней мой голос. Мне лет семь."],
	["17 октября","Перемотал на начало. Сначала долго слышно, как дождь стучит по крыше. Потом отец говорит, что научит меня водить, как только достану до педалей."]]
var survival:=false
var game
var d
var car
var garden
var stock
var trade
var yard:=Yard.new()
var tools:=preload("res://scripts/chores.gd").new()
var hud
var radio:=preload("res://scripts/cassette.gd").new()
var day:=1
var energy:=75
var wood:=2
var fire:=0
var meals:=2
var fixed:=false
var repainted:=false
var hay:=1
var fed:=false
var expecting:=false
var kids:=0
var milk:=0
var mown:=false
var fenced:=false
var page:=0
var selected:=0
var journal:=false
var nearby:=-1
var option:=0
var task:=""
var time:=0.
var saved_position:=Vector3.ZERO
var saved_yaw:=0.
var beat:=-1
var notice:=""
var ttl:=0.
var autosave:=0.
var ingredient:=-1
var sale_filter:=-1
var seating:=false

func setup(world,economy) -> void:
	game=world
	d=game.driver
	d.life=self
	garden=d.garden
	car=d.car
	stock=d.inventory
	trade=economy
	trade.homestead=self
	add_child(yard)
	yard.build(self)
	d.add_child(tools)
	tools.build()
	if not hud:hud=preload("res://scripts/journal.gd").new()
	add_child(hud)
	hud.setup(self)
	add_child(radio)
	radio.setup(d)
	if not car.auto_drive:
		car.ignition=.79
		car.tread=.72

func start() -> void:
	if not trade.path.is_empty():garden.shared_save=trade.save
	trade.save_failed.connect(func():say("Не удалось сохранить игру. Проверь свободное место"))
	yard.sync()
	hud.visible=not game.headless and not game.args.has("--clean")

# Stocks, the in-game day, purchases and the garden share one atomic rename.
const FIELDS:=["day","energy","wood","fire","meals","fixed","repainted","hay","fed","expecting","kids","milk","mown","fenced","page"]
const DAMAGE:=["centres","pushes","starts","ends","dents","marks","oldest","depth","total_work","scrape_length","broken"]
func write_to(file: ConfigFile) -> void:
	for key in FIELDS:file.set_value("house",key,get(key))
	garden.write_to(file)
	for key in ["ignition","tread"]:file.set_value("car",key,car.get(key))
	var dm=car.damage
	if dm.dents>0 or dm.marks>0:
		for key in DAMAGE:file.set_value("body",key,dm.get(key))
		file.set_value("body","glass",car.glass.get_shader_parameter("fracture"))

func read_from(file: ConfigFile) -> void:
	for key in FIELDS:
		var value: Variant=file.get_value("house",key,get(key))
		if typeof(value)==typeof(get(key)):set(key,value)
	kids=clampi(kids,0,4)
	page=posmod(page,DIARY.size())
	if file.has_section("food"):garden.read_from(file)
	car.enamel.set_shader_parameter("repainted",repainted)
	for key in ["ignition","tread"]:car.set(key,clampf(file.get_value("car",key,1.),0.,1.))
	if not file.has_section("body"):return
	var dm=car.damage
	for key in DAMAGE:
		var value: Variant=file.get_value("body",key,null)
		if typeof(value)!=typeof(dm.get(key)):return
		if value is PackedVector4Array and value.size()!=dm.get(key).size():return
	for key in DAMAGE:dm.set(key,file.get_value("body",key))
	dm.dents=clampi(dm.dents,0,dm.LIMIT)
	dm.marks=clampi(dm.marks,0,dm.MARKS)
	dm.oldest=posmod(dm.oldest,dm.MARKS)
	car.glass.set_shader_parameter("fracture",file.get_value("body","glass",Vector4.ZERO))
	dm._publish_marks()
	if dm.dents:dm._rebuild()

func _exit_tree() -> void:
	if trade and not trade.path.is_empty():trade.save()

func _process(dt: float) -> void:
	ttl=maxf(0.,ttl-dt)
	if not car.parked and not car.auto_drive:
		var km:=absf(car.speed)*dt*.001
		car.ignition=maxf(0.,car.ignition-km*.011)
		car.tread=maxf(0.,car.tread-km*(.015+.025*car.mud))
		autosave+=dt
		if autosave>20.:
			autosave=0.
			trade.save()
	if hud.visible:hud.paper.queue_redraw()

func say(line: String) -> void:
	notice=line
	ttl=3.25

func busy() -> bool:
	return journal or task!=""

func location(i: int) -> Vector3:
	var h: Vector3=d.home.position
	match i:
		0:return h+Vector3(-.92,0,-.619)
		1:return h+Vector3(-1.164,0,.331)
		2:return h+Vector3(-2.01,0,1.966)
		3:return garden.beds[1].position+Vector3(.1,0,-.861)
		4:return yard.stall+Vector3(0,0,.88)
		5:return yard.trough+Vector3(.82,0,0)
		6:return h+Vector3(.53,0,-2.36)
		7:return yard.lawn
		8:return yard.fence+Vector3(0,0,.714)
		9:return car.to_global(Vector3(-1.34,-.6,-1.11))
		10:return yard.stump+Vector3(0,0,.77)
		_:return d._landing()

func heading(i: int) -> float:
	if i==9:return car.rotation.y+PI*.5
	if i==11:return car.rotation.y+PI*.5
	if i in [1,2,5]:return -PI*.5
	if i==3:return 0.
	if i==7:return PI*.5
	return PI

func scan() -> void:
	var closest:=-1
	var best:=1.52
	if not d.shop.inside and not d.home.near and not d.shop.near and not garden.nearby and not d.pet.target:
		for i in [0,1,2,4,5,6,7,8,9,10]:
			if (i in [0,1,2,6])!=d.home.inside:continue
			var delta: Vector3=d.position-location(i)
			var dist:=delta.slide(Vector3.UP).length()
			if i==9:
				if d.near_door():continue
				var local: Vector3=car.to_local(d.position)
				dist=maxf(0.,maxf(absf(local.x)-.89,absf(local.z)-1.77))+.39
			if i==7:dist=(Vector2(delta.x-1.95,delta.z).abs()-Vector2(1.95,.32)).max(Vector2.ZERO).length()
			if dist>=best:continue
			best=dist
			closest=i
	if closest==nearby:return
	nearby=closest
	option=0
	if nearby==0 and fire>0:option=1
	if nearby==5 and fed:option=1 if not expecting else 2
	if nearby==9 and repainted and car.damage.dents+car.damage.marks==0:option=1
	sale_filter=-1

func action_name() -> String:
	if nearby<0:return ""
	return OPTIONS[nearby][option]

func turn(n: int) -> void:
	if nearby==4:
		sale_filter=posmod(sale_filter+1+n,4)-1
	elif nearby>=0:option=posmod(option+n,OPTIONS[nearby].size())
	ttl=0.

func handle(e: InputEvent) -> bool:
	if d.shopping or game.inventory_menu.visible:return false
	if journal and e is InputEventMouse:
		hud.mouse(e)
		return true
	if not (e is InputEventKey and e.pressed and not e.echo):return busy()
	var k: int=e.physical_keycode
	if journal:
		var idx: int=[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_MINUS,KEY_EQUAL].find(k)
		if idx>=0:travel(idx)
		elif k in [KEY_J,KEY_ESCAPE]:close_journal()
		elif k in [KEY_UP,KEY_W]:selected=posmod(selected-1,DEST.size())
		elif k in [KEY_DOWN,KEY_S]:selected=(selected+1)%DEST.size()
		elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:travel(selected)
		return true
	if task!="":
		if task=="read" and k in [KEY_RIGHT,KEY_Q,KEY_LEFT]:
			page=posmod(page+(-1 if k==KEY_LEFT else 1),DIARY.size())
			d.sound.emit("rustle")
		if k in [KEY_ESCAPE,KEY_E,KEY_J] and seating:finish()
		elif k==KEY_ESCAPE:stop_task()
		return true
	if k==KEY_J:
		if d.pet.target or garden.target or not d.state in [d.DRIVING,d.WALKING]:return true
		if d.state==d.DRIVING:
			if car.linear_velocity.length()>.24 or absf(car.drive)>.065 or car.reset_requested:
				say("Остановись, чтобы открыть ежедневник")
				return true
			game._inspect_car(false)
			car.hold_for_driver(true)
		d.action=false
		journal=true
		ttl=0.
		if game.overlay:
			game.overlay.help=false
			game.overlay.visible=true
		return true
	if k in [KEY_T,KEY_N,KEY_B] and d.state==d.DRIVING:
		radio.control(k)
		return true
	if k==KEY_Q and d.state==d.WALKING and nearby>=0:
		turn(1)
		return true
	return false

func close_journal() -> void:
	journal=false
	if d.state==d.DRIVING:car.hold_for_driver(false)

func free_at(p: Vector3,indoor: bool) -> bool:
	d.probe.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.976)
	d.probe.collision_mask=d.home.INDOORS if indoor else 1|4
	var clear: bool=d.get_world_3d().direct_space_state.intersect_shape(d.probe,1).is_empty()
	d.probe.collision_mask=1
	return clear

func travel(i: int) -> void:
	var indoor:=i in [0,1,2,6]
	var p:=location(i)
	if not indoor:p.y=d.land.at(p.x,p.z)
	if not free_at(p,indoor):
		say("Проход занят. Подойди пешком или переставь Ниву")
		return
	selected=i
	journal=false
	car.hold_for_driver(true)
	d.state=d.WALKING
	d.collision_mask=1|4
	d.progress=1.
	d.luggage.visible=true
	d.velocity=Vector3.ZERO
	if d.shop.inside:d.shop.cross_door(d)
	if d.home.inside!=indoor:
		if indoor:d.position=d.home.threshold+Vector3(1.465,-.471,0)
		d.home.cross_door(d)
	d.position=p+Vector3.UP*.024
	d.rotation.y=heading(i)
	d.rig.walk(d,.01)
	d.reset_physics_interpolation()
	game.zoom=6.9 if indoor else (6.24 if i!=11 else 7.3)
	game.cam.size=game.zoom
	game.focal=d.focus()
	d.pet.nearby=null
	d.home.scan(d)
	d.shop.scan(d)
	garden.scan(d)
	nearby=-1
	scan()
	ttl=0.

func revenue() -> int:
	var total:=0
	for i in 3:
		if sale_filter<0 or i==sale_filter:total+=garden.stores[i]*SALE[i]
	return total

func food() -> int:
	for i in 3:
		if garden.stores[i]>0:return i
	for bag in stock.slots.size():
		if stock.carried[bag]:
			for item in stock.slots[bag]:
				if item in [8,9,10]:return item
	return 3 if meals>0 else -1

func price(id: String) -> int:
	if id=="feed":return GRAIN if hay<=0 else 0
	return ACTIONS[id][2]

func reason(id: String) -> String:
	match id:
		"heat":
			if fire>=3:return "Печь уже полна"
			if wood==0:return "Наколи дров во дворе"
		"cook":
			if not fire:return "Сначала растопи печь"
			if food()<0:return "Нужны овощи, гречка, яйца или тушёнка"
		"sell":
			if not revenue():return "Сначала собери урожай"
		"feed":
			if fed:return "Козы уже сыты"
		"breed":
			if expecting:return "Жди пополнения после сна"
			if kids>=4:return "В загоне тесно. Продай козлёнка"
			if not fed:return "Сперва покорми коз"
		"milk":
			if not milk:return "Покорми коз и переночуй дома"
		"kid":
			if not kids:return "В загоне только взрослая пара"
		"house":
			if fixed:return "Окна и стены в порядке"
		"mow":
			if mown:return "Уже скошено. Зайди завтра"
		"fence":
			if fenced:return "Забор починен. Зайди завтра"
		"body":
			if repainted and car.damage.dents+car.damage.marks==0:return "Кузов цел"
		"tires":
			if car.tread>=.999:return "Шины как новые"
		"plugs":
			if car.ignition>=.999:return "Свечи как новые"
	if stock.rubles<price(id):return "Не хватает %d ₽. У соседей есть работа"%(price(id)-stock.rubles)
	if energy<ACTIONS[id][3]:return "Мало сил. Поешь или отдохни дома"
	return ""

func interact() -> bool:
	if nearby<0 or d.pet.target or garden.target:return false
	var id:=action_name()
	var why:=reason(id)
	if why!="":
		say(why)
		return true
	var p:=location(nearby)
	if not d.indoors():p.y=d.land.at(p.x,p.z)
	if nearby!=9 and not free_at(p,d.indoors()):
		say("Проход занят")
		return true
	saved_position=d.position
	saved_yaw=d.rotation.y
	if nearby==9:
		var to_car: Vector3=car.position-d.position
		if id=="tires":to_car=car.wheels[0].global_position-d.position
		d.rotation.y=atan2(to_car.x,to_car.z)
	else:
		d.position=p
		d.rotation.y=heading(nearby)
	d.velocity=Vector3.ZERO
	d.reset_physics_interpolation()
	time=0.
	beat=-1
	task=id
	ttl=0.
	seating=task in ["sit","read"]
	ingredient=food()
	if seating or task=="sleep":d.luggage.visible=false
	yard.begin(task)
	return true

func viewpoint() -> Vector3:
	if journal:return d.focus()
	if task=="sleep":return d.home.position+Vector3(-3.21,1.07,2.1)
	if seating:return d.home.position+Vector3(-2.11,1.04,.07)
	var p: Vector3=d.position+Vector3.UP*.902+d.basis.z*.45
	if nearby==5:p+=Vector3.LEFT*.83
	if nearby==9:p=p.lerp(car.position,.33)
	return p

func view_size() -> float:
	if journal:return game.zoom
	if nearby in [5,9]:return 4.65
	if task=="mow":return 4.89
	return 3.47 if seating else 3.94

func task_seconds() -> float:
	return ACTIONS[task][1]

func task_pose() -> String:
	return task

func advance(dt: float) -> void:
	if journal:return
	time+=dt
	var duration: float=task_seconds()
	var ratio:=clampf(time/maxf(.01,duration),0.,1.)
	if task in ["mow","snow"]:
		var p:=location(7)+Vector3.RIGHT*3.94*smoothstep(.03,.94,ratio)
		if survival:p.z+=get("mow_line")*.22
		p.y=d.land.at(p.x,p.z)
		if not free_at(p,false):
			stop_task()
			say("Что-то мешает косить")
			return
		d.velocity=(p-d.position)/dt
		d.position=p
		if task=="mow":yard.cut(p.x+.49)
		else:d.land.ground.set_shader_parameter("shovel_x",p.x+.64)
	d.rig.walk(d,dt)
	tools.apply(d,task_pose(),time,ratio)
	yard.animate(task_pose(),ratio)
	if seating:
		if not survival and floori(time/2.)>floori((time-dt)/2.):energy=mini(100,energy+(5 if fire else 3))
		return
	var current:=floori(ratio*(2. if task=="wood" else 3.)-.56)
	if current>=0 and current!=beat and task!="sleep":
		beat=current
		var sound: String={"wood":"chop","mow":"swish","house":"hammer","fence":"hammer","plugs":"metal","tires":"metal","body":"hammer","cook":"splash","heat":"chop"}.get(task_pose(),"rustle")
		d.sound.emit(sound)
	if ratio>=1.:finish()

func stop_task() -> void:
	d.position=saved_position
	d.rotation.y=saved_yaw
	d.velocity=Vector3.ZERO
	d.rig.model.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*d.rig.SCALE),Vector3.ZERO)
	d.luggage.visible=true
	d.reset_physics_interpolation()
	tools.visible=false
	task=""
	seating=false
	d.rig.walk(d,.01)
	yard.sync()

func finish() -> void:
	var id:=task
	stock.rubles-=price(id)
	energy-=int(ACTIONS[id][3])
	match id:
		"heat":
			wood-=1
			fire+=1
			option=1
			say("Печь затоплена     ·     Тепла на %d ноч."%fire)
		"cook":
			if ingredient==3:meals-=1
			elif ingredient<3:garden.stores[ingredient]-=1
			else:
				for i in stock.slots.size():
					if stock.carried[i] and stock.slots[i].has(ingredient):
						stock.slots[i][stock.slots[i].find(ingredient)]=-1
						break
			energy=mini(100,energy+40)
			say("Горячий обед     ·     Силы %d / 100"%energy)
		"sleep":
			day+=1
			energy=mini(100,(85 if fire else 54)+(15 if fixed else 0))
			fire=maxi(0,fire-1)
			if fed:milk+=1+kids
			if expecting:kids+=1
			say("День %d     ·     %s"%[day,"Родился козлёнок!" if expecting else "Силы восстановлены до %d"%energy])
			expecting=false
			fed=false
			mown=false
			fenced=false
			for bed in garden.beds:bed.tick(86400.)
			trade.advance(86400.)
		"sell":
			var cash:=revenue()
			for i in 3:
				if sale_filter<0 or sale_filter==i:garden.stores[i]=0
			stock.rubles+=cash
			say("Урожай продан     +%d ₽"%cash)
		"feed":
			hay=maxi(0,hay-1)
			fed=true
			option=1
			say("Козы сыты. Теперь можно оставить пару вместе")
		"breed":
			expecting=true
			say("После ночи в загоне появится козлёнок")
		"milk":
			say("Молоко продано     +%d ₽"%(milk*88))
			stock.rubles+=milk*88
			milk=0
		"kid":
			kids-=1
			stock.rubles+=430
			say("Козлёнок продан     +430 ₽")
		"house":
			fixed=true
			say("Сквозняка больше нет     ·     Сон даёт на 15 сил больше")
		"mow":
			mown=true
			saved_position=d.position
			saved_yaw=d.rotation.y
			stock.rubles+=480
			hay+=2
			say("Зоя заплатила 480 ₽ и отдала два тюка сена")
		"fence":
			fenced=true
			stock.rubles+=290
			say("Забор как новый     +290 ₽")
		"body":
			car.damage.restore_body()
			repainted=true
			car.enamel.set_shader_parameter("repainted",true)
			say("Кузов выправлен. Фары и стёкла целы")
		"tires":
			car.tread=1.
			say("Новый комплект шин     ·     Сцепление 100%")
		"plugs":
			car.ignition=1.
			say("Новые свечи     ·     Тяга 100%")
		"wood":
			wood+=4
			say("Дрова сложены     +4 полена")
		_:say("Силы %d / 100"%energy)
	stop_task()
	trade.save()
