extends CanvasLayer

const GOLD:=Color("f7c37a")
const PAPER:=Color("f5edda")
const INK:=Color("202e28")
const SOFT:=Color("b8c5b7")
const FOREST:=Color("245348")
const NIGHT:=Color("11221fee")
const SHORTCUTS:=["1","2","3","4","5","6","7","8","9","0","−","="]
var paper:=Control.new()
var font:=ThemeDB.fallback_font
var life
var origin:=Vector2.ZERO

func setup(state) -> void:
	layer=1
	life=state
	add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.draw.connect(paint)

func box(x: float,y: float,w: float,h: float,col: Color,r:=8) -> void:
	var shape:=StyleBoxFlat.new()
	shape.bg_color=col
	shape.set_corner_radius_all(r)
	paper.draw_style_box(shape,Rect2(x,y,w,h))

func txt(x: float,y: float,line: String,sz: int,col: Color=PAPER,width:=-1.,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	paper.draw_string(font,Vector2(x,y),line,align,width,sz,col)

func mouse(e: InputEventMouse) -> void:
	var pos:=paper.get_local_mouse_position()-origin
	var click: bool=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	if Rect2(18,122,604,516).has_point(pos):
		life.selected=floori((pos.y-122)/43.)
		if click:life.travel(life.selected)
	elif click:life.close_journal()

func desc(i: int) -> String:
	var s=life
	match i:
		0:return "Дрова %d   ·   Тепло %d/3   ·   Готовить обед"%[s.wood,s.fire]
		1:return "Посидеть и почитать семейный дневник"
		2:return "Завершить день и восстановить силы"
		3:return "Вскопать, посадить, полить, собрать"
		4:return "Морковь %d   ·   Свёкла %d   ·   Лук %d"%s.garden.stores
		5:return "Козлята %d/4   ·   Молоко %d л   ·   Сено %d"%[s.kids,s.milk,s.hay]
		6:return "Окна и стены в порядке" if s.fixed else "Устранить сквозняк   ·   240 ₽"
		7:return "Зоя рассчиталась" if s.mown else "Покосить траву   ·   +480 ₽ и сено"
		8:return "Сделано на сегодня" if s.fenced else "Заменить штакетник   ·   +290 ₽"
		9:return "Кузов   ·   Шины %d%%   ·   Свечи %d%%"%[roundi(s.car.tread*100),roundi(s.car.ignition*100)]
		10:return "Наколоть дров   ·   +4 полена"
		_:return "Вернуться к машине   ·   T  магнитола"

func journal() -> void:
	paper.draw_rect(Rect2(Vector2.ZERO,paper.size),Color("06181493"))
	origin=(paper.size-Vector2(640,704))*.5
	var x:=origin.x
	var y:=origin.y
	box(x+5,y+7,640,704,Color("00000055"),13)
	box(x,y,640,704,PAPER,13)
	box(x,y,640,111,FOREST,12)
	paper.draw_rect(Rect2(x,y+94,640,17),FOREST)
	txt(x+28,y+35,"Б Е Р Ё З О В К А    /    Д Е Н Ь   %02d"%life.day,14,GOLD)
	txt(x+28,y+81,"Дела по деревне",30)
	txt(x+355,y+40,"%d ₽"%life.stock.rubles,24,PAPER,254,HORIZONTAL_ALIGNMENT_RIGHT)
	txt(x+355,y+79,"Силы  %d / 100"%life.energy,16,PAPER,254,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in life.DEST.size():
		var top: float=y+122+i*43
		var sel: bool=i==life.selected
		if sel:box(x+14,top,612,42,FOREST,5)
		else:paper.draw_line(Vector2(x+26,top+42),Vector2(x+608,top+42),Color("e2d9c6"))
		txt(x+32,top+28,SHORTCUTS[i],16,GOLD if sel else FOREST)
		txt(x+68,top+28,life.DEST[i],17,PAPER if sel else INK)
		txt(x+277,top+27,desc(i),14,PAPER if sel else Color("556256"))
	txt(x+28,y+679,life.notice if life.ttl>0. else "↑ ↓   Выбрать         Enter   Перейти пешком         J   Закрыть",15,FOREST)

func detail(id: String) -> String:
	var s=life
	match id:
		"cook":
			var i: int=s.food()
			var meal: String=["Морковный суп","Свекольник","Луковая похлёбка","Каша из кладовой"][i] if i in [0,1,2,3] else ("Обед из запасов" if i==-1 else s.stock.ITEMS[i])
			return "%s   ·   +40 сил"%meal
		"sell":return "%s   ·   +%d ₽"%["Весь урожай" if s.sale_filter<0 else s.Bed.NAMES[s.sale_filter],s.revenue()]
		"heat":return "Поленьев %d   ·   Запас тепла %d/3"%[s.wood,s.fire]
		"sleep":return "Утром будет %d сил"%((85 if s.fire else 54)+(15 if s.fixed else 0))
		"feed":return "Сено %d   ·   Козлята %d/4"%[s.hay,s.kids] if s.hay>0 else "Купить корм   ·   35 ₽"
		"breed":return "После сна родится козлёнок"
		"milk":return "%d л   ·   +%d ₽"%[s.milk,s.milk*88]
		"kid":return "В загоне %d   ·   +430 ₽"%s.kids
		"wood":return "Дрова в доме %d   ·   +4 полена"%s.wood
		"tires":return "Остаток протектора %d%%   ·   320 ₽"%roundi(s.car.tread*100)
		"plugs":return "Ресурс %d%%   ·   145 ₽"%roundi(s.car.ignition*100)
		"body":return "Вмятины %d   ·   Царапины %d   ·   210 ₽"%[s.car.damage.dents,s.car.damage.marks]
	return desc(s.nearby)

func paint() -> void:
	var s=life
	var d=s.d
	var w:=paper.size.x
	var h:=paper.size.y
	if s.journal:
		journal()
		return
	if s.task=="sleep":
		paper.draw_rect(Rect2(0,0,w,h),Color(.014,.029,.047,.963*smoothstep(.86,2.1,s.time)*(1.-smoothstep(2.42,3.3,s.time))))
	box(w-416,27,388,47,NIGHT)
	txt(w-397,57,"ДЕНЬ  %02d"%s.day,14,GOLD)
	txt(w-305,57,"Силы  %d"%s.energy,15)
	txt(w-201,57,"%d ₽"%s.stock.rubles,15)
	txt(w-112,57,"J   Дела",15,GOLD)
	if s.ttl>0.:
		var width:=font.get_string_size(s.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+52.
		box((w-width)*.5,91,width,52,NIGHT)
		txt((w-width)*.5+26,123,s.notice,17,GOLD)
	if d.state==d.DRIVING:
		var r=s.radio
		if r.index>=0:
			box(w-416,82,388,109,NIGHT)
			for i in 12:
				var ht:=6.+9.*absf(sin(i+5.2*s.game.elapsed))
				paper.draw_rect(Rect2(w-395+i*4,111-ht,2,ht),GOLD)
			txt(w-330,110,r.status,13,GOLD)
			txt(w-396,143,r.tracks[r.index],21,PAPER,346.)
			txt(w-396,173,"T   Выкл.       N   Дальше       B   Громкость",14,SOFT)
		return
	if s.nearby<0 or d.pet.nearby or d.state!=d.WALKING:return
	var id: String=s.action_name()
	var run: bool=s.task!=""
	var change: bool=s.OPTIONS[s.nearby].size()>1 or id=="sell"
	var line: String=s.ACTIONS[id][0]
	if run:line=s.ACTIONS[s.task][0]
	var y:=h-161.
	box(28,y,487,132,NIGHT)
	txt(48,y+31,s.DEST[s.nearby].to_upper(),14,GOLD)
	if change and not run:txt(48,y+31,"Q   Сменить",14,SOFT,445,HORIZONTAL_ALIGNMENT_RIGHT)
	txt(48,y+68,("E    " if not run else "")+line,21)
	var why: String=s.reason(id)
	if id=="sell" and s.sale_filter>=0 and why!="":why=s.Bed.NAMES[s.sale_filter]+"   ·   Нет в запасах"
	txt(48,y+101,detail(id) if why=="" or run else why,15,SOFT if why=="" else GOLD)
	if run and not s.seating:
		txt(48,y+31,"Esc   Отменить",14,SOFT,445,HORIZONTAL_ALIGNMENT_RIGHT)
		box(48,y+115,444,4,Color("496052"),2)
		box(48,y+115,444.*minf(1.,s.time/float(s.ACTIONS[id][1])),4,GOLD,2)
	if s.seating:
		txt(48,y+31,"E   Встать",14,SOFT,445,HORIZONTAL_ALIGNMENT_RIGHT)
	if s.task=="read":
		var entry: Array=s.DIARY[s.page]
		var x:=w-436.
		box(x,143,405,340,PAPER)
		txt(x+24,181,"ИЗ СТАРОЙ ТЕТРАДИ      /      %02d"%(s.page+1),14,FOREST)
		txt(x+24,232,entry[0],26,INK)
		paper.draw_multiline_string(font,Vector2(x+24,273),entry[1],HORIZONTAL_ALIGNMENT_LEFT,351,18,-1,INK)
		txt(x+24,456,"←   →     Листать        E    Закрыть",15,FOREST)
