# godot --headless --fixed-fps 30 --script res://tools/life_test.gd -- --guest-garden
extends SceneTree
var game
var s
var d
var failed:=false

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("FAIL "+label)
		failed=true

func key(code: int) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	game._unhandled_input(event)

func go(i: int) -> void:
	key(KEY_J)
	check(s.journal,"open journal %d"%i)
	key([KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,KEY_MINUS,KEY_EQUAL][i])
	await physics_frame
	await physics_frame
	print("visit ",i," nearby ",s.nearby," pos ",d.position," ",s.notice if s.ttl else "")
	check(not s.journal,"travel %d"%i)
	if s.journal:s.close_journal()
	if i==3:check(d.garden.nearby==d.garden.beds[1],"garden")
	elif i==11:check(d.near_door(),"driver door")
	else:check(s.nearby==i,"location %d"%i)

func do_job(id: String) -> void:
	for i in 6:
		if s.action_name()==id:break
		key(KEY_Q)
	key(KEY_E)
	await physics_frame
	await physics_frame
	check(s.task==id,"start "+id+" "+s.notice)
	if s.task!=id:return
	if s.seating:
		for i in 9:await physics_frame
		key(KEY_Q)
		key(KEY_E)
	for i in 750:
		if not s.busy():break
		await physics_frame
	check(not s.busy(),"finish "+id)
	print("job ",id," ",s.notice," ₽ ",s.stock.rubles)

func run() -> void:
	s=game.life
	d=game.driver
	check(s.trade.path=="" and d.garden.save_path=="","isolated save")
	if failed:
		quit(1)
		return
	for i in 15:await physics_frame
	await go(6)
	key(KEY_E)
	await physics_frame
	await physics_frame
	check(not s.busy() and not s.fixed,"no overdraft")
	await go(7)
	await do_job("mow")
	check(s.stock.rubles==480 and s.mown and s.hay==3,"mow")
	key(KEY_E)
	await physics_frame
	await physics_frame
	check(not s.busy() and s.stock.rubles==480,"daily limit")
	await go(8)
	await do_job("fence")
	await go(6)
	await do_job("house")
	check(s.fixed and s.stock.rubles==530 and not d.home.worn.visible,"window")
	await go(10)
	await do_job("wood")
	await go(0)
	await do_job("heat")
	await do_job("cook")
	check(s.fire==1 and s.meals==1 and s.wood==5,"cooking")
	await go(1)
	await do_job("sit")
	await do_job("read")
	check(s.page==1,"read")
	await go(5)
	await do_job("feed")
	await do_job("breed")
	await go(3)
	var b=d.garden.beds[1]
	for stage in 3:
		key(KEY_2)
		key(KEY_E)
		for j in 590:
			await physics_frame
			if b.stage>stage:break
		check(b.stage==stage+1,"bed stage %d"%stage)
	await go(2)
	await do_job("sleep")
	check(s.day==2 and s.kids==1 and s.yard.herd.size()==3 and s.milk==1 and s.energy==100 and not s.mown,"next day")
	check(b.stage==b.RIPE,"harvest after sleep")
	await go(3)
	key(KEY_E)
	for j in 590:
		await physics_frame
		if b.stage==b.FALLOW:break
	check(d.garden.stores[1]==1,"beets")
	await go(4)
	await do_job("sell")
	check(d.garden.stores[1]==0 and s.stock.rubles==740,"sale")
	await go(5)
	await do_job("milk")
	await do_job("kid")
	check(s.kids==0 and s.yard.herd.size()==2,"sale of kid")
	await go(9)
	s.car.tread=.42
	s.car.ignition=.77
	s.car.damage._impact(Vector3(.56,.68,-1.64),Vector3.BACK,.3,46000.)
	await process_frame
	await process_frame
	check(s.car.damage.dents>0,"dent")
	await do_job("body")
	await do_job("tires")
	await do_job("plugs")
	check(s.car.tread==1. and s.car.ignition==1. and s.car.damage.dents==0 and s.car.damage.broken==Vector2.ZERO,"repair")
	await go(11)
	key(KEY_E)
	for j in 450:
		await physics_frame
		if d.state==d.DRIVING:break
	check(d.state==d.DRIVING,"boarding")
	s.kids=2
	s.stock.rubles=123
	s.garden.stores[1]=7
	s.trade.path="res://build/test-homestead.cfg"
	s.trade.save()
	s.stock.rubles=4
	s.kids=0
	s.garden.stores[1]=0
	s.trade.restore()
	check(s.kids==2 and s.stock.rubles==123 and s.garden.stores[1]==7,"reload")
	s.trade.path=""
	print("LIFE TEST ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
