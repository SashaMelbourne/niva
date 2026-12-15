# godot --headless --fixed-fps 30 --script res://tests/survival.gd -- --guest-garden
extends SceneTree
var game
var a
var d
var failed:=false
var checks:=0
var save_path:=""

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--guest-garden"):
		quit(2)
		return
	set_meta("survival",true)
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func check(ok: bool,msg: String) -> void:
	checks+=1
	if not ok:
		failed=true
		push_error("FAIL "+msg)

func key(k: int) -> void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=k
	if a.journal:a.hud._input(e)
	else:game._unhandled_input(e)

func visit(i: int) -> void:
	var p: Vector3=a.location(i)
	var indoor: bool=i in a.HOME
	if not indoor:p.y=d.land.at(p.x,p.z)
	a.walk_at(p+Vector3.UP*.021,"home" if indoor else "street",a.heading(i))
	for j in 4:await physics_frame
	if i not in [3,11,13]:
		check(a.nearby==i,"station %d seen %d"%[i,a.nearby])
		check(a.free_at(p,indoor) or i==9,"blocked %d %s"%[i,p])
	elif i==3:check(d.garden.nearby!=null,"bed")
	elif i==11:check(d.near_door(),"driver door")
	else:check(d.shop.near,"shop door")

func job(id: String,cancel:=false) -> void:
	for i in 12:
		if a.action_name()==id:break
		key(KEY_Q)
	key(KEY_E)
	for i in 3:await physics_frame
	check(a.task==id,"start "+id+" "+a.notice)
	if a.task!=id:return
	if cancel:key(KEY_ESCAPE)
	for i in 850:
		if not a.busy():break
		if a.is_reading:key(KEY_E)
		await physics_frame
	check(not a.busy(),"completed "+id)
	for i in 3:await physics_frame

func order(id: String) -> void:
	var q: Dictionary=a.quote(id)
	check(q.lock=="","order "+id+" "+q.lock+" "+a.clock()+" day "+str(a.day))
	if q.lock=="":a.finish_order(q)

func plant(crop: int) -> void:
	if not d.garden.nearby:return
	for i in 3:
		if i==1:key(KEY_1+crop)
		key(KEY_E)
		for j in 3:await physics_frame
		check(d.garden.target!=null,"plot step "+str(i))
		for j in 580:
			if not d.garden.target:break
			await physics_frame

func reload_check() -> void:
	var expected: Array=[a.s.duplicate(true),a.day,a.milk,a.stock.rubles,d.position,a.car.transform,a.garden.beds[1].stage]
	a.trade.path=save_path
	check(a.trade.save(),"atomic save")
	a.day=54
	a.milk=27
	a.stock.rubles=32177
	a.s.food=0.
	a.s.flask=0
	a.s.cargo=0.
	a.trade.restore()
	a.sync_world()
	for k in expected[0]:
		var val: Variant=expected[0][k]
		if val is float:check(is_equal_approx(val,a.s[k]),"reload scalar "+k)
		elif k=="wheels":
			for i in 4:check(is_equal_approx(val[i],a.s[k][i]),"wheel save")
		else:check(a.s[k]==val,"saved "+k+" got "+str(a.s[k])+" wanted "+str(val))
	check(a.day==expected[1] and a.milk==expected[2] and a.stock.rubles==expected[3],"saved stock")
	check(d.position.is_equal_approx(expected[4]) and a.car.transform.is_equal_approx(expected[5]),"saved location")
	check(a.garden.beds[1].stage==expected[6],"saved plot")
	a.trade.path=""

func run() -> void:
	for j in 12:await physics_frame
	a=game.life
	d=game.driver
	if not a.survival or a.trade.path!="" or d.garden.save_path!="":
		quit(2)
		return
	save_path="user://survival-test-%s.cfg"%OS.get_process_id()
	var s: Dictionary=a.s
	var before: float=s.minute
	var parked: Vector3=a.car.position
	key(KEY_J)
	for j in 6:await process_frame
	check(paused and a.journal and s.minute==before,"journal pauses clock")
	var new_goal: int=(a.selected+1)%a.PLACES.size()
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(not paused and s.goal==new_goal and d.state==d.DRIVING and parked==a.car.position,"route without teleport")
	key(KEY_E)
	for j in 300:await physics_frame
	check(d.state==d.WALKING,"leave car")
	for i in a.PLACES.size():await visit(i)
	await visit(7)
	await job("mow",true)
	check(not a.mown and not a.stock.rubles,"cancel unpaid")
	await job("mow")
	check(a.mown and a.stock.rubles==480 and a.hay>=3 and a.energy==51,"mowing reward & stamina")
	key(KEY_F)
	key(KEY_ENTER)
	check(s.flask==2,"snack panel")
	await visit(6)
	await job("house")
	await visit(0)
	await job("heat")
	await job("porridge")
	check(a.fire and a.wood==1 and a.fixed and a.meals==1,"heat & porridge")
	await visit(5)
	await job("feed")
	await job("breed")
	await visit(3)
	await plant(1)
	check(a.garden.beds[1].stage==a.Bed.WET and s.bucket==2 and s.flask==1,"bucket distinct from flask")
	await visit(12)
	await job("fill")
	order("drink")
	await visit(1)
	await job("read")
	await visit(2)
	await job("sleep")
	check(a.day==2 and a.rain() and s.yield_l==1 and s.pregnancy==1 and s.growth[1]==1,"first morning")
	print("CHECK day 2 ",s," cash ",a.stock.rubles)
	reload_check()
	check(d.home.inside,"restore interior")
	await visit(5)
	await job("milk")
	await job("feed")
	await visit(8)
	await job("fence")
	check(s.trust==2 and a.stock.rubles==530,"trust in two distinct days")
	await visit(13)
	key(KEY_E)
	for i in 5:await physics_frame
	check(d.shop.inside,"enter store")
	a.walk_at(d.shop.position+Vector3(-1.5,.025,.44),"shop")
	for i in 5:await physics_frame
	key(KEY_E)
	for i in 4:await physics_frame
	check(game.trade_menu.visible,"counter")
	game.trade_menu.choice=0
	game.trade_menu._confirm()
	check(s.bread==3 and a.stock.rubles==485,"bread")
	game.trade_menu.choice=6
	game.trade_menu._confirm()
	for i in 540:await physics_frame
	check(a.stock.rubles==835 and a.done("shift") and a.quote("shift").lock!="","shift paid once")
	order("drink")
	order("bread")
	order("heat")
	order("porridge")
	order("fill")
	order("drink")
	if s.minute<1020:order("wait")
	order("sleep")
	check(a.kids==1 and s.older==1 and a.garden.beds[1].stage==a.Bed.RIPE,"rain + birth + milk age")
	order("bread")
	order("drink")
	await visit(3)
	key(KEY_E)
	for i in 440:await physics_frame
	check(a.garden.stores[1]==1,"harvest")
	await visit(4)
	await job("beet")
	check(a.stock.rubles==1045 and a.garden.stores[1]==0,"beet sale once")
	await job("load")
	check(s.cargo>0. and s.goal==14,"load cargo")
	reload_check()
	a.car.damage.total_work+=11000.
	a.rolling(.03)
	check(is_equal_approx(s.cargo,.8),"damage freight")
	a.car.position=a.location(14)+Vector3(-4,1,1)
	await visit(14)
	await job("unload")
	check(s.drives==1 and s.cargo==0 and a.stock.rubles==1557,"pay damaged cargo")
	check(a.quote("unload").lock!="" and a.quote("load").lock!="","no duplicate freight")
	order("wood")
	order("heat")
	order("drink")
	a.buy(6)
	order("bread")
	order("fill")
	order("bread")
	order("wait")
	order("sleep")
	check(a.frost() and a.logs_needed()==2 and a.milk==0,"first frost and expired milk")
	print("CHECK day 4 ",s," cash ",a.stock.rubles)
	for i in range(4,16):
		if s.minute<420. or s.minute>=500.:check(false,"clock morning")
		if s.water<75:
			if not s.flask:order("fill")
			order("drink")
			if s.water<54:order("drink")
		while s.food<72:
			if not s.bread:a.buy(6)
			if not s.bread:break
			order("bread")
		if a.wood<a.logs_needed():order("wood")
		order("heat")
		if i==4:order("pump")
		elif i!=14:order("shift")
		if s.water<85:
			if not s.flask:order("fill")
			order("drink")
		if s.food<56:
			if not s.bread:a.buy(6)
			order("bread")
			if not s.bread:a.buy(6)
			order("bread")
		if s.minute<1020:order("wait")
		order("sleep")
		if i==7:print("CHECK week ",s," cash ",a.stock.rubles)
	print("CHECK day16 ",s.food," ",s.water," ",s.health," ",a.stock.rubles)
	check(a.season()==1 and s.nights==15 and s.rescues==0 and a.built("pump") and s.flask==4,"winter household")
	check(a.quote("dig").lock!="","winter dormancy")
	order("drink")
	if not s.bread:a.buy(6)
	order("bread")
	order("greenhouse")
	check(a.quote("dig").lock=="","winter cover")
	order("snow")
	a.stock.rubles=0
	s.fuel=0.
	s.food=1.
	s.water=1.
	s.strength=5.
	s.health=36.
	s.minute=420.
	s.flags.clear()
	s.bread=0
	s.flask=0
	order("help")
	order("fill")
	order("drink")
	order("read")
	order("shift")
	a.buy(6)
	order("bread")
	order("bread")
	check(a.stock.rubles==305 and s.health>0.,"destitution recovery")
	a.stock.rubles=0
	s.minute=650.
	order("tow")
	check(s.owed==1 and a.car.position.distance_to(a.car_anchor.origin)<6.,"tow on credit")
	order("debt")
	check(not s.owed,"pay in labour")
	s.minute=420.
	s.health=1.
	s.strength=0.
	s.food=0.
	s.flags.clear()
	var last: Vector3=a.car.position
	order("shift")
	check(s.rescues==1 and d.home.inside and s.health==32 and a.stock.rubles==0 and a.car.position==last,"collapse no payment")
	a.stock.rubles=35000
	s.food=100.
	s.water=100.
	for id in ["pen","garage","bath","rack","trailer","cellar","mat","tank","rug","radio","tires"]:
		s.minute=420.
		s.strength=100.
		s.water=100.
		s.food=100.
		order(id)
		a.sync_world()
	order("hitch")
	a.sync_world()
	check(a.car.hauling and a.car.tread==1. and a.scenery.trailer.visible,"upgrades")
	reload_check()
	# A summer route requires a physical stop at the apiary. Loaded cargo survives a save.
	a.day=43
	s.drives=2
	s.flags.clear()
	s.minute=420.
	s.fuel=12.
	s.food=99.
	s.water=99.
	s.strength=99.
	a.car.position=a.location(4)+Vector3(3.,.6,1.)
	order("longhaul")
	check(s.goal==18 and a.quote("unload").lock!="","summer pickup required")
	reload_check()
	a.car.position=a.location(18)+Vector3(3.,.6,1.)
	order("honey")
	a.car.position=a.location(14)+Vector3(-3.,.6,1.)
	order("unload")
	check(s.drives==3 and s.quote==1500 and not s.honey_stop,"paid mixed load")
	s.minute=420.
	a.fire=1
	a.meals=2
	s.flask=4
	a.garden.stores[1]=1
	order("soup")
	order("soup")
	check(s.stew==2 and s.quarter==2 and a.garden.stores[1]==0,"recipe fractions")
	order("dinner")
	order("catch")
	order("fishmeal")
	a.garden.stores[2]=1
	order("jar")
	order("preserves")
	check(s.jars==3 and not s.stew and s.fish==1,"food stocks")
	a.day=56
	s.minute=1080.
	order("sleep")
	check(a.day==57 and a.season()==0 and a.built("radio"),"second year")
	check(DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))==OK,"remove test file")
	print("SURVIVAL ", "FAIL" if failed else "PASS"," checks=",checks)
	quit(1 if failed else 0)
