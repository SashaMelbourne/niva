extends "res://scripts/journal.gd"

const TABS:=["Дела и адреса","Хозяйство","Еда и питьё","Пауза","Карта"]
const GREEN:=Color("153c35")
const TEAL:=Color("246054")
const RED:=Color("994333")
const GRAY:=Color("56675d")
const LIGHT:=Color("e4e6d6")
const NOTE:=Vector2(1120,744)
var scale_ui:=1.
var row_rects: Array[Rect2]=[]

func setup(state) -> void:
	super.setup(state)
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=4

func _input(e: InputEvent) -> void:
	if not life:return
	if life.game.overlay and life.game.overlay.help and get_tree().paused and not life.journal:
		get_viewport().set_input_as_handled()
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_F1,KEY_ESCAPE]:
			life.game.overlay.help=false
			get_tree().paused=false
			visible=true
		return
	if not life.journal:return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:life.book_key(e.physical_keycode)
	elif e is InputEventMouseButton and e.pressed:
		var pos: Vector2=(paper.get_local_mouse_position()-origin)/scale_ui
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			life.book_key(KEY_DOWN if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else KEY_UP)
			return
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		if not Rect2(Vector2.ZERO,NOTE).has_point(pos) or Rect2(1068,14,44,55).has_point(pos):
			life.close_journal()
			return
		for i in 5:
			if Rect2(375+i*139,14,136,54).has_point(pos):
				life.page_id=i
				paper.queue_redraw()
				return
		if life.page_id==4 and Rect2(382,607,700,70).has_point(pos):life.book_key(KEY_SPACE)
		for i in row_rects.size():
			if not row_rects[i].has_point(pos):continue
			match life.page_id:
				0:life.travel(i)
				2:
					life.food_idx=i
					life.book_key(KEY_ENTER)
				3:life.book_key([KEY_ESCAPE,KEY_R,KEY_F8,KEY_ENTER][i])
		paper.queue_redraw()

func line(x: float,y: float,x2: float,y2: float,c: Color,width:=1.) -> void:
	paper.draw_line(Vector2(x,y),Vector2(x2,y2),c,width,true)

func right(x: float,y: float,t: String,size:=15,col:=PAPER) -> void:
	txt(x-450,y,t,size,col,450,HORIZONTAL_ALIGNMENT_RIGHT)

func print_row(x: float,y: float,width: float,title: String,value: String) -> void:
	txt(x,y,title,16,GRAY)
	right(x+width,y,value,16,GREEN)
	line(x,y+13,x+width,y+13,Color("dcdac9"))

func weather_art() -> void:
	var a=life
	var wet: bool=a.rain() or a.sky()[0]=="Снег"
	var c:=Vector2(290,112)
	if not wet:paper.draw_circle(c,31,GOLD,true,-1,true)
	for dot in [Vector3(269,119,15),Vector3(294,117,19),Vector3(281,109,17),Vector3(310,121,12)]:
		paper.draw_circle(Vector2(dot.x,dot.y),dot.z,Color("e7e1ca"),true,-1,true)
	if wet:
		for i in 5:line(265+i*11,143,260+i*11,153,GOLD,2.)
	for j in 2:
		var color:=Color("2a5a4d") if j==0 else Color("204b40")
		for i in 18:
			var x:=10.+i*20
			var y:=172.+13.*sin(i*.67+j*4.)+j*19
			paper.draw_colored_polygon(PackedVector2Array([Vector2(x-10,206),Vector2(x,y),Vector2(x+10,206)]),color)
	for i in 2:
		var x:=142+i*39
		box(x,175,40,31,Color("0c302d"),0)
		paper.draw_colored_polygon(PackedVector2Array([Vector2(x-6,176),Vector2(x+20,156),Vector2(x+46,176)]),Color("0c302d"))
		box(x+8,182,10,12,GOLD if life.fire else TEAL,1)
		box(x+22,182,10,12,GOLD if life.fire else TEAL,1)

func journal() -> void:
	var a=life
	var s=a.s
	paper.draw_rect(Rect2(Vector2.ZERO,paper.size),Color("071511a0"))
	scale_ui=minf(1.,minf((paper.size.x-30.)/NOTE.x,(paper.size.y-32.)/NOTE.y))
	origin=(paper.size-NOTE*scale_ui)*.5
	paper.draw_set_transform(origin,0,Vector2.ONE*scale_ui)
	box(4,9,1120,744,Color("05181374"),18)
	box(0,0,1120,744,PAPER,16)
	box(0,0,356,744,GREEN,16)
	box(332,0,28,744,GREEN,0)
	weather_art()
	txt(28,43,"Б Е Р Ё З О В К А    /    №  7",15,GOLD)
	txt(26,107,a.clock(),45)
	txt(29,140,"%s   ·   %+d °C"%a.sky(),18)
	txt(28,239,a.date_label(),17,GOLD)
	line(28,257,330,257,Color("446458"))
	var values: Array=[s.food,s.water,s.strength,s.health]
	for i in 4:
		var y:=294+i*51
		txt(29,y,["Сытость","Вода","Силы","Здоровье"][i],16)
		var c:=GOLD if values[i]>25 else Color("ff9471")
		right(329,y,str(roundi(values[i])),17,c)
		box(30,y+11,299,5,Color("46655b"),3)
		box(30,y+11,2.+297.*values[i]*.01,5,c,3)
	line(28,485,330,485,Color("446458"))
	txt(28,519,"В кошельке",16,SOFT)
	right(329,521,"%d ₽"%a.stock.rubles,23,PAPER)
	txt(28,559,"Фляга   %.1f / 2 л    ·    Дрова   %d"%[s.flask*.5,a.wood],16)
	txt(28,593,"Печь   "+("горит до утра" if a.fire else "остыла   ·   нужно %d пол."%a.logs_needed()),16,GOLD)
	txt(28,640,"З А В Т Р А",13,SOFT)
	txt(28,673,"%s   ·   %+d °C"%a.sky(1),19)
	txt(28,716,"Доверие жителей   ·   %d дн."%s.trust,15,SOFT)
	for i in 5:
		var x:=375+i*139
		var sel: bool=i==a.page_id
		if sel:box(x,21,136,43,TEAL,8)
		txt(x,49,TABS[i],16,PAPER if sel else GREEN,136,HORIZONTAL_ALIGNMENT_CENTER)
	txt(1076,51,"×",27,GREEN)
	row_rects.clear()
	match a.page_id:
		0:addresses()
		1:pantry()
		2:snacks()
		3:pause_screen()
		4:a.roads.draw(self)
	line(388,684,1088,684,Color("cdcbb9"))
	var tips: String=["↑ ↓   Адрес       Enter   Метка на карте       Tab   Разделы       J   Закрыть","Tab   Разделы       F   Еда и питьё       Esc   Вернуться","↑ ↓   Выбор       Enter   Использовать       Tab   Разделы       F   Закрыть","Esc   Вернуться в деревню        Tab   Разделы","Пробел    Сменить путь         Tab    Разделы         G    Закрыть карту"][a.page_id]
	txt(389,719,tips,15,GRAY)
	paper.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func purpose(i: int) -> String:
	var a=life
	var s=a.s
	match i:
		0:return "Гречка × %d   ·   суп, каша, чай, заготовки"%a.meals
		1:return "Чтение, отдых, вода и ужин с соседями"
		2:return "Сон с 17:00   ·   прогноз в «Хозяйстве»"
		3:return "Три грядки   ·   семена %d   ·   ведро %d/3"%[s.seeds,s.bucket]
		4:return "Продажа до 19:00, бензин, рейс в сельпо"
		5:return "Сено %d   ·   удой %d л   ·   козлята %d"%[a.hay,s.yield_l,a.kids]
		6:return "Окна, водопровод, бак, теплица, погреб"
		7:
			if a.quote("mow").lock=="":return "Покос   +480 ₽ и сено   ·   обед за помощь"
			if a.season()==1:return "Расчистить снег   +315 ₽   ·   обед за помощь"
			return "Помощь на кухне за еду   ·   сезонные дела"
		8:return "Сделано на неделе" if a.fenced else "Заменить штакетник   +290 ₽"
		9:return "Ремонт, заправка, багажник и прицеп"
		10:return "Наколоть дров   ·   чурбаков %d"%s.logs
		11:return "Бензин %.1f л   ·   шины %d%%   ·   радио T"%[s.fuel,roundi(a.car.tread*100)]
		12:return "Бесплатная вода   ·   фляга и ведро"
		13:return "До 19:00   ·   продукты, смена 350 ₽ и ПВЗ"
		14:return "Приёмка до 18:00   ·   груз %d%%"%roundi(s.cargo*100) if s.cargo else "Бензин   ·   приёмка с двух дней доверия"
		15:return "Чурбаки за помощь, лес и буксировка"
		16:return "Рыбалка   ·   зимой пруд замерзает"
		17:return "Баня, утепление гаража и ремонт на заказ"
		_:return "Летом заезд за мёдом   ·   +420 ₽ к рейсу"

func addresses() -> void:
	var a=life
	txt(389,104,"Куда пойти",24,GREEN)
	right(1086,103,"E   Действие    /    Q   Сменить    /    Shift   Бег",15,GRAY)
	var p: Vector3=a.d.position if a.d.on_foot() else a.car.position
	for i in a.PLACES.size():
		var y: int=118+i*29
		var sel: bool=a.selected==i
		row_rects.append(Rect2(378,y,717,29))
		if sel:box(378,y,717,29,TEAL,5)
		elif i%2==0:box(378,y,717,29,Color("eae8d9"),4)
		if a.s.goal==i:paper.draw_circle(Vector2(391,y+16),4,GOLD if sel else RED)
		txt(405,y+21,a.PLACES[i],15,PAPER if sel else GREEN)
		txt(592,y+21,purpose(i),14,LIGHT if sel else GRAY)
		right(1081,y+21,"%d м"%roundi(p.distance_to(a.location(i))),14,GOLD if sel else GRAY)

func pantry() -> void:
	var a=life
	var s=a.s
	txt(389,109,"Дома",24,GREEN)
	txt(752,109,"Нива",24,GREEN)
	var left:=[["Крупа / хлеб / суп","%d / %d / %d"%[a.meals,s.bread,s.stew]],["Молоко / скиснет","%d л / %d л"%[a.milk,s.older]],["Морковь / лук","%d / %d"%[a.garden.stores[0],a.garden.stores[2]]],["Свёкла","%.2f ящ."%(a.garden.stores[1]+.25*s.quarter)],["Банки / рыба","%d / %d"%[s.jars,s.fish]],["Козы","Сыты" if a.fed else "Нужно сена × %d"%a.hay_needed()],["До приплода","%d ноч."%s.pregnancy if s.pregnancy else "—"]]
	var car:=[["Бак / канистра","%.1f / %.1f л"%[s.fuel,s.can]],["Передние шины","%d%%   /   %d%%"%[roundi(s.wheels[0]*100),roundi(s.wheels[1]*100)]],["Задние шины","%d%%   /   %d%%"%[roundi(s.wheels[2]*100),roundi(s.wheels[3]*100)]],["Свечи","%d%%"%roundi(a.car.ignition*100)],["Долг трактористу","%d ₽"%(180*s.owed)],["Доходы / расходы","%d / %d ₽"%[s.income,s.spent]],["Рейсы","%d выполнено"%s.drives]]
	for i in left.size():
		print_row(390,150+i*41,318,left[i][0],left[i][1])
		print_row(752,150+i*41,332,car[i][0],car[i][1])
	txt(390,464,"Прогноз на семь дней",20,GREEN)
	for i in 7:
		var x:=390+i*100
		box(x,482,93,85,TEAL if i==0 else LIGHT,8)
		var c:=PAPER if not i else GREEN
		txt(x,505,"День %d"%(a.day+i),13,c,93,HORIZONTAL_ALIGNMENT_CENTER)
		txt(x,529,a.sky(i)[0],12,c,93,HORIZONTAL_ALIGNMENT_CENTER)
		txt(x,554,"%+d°"%a.sky(i)[1],15,c,93,HORIZONTAL_ALIGNMENT_CENTER)
	txt(390,605,"Если лечь сегодня",19,GREEN)
	txt(390,637,a.prediction(),17,TEAL if a.fire else RED)
	txt(390,665,"Скиснет молока %d л   ·   к утру удой %d л   ·   чурбаки %d"%[s.older,(1+int(s.doe)) if a.fed else 0,s.logs],15,GRAY)

func snacks() -> void:
	var a=life
	var s=a.s
	txt(390,125,"В дорогу",27,GREEN)
	txt(390,162,"Перекус занимает 15 минут. Для горячего обеда нужна печка.",16,GRAY)
	var counts: Array=[s.flask,s.bread,a.milk,s.stew,s.jars]
	for i in a.FOOD.size():
		var q: Dictionary=a.quote(a.FOOD[i])
		var y: int=196+i*83
		var sel: bool=i==a.food_idx
		row_rects.append(Rect2(386,y,699,76))
		box(386,y,699,76,TEAL if sel else LIGHT,8)
		txt(407,y+31,q.label,18,PAPER if sel else GREEN)
		txt(407,y+57,q.note if q.lock=="" else q.lock,14,GOLD if sel else GRAY)
		right(1064,y+43,"× %d"%counts[i],19,PAPER if sel else GREEN)
	txt(390,651,"Яблоко и тушёнка в инвентаре   ·   Tab, выбрать продукт, F",16,GRAY)

func pause_screen() -> void:
	txt(389,121,"Игра на паузе",28,GREEN)
	txt(389,160,"Автосохранение после действий и каждые 12 секунд в пути.",16,GRAY)
	var q: Dictionary=life.quote("tow")
	var rows:=[["Вернуться","Время продолжит идти","Esc"],["Вызвать трактор",q.lock if q.lock!="" else q.note+("   −180 ₽" if q.cost else ""),"R"],["Свободная прогулка","Открыть прежнее сохранение. F8 вернёт выживание.","F8"],["Сохранить и выйти","Закрыть игру","Enter"]]
	for i in rows.size():
		var y:=211+i*99
		row_rects.append(Rect2(387,y,697,87))
		box(387,y,697,87,LIGHT,10)
		txt(406,y+34,rows[i][0],19,GREEN)
		txt(406,y+62,rows[i][1],15,GRAY)
		right(1062,y+50,rows[i][2],19,TEAL)
	txt(390,644,"Начни с покоса у Зои. Прибереги дрова на четвёртый день.",16,GREEN)

func waypoint() -> void:
	var a=life
	var i: int=a.s.goal
	if i<0:return
	var target: Vector3=a.heading_to(i)
	var player: Vector3=a.d.position if a.d.on_foot() else a.car.position
	var metres:=target.distance_to(player)
	if metres<1.38:return
	var delta: Vector2=a.game.cam.unproject_position(target)-paper.size*.5
	var rect:=paper.size*.5-Vector2(105,138)
	var ratio:=maxf(1.,maxf(absf(delta.x)/rect.x,absf(delta.y)/rect.y))
	var p:=paper.size*.5+delta/ratio
	var direction:=delta.normalized()
	var across:=direction.orthogonal()
	paper.draw_circle(p,17,Color("11221fe0"),true,-1,true)
	paper.draw_colored_polygon(PackedVector2Array([p+direction*11,p-direction*7+across*7,p-direction*4,p-direction*7-across*7]),GOLD)
	var label: String=a.PLACES[i]+"   %d м"%ceili(metres)
	if not target.is_equal_approx(a.location(i)) and i!=11:
		label="Дверь   ·   %d м"%ceili(metres) if target.is_equal_approx(a.route(i)) else ("По улице   ·   G" if i==18 or player.z>12. else ("Объезд   ·   G" if a.s.detour else "Колея   ·   G"))
	var x:=clampf(p.x,110.,paper.size.x-110.)
	box(x-97,p.y+20,194,26,NIGHT,6)
	txt(x-97,p.y+38,label,14,PAPER,194,HORIZONTAL_ALIGNMENT_CENTER)

func paint() -> void:
	var a=life
	if not a:return
	if a.journal:
		journal()
		return
	var s=a.s
	var w:=paper.size.x
	var h:=paper.size.y
	if a.task=="":waypoint()
	if a.task=="sleep":paper.draw_rect(Rect2(0,0,w,h),Color(.014,.029,.047,.963*smoothstep(.86,2.1,a.time)*(1.-smoothstep(2.42,3.3,a.time))))
	box(w-584,24,558,49,NIGHT)
	txt(w-565,55,a.clock(),20,GOLD)
	txt(w-485,54,"%s   %+d°"%a.sky(),16)
	right(w-205,55,"%d ₽"%a.stock.rubles,17)
	right(w-47,54,"G  Карта    J  Дела",15,GOLD)
	var alerts: Array[String]=[]
	for i in ["food","water","strength","health"]:
		if s[i]<=25.:alerts.append("%s %d"%[{"food":"Еда","water":"Вода","strength":"Силы","health":"Здоровье"}[i],ceili(s[i])])
	if s.minute>=1380.:alerts.append("Отбой в 01:00")
	if not alerts.is_empty():
		box(w-510,78,484,37,NIGHT)
		txt(w-493,103,"   ·   ".join(alerts),15,Color("ffa571"))
	if a.ttl>0.:
		var width:=font.get_string_size(a.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+52.
		box((w-width)*.5,118,width,48,NIGHT)
		txt((w-width)*.5+26,149,a.notice,17,GOLD)
	if a.d.state==a.d.DRIVING:
		var note: String="Бак   %.1f л"%s.fuel
		if s.cargo:note+="    Груз %d%%  /  до %s"%[roundi(100.*s.cargo),"15:00" if s.honey_stop else "18:00"]
		box(w-351,h-216,320,37,NIGHT)
		right(w-47,h-191,note,15,GOLD)
	var r=a.radio
	if r.index>=0:
		box(w-456,170,430,89,NIGHT)
		txt(w-439,198,r.tracks[r.index],17,GOLD,398)
		txt(w-439,222,r.status,13,SOFT,398)
		txt(w-439,245,"T   Выкл.       N   Дальше       B   Громкость",14,PAPER)
	var run: bool=a.task!=""
	if not run and (a.nearby<0 or a.d.state!=a.d.WALKING or a.garden.target or a.d.pet.target):return
	var q: Dictionary=a.active if run else a.quote(a.action_name())
	var y:=h-175.
	box(28,y,580,148,NIGHT)
	var title: String=a.PLACES[a.nearby] if a.nearby>=0 else ("Сельпо" if q.id=="shift" else "Тракторист")
	txt(49,y+30,title.to_upper(),14,GOLD)
	if run:right(585,y+30,"Esc   Отмена"+("     Пробел   Быстрее" if s.completed.has(q.id) else ""),14,SOFT)
	elif a.WORK[a.nearby].size()>1:right(585,y+30,"Q   Сменить   %d / %d"%[a.option+1,a.WORK[a.nearby].size()],14,SOFT)
	txt(49,y+66,("" if run else "E    ")+q.label,21)
	var amount: String="−%d ₽"%q.cost if q.cost else ("+%d ₽"%q.pay if q.pay else "")
	right(584,y+65,amount,18,GOLD)
	txt(49,y+95,q.note if q.lock=="" else q.lock,15,SOFT if q.lock=="" else GOLD)
	var detail_line: String="До "+a.clock(s.minute+q.mins)+"    /    %d мин"%q.mins if q.id!="sleep" else "Проснуться в 07:00"
	if q.id in a.HEAVY:detail_line+="    /    Тяжёлая работа"
	if not run:txt(49,y+126,detail_line,14,SOFT)
	else:
		var f:=clampf(a.time/a.task_seconds(),0.,1.)
		box(49,y+121,534,5,TEAL,2)
		box(49,y+121,534.*f,5,GOLD,2)
		if q.id=="mow":
			box(49,y-66,389,57,NIGHT)
			txt(62,y-32,"A  /  D      Сено",15,GOLD)
			line(195,y-36,417,y-36,SOFT,2)
			var mark:=306+90.*sin(f*TAU*1.5)
			box(mark-22,y-45,44,18,TEAL)
			paper.draw_circle(Vector2(306+a.mow_line*110,y-36),7,GOLD)
	if a.task=="read":
		var entry: Array=a.DIARY[a.page]
		var x:=w-436.
		box(x,176,405,340,PAPER)
		txt(x+24,214,"ИЗ СТАРОЙ ТЕТРАДИ      /      %02d"%(a.page+1),14,FOREST)
		txt(x+24,265,entry[0],26,INK)
		paper.draw_multiline_string(font,Vector2(x+24,306),entry[1],HORIZONTAL_ALIGNMENT_LEFT,351,18,-1,INK)
		txt(x+24,489,"←   →     Листать        E    Закрыть" if a.is_reading else "←   →     Листать",15,FOREST)
