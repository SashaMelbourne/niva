# Isolated gameplay capture. Run at 30 fps with --guest-garden --clean.
extends SceneTree
# Length, location, action, chapter, caption, subheading.
const CUTS:=[
	[81,-1,"intro","О К Т Я Б Р Ь     /     Б Е Р Ё З О В К А","Нива","Один вечер в деревне"],
	[55,-1,"journal","","",""],
	[80,10,"wood","07   /   Д В О Р","Запас на зиму","Четыре полена для печи"],
	[54,0,"heat","07   /   Д О М","Затопить печь","В тёплом доме сон восстанавливает больше сил"],
	[71,0,"cook","01   /   Д О М","Горячий ужин","Каша из кладовой      +40 сил"],
	[43,1,"sit","01   /   Д О М","Передохнуть","Силы понемногу возвращаются"],
	[79,1,"read","01   /   Д О М","Папин дневник","Четыре страницы из старой тетради"],
	[66,3,"dig","02   /   О Г О Р О Д","Вскопать грядку",""],
	[55,3,"sow","02   /   О Г О Р О Д","Посадить свёклу","Морковь, свёкла или лук"],
	[71,3,"water","02   /   О Г О Р О Д","Полить всходы","К утру можно будет собрать урожай"],
	[114,7,"mow","05   /   П О Д Р А Б О Т К А","Скосить траву у Зои","480 ₽ и два тюка сена"],
	[74,8,"fence","05   /   П О Д Р А Б О Т К А","Подлатать забор","Ещё 290 ₽ на хозяйство"],
	[57,5,"feed","03   /   К О З Л Я Т Н И К","Разложить сено","Сытые козы дают молоко"],
	[52,5,"breed","03   /   К О З Л Я Т Н И К","Оставить пару вместе","Ночью ждём пополнения"],
	[77,2,"sleep","01   /   Д О М","Спать до утра",""],
	[66,5,"born","03   /   Н О В Ы Й   Д Е Н Ь","В загоне козлёнок","Две взрослые козы и один малыш"],
	[51,5,"milk","03   /   К О З Л Я Т Н И К","Продать молоко","Литр парного молока      +88 ₽"],
	[65,3,"harvest","02   /   О Г О Р О Д","Собрать урожай","Свёкла поспела за ночь"],
	[53,4,"sell","02   /   Л А В К А","Продать свёклу","Выручка за урожай      +210 ₽"],
	[85,6,"house","04   /   Д О М","Починить окно и стены","Сквозняк устранён      +15 сил за ночь"],
	[88,9,"body","06   /   Н И В А","Выправить кузов","Убираем вмятины, меняем разбитые фары"],
	[78,9,"tires","06   /   Н И В А","Сменить шины","Сцепление на мокрой дороге"],
	[68,9,"plugs","06   /   Н И В А","Заменить свечи","Двигатель снова тянет в полную силу"],
	[62,11,"board","08   /   М А Г Н И Т О Л А","За руль","T    Радио       N    Следующая запись       B    Громкость"],
	[162,-1,"radio","08   /   М А Г Н И Т О Л А","Последняя электричка","Кассета 01     /     В дороге"]
]
var game
var s
var d
var frame:=-1
var local:=-1
var shot:=-1
var layer:=CanvasLayer.new()
var paper:=Control.new()
var font:=ThemeDB.fallback_font
var failed:=false
var draft:=OS.get_cmdline_user_args().has("--draft")
var length:=0
var id:=""
var span:=5.
var center:=Vector3.INF
var prev:=""
var score:=AudioStreamPlayer.new()
var shade:=GradientTexture2D.new()

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--guest-garden"):
		push_error("Guest mode required")
		quit(1)
		return
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	layer.layer=9
	root.add_child(layer)
	layer.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.draw.connect(paint)
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color(.018,.034,.027,0.),Color(.018,.034,.027,.88)])
	shade.fill_to=Vector2(0,1)
	shade.height=256
	root.add_child(score)
	score.stream=preload("res://assets/sounds/lights.ogg")
	score.volume_db=-18.
	score.play.call_deferred()

func expect(ok: bool,reason: String) -> void:
	if ok:return
	failed=true
	push_error("FRAME "+str(frame)+" "+reason)

func show_ui(flag: bool) -> void:
	game.overlay.visible=flag
	game.overlay.canvas.visible=flag
	s.hud.visible=flag

func change() -> void:
	if s.seating:s.finish()
	expect(not s.busy() and not d.garden.target,"unfinished "+id)
	prev=id
	shot+=1
	local=0
	if shot==CUTS.size():return
	var cut: Array=CUTS[shot]
	length=cut[0]
	id=cut[2]
	var i: int=cut[1]
	Engine.time_scale=1.72
	show_ui(false)
	print("CUT ",shot," ",id," frame=",frame," cash=",s.stock.rubles," ",s.notice)
	if i>=0:
		if i!=s.selected or d.state==d.DRIVING or id=="born":s.travel(i)
		expect(i==3 or i==11 or s.nearby==i,"bad arrival "+id+" "+s.notice)
		center=d.position+Vector3.UP*.89+d.basis.z*.45
		span=4.47
	if i in [3,5,9]:
		if i==3:
			d.garden.crop=1
			center=d.garden.beds[1].position+Vector3(.0,.63,-.44)
			span=4.59
		if i==5:
			center=s.yard.trough+Vector3(-.72,.69,.01)
			span=5.16
		if i==9:
			center=d.position.lerp(game.car.position,.55)+Vector3.UP*.34
			span=5.43
	match id:
		"intro":
			Engine.time_scale=1.
			center=Vector3(-2.39,.58,2.4)
			span=9.9
		"journal":
			show_ui(true)
			s.journal=true
			game.car.hold_for_driver(true)
			s.selected=10
		"wood":
			s.journal=false
			center=s.yard.stump+Vector3(0,.957,.181)
		"heat","cook":
			center=d.home.position+Vector3(-1.21,1.116,-1.27)
			span=4.31
		"sit","read":
			center=d.home.position+Vector3(-2.032,1.078,.117)
			span=3.62
			if id=="read":center+=Vector3(.355,0,-.355)
		"mow":
			span=5.42
		"sleep":
			center=d.home.position+Vector3(-3.215,1.19,2.01)
			span=4.27
		"born":
			expect(s.kids==1 and s.milk>0,"newborn")
			span=4.69
		"sell":center+=Vector3.UP*.22
		"house":center+=Vector3.UP*.308
		"body":
			game.car.damage._impact(Vector3(-.56,.68,-1.64),Vector3.BACK,.3,46000.)
			s.car.ignition=.67
			s.car.tread=.42
		"board":
			expect(s.fixed and s.car.damage.dents==0 and s.car.tread==1. and s.car.ignition==1.,"mechanics")
			center=game.car.position+Vector3(.49,.117,-.273)
			span=5.36
			Engine.time_scale=1.32
		"radio":
			Engine.time_scale=1.
			expect(d.state==d.DRIVING,"driver did not board")
			game.car.auto_drive=true
			game.car.lamps_on=true
			game.car.update_lights()
			s.radio.tune(1)
			s.radio.gain=-7.
			s.radio.player.volume_db=-7.
			show_ui(true)
			span=5.56
			center=game.car.position
	game.photo_center=center
	game.zoom=span
	game.cam.size=span
	if i>=0 and id in s.ACTIONS:
		for j in 5:
			if s.action_name()==id:break
			s.turn(1)
		expect(s.action_name()==id,"wrong option "+s.action_name())

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	if not s:
		s=game.life
		d=game.driver
		print("RECORD ",root.size," canvas=",paper.size)
		expect(s.trade.path=="" and d.garden.save_path=="","guest mode")
	frame+=1
	local+=1
	if local>=length:change()
	if shot>=CUTS.size():
		print("LIFE FILM ", "FAIL" if failed else "PASS"," frames=",frame)
		quit(1 if failed else 0)
		return false
	var t:=float(local)/length
	if id=="journal":
		if local==length-1:s.journal=false
	elif id=="intro":
		span=lerpf(9.9,6.1,smoothstep(.04,1.,t))
		center=Vector3(-2.39,.58,2.4).lerp(game.car.position,smoothstep(.04,1.,t))
	elif id=="radio":
		if local>25:game.car.command=Vector2(.079,.673)
		span=lerpf(5.56,12.,smoothstep(.17,1.,t))
		center=game.car.position+Vector3.UP*.15
		if t>.88:s.radio.player.volume_db=-7.-60.*smoothstep(.88,1.,t)
		if local==length-8:
			game.muted_for_exit=true
			game.audio.silence()
			game.animals.silence()
			s.radio.off()
			score.stop()
			score.stream=null
	elif id=="born":
		var kid=s.yard.herd.back()
		center=kid.mesh.position.lerp(s.yard.trough,.26)+Vector3.UP*.55
	elif local==6:
		d.action=true
	if local==12 and id in s.ACTIONS:expect(s.task==id,"start "+id+" "+s.notice)
	if id=="mow":center=d.position+Vector3(.672,.784,0.)
	if id=="board":score.volume_db=-18.-48.*t
	if id=="read" and local==42:s.page=1
	game.photo_center=center
	game.zoom=span
	game.cam.size=span*(1.-.058*smoothstep(0.,1.,t))
	if id=="journal" or id=="radio":game.cam.size=span
	paper.queue_redraw()
	if draft and (local==(17 if id=="sleep" else floori(length*.51)) or local==length-6):
		snapshot("qa-%02d-%d"%[shot,1 if local==length-6 else 0])
	return false

func snapshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.get_width()>960:img.resize(960,540,Image.INTERPOLATE_LANCZOS)
	img.save_png("res://build/"+path+".png")

func paint() -> void:
	if shot<0 or shot>=CUTS.size() or id=="journal":return
	var cut: Array=CUTS[shot]
	var w:=paper.size.x
	var h:=paper.size.y
	var main:=Color("fff3dc")
	var amber:=Color("ffcc7b")
	var y:=h-137.
	var a:=smoothstep(0.,8.,local)
	var x:=64.-(1.-a)*14.
	if id=="sleep":
		var u:=smoothstep(22.,43.,local)*(1.-smoothstep(51.,69.,local))
		paper.draw_rect(Rect2(0,0,w,h),Color(.014,.028,.034,u))
	paper.draw_texture_rect(shade,Rect2(0,h-228,w,228),false)
	paper.draw_rect(Rect2(x,y+3.,4,95),Color(amber,a))
	paper.draw_string(font,Vector2(x+21,y+15),cut[3],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(amber,a))
	paper.draw_string(font,Vector2(x+18,y+64),cut[4],HORIZONTAL_ALIGNMENT_LEFT,-1,42,Color(main,a))
	paper.draw_string(font,Vector2(x+21,y+96),cut[5],HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color(main,a))
	if id=="read":
		var p:=w-442.
		var rect:=Rect2(p,167,381,321)
		paper.draw_rect(rect,Color("eedcbb"))
		paper.draw_string(font,rect.position+Vector2(28,53),s.DIARY[s.page][0],HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("244e41"))
		paper.draw_multiline_string(font,rect.position+Vector2(28,105),s.DIARY[s.page][1],HORIZONTAL_ALIGNMENT_LEFT,323,20,-1,Color("292925"))
	if id=="intro" or id=="radio":
		var alpha:=1.-smoothstep(.0,17.,local) if id=="intro" else smoothstep(.91,1.,float(local)/length)
		paper.draw_rect(Rect2(0,0,w,h),Color(.012,.024,.021,alpha))
