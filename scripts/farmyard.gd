extends "res://scripts/kit.gd"

var life
var land
var animals
var herd: Array=[]
var trough: Vector3
var stall: Vector3
var fence: Vector3
var stump: Vector3
var lawn: Vector3
var pasture:=Rect2(-15.82,10.48,3.8,4.0)
var patched:=Node3D.new()
var broken:=Node3D.new()
var log:=Node3D.new()
var halves: Array[Node3D]=[]
var feed:=Node3D.new()
var stacked: Array[Node3D]=[]
var flame:=Node3D.new()
var glow:=OmniLight3D.new()
var pot:=Node3D.new()
var clean:=Node3D.new()
var spare: Node3D
var pile:=Node3D.new()
var grass: ShaderMaterial
var clock:=0.

func ground(x: float,z: float) -> Vector3:
	return Vector3(x,land.at(x,z),z)

func group(node: Node3D,parent: Node3D=self) -> void:
	var first:=get_child_count()
	flush()
	for part in get_children().slice(first):part.reparent(node,false)
	parent.add_child(node)

func build(state) -> void:
	setup()
	life=state
	land=life.d.land
	animals=life.game.animals
	material.set_shader_parameter("focus",Vector3(-200,0,200))
	trough=ground(-11.35,12.58)
	stall=ground(-4.55,10.05)
	fence=ground(7.7,-12.49)
	stump=ground(-14.69,-6.52)
	lawn=ground(5.78,-10.36)
	_paddock()
	_market()
	_neighbor()
	_woodpile()
	_kitchen()

func _paddock() -> void:
	for ends in [[-16.35,10.,-16.35,14.95],[-16.35,10.,-11.52,10.],[-16.35,14.95,-11.52,14.95],[-11.52,10.,-11.52,12.13],[-11.52,13.04,-11.52,14.95]]:
		var a:=ground(ends[0],ends[1])
		var b:=ground(ends[2],ends[3])
		for j in 4:
			var p:=a.lerp(b,j/3.)
			box(p+Vector3.UP*.43,Vector3(.1,1.27,.1),"63513b",16)
			box(p+Vector3.UP*1.07,Vector3(.124,.047,.124),"b0a081")
		for height in [.41,.83]:rod(a+Vector3.UP*height,b+Vector3.UP*height,.049,"947351",15)
		collider((a+b)*.5+Vector3.UP*.43,(b-a).abs()+Vector3(.13,1.41,.13))
	for s in [-1.,1.]:
		box(trough+Vector3(.18*s,.36,0),Vector3(.039,.25,1.06),"906843",1,Vector3(0,0,-.22*s))
		box(trough+Vector3(0,.27,.494*s),Vector3(.42,.52,.06),"775238",16)
	box(trough+Vector3(0,.25,0),Vector3(.4,.055,1.05),"98673e",14)
	collider(trough+Vector3.UP*.25,Vector3(.45,.6,1.11))
	flush()
	for j in 62:
		var p:=trough+Vector3(.123*cos(j*2.9),.426+.063*sin(j*53.),.422*sin(j*2.4))
		rod(p,p+Vector3(.097*sin(j),.105,.075*cos(j)),.022,"c2a049" if j%2 else "988137")
	group(feed)
	herd.append(animals.add(animals.GOAT,-12.32,12.21,1.17,pasture,.89,0))
	herd.append(animals.add(animals.GOAT,-12.94,13.36,2.1,pasture,1.07,2))

func _market() -> void:
	box(stall+Vector3.UP*.386,Vector3(2.42,.8,.814),"497368",16,Vector3.ZERO,true)
	box(stall+Vector3.UP*.81,Vector3(2.55,.087,.9),"d3a66e",14)
	for s in [-1.,1.]:
		box(stall+Vector3(s*1.146,1.18,-.29),Vector3(.086,2.49,.082),"724e34",16)
	for i in 17:
		box(stall+Vector3((i-8)*.16,2.39,-.193),Vector3(.16,.06,1.128),"9b493a" if i%2 else "d6c6a9",0,Vector3(.132,0,0))
		box(stall+Vector3((i-8)*.16,2.25,.36),Vector3(.16,.198,.038),"ae4a39" if i%2 else "dfc9a2")
	for j in 3:
		var center:=stall+Vector3((j-1)*.745,.969,.0)
		for s in [-1.,1.]:
			for y in [-.05,.05]:
				box(center+Vector3(0,y,.28*s),Vector3(.69,.082,.026),"ae8555",1)
				box(center+Vector3(.321*s,y,0),Vector3(.036,.088,.549),"b89057",14)
		for k in 24:
			var p:=center+Vector3((k%6-2.5)*.09,.064+.047*cos(k),(.0+floori(k/6.)-1.5)*.128)
			rod(p-Vector3.UP*.112,p+Vector3(.043*sin(k),.087,.015),.052,["f98f36","9a2248","f2be63"][j])
			rod(p+Vector3.UP*.081,p+Vector3(.046*sin(k),.164,.036),.015,"738948")
	flush()
	var label:=Label3D.new()
	label.position=stall+Vector3(0,.48,.42)
	label.text="ПРИЁМ  ОВОЩЕЙ"
	label.font_size=68
	label.outline_size=0
	label.modulate=Color("f9d99b")
	label.pixel_size=.0033
	add_child(label)

func _neighbor() -> void:
	for s in [-1.,1.]:
		box(fence+Vector3(s*1.6,.59,0),Vector3(.127,1.54,.136),"534438",16)
	for y in [.29,.83]:
		box(fence+Vector3(0,y,0),Vector3(3.21,.094,.069),"795739",14)
	collider(fence+Vector3.UP*.55,Vector3(3.28,1.31,.17))
	flush()
	for fixed in [false,true]:
		for i in range(-10,11):
			var tilt:=0. if fixed or abs(i)>4 else .49*sin(i*1.56)
			var p:=fence+Vector3(i*.15,.54,.057)
			if not fixed and abs(i)<2:p+=Vector3(0,-.46,.061*i+.13)
			box(p,Vector3(.133,1.16,.045),"648574" if fixed else "735c46",16,Vector3(0,0,tilt))
			for y in [.29,-.25]:rod(p+Vector3(0,y,.018),p+Vector3(0,y,.037),.011,"554e3e")
		group(patched if fixed else broken)
	grass=life.game.village.forest.foliage
	grass.set_shader_parameter("mowing_rect",Vector4(lawn.x-.21,lawn.z-.96,lawn.x+4.57,lawn.z+.96))
	var rng:=RandomNumberGenerator.new()
	rng.seed=417
	var rows_grass: Array=[]
	for i in 464:
		var p:=ground(lawn.x+.02+rng.randf()*4.23,lawn.z+rng.randf_range(-.71,.71))
		var tr:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(.79,rng.randf_range(.86,1.67),.79)),p)
		rows_grass.append([tr,Color(["7c8235","797235","708448","b59b4e"][i%4]).srgb_to_linear(),9])
	batch(life.game.village.forest.grass(),rows_grass,true).material_override=grass
	for j in 2:
		var base:=ground(lawn.x+4.72,lawn.z+j*.68)
		box(base+Vector3.UP*.25,Vector3(.53,.57,.621),"a28c41",3)
		for s in [-1.,1.]:box(base+Vector3(.134*s,.25,0),Vector3(.033,.582,.637),"756441")
	group(pile)

func _woodpile() -> void:
	rod(stump-Vector3.UP*.1,stump+Vector3.UP*.419,.272,"5d4434",15)
	rod(stump+Vector3.UP*.42,stump+Vector3.UP*.434,.259,"be975f")
	collider(stump+Vector3.UP*.21,Vector3(.468,.444,.47))
	for s in [-1.,1.]:
		box(stump+Vector3(s*1.2,.756,-.981),Vector3(.102,1.69,.105),"69523b",16)
	box(stump+Vector3(0,1.62,-1.03),Vector3(2.88,.085,1.12),"785144",2,Vector3(.171,0,0))
	collider(stump+Vector3(0,.64,-1.04),Vector3(2.42,1.56,.81))
	for i in 47:
		var a:=stump+Vector3((i%10-4.5)*.215,.096+floori(i/10.)*.195,-.811+.05*cos(i))
		rod(a,a-Vector3.BACK*.61,.105,"674935",15)
		rod(a,a+Vector3.BACK*.013,.089,"af7c4c" if i%2 else "c59b67")
	flush()
	rod(stump+Vector3.UP*.433,stump+Vector3.UP*.72,.111,"77482c",15)
	rod(stump+Vector3.UP*.72,stump+Vector3.UP*.726,.102,"e1ac69")
	group(log)
	for s in [-1.,1.]:
		var chunk:=Node3D.new()
		box(Vector3.ZERO,Vector3(.105,.286,.179),"cf9758",14)
		box(Vector3(s*.056,0,0),Vector3(.035,.286,.154),"6d4430",16)
		group(chunk)
		halves.append(chunk)
	for j in 8:
		var a:=stump+Vector3(.67+(j%3)*.153,.092+floori(j/3.)*.143,.12+.04*sin(j))
		rod(a,a-Vector3.BACK*.433,.077,"9f6b3f",15)
		rod(a,a+Vector3.BACK*.015,.069,"d3a460")
		var stick:=Node3D.new()
		group(stick)
		stacked.append(stick)

func _kitchen() -> void:
	var home=life.d.home
	for x in [-.131,1.16]:
		box(Vector3(x,1.457,-2.829),Vector3(.094,1.716,.072),"88ac98",16)
	for h in [.624,2.306]:
		box(Vector3(.516,h,-2.828),Vector3(1.48,.105,.082),"c8caba",14)
	for x in [.12,.87]:
		rod(Vector3(x,.686,-2.759),Vector3(x,.869,-2.759),.107,"af5634")
		for j in 13:
			var end:=Vector3(x+.124*sin(j),1.1+.156*cos(5*j),-2.755+.103*cos(j))
			rod(Vector3(x,.812,-2.76),end,.013,"698445")
			rod(end,end+Vector3(.05,.022,0),.044,"ce4332")
	group(clean,home)
	for j in 3:
		var a:=Vector3(-1.5+.205*j,.701,-1.266)
		rod(a,a+Vector3(.087,.012,-.072),.074,"4c281d",15)
	group(flame,home)
	glow.position=Vector3(-1.29,.94,-1.054)
	glow.light_color=Color("ff7229")
	glow.omni_range=3.3
	flame.add_child(glow)
	var mesh:=MeshInstance3D.new()
	var shape:=QuadMesh.new()
	var fire:=ShaderMaterial.new()
	fire.shader=preload("res://shaders/fire.gdshader")
	shape.size=Vector2(.732,.51)
	shape.material=fire
	mesh.mesh=shape
	mesh.position=Vector3(-1.29,.908,-1.235)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.add_child(mesh)
	var c:=Vector3(-1.27,1.4,-1.34)
	rod(c-Vector3.UP*.11,c+Vector3.UP*.117,.187,"23605d")
	rod(c+Vector3.UP*.118,c+Vector3.UP*.143,.199,"d6d3b6")
	rod(c+Vector3.UP*.144,c+Vector3.UP*.167,.165,"92441e")
	for s in [-1.,1.]:rod(c+Vector3.RIGHT*.16*s,c+Vector3.RIGHT*.26*s,.031,"373539")
	group(pot,home)

func sync() -> void:
	life.d.home.worn.visible=not life.fixed
	life.d.home.boards.visible=not life.fixed
	clean.visible=life.fixed
	flame.visible=life.fire>0
	pot.visible=false
	broken.visible=not life.fenced
	patched.visible=life.fenced
	feed.visible=life.fed
	log.visible=true
	for i in halves:i.visible=false
	for i in stacked.size():stacked[i].visible=i<life.wood
	cut(500. if life.mown else -500.)
	pile.visible=life.mown
	var adults:=3 if life.survival and life.s.doe else 2
	while herd.size()<life.kids+adults:
		var n:=herd.size()-2
		herd.append(animals.add(animals.GOAT,-12.56-.592*n,12.84+.54*sin(n),.85,pasture,.515+.032*n,1))
	while herd.size()>life.kids+adults:
		var kid=herd.pop_back()
		animals.herd.erase(kid)
		kid.shadow.queue_free()
		kid.mesh.queue_free()
	if life.survival and herd.size()>2:
		for i in range(2,herd.size()):
			var size:=.89 if i<adults else minf(.78,.515+.046*life.s.ages[i-adults])
			herd[i].mesh.scale=Vector3.ONE*size
			herd[i].size=size
	if spare:
		spare.queue_free()
		spare=null
		life.car.wheels[0].visible=true

func cut(x: float) -> void:
	grass.set_shader_parameter("mown_x",x)

func begin(id: String) -> void:
	if id=="cook":pot.visible=true
	if id=="tires":
		spare=life.car.wheels[0].duplicate()
		add_child(spare)
		spare.global_transform=life.car.wheels[0].global_transform
		spare.position=life.d.position+life.d.basis.x*.727+Vector3.UP*.129
		spare.rotate_z(PI*.5)
	if id in ["feed","breed"]:
		for i in herd.size():
			herd[i].goal=Vector2(-12.2-.66*floori(i/2.),12.15+.91*(i%2))
			herd[i].idle=0.

func animate(id: String,t: float) -> void:
	match id:
		"tires":life.car.wheels[0].visible=t<.29 or t>.747
		"wood":
			var f:=fposmod(t*2.,1.)
			log.visible=f<.56
			var u:=smoothstep(.56,.989,f)
			for j in 2:
				var s:=2.*j-1.
				halves[j].visible=not log.visible
				halves[j].position=stump+Vector3(s*(.055+.298*u),.58+.072*sin(u*PI)-.459*u*u,.049)
				halves[j].rotation.z=-s*u*1.34
		"heat":flame.visible=t>.48
		"feed":feed.visible=t>.43
		"house":
			life.d.home.worn.visible=t<.712
			clean.visible=t>=.712
		"fence":
			patched.visible=t>.72
			broken.visible=not patched.visible

func _process(dt: float) -> void:
	if not flame.is_visible_in_tree():return
	clock+=dt
	glow.light_energy=2.06+.192*sin(clock*21.)+.241*cos(clock*13.)
