extends CanvasLayer
var canvas := Control.new()
var font := ThemeDB.fallback_font
var vehicle
var driver
var time := 0.
var help := false
var ink := Color("eee9d9")
var amber := Color("e6ad68")
var idle := 0.
var last_hint := 0.
var notice := ""

func _ready() -> void:
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(paint)

func flash(title: String) -> void:
	last_hint=time
	notice=title

func update_dash(car,t: float) -> void:
	vehicle=car
	time=t
	canvas.queue_redraw()

func txt(at: Vector2,s: String,sz: int,color: Color,align:=HORIZONTAL_ALIGNMENT_LEFT,w: float=-1.) -> void:
	canvas.draw_string_outline(font,at,s,align,w,sz,3,Color(.04,.04,.035,color.a*.52))
	canvas.draw_string(font,at,s,align,w,sz,color)

func paint() -> void:
	if not vehicle:return
	var w:=canvas.size.x
	var h:=canvas.size.y
	if driver.state==driver.DRIVING and not driver.life.journal:_speedometer(w,h)
	_info(h)

func _speedometer(w: float,h: float) -> void:
	var center:=Vector2(w-101,h-95)
	canvas.draw_circle(center,66.,Color(.055,.067,.062,.77),true,-1.,true)
	canvas.draw_arc(center,63.,0,TAU,96,Color(.89,.844,.698,.26),1.,true)
	var rpm:=clampf(vehicle.rpm/5500.,0.,1.)
	for i in 41:
		var q:=Vector2.from_angle(PI*.77+i/40.*PI*1.46)
		var c:=amber if i<=rpm*40 else Color(.77,.78,.74,.34)
		canvas.draw_line(center+q*48,center+q*(57 if i%5==0 else 52),c,1.7,true)
	var v:=roundi(absf(vehicle.speed)*3.6)
	txt(center+Vector2(-53.,7.),str(v),35,ink,HORIZONTAL_ALIGNMENT_CENTER,106.)
	txt(center+Vector2(-53.,25.),"км/ч",12,Color("c9c8b9"),HORIZONTAL_ALIGNMENT_CENTER,106.)
	var gear: String="R" if vehicle.speed<-.27 else ("L" if vehicle.low else "D")
	if vehicle.parking:gear="P"
	txt(center+Vector2(-53.,48.),gear,14,amber,HORIZONTAL_ALIGNMENT_CENTER,106.)

func _info(h: float) -> void:
	if driver.life.journal or driver.life.task!="":return
	var fade:=1.-smoothstep(4.8,7.5,time)
	if fade>.001 and not driver.life.survival:
		txt(Vector2(43,58),"Б Е Р Ё З О В К А",20,Color(ink,fade))
		txt(Vector2(44,83),"Октябрь    /    +4 °C",14,Color(ink,fade*.9))
	if time-last_hint<2.6 and notice.begins_with("Заказ"):
		txt(Vector2(43,119),notice,17,amber)
	if help:
		var x:=34.
		var panel := StyleBoxFlat.new()
		panel.bg_color=Color(.052,.066,.059,.91)
		panel.set_corner_radius_all(8)
		var guide:=[["W A S D   /   ← ↑ ↓ →","Движение"],["E","Взаимодействие, вход, покупка"],["1   /   2   /   3","Семена у вскопанной грядки"],["Tab","Инвентарь и деньги"],["P","Телефон и заказы Wildberries"],["Пробел","Ручной тормоз"],["Shift","Пониженная передача"],["R","Вернуться на дорогу"],["Колесо   /   +  −","Масштаб"],["Удерживать C","Салон на стоянке"],["F   /   M","Фары   /   звук"],["H   /   F11","Приборы   /   полный экран"],["F1   /   Esc","Справка   /   выход"]]
		if driver.life.survival:
			guide[7][1]="Трактор на стоянке"
			guide[12][1]="Справка   /   пауза"
			guide.append(["G   /   Пробел","Карта   /   сменить путь"])
			guide.append(["F   /   Shift пешком","Еда и фляга   /   бег"])
		guide.insert(2,["J   /   Q","Ежедневник   /   сменить действие"])
		guide.insert(3,["T   /   N   /   B","Радио   /   запись   /   громкость"])
		var height:=guide.size()*30+31
		var y:=h-height-36.
		canvas.draw_style_box(panel,Rect2(x,y,455,height))
		for row in guide.size():
			txt(Vector2(x+20,y+33+row*30),guide[row][0],14,amber)
			txt(Vector2(x+197,y+33+row*30),guide[row][1],14,ink)
	elif driver.state==driver.WALKING and driver.life.nearby>=0 and not driver.pet.nearby:return
	elif driver.state==driver.WALKING and (driver.shop.inside or driver.shop.near):
		txt(Vector2(40,h-43),driver.shop.prompt(),18,ink)
	elif driver.state==driver.WALKING and driver.garden.nearby:
		_garden(h)
	elif driver.state==driver.WALKING and driver.home.near and not driver.pet.target:
		txt(Vector2(40,h-43),"E    Выйти во двор" if driver.home.inside else "E    Войти в дом № 7",18,ink)
	elif driver.state==driver.WALKING and driver.pet.prompt()!="":
		txt(Vector2(40,h-43),driver.pet.prompt(),18,ink)
	elif time-last_hint<2.6 and notice!="" and not notice.begins_with("Заказ"):
		txt(Vector2(40,h-43),notice,17,ink)
	elif driver.on_foot():
		if driver.home.inside:
			txt(Vector2(40,h-70),"Родительский дом     ·     Выход через сени",17,ink)
			txt(Vector2(40,h-43),"Запасы     ·     Морковь  %d     Свёкла  %d     Лук  %d"%driver.garden.stores,15,amber)
		elif driver.near_door():txt(Vector2(40,h-43),"E    Сесть за руль       Tab    Инвентарь",17,ink)
		else:txt(Vector2(40,h-43),"E    Дом № 7, грядки за домом, питомец или Нива       Tab    Инвентарь",15,ink)
	elif driver.state!=driver.DRIVING:return
	elif vehicle.mud>.58 and vehicle.slip>4.:
		txt(Vector2(40,h-43),"Колёса буксуют. Отпусти газ и попробуй сдать назад.",15,ink)
	elif not vehicle.roof.visible:
		txt(Vector2(40,h-43),"Отпусти C, чтобы вернуть крышу",15,ink)
	elif time<13.:
		txt(Vector2(40,h-43),"W A S D    Движение       E    Выйти       J    Дела       T    Магнитола       Tab    Инвентарь       P    Телефон       C    Салон       F1    Управление",15,Color(ink,1.-smoothstep(10.,13.,time)))

func _garden(h: float) -> void:
	var garden=driver.garden
	var choose: bool=garden.nearby.stage==garden.Bed.DUG and not garden.target
	var y:=h-114. if not choose else h-147.
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color(.038,.049,.043,.88)
	panel.set_corner_radius_all(7)
	canvas.draw_style_box(panel,Rect2(27.,y,436.,h-y-24.))
	var header: String=garden.label()
	if garden.message_time>0.:header=garden.message
	elif time-last_hint<2. and notice!="":header=notice
	txt(Vector2(46,y+29),header,15,amber)
	txt(Vector2(46,y+61),garden.prompt(),18,ink)
	if choose:
		for i in 3:
			txt(Vector2(46+i*137,y+94),"%d   %s"%[i+1,garden.Bed.NAMES[i]],16,amber if i==garden.crop else ink)
	if garden.target and not garden.approach:
		var ratio:=clampf(garden.time/float(garden.DURATION[garden.target.stage]),0.,1.)
		canvas.draw_rect(Rect2(46,y+74,396,3),Color(ink,.19))
		canvas.draw_rect(Rect2(46,y+74,396*ratio,3),amber)
