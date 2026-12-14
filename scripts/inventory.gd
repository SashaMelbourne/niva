extends RefCounted

enum { POCKETS, BACKPACK, BAG }
const PLACES:=["Карманы","Рюкзак","Сумка"]
const CAPACITY:=[4,8,4]
const EMPTY:=-1
enum { HOUSE_KEY, MATCHES, PHOTO, THERMOS, FLASHLIGHT, APPLE }
const ITEMS:=["Ключ от дома","Спички","Фотография","Термос","Фонарик","Яблоко"]
signal equipment_changed

var rubles:=0
var carried: Array[bool]=[true,false,false]
var slots: Array[Array]=[[HOUSE_KEY,MATCHES,PHOTO],[THERMOS,FLASHLIGHT],[APPLE]]

func _init() -> void:
	for place in slots.size():
		while slots[place].size()<CAPACITY[place]:slots[place].append(EMPTY)

func used(place: int) -> int:
	return slots[place].size()-slots[place].count(EMPTY)

# Leaving a bag in the car changes access, never its contents.
func toggle(place: int,at_car: bool) -> void:
	if at_car and place in [BACKPACK,BAG]:
		carried[place]=not carried[place]
		equipment_changed.emit()

# Addresses are (storage, slot). Moving into an occupied slot swaps the items.
func accessible(at: Vector2i) -> bool:
	return at.x>=0 and at.x<slots.size() and carried[at.x] and at.y>=0 and at.y<slots[at.x].size()

func move_item(source: Vector2i,dest: Vector2i) -> void:
	if not accessible(source) or not accessible(dest) or source==dest:return
	var item: int=slots[source.x][source.y]
	if item==EMPTY:return
	slots[source.x][source.y]=slots[dest.x][dest.y]
	slots[dest.x][dest.y]=item
