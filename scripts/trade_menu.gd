extends CanvasLayer

const Trade=preload("res://scripts/trade.gd")
const Inventory=preload("res://scripts/inventory.gd")
const Sign=preload("res://scripts/shop_sign.gd")
const PORTRAIT=preload("res://assets/shop/valentina.png")
const WIDTH:=492.
const HEIGHT:=736.
const INK:=Color("2b342e")
const MUTED:=Color("716c61")
const TEAL:=Color("246059")
const BERRY:=Color("902073")
const SHIFT:=4.
var trade:=Trade.new()
var mode:=-1
var choice:=0
var remaining:=0.
var result:=""
var error:=false
var driver
var paper:=Control.new()
var font:=ThemeDB.fallback_font
var list: Array[int]=[]
var last_second:=-1

func _ready() -> void:
	layer=3
	add_child(paper)
	paper.size=Vector2(WIDTH,HEIGHT)
	paper.draw.connect(_paint)
	get_viewport().size_changed.connect(_resize)
	hide()
	_resize()

func _resize() -> void:
	var size:=get_viewport().get_visible_rect().size
	var scale:=minf(1.,minf((size.y-44.)/HEIGHT,(size.x-32.)/WIDTH))
	paper.scale=Vector2.ONE*scale
	paper.position=Vector2(size.x-WIDTH*scale-36.,(size.y-HEIGHT*scale)*.5)

func setup(player,filename: String) -> void:
	driver=player
	trade.setup(driver.inventory,filename)
	trade.delivered.connect(_arrived)
	trade.save_failed.connect(_failed)
	driver.trade_requested.connect(open)
	_refresh()

func _refresh() -> void:
	driver.shop.show_orders(trade.ready_count())
	list.clear()
	if mode==Trade.PICKUP:
		for id in trade.orders:list.append(id)
	elif mode==Trade.PHONE:
		for id in range(Inventory.WB,Inventory.ITEMS.size()):list.append(id)
	elif mode==Trade.SHOP:
		for id in range(Inventory.FIRST_GOOD,Inventory.WB):list.append(id)
		list.append(-1)
	choice=clampi(choice,0,maxi(0,list.size()-1))
	paper.queue_redraw()

func _arrived() -> void:
	driver.hint.emit("Заказ приехал в сельпо. Подойди к стойке Wildberries.")
	_refresh()

func _failed() -> void:
	error=true
	driver.hint.emit("Не удалось сохранить покупки на диске.")

func open(which: int) -> void:
	if visible:return
	if which==Trade.PHONE:
		if driver.state==driver.DRIVING:
			if driver.car.linear_velocity.length()>.24 or absf(driver.car.drive)>.065:
				driver.hint.emit("Сначала останови Ниву")
				return
			driver.car.hold_for_driver(true)
		elif driver.state!=driver.WALKING or driver.pet.target or driver.garden.target:return
	else:
		if not driver.shop.inside or driver.shop.counter!=which:return
		var point:=Vector3(-1.41,0,-1.7) if which==Trade.SHOP else Vector3(2.42,0,-.8)
		var heading: Vector3=point+driver.shop.position-driver.position
		driver.rotation.y=atan2(heading.x,heading.z)
	mode=which
	driver.shopping=true
	driver.action=false
	choice=0
	result=""
	_refresh()
	show()

func close() -> void:
	driver.shopping=false
	if driver.state==driver.DRIVING:driver.car.hold_for_driver(false)
	remaining=0.
	mode=-1
	hide()

func _process(dt: float) -> void:
	if not trade.homestead or not trade.homestead.survival:trade.advance(dt)
	if not visible:return
	if remaining>0.:
		remaining=maxf(0.,remaining-dt)
		if remaining==0.:
			trade.pay_wage()
			result="Спасибо за помощь! Держи %d ₽."%Trade.WAGE
			driver.shop.seller.gesture=1.
			choice=0
		paper.queue_redraw()
	elif not trade.orders.is_empty():
		var second:=0
		for wait in trade.orders.values():second+=ceili(wait)
		if last_second!=second:
			last_second=second
			paper.queue_redraw()

func _confirm() -> void:
	if list.is_empty() or remaining>0.:return
	if mode!=Trade.PHONE and (not driver.shop.inside or driver.shop.counter!=mode):return
	var id:=list[choice]
	if mode==Trade.SHOP and driver.life.survival:
		result=driver.life.buy(id)
		_refresh()
		return
	if id==-1:
		remaining=SHIFT
		result="Расставляешь товар на полках…"
	else:
		result=trade.exchange(mode,id)
		if mode==Trade.SHOP:driver.shop.seller.gesture=1.
	_refresh()

func _row(index: int) -> Rect2:
	return Rect2(18,156+index*68,WIDTH-36,64)

func _input(e: InputEvent) -> void:
	if not visible:return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode in [KEY_ESCAPE,KEY_P,KEY_TAB]:
			close()
			return
		if remaining>0. or list.is_empty():return
		match e.physical_keycode:
			KEY_DOWN,KEY_S:choice=(choice+1)%list.size()
			KEY_UP,KEY_W:choice=posmod(choice-1,list.size())
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:_confirm()
		paper.queue_redraw()
	if e is InputEventMouse:
		var pos:=paper.get_local_mouse_position()
		var click: bool=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
		if click and Rect2(WIDTH-58,0,58,66).has_point(pos):
			close()
			return
		if remaining>0.:return
		for i in list.size():
			if _row(i).has_point(pos):
				choice=i
				if click:_confirm()
				paper.queue_redraw()
				return

func _box(rect: Rect2,col: Color,radius:=10) -> void:
	var shape:=StyleBoxFlat.new()
	shape.bg_color=col
	shape.set_corner_radius_all(radius)
	paper.draw_style_box(shape,rect)

func _text(x: float,y: float,caption: String,sz: int,col: Color,right:=false) -> void:
	if right:x-=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	paper.draw_string(font,Vector2(x,y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func _paint() -> void:
	if not visible:return
	var food:=mode==Trade.SHOP
	var accent:=TEAL if food else BERRY
	var tint:=Color("d4e5da") if food else Color("f6dcf2")
	_box(Rect2(-5,3,WIDTH+10,HEIGHT+6),Color(0,0,0,.24),22)
	_box(Rect2(0,0,WIDTH,HEIGHT),Color("f9f4e7") if food else Color("faf6fb"),18)
	_box(Rect2(0,0,WIDTH,102),accent,18)
	paper.draw_rect(Rect2(0,80,WIDTH,22),accent)
	if food:
		paper.draw_texture_rect(PORTRAIT,Rect2(18,12,78,78),false)
		_text(114,41,"Валентина",26,Color.WHITE)
		_text(115,72,"Сельпо   /   Берёзовка",17,tint)
	else:
		paper.draw_texture_rect(Sign.NAMEPLATE,Rect2(25,21,231,27.3),false)
		_text(25,79,"Заказ в сельпо   /   Берёзовка" if mode==Trade.PHONE else "Выдача заказов   /   Берёзовка",17,tint)
	_text(WIDTH-22,42,"×",29,Color.WHITE,true)
	_text(27,136,["Продукты","Каталог   ·   45 мин" if driver.life.survival else "Каталог   ·   доставка 45 с","Мои заказы"][mode],20,INK)
	_text(WIDTH-28,136,"%d ₽"%driver.inventory.rubles,22,accent,true)
	for i in list.size():
		var id:=list[i]
		var rect:=_row(i)
		var y:=rect.position.y
		var active:=i==choice
		if active:_box(rect,tint)
		if id==-1:
			_box(rect,accent)
			_text(35,y+39,("Смена  ·  5 ч  ·  до 19:00" if driver.life.s.owed==0 else "Смена  ·  долг −180 ₽") if driver.life.survival else "Расставить товар",19,Color.WHITE)
			_text(WIDTH-36,y+39,"+ %d ₽"%(Trade.WAGE-180 if driver.life.survival and driver.life.s.owed else Trade.WAGE),20,Color.WHITE,true)
			if remaining>0.:paper.draw_rect(Rect2(31,y+54,430.*(1.-remaining/SHIFT),3),tint)
			continue
		paper.draw_texture_rect_region(Inventory.GOODS,Rect2(31,y+5,54,54),Inventory.goods_region(id))
		_text(101,y+39,Inventory.ITEMS[id],18,INK)
		var amount:="%d ₽"%Trade.PRICES[id-Inventory.FIRST_GOOD]
		if trade.orders.has(id):
			var wait:=ceili(trade.orders[id])
			amount=(("%d мин" if driver.life.survival else "%d с")%wait) if wait>0 else ("Забрать" if mode==Trade.PICKUP else "В ПВЗ")
		_text(WIDTH-35,y+39,amount,18,accent,true)
	if mode==Trade.PICKUP and list.is_empty():
		_text(32,249,"Посылок пока нет",24,INK)
		_text(32,286,"Нажми Esc, затем P, чтобы открыть каталог.",17,MUTED)
	if mode==Trade.PHONE:
		_text(29,599,"Оплата сразу. Получение у стойки в сельпо.",16,MUTED)
	var msg:=result
	if food and driver.life.survival and msg.is_empty():
		msg="Покупка 30 мин   ·   Батон ×2   ·   Крупа ×3"
	if msg.is_empty():
		msg=["Выбери продукт или помоги с выкладкой.","Можно заказать по одной вещи каждого вида.","Оплаченные заказы хранятся здесь."][mode]
	if error:msg="Ошибка записи. Покупки могут не сохраниться."
	_text(27,666,msg,16,accent)
	paper.draw_line(Vector2(24,683),Vector2(WIDTH-24,683),Color("d7d0c4"))
	_text(26,714,"↑ ↓    Выбор     Enter    "+["Выбрать","Заказать","Получить"][mode],16,MUTED)
	_text(WIDTH-26,714,"Esc    Закрыть",16,MUTED,true)
