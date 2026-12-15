# Street centrelines match the terrain generator. On the paper map W points up.
extends RefCounted

var roads: Array[PackedVector2Array]=[]
var short:=PackedVector2Array()
var long_way:=PackedVector2Array()

func avenue(z: float) -> float:
	return smoothstep(12.,65.,absf(z))*(6.*sin(.071*z)+3.*cos(.042*z))

func east(z: float) -> float:
	return 102.+7.*sin(z*.049)

func north(x: float) -> float:
	return -112.-8.*sin(.055*x)

static func old_ford(x: float) -> float:
	return -38.+.36*x+5.*sin(x*.057)-10.*smoothstep(0.,10.,x)*smoothstep(34.,24.,x)

static func ford(x: float) -> float:
	# Round the corner outside the fenced yard of the second house.
	return -38.+.36*x+5.*sin(x*.057)-10.*smoothstep(0.,10.,x)*smoothstep(46.,31.,x)-5.8*smoothstep(14.,29.,x)*smoothstep(44.,31.,x)

static func clear_lane(masks: PackedByteArray,width: int) -> void:
	var scale:=width/440.
	for x in range(ceili(234.*scale),ceili(266.*scale)):
		var world_x: float=(x+.5)/scale-220.
		var old:=old_ford(world_x)
		var shift:=roundi((old-ford(world_x))*scale)
		if not shift:continue
		# Copy northwards in ascending row order; preserve the original rut profile.
		var top:=floori((old+220.-3.6)*scale)
		var bottom:=ceili((old+220.+3.6)*scale)
		for y in range(top,bottom):
			var src: int=(y*width+x)*4
			var dest:=src-shift*width*4
			for c in 4:
				masks[dest+c]=masks[src+c]
				masks[src+c]=0

func _init() -> void:
	for i in 6:roads.append(PackedVector2Array())
	for u in range(-111,112,2):
		roads[0].append(Vector2(avenue(u),u))
		roads[1].append(Vector2(east(u),u))
		roads[2].append(Vector2(-102.-17.*cos(.049*u),u))
		roads[3].append(Vector2(u,north(u)))
		roads[4].append(Vector2(u,110.+9.*sin(.057*u)))
	for x in range(0,103,2):roads[5].append(Vector2(x,ford(x)))
	for z in range(2,-109,-2):
		if z>=-36:short.append(Vector2(avenue(z),z))
		long_way.append(Vector2(avenue(z),z))
	for x in range(0,100,2):
		short.append(Vector2(x,ford(x)))
		long_way.append(Vector2(x,north(x)))
	for z in range(-4,-61,-2):short.append(Vector2(east(z),z))
	for z in range(-104,-59,2):long_way.append(Vector2(east(z),z))

func xy(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func point(p: Vector2) -> Vector2:
	return Vector2(739,352)+p.rotated(PI*.25)*1.33

func path_to(a,from: Vector3,target: Vector3) -> Vector3:
	# Return the next bend, leaving the player free to cut across country.
	var road:=long_way if a.s.detour else short
	var reversed_route:=target.x<50.
	var best:=INF
	var closest:=0
	var p:=xy(from)
	for i in road.size():
		var dist:=road[i].distance_squared_to(p)
		if dist<best:
			best=dist
			closest=i
	if reversed_route and closest<6:return target
	if not reversed_route and closest>=road.size()-7:return target
	var aim:=road[clampi(closest+(-6 if reversed_route else 6),0,road.size()-1)]
	return Vector3(aim.x,a.d.land.at(aim.x,aim.y),aim.y)

func trace(h,road: PackedVector2Array,tint: Color,width: float) -> void:
	var points:=PackedVector2Array()
	for coord in road:points.append(point(coord))
	h.paper.draw_polyline(points,tint,width,true)

func pin(h,p: Vector2,caption: String,offset: Vector2,color: Color) -> void:
	var dest:=p+offset
	h.line(p.x,p.y,dest.x,dest.y,color,1.6)
	h.paper.draw_circle(p,6,color,true,-1,true)
	h.box(dest.x-54,dest.y-14,108,28,color,5)
	h.txt(dest.x-54,dest.y+5,caption,13,h.PAPER,108,HORIZONTAL_ALIGNMENT_CENTER)

func draw(h) -> void:
	var a=h.life
	var hero: Vector3=a.d.position if a.d.on_foot() else a.car.position
	h.txt(390,105,"Дороги Берёзовки",23,h.GREEN)
	h.right(1084,103,"G   Карта      /      Вверх по карте — W",14,h.GRAY)
	h.box(387,124,700,479,Color("d9dfc9"),10)
	for i in 19:h.line(396+i*38,125,396+i*38,602,Color("71897522"))
	for i in 13:h.line(388,134+i*38,1085,134+i*38,Color("71897522"))
	for road in roads:trace(h,road,Color("abac95"),6.)
	for road in roads:trace(h,road,h.PAPER,3.8)
	trace(h,short,Color("b56a3f"),3.5 if not a.s.detour else 1.6)
	trace(h,long_way,Color("2d7166"),3.5 if a.s.detour else 1.6)
	var pond:=PackedVector2Array()
	for i in 48:pond.append(point(Vector2(56,-72)+Vector2.from_angle(i*TAU/48.)*Vector2(22,14)))
	h.paper.draw_colored_polygon(pond,Color("82aaae"))
	for lot in a.d.land.lots:
		var b:=point(Vector2(lot[0],lot[1]))
		h.box(b.x-6,b.y-5,12,10,Color("88644c"),2)
	if a.s.last>=0 and a.s.last!=a.s.goal:
		var old:=point(xy(a.location(a.s.last))).clamp(Vector2(400,135),Vector2(1072,586))
		h.paper.draw_arc(old,11,0,TAU,24,h.RED,2.,true)
		h.txt(409,175,"○   Прошлый адрес",13,h.RED)
	var car:=point(xy(a.car.position)).clamp(Vector2(452,166),Vector2(1022,548))
	var well:=point(xy(a.location(12)))
	pin(h,well,"Колонка",Vector2(-94,-42),Color("3c7784"))
	pin(h,point(xy(a.location(13))),"Сельпо",Vector2(39,-44),h.GREEN)
	pin(h,point(xy(a.location(15))),"Пилорама",Vector2(-115,32),h.GRAY)
	pin(h,car,"Нива",Vector2(-24,54),h.RED)
	if a.s.goal>=0:
		var target:=point(xy(a.location(a.s.goal))).clamp(Vector2(455,194),Vector2(1017,562))
		var goal: String=a.PLACES[a.s.goal]
		var offset:=Vector2(0,-99) if target.y>249 else Vector2(0,56)
		h.line(target.x,target.y,target.x,target.y+offset.y,h.TEAL,2.)
		h.box(target.x-82,target.y+offset.y-15,164,30,h.TEAL,7)
		h.txt(target.x-82,target.y+offset.y+5,goal,14,h.PAPER,164,HORIZONTAL_ALIGNMENT_CENTER)
		h.paper.draw_circle(target,7,h.TEAL,true,-1,true)
	var here:=point(xy(hero)).clamp(Vector2(397,135),Vector2(1077,588))
	h.paper.draw_circle(here,8,h.GREEN,true,-1,true)
	h.paper.draw_circle(here,5,h.GOLD,true,-1,true)
	h.paper.draw_circle(Vector2(410,147),8,h.GREEN,true,-1,true)
	h.paper.draw_circle(Vector2(410,147),5,h.GOLD,true,-1,true)
	h.txt(426,152,"Вы здесь",15,h.GREEN)
	h.txt(408,577,"Выбран путь до сельпо",14,h.GRAY)
	h.txt(608,577,"Объезд по кольцу" if a.s.detour else "Колея через поле",16,h.GREEN if a.s.detour else h.RED)
	h.txt(390,637,"Колея   ·   около 3 л",17,h.RED)
	h.txt(716,637,"Объезд   ·   около 4 л",17,h.TEAL)
	h.txt(390,664,"В непогоду на старых шинах безопаснее ехать в объезд.",15,h.GRAY)
