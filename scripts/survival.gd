extends "res://scripts/survival_rules.gd"

const PLACES:=["Печка","Стол у окна","Кровать","Огород","Овощная лавка","Козлятник","Ремонт дома","Двор Зои","Соседский забор","Гараж и Нива","Дровник","Нива","Колонка","Сельпо","Склад сельпо","Пилорама","Пруд","Баня и мастерская","Пасека"]
const WORK:=[
	["heat","porridge","soup","eggs","tea","fishmeal","jar"],
	["read","sit","wait","fill","dinner","radio","rug"],
	["sleep","mat"],[],
	["beet","carrot","onion","sellmilk","kid","load","longhaul","fuel","fair","selljar"],
	["feed","breed","milk","grow","pen","sellmilk","kid"],
	["house","pump","tank","irrigate","greenhouse","cellar"],
	["mow","help","snow","seedling"],["fence"],
	["pour","body","wheel","tires","plugs","rack","trailer","hitch","color","tow"],
	["wood","stack"],[],["fill"],[],["unload","fuel"],["sawmill","timber","debt"],["catch"],
	["bath","wash","garage","mechanic"],["honey"]]
const HOME:=[0,1,2,6]
const GARAGE_COLORS:=["e0d6b9","315c4d","80372c","637785"]
var roads:=preload("res://scripts/village_map.gd").new()
var page_id:=0
var food_idx:=0
var active: Dictionary={}
var running_fast:=false
var scenery
var is_reading:=false
var mow_line:=0.
var car_anchor:=Transform3D.IDENTITY
var expired:=false
var ready_to_save:=false

func _init() -> void:
	survival=true
	hud=preload("res://scripts/survival_hud.gd").new()

func setup(world,economy) -> void:
	super.setup(world,economy)
	garden.survival=self
	game.inventory_menu.survival=self
	scenery=preload("res://scripts/seasons.gd").new()
	add_child(scenery)
	scenery.build(self)
	for obstacle in [yard.body,scenery.body]:game.animals.paths.add_obstacles(obstacle)
	car_anchor=car.transform

func start() -> void:
	super.start()
	ready_to_save=true
	sync_world()
	selected=maxi(0,s.goal)
	if not restored and not game.headless and not game.args.has("--guest-garden"):
		open_book(0)
	elif restored:say("С возвращением   ·   "+date_label())

func write_to(file: ConfigFile) -> void:
	super.write_to(file)
	file.set_value("survival","version",1)
	for key in s:file.set_value("survival",key,s[key])
	file.set_value("world","driving",d.state in [d.DRIVING,d.LEAVING,d.BOARDING])
	file.set_value("world","location","home" if d.home.inside else ("shop" if d.shop.inside else "street"))
	file.set_value("world","person",d.position if task=="" else saved_position)
	file.set_value("world","yaw",d.rotation.y if task=="" else saved_yaw)
	file.set_value("world","exit",d.home.outside)
	file.set_value("world","vehicle",car.transform)
	file.set_value("world","safe",car.safe)
	for key in ["low","lamps_on","coating","panels","rim_coating"]:
		file.set_value("vehicle",key,car.get(key))

func read_from(file: ConfigFile) -> void:
	if file.get_value("survival","version",0)!=1:return
	super.read_from(file)
	for key in s:
		var value: Variant=file.get_value("survival",key,s[key])
		if typeof(s[key])==typeof(value):s[key]=value
	s.minute=clampf(s.minute,420.,1500.)
	s.older=clampi(s.older,0,milk)
	kids=s.ages.size()
	car.transform=file.get_value("world","vehicle",car.transform)
	car.safe=file.get_value("world","safe",car.safe)
	car.last_good=car.safe
	car.reset_physics_interpolation()
	for key in ["low","lamps_on"]:car.set(key,file.get_value("vehicle",key,car.get(key)))
	for key in ["coating","panels","rim_coating"]:
		car.get(key).assign(file.get_value("vehicle",key,car.get(key)))
	car.update_lights()
	if not file.get_value("world","driving",true):
		var place: String=file.get_value("world","location","street")
		walk_at(file.get_value("world","person",d._landing()),place,file.get_value("world","yaw",0.))
		d.home.outside=file.get_value("world","exit",d.home.outside)
	restored=true
	last_impact=car.damage.total_work

func walk_at(pos: Vector3,room: String,yaw:=0.) -> void:
	if d.shopping:game.trade_menu.close()
	if d.pet.target:d.pet._release()
	car.hold_for_driver(true)
	car.door.rotation.y=0.
	d.state=d.WALKING
	d.action=false
	d.progress=1.
	d.luggage.visible=true
	d.velocity=Vector3.ZERO
	if d.shop.inside!=(room=="shop"):
		if room=="shop":d.position=d.shop.position+Vector3.LEFT*6.
		d.shop.cross_door(d)
	if d.home.inside!=(room=="home"):
		if room=="home":d.position=entrance()
		d.home.cross_door(d)
	if not d.indoors():d.collision_mask=1|4
	d.position=pos
	d.rotation.y=yaw
	d.rig.walk(d,.01)
	d.reset_physics_interpolation()
	nearby=-1
	game.focal=d.focus()

func entrance() -> Vector3:
	var p: Vector3=d.home.threshold+Vector3.RIGHT*1.49
	p.y=d.land.at(p.x,p.z)+.03
	return p

func rescue_home() -> void:
	walk_at(location(2)+Vector3.UP*.025,"home",heading(2))
	s.goal=0

func return_car() -> void:
	var p:=car_anchor
	if d.on_foot() and d.position.distance_to(p.origin)<3.:p.origin.z+=4.5
	p.origin.y=d.land.at(p.origin.x,p.origin.z)+.71
	car.transform=p
	car.safe=p
	car.last_good=p
	car.reset_requested=false
	car.bog.fill(0.)
	car.reset_physics_interpolation()
	if d.state==d.DRIVING:car.hold_for_driver(false)
	s.goal=11

func location(i: int) -> Vector3:
	match i:
		12:return yard.ground(-5.62,-2.36)
		13:return d.shop.position+Vector3(-6.48,0,.2)
		14:return yard.ground(108.,-60.)
		15:return yard.ground(-4.8,27.)
		16:return yard.ground(53.75,-55.15)
		17:return yard.ground(-9.78,-5.42)
		18:return yard.ground(-7.3,84.2)
	return super.location(i)

func route(i: int) -> Vector3:
	if d.home.inside and i not in HOME:return d.home.threshold-Vector3.RIGHT*.83
	if d.shop.inside and i!=13:return d.shop.position+Vector3(-3.78,0,.54)
	if i in HOME and not d.home.inside:return entrance()
	if i==13 and d.shop.inside:return d.shop.position+Vector3(-1.41,0,-.64)
	if i==11:return d._landing()
	return location(i)

func heading_to(i: int) -> Vector3:
	var p:=route(i)
	if d.state!=d.DRIVING:return p
	if (i in [13,14] and car.position.z>12.) or (i==18 and car.position.z<77.):
		var z: float=car.position.z+(11. if i==18 else -11.)
		return Vector3(roads.avenue(z),0.,z)
	if (i in [13,14] or (p.x<12. and car.position.x>22.)) and p.distance_to(car.position)>11.:
		return roads.path_to(self,car.position,p)
	return p

func scan() -> void:
	var before:=nearby
	var previous:=option
	super.scan()
	if not d.indoors() and not d.home.near and not d.shop.near and not garden.nearby and not d.near_door():
		for i in [12,14,15,16,17,18]:
			if d.position.distance_to(location(i))<1.53:
				nearby=i
				break
	if nearby<0:return
	if before==nearby:
		option=clampi(previous,0,WORK[nearby].size()-1)
		return
	option=0
	if nearby==9:wheel=nearest_wheel()
	for i in WORK[nearby].size():
		if WORK[nearby][i]!="tow" and quote(WORK[nearby][i]).lock=="":
			option=i
			break

func nearest_wheel() -> int:
	var best:=INF
	var idx:=0
	for i in 4:
		var dist: float=d.position.distance_squared_to(car.wheels[i].global_position)
		if dist<best:
			best=dist
			idx=i
	return idx

func action_name() -> String:
	return WORK[nearby][option] if nearby>=0 and not WORK[nearby].is_empty() else ""

func turn(n: int) -> void:
	if nearby>=0:option=posmod(option+n,WORK[nearby].size())
	ttl=0.

func walk_speed() -> float:
	if s.strength<=5.:return 1.28
	return 3.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.83

func bag_status() -> String:
	return "Сытость %d   ·   вода %d   ·   силы %d   ·   здоровье %d     /     Фляга %.1f л   ·   хлеб %d   ·   молоко %d л   ·   F пешком — перекус"%[roundi(s.food),roundi(s.water),energy,roundi(s.health),s.flask*.5,s.bread,milk]

func eat_slot(at: Vector2i) -> void:
	if at.x<0 or (stock.accessible(at) and stock.slots[at.x][at.y]==3):
		finish_order(quote("drink"))
		publish()
		return
	if not stock.is_food(at):return
	var id: int=stock.slots[at.x][at.y]
	if id in [8,10,11]:
		say("Этот продукт нужно приготовить у печи")
		return
	if s.minute>1485.:
		say("Пора спать")
		return
	if spend(15.):
		stock.slots[at.x][at.y]=-1
		match id:
			5:nourish(12,9)
			6:nourish(30,0)
			7:nourish(22,12)
			9:nourish(51,0)
		result_text="Сытость %d   ·   вода %d"%[roundi(s.food),roundi(s.water)]
	publish()

func buy(id: int) -> String:
	if id==-1:
		var q:=quote("shift")
		if q.lock!="":return q.lock
		game.trade_menu.close()
		begin(q)
		return ""
	if id<6 or id>11:return ""
	if s.minute+30.>1140.:return "Покупки нужно закончить до 19:00"
	var cost: int=trade.PRICES[id-6]
	if stock.rubles<cost:return "Не хватает %d ₽"%(cost-stock.rubles)
	if id>8:
		var room:=false
		for i in stock.slots.size():
			if stock.carried[i] and stock.slots[i].has(-1):room=true
		if not room:return "Нет места. Рюкзак в Ниве, клавиша Tab."
	if spend(30.):
		stock.rubles-=cost
		s.spent+=cost
		match id:
			6:s.bread+=2
			7:milk+=1
			8:meals+=3
			_:stock.put(id)
		d.shop.seller.gesture=1.
		result_text=stock.ITEMS[id]+"   ·   −%d ₽   ·   %s"%[cost,clock()]
	publish()
	return result_text

func open_book(index: int) -> void:
	game._inspect_car(false)
	if game.overlay:
		game.overlay.help=false
		game.overlay.visible=true
	ttl=0.
	d.action=false
	page_id=index
	journal=true
	hud.visible=true
	get_tree().paused=true
	hud.paper.queue_redraw()

func close_journal() -> void:
	journal=false
	get_tree().paused=false
	hud.paper.queue_redraw()

func travel(i: int) -> void:
	s.last=s.goal
	s.goal=i
	close_journal()
	say("Маршрут   ·   "+PLACES[i])
	trade.save()

func book_key(k: int) -> void:
	if (k==KEY_G and page_id!=4) or (k==KEY_F and page_id!=2):
		page_id=4 if k==KEY_G else 2
		hud.paper.queue_redraw()
		return
	if k in [KEY_ESCAPE,KEY_J,KEY_F,KEY_G]:
		close_journal()
		return
	if k in [KEY_TAB,KEY_RIGHT,KEY_D,KEY_LEFT,KEY_A]:
		page_id=posmod(page_id+(-1 if k in [KEY_LEFT,KEY_A] else 1),5)
	elif page_id==4 and k in [KEY_ENTER,KEY_E,KEY_SPACE]:
		s.detour=not s.detour
	elif page_id==0 and k==KEY_BACKSPACE:
		s.goal=-1
		close_journal()
	elif page_id==3:
		if k==KEY_F8:
			close_journal()
			game.change_mode()
		elif k==KEY_ENTER:
			if trade.save():get_tree().quit()
		elif k==KEY_R:
			if can_act():
				close_journal()
				begin(quote("tow"))
			else:say("Сначала остановись")
	elif page_id in [0,2]:
		var move:=int(k in [KEY_DOWN,KEY_S])-int(k in [KEY_UP,KEY_W])
		if page_id==0:selected=posmod(selected+move,PLACES.size())
		else:food_idx=posmod(food_idx+move,FOOD.size())
		if k in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			if page_id==0:travel(selected)
			elif can_act():
				var q:=quote(FOOD[food_idx])
				if q.lock=="":
					close_journal()
					finish_order(q)
					publish()
			else:say("Сначала остановись")
	hud.paper.queue_redraw()

func can_act() -> bool:
	return d.state==d.WALKING or (d.state==d.DRIVING and car.linear_velocity.length()<.24 and absf(car.drive)<.065)

func handle(e: InputEvent) -> bool:
	if journal:return true
	if d.shopping or game.inventory_menu.visible:return false
	if not (e is InputEventKey and e.pressed and not e.echo):return task!=""
	var k: int=e.physical_keycode
	if garden.target:
		if k==KEY_ESCAPE:
			garden.target.refresh()
			garden.pose.visible=false
			garden.target=null
		elif k==KEY_SPACE and s.completed.has(plot_order(garden.target)) and not garden.approach:
			garden.time=garden.DURATION[garden.target.stage]
		return true
	if task!="":
		if k==KEY_ESCAPE:stop_task()
		elif k==KEY_SPACE and s.completed.has(task):running_fast=true
		elif task=="read" and k in [KEY_LEFT,KEY_RIGHT,KEY_Q]:
			page=posmod(page+(-1 if k==KEY_LEFT else 1),DIARY.size())
			d.sound.emit("rustle")
		elif is_reading and k==KEY_E:finish()
		return true
	if k==KEY_F1 and game.overlay:
		game.overlay.help=true
		game.overlay.visible=true
		game.overlay.canvas.queue_redraw()
		hud.visible=false
		get_tree().paused=true
		return true
	if k==KEY_R:
		if can_act() and not d.pet.target:open_book(3)
		else:say("Остановись, прежде чем вызвать трактор")
		return true
	if k in [KEY_J,KEY_ESCAPE,KEY_G] or (k==KEY_F and d.state==d.WALKING):
		if not d.pet.target and d.state in [d.WALKING,d.DRIVING]:
			open_book(3 if k==KEY_ESCAPE else (4 if k==KEY_G else (2 if k==KEY_F else 0)))
		return true
	if k==KEY_TAB and (not can_act() or d.pet.target):
		say("Сначала остановись")
		return true
	if k in [KEY_T,KEY_N,KEY_B] and d.home.inside and built("radio"):
		radio.control(k)
		return true
	if k in [KEY_1,KEY_2,KEY_3,KEY_4] and nearby==9 and d.state==d.WALKING:
		option=WORK[9].find("wheel")
		wheel=k-KEY_1
		return true
	if k==KEY_Q and d.state==d.WALKING and nearby>=0:
		turn(-1 if e.shift_pressed else 1)
		return true
	return super.handle(e)

func interact() -> bool:
	if nearby<0 or d.pet.target or garden.target:return false
	begin(quote(action_name()))
	return true

func begin(q: Dictionary) -> void:
	if q.lock!="":
		say(q.lock)
		return
	active=q
	saved_position=d.position
	saved_yaw=d.rotation.y
	if q.id=="tow" and d.state==d.DRIVING:car.hold_for_driver(true)
	elif nearby>=0 and nearby!=9 and q.id!="tow":
		var p:=location(nearby)
		if not d.indoors():p.y=d.land.at(p.x,p.z)
		if not free_at(p,d.indoors()):
			say("Проход занят. Переставь Ниву")
			return
		d.position=p
		d.rotation.y=heading(nearby)
	elif nearby==9:
		var part: Vector3=car.wheels[wheel].global_position if q.id=="wheel" else car.position
		d.rotation.y=atan2(part.x-d.position.x,part.z-d.position.z)
	d.velocity=Vector3.ZERO
	d.reset_physics_interpolation()
	time=0.
	beat=-1
	task=q.id
	running_fast=false
	is_reading=false
	mow_line=0.
	mow_score=0.
	ttl=0.
	if task in ["read","sit","wait","sleep"]:d.luggage.visible=false
	yard.begin(task_pose())

func task_pose() -> String:
	match task:
		"porridge","soup","eggs","tea","fishmeal","jar":return "cook"
		"pump","garage","bath","pen","mat","rack","tank","greenhouse":return "house"
		"wheel","mechanic","hitch":return "plugs"
		"fill","pour","irrigate":return "feed"
		"wait":return "sit"
		"longhaul","honey":return "load"
	return task

func task_seconds() -> float:
	if task=="catch":return 5.
	if task=="read":return 4.
	if task=="shift":return 4.
	if task=="mow":return 6.
	if task=="snow":return 4.
	if ACTIONS.has(task_pose()):return maxf(2.2,ACTIONS[task_pose()][1])
	return clampf(active.mins*.022,1.65,4.)

func viewpoint() -> Vector3:
	if task=="tow":return car.position
	if task=="catch":return d.position+Vector3(0,.57,-1.47)
	if task in ["read","sit","wait"]:return d.home.position+Vector3(-2.11,1.04,.07)
	return super.viewpoint()

func view_size() -> float:
	if task=="tow":return 10.
	if task=="catch":return 6.7
	return super.view_size()

func advance(dt: float) -> void:
	if journal:return
	if task=="tow":
		time+=dt
		if time>=task_seconds():finish()
		return
	if is_reading:
		d.rig.walk(d,dt)
		tools.apply(d,"read",time,1.)
		return
	if task=="mow":
		var u:=time/task_seconds()
		mow_line=clampf(mow_line+Input.get_axis("left","right")*dt*2.,-1.,1.)
		if absf(mow_line-sin(u*TAU*1.5)*.81)<.45:mow_score+=dt/task_seconds()
	super.advance(dt*(4. if running_fast else 1.))

func stop_task() -> void:
	if task=="tow" and d.state==d.DRIVING:
		car.hold_for_driver(false)
		task=""
	else:super.stop_task()
	active={}
	is_reading=false
	scenery.snow_path()

func finish() -> void:
	if task=="read" and not is_reading:
		is_reading=true
		return
	var q:=active
	if task in ["mow","snow"]:
		saved_position=d.position
		saved_yaw=d.rotation.y
	stop_task()
	finish_order(q)
	nearby=-1
	publish()

func sync_world() -> void:
	car.tyre_health=s.wheels
	car.tread=(s.wheels[0]+s.wheels[1]+s.wheels[2]+s.wheels[3])*.25
	car.hauling=s.attached
	car.weather_grip=.77 if frost() else (.84 if rain() else 1.)
	car.motor_on=not car.parked and s.fuel>0.
	car.enamel.set_shader_parameter("paint",Color(GARAGE_COLORS[s.paint]))
	yard.sync()
	scenery.sync()
	energy=roundi(s.strength)

func publish() -> void:
	sync_world()
	super.publish()

func rolling(dt: float) -> void:
	var spent_work:=maxf(0.,car.damage.total_work-last_impact)
	last_impact=car.damage.total_work
	if s.cargo>0. and spent_work>900.:
		s.cargo=maxf(.05,s.cargo-minf(.65,spent_work/55000.))
		say("Удар   ·   сохранность груза %d%%"%roundi(100.*s.cargo))
	if car.parked:return
	car.motor_on=s.fuel>0.
	var metres: float=car.linear_velocity.slide(Vector3.UP).length()*dt
	var churn:=minf(8.,car.slip)*dt*absf(car.drive)
	if metres<.05*dt and churn<.01*dt:return
	var usage: float=(metres+.45*churn)*.0145*(1.+.13*car.mud+.14*int(s.attached))
	if s.fuel>0.:
		s.fuel=maxf(0.,s.fuel-usage)
		if s.fuel<=0.:say("Бак пуст   ·   принеси канистру из лавки или нажми R")
	car.ignition=maxf(0.,car.ignition-(metres+churn)*.000062)
	for i in 4:
		var wear: float=(metres*(1.+car.bog[i])+.7*churn)*.00044
		s.wheels[i]=maxf(0.,s.wheels[i]-wear)
	car.tread=(s.wheels[0]+s.wheels[1]+s.wheels[2]+s.wheels[3])*.25

func _process(dt: float) -> void:
	if not ready_to_save:return
	ttl=maxf(0.,ttl-dt)
	if hud.visible:hud.paper.queue_redraw()
	if journal or d.shopping or game.inventory_menu.visible:return
	rolling(dt)
	scenery.update_weather(dt)
	if task!="" or garden.target or (game.overlay and game.overlay.help):return
	var sprint: bool=d.state==d.WALKING and d.velocity.length()>2.5
	var old_minute: float=s.minute
	var minutes:=minf(dt,1500.-s.minute)
	drain(s,minutes,sprint)
	trade.advance(s.minute-old_minute)
	energy=roundi(s.strength)
	if s.cargo>0. and (s.minute>1080. or (s.honey_stop and s.minute>900.)):
		s.cargo=0.
		s.blocked=day+1
		s.honey_stop=false
		result_text="Срок истёк. Завтра начни с мелкой работы"
		publish()
	if s.health<=0. or s.minute>=1500.:
		if can_act():
			dawn(s.health<=0. or not d.home.inside)
			publish()
			expired=false
		elif not expired or ttl<=0.:
			expired=true
			say("Останови Ниву в безопасном месте   ·   пора отдыхать")
	autosave+=dt
	if autosave>=12.:
		autosave=0.
		trade.save()
