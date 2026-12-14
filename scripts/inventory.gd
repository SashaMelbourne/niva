extends RefCounted

enum { POCKETS, BACKPACK, BAG }
const PLACES:=["Карманы","Рюкзак","Сумка"]
const CAPACITY:=[4,8,4]
const EMPTY:=-1
enum { HOUSE_KEY, MATCHES, PHOTO, THERMOS, FLASHLIGHT, APPLE }
const FIRST_GOOD:=6
const WB:=12
const GOODS:=preload("res://assets/shop/goods.png")
const ITEMS:=["Ключ от дома","Спички","Фотография","Термос","Фонарик","Яблоко",
	"Батон","Молоко","Гречка","Тушёнка","Яйца","Чёрный чай",
	"Садовый шланг","Резиновые сапоги","Канистра","Рабочие перчатки","Электрочайник","Ящик для инструментов"]
signal changed
signal equipment_changed

var rubles:=0
var carried: Array[bool]=[true,false,false]
var slots: Array[Array]=[[HOUSE_KEY,MATCHES,PHOTO],[THERMOS,FLASHLIGHT],[APPLE]]

func _init() -> void:
	for place in slots.size():
		while slots[place].size()<CAPACITY[place]:slots[place].append(EMPTY)

static func goods_region(id: int) -> Rect2:
	var index:=id-FIRST_GOOD
	var size:=GOODS.get_size()/Vector2(4,3)
	return Rect2(Vector2(index%4,floori(index/4.))*size,size)

func put(id: int) -> int:
	for place in slots.size():
		if not carried[place]:continue
		var cell:=slots[place].find(EMPTY)
		if cell<0:continue
		slots[place][cell]=id
		return place
	return EMPTY

func is_food(at: Vector2i) -> bool:
	return accessible(at) and slots[at.x][at.y]>=APPLE and slots[at.x][at.y]<WB

func consume(at: Vector2i) -> bool:
	if not is_food(at):return false
	slots[at.x][at.y]=EMPTY
	changed.emit()
	return true

func used(place: int) -> int:
	return slots[place].size()-slots[place].count(EMPTY)

# Leaving a bag in the car changes access, never its contents.
func toggle(place: int,at_car: bool) -> void:
	if at_car and place in [BACKPACK,BAG]:
		carried[place]=not carried[place]
		equipment_changed.emit()
		changed.emit()

# Addresses are (storage, slot). Moving into an occupied slot swaps the items.
func accessible(at: Vector2i) -> bool:
	return at.x>=0 and at.x<slots.size() and carried[at.x] and at.y>=0 and at.y<slots[at.x].size()

func move_item(source: Vector2i,dest: Vector2i) -> void:
	if not accessible(source) or not accessible(dest) or source==dest:return
	var item: int=slots[source.x][source.y]
	if item==EMPTY:return
	slots[source.x][source.y]=slots[dest.x][dest.y]
	slots[dest.x][dest.y]=item
	changed.emit()
