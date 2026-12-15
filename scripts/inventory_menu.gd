extends CanvasLayer

const Inventory=preload("res://scripts/inventory.gd")
const Portrait=preload("res://scripts/inventory_portrait.gd")
const ART=preload("res://assets/inventory/items.png")
# Leave a clear gutter between neighbouring photos at smaller mip levels.
const REGIONS:=[
	Rect2(26,12,414,430),Rect2(447,14,430,422),Rect2(892,12,432,420),Rect2(1347,0,427,455),
	Rect2(17,462,408,411),Rect2(463,464,420,408),Rect2(895,461,421,414),Rect2(1354,465,417,414)
]
const BAG_ICONS:={Inventory.BACKPACK:-2,Inventory.BAG:-1}
const NONE:=Vector2i(-1,-1)
const INK:=Color("f7efdc")
const AMBER:=Color("ffc37d")
const DIM:=Color("cccbbb")
const POCKET_NAMES:=["Правый карман куртки","Левый карман куртки","Правый карман джинсов","Левый карман джинсов"]

var survival
var inventory: Inventory
var at_car:=false
var selected:=NONE
var using_mouse:=false
var cells: Dictionary[Vector2i,Button]={}
var markers: Array[Button]=[]
var actions: Dictionary[int,Button]={}
var layout:=Control.new()
var canvas:=Control.new()
var portrait: Portrait
var balance:=Label.new()
var close_button: Button

func _ready() -> void:
	layer=2
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	hide()
	var veil:=ColorRect.new()
	var blur:=ShaderMaterial.new()
	blur.shader=preload("res://shaders/inventory.gdshader")
	veil.material=blur
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.add_child(layout)
	layout.custom_minimum_size=Vector2(1440,900)
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.draw.connect(_paint)
	var transparent:=Theme.new()
	for state in ["normal","hover","pressed","focus","hover_pressed"]:
		transparent.set_stylebox(state,"Button",StyleBoxEmpty.new())
	layout.theme=transparent
	layout.add_child(balance)
	balance.position=Vector2(1150,40)
	balance.size=Vector2(230,40)
	balance.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	balance.add_theme_font_size_override("font_size",25)
	balance.add_theme_color_override("font_color",AMBER)
	balance.add_theme_constant_override("outline_size",4)
	balance.add_theme_color_override("font_outline_color",Color("10130fc0"))
	close_button=_button(Rect2(1190,808,190,66))
	close_button.pressed.connect(close)

	for i in POCKET_NAMES.size():
		var marker:=_button(Rect2(0,0,48,48))
		marker.focus_mode=Control.FOCUS_NONE
		_bind_slot(marker,Vector2i(Inventory.POCKETS,i))
		markers.append(marker)

func open(contents: Inventory,can_reach_car: bool) -> void:
	inventory=contents
	at_car=can_reach_car
	get_tree().paused=true
	if not portrait:
		portrait=Portrait.new()
		add_child(portrait)
		portrait.setup(contents)
	portrait.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	balance.text="%d ₽"%inventory.rubles
	using_mouse=false
	show()
	_build()

func close() -> void:
	if get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
	portrait.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hide()
	get_tree().paused=false

func _process(dt: float) -> void:
	if not visible:return
	portrait.advance(dt,selected)
	for i in markers.size():
		markers[i].position=portrait.pocket(i)-markers[i].size*.5
	canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:return
	if event is InputEventMouse:using_mouse=true
	if not event is InputEventKey:return
	using_mouse=false
	if event.physical_keycode==KEY_F and event.pressed and not event.echo and (survival or selected!=NONE):
		get_viewport().set_input_as_handled()
		if survival:
			var at:=selected
			selected=NONE
			close()
			survival.eat_slot(at)
		elif inventory.consume(selected):selected=NONE
		return
	if event.physical_keycode in [KEY_TAB,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:close()

# Invisible buttons provide native keyboard focus, click and drag targets.
func _button(rect: Rect2) -> Button:
	var button:=Button.new()
	button.position=rect.position
	button.size=rect.size
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	layout.add_child(button)
	return button

func _build(focus:=Vector2i.ZERO) -> void:
	selected=NONE
	for button in cells.values()+actions.values():
		layout.remove_child(button)
		button.queue_free()
	cells.clear()
	actions.clear()
	for i in POCKET_NAMES.size():
		markers[i].position=portrait.pocket(i)-markers[i].size*.5
		var x:=110 if i%2==0 else 956
		_cell(Vector2i(Inventory.POCKETS,i),Rect2(x,318 if i<2 else 534,374,104))
	for place in [Inventory.BACKPACK,Inventory.BAG]:
		var x:=144 if place==Inventory.BAG else 956
		if at_car:
			var action:=_button(Rect2(x,96 if inventory.carried[place] else 143,340,76))
			action.pressed.connect(_toggle.bind(place))
			actions[place]=action
		if inventory.carried[place]:
			for i in inventory.slots[place].size():
				_cell(Vector2i(place,i),Rect2(x+85*(i%4),176+67*(i/4),85,67))
	if focus.y<0:actions[focus.x].grab_focus()
	else:cells[focus].grab_focus()
	canvas.queue_redraw()

func _cell(at: Vector2i,rect: Rect2) -> void:
	var cell:=_button(rect)
	cells[at]=cell
	_bind_slot(cell,at)

func _bind_slot(cell: Button,at: Vector2i) -> void:
	cell.pressed.connect(_choose.bind(at))
	cell.set_drag_forwarding(_drag.bind(at,cell),_can_drop,_drop.bind(at))

func _toggle(place: int) -> void:
	inventory.toggle(place,at_car)
	_build(Vector2i(place,0 if inventory.carried[place] else -1))

func _item(at: Vector2i) -> int:
	return inventory.slots[at.x][at.y]

func _choose(at: Vector2i) -> void:
	cells[at].grab_focus()
	if selected!=NONE:
		inventory.move_item(selected,at)
		selected=NONE
	elif _item(at)!=Inventory.EMPTY:selected=at

func _drag(_pos: Vector2,at: Vector2i,source: Button) -> Variant:
	if _item(at)==Inventory.EMPTY:return null
	var preview:=Control.new()
	var icon:=TextureRect.new()
	var texture:=AtlasTexture.new()
	var id:=_item(at)
	texture.atlas=Inventory.GOODS if id>=Inventory.FIRST_GOOD else ART
	texture.region=Inventory.goods_region(id) if id>=Inventory.FIRST_GOOD else REGIONS[id]
	icon.texture=texture
	icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.position=Vector2(-38,-38)
	icon.size=Vector2(76,76)
	preview.add_child(icon)
	source.set_drag_preview(preview)
	return at

func _can_drop(_pos: Vector2,data: Variant) -> bool:
	return data is Vector2i and inventory.accessible(data)

func _drop(_pos: Vector2,data: Variant,at: Vector2i) -> void:
	inventory.move_item(data,at)
	selected=NONE
	cells[at].grab_focus()

func _text(at: Vector2,text: String,size: int,color: Color,right:=false) -> void:
	var font:=ThemeDB.fallback_font
	if right:at.x-=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	canvas.draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(.035,.045,.04,.62))
	canvas.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _icon(at: Vector2,id: int,size: float) -> void:
	var art:=Inventory.GOODS if id>=Inventory.FIRST_GOOD else ART
	var src: Rect2=Inventory.goods_region(id) if id>=Inventory.FIRST_GOOD else REGIONS[id]
	var extent:=src.size*(size/maxf(src.size.x,src.size.y))
	var start:=at-extent*.5
	canvas.draw_texture_rect_region(art,Rect2(start+Vector2(1,3),extent),src,Color(0,0,0,.55))
	canvas.draw_texture_rect_region(art,Rect2(start,extent),src)

func _active(button: Button) -> bool:
	return button.is_hovered() if using_mouse else button.has_focus()

func _line(start: Vector2,end: Vector2,active: bool) -> void:
	var color:=AMBER if active else Color(INK,.66)
	var elbow:=Vector2(563 if start.x<720 else 877,start.y)
	var path:=PackedVector2Array([start,elbow,end])
	canvas.draw_polyline(path,Color(0,0,0,.4),3.5,true)
	canvas.draw_polyline(path,color,2. if active else 1.2,true)
	canvas.draw_circle(end,8.,Color("161d1bd0"),true,-1.,true)
	canvas.draw_arc(end,8.,0,TAU,32,color,1.3,true)
	canvas.draw_circle(end,3.8 if active else 2.5,color,true,-1.,true)

func _pocket(index: int) -> void:
	var at:=Vector2i(Inventory.POCKETS,index)
	var left:=index%2==0
	var anchor:=markers[index].get_rect().get_center()
	var y:=cells[at].get_rect().get_center().y
	var active:=_active(cells[at]) or _active(markers[index]) or selected==at
	_line(Vector2(478 if left else 962,y),anchor,active)
	var origin:=Vector2(459 if left else 981,y)
	var icon:=Vector2(175 if left else 1265,y)
	var id:=_item(at)
	_text(origin+Vector2(0,-8),POCKET_NAMES[index],16,DIM,left)
	if id==Inventory.EMPTY:
		_text(origin+Vector2(0,24),"Пусто",22,AMBER if active else DIM,left)
		var outline:=PackedVector2Array([Vector2(-20,-20),Vector2(20,-20),Vector2(18,12),Vector2(0,22),Vector2(-18,12),Vector2(-20,-20)])
		for i in outline.size():outline[i]+=icon
		canvas.draw_polyline(outline,Color(DIM,.7),1.6,true)
		canvas.draw_dashed_line(icon+Vector2(-16,-13),icon+Vector2(16,-13),DIM,1.4,4.)
	else:
		_icon(icon,id,88)
		_text(origin+Vector2(0,26),Inventory.ITEMS[id],24,AMBER if active else INK,left)
	if selected==at:canvas.draw_arc(icon,47.,0,TAU,64,AMBER,2.,true)

func _luggage(place: int) -> void:
	var worn:=inventory.carried[place]
	if not worn and not at_car:return
	var left:=place==Inventory.BAG
	var active:=at_car and _active(actions[place])
	var y:=134 if worn else 181
	var origin:=Vector2(459 if left else 981,y)
	_icon(Vector2(255 if left else 1185,y),BAG_ICONS[place],66 if worn else 78)
	var caption:="%s   %d / %d"%[Inventory.PLACES[place],inventory.used(place),inventory.slots[place].size()]
	_text(origin+Vector2(0,-3),caption,20,AMBER if active else INK,left)
	if at_car:
		var action:="Оставить в Ниве" if worn else "Взять из Нивы"
		_text(origin+Vector2(0,23),action,16,INK if active else AMBER,left)
	if not worn:return
	_line(Vector2(478 if left else 962,y),portrait.strap(place),active)
	for i in inventory.slots[place].size():
		var at:=Vector2i(place,i)
		var center:=cells[at].get_rect().get_center()
		var item:=_item(at)
		if item!=Inventory.EMPTY:_icon(center,item,53)
		else:canvas.draw_arc(center,7,0,TAU,32,Color(DIM,.58),1.5,true)
		if selected==at or _active(cells[at]):
			canvas.draw_arc(center,31.,0,TAU,56,AMBER,2.,true)

func _paint() -> void:
	if not visible or not inventory:return
	portrait.draw(canvas)
	_text(Vector2(60,68),"И Н В Е Н Т А Р Ь",21,INK)
	_text(Vector2(1364-ThemeDB.fallback_font.get_string_size(balance.text,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x,66),"Деньги",16,DIM,true)
	for i in POCKET_NAMES.size():_pocket(i)
	_luggage(Inventory.BACKPACK)
	_luggage(Inventory.BAG)
	var hint:="Стрелки и Enter или мышь"
	if selected!=NONE:
		hint=Inventory.ITEMS[_item(selected)]+"    ·    Выбери новое место"
		if inventory.is_food(selected):hint+="    ·    F    Использовать продукт"
	else:
		for at in cells:
			if at.x!=Inventory.POCKETS and _active(cells[at]) and _item(at)!=Inventory.EMPTY:
				hint=Inventory.ITEMS[_item(at)]
	if survival:
		_text(Vector2(60,104),survival.bag_status(),18,AMBER)
		if selected==NONE:hint+="    ·    F    Выпить воды из фляги"
	_text(Vector2(60,849),hint,17,DIM)
	_text(Vector2(1380,849),"Tab    Закрыть",17,AMBER if _active(close_button) else INK,true)
