extends RefCounted

const Inventory=preload("res://scripts/inventory.gd")
const PRICES:=[45,89,96,185,112,139,480,740,590,115,890,650]
const DELIVERY:=45.
const WAGE:=350
const FULL:="Нет места. Возьми рюкзак в Ниве через Tab."
enum { SHOP, PHONE, PICKUP }
signal delivered
signal save_failed
var stock: Inventory
var orders: Dictionary[int,float]={}
var path:=""
var homestead

func setup(contents: Inventory,filename: String) -> void:
	stock=contents
	path=filename
	restore()
	stock.changed.connect(save)

func advance(dt: float) -> void:
	var arrived:=false
	for id in orders:
		if orders[id]<=0.:continue
		orders[id]=maxf(0.,orders[id]-dt)
		if orders[id]==0.:arrived=true
	if arrived:delivered.emit()

func ready_count() -> int:
	return orders.values().count(0.)

func pay_wage() -> void:
	stock.rubles+=WAGE
	save()

func exchange(mode: int,id: int) -> String:
	if id<Inventory.FIRST_GOOD or id>=Inventory.ITEMS.size():return ""
	if (mode==SHOP)!=(id<Inventory.WB):return ""
	var price: int=PRICES[id-Inventory.FIRST_GOOD]
	var playing: bool=homestead!=null and homestead.survival
	if playing and mode==PICKUP and homestead.s.minute>=1140.:return "Пункт выдачи закрыт до 07:00."
	if mode==PICKUP:
		if not orders.has(id):return "Закажи товар в телефоне клавишей P."
		if orders[id]>0.:return "Посылка ещё в пути."
	elif mode==SHOP or mode==PHONE:
		if orders.has(id):return "Этот товар уже заказан."
		if stock.rubles<price:return "Не хватает %d ₽. В сельпо есть работа."%(price-stock.rubles)
	else:return ""
	if mode==PHONE:
		orders[id]=DELIVERY
		stock.rubles-=price
		if playing:homestead.s.spent+=price
		save()
		if playing:return "Оплачено. Доставка за 45 игровых минут."
		return "Заказ оплачен. Забери в сельпо через %d с."%int(DELIVERY)
	var target:=stock.put(id)
	if target==Inventory.EMPTY:return FULL
	if mode==PICKUP:orders.erase(id)
	else:stock.rubles-=price
	save()
	return "%s   →   %s"%[Inventory.ITEMS[id],Inventory.PLACES[target].to_lower()]

# One snapshot for cash, contents and parcels. Persist deadlines across game restarts.
func save() -> bool:
	if path.is_empty():return true
	var data:=ConfigFile.new()
	if homestead:homestead.write_to(data)
	data.set_value("player","rubles",stock.rubles)
	data.set_value("player","carried",stock.carried)
	data.set_value("player","slots",stock.slots)
	var now:=0. if homestead and homestead.survival else Time.get_unix_time_from_system()
	for id in orders:data.set_value("orders",str(id),now+orders[id])
	var tmp:=path+".tmp"
	if data.save(tmp)!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path))!=OK:
		save_failed.emit()
		return false
	return true

func restore() -> void:
	var data:=ConfigFile.new()
	if path.is_empty() or data.load(path)!=OK:return
	var slots: Variant=data.get_value("player","slots",[])
	var carried: Variant=data.get_value("player","carried",[])
	if not (slots is Array and carried is Array):return
	if slots.size()!=stock.slots.size() or carried.size()!=slots.size():return
	for i in slots.size():
		if not slots[i] is Array or slots[i].size()!=Inventory.CAPACITY[i] or not carried[i] is bool:return
		for id in slots[i]:
			if not id is int or id<Inventory.EMPTY or id>=Inventory.ITEMS.size():return
	stock.slots.assign(slots)
	stock.carried.assign(carried)
	stock.carried[0]=true
	stock.rubles=maxi(0,int(data.get_value("player","rubles",0)))
	if homestead and data.has_section("house"):homestead.read_from(data)
	stock.equipment_changed.emit()
	orders.clear()
	var now:=0. if homestead and homestead.survival else Time.get_unix_time_from_system()
	if data.has_section("orders"):
		for key in data.get_section_keys("orders"):
			var id:=int(key)
			if id>=Inventory.WB and id<Inventory.ITEMS.size():
				orders[id]=clampf(float(data.get_value("orders",key))-now,0.,DELIVERY)
