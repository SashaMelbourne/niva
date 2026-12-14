extends "res://scripts/kit.gd"

const Sign=preload("res://scripts/shop_sign.gd")
const Trade=preload("res://scripts/trade.gd")
const INDOORS:=16
const PAINT:="53828a"
const TRIM:="c5cebf"
const LABEL:="ffefc3"
const TINS:=["b52e24","41677c","538338","df8f22","a5492c","d3ba74","514778","d8e6e0"]
var shell:=Node3D.new()
var seller:=preload("res://scripts/shopkeeper.gd").new()
var inside:=false
var near:=false
var counter:=-1
var parcels: Array[Node3D]=[]
var rng:=RandomNumberGenerator.new()
var glass:=StandardMaterial3D.new()

func scan(player) -> void:
	var p: Vector3=player.position-position
	if not inside:
		near=absf(p.z)<1.39 and absf(p.x)>5.44 and absf(p.x)<7.26
		return
	near=absf(p.z)<1.37 and absf(p.x)>3.32
	counter=-1
	if not near and p.z<1.17:
		if p.x<.66:counter=Trade.SHOP
		elif p.x>1.17:counter=Trade.PICKUP
	seller.watch(p)

func prompt() -> String:
	if near:return "E    Выйти на улицу" if inside else "E    Войти в сельпо   ·   Продукты и Wildberries"
	if counter==Trade.SHOP:return "E    Купить продукты или подработать"
	if counter==Trade.PICKUP:return "E    Получить заказ Wildberries     ·     P    Телефон"
	return "Слева продукты     ·     Справа выдача заказов     ·     P    Телефон"

func cross_door(player) -> void:
	var side:=signf(player.position.x-position.x)
	inside=not inside
	shell.visible=not inside
	visible=inside
	seller.set_process(inside)
	player.collision_mask=INDOORS if inside else 1|4
	player.velocity=Vector3.ZERO
	if inside:
		player.position=position+Vector3(side*3.77,.018,.57)
	else:
		var p:=position+Vector3(side*6.49,0.,0.)
		p.y=player.land.at(p.x,p.z)+.03
		player.position=p
	player.rotation.y=side*(-PI*.5 if inside else PI*.5)
	player.reset_physics_interpolation()
	player.sound.emit("open" if inside else "close")
	near=false
	counter=-1

func build(origin: Vector3) -> void:
	setup(preload("res://shaders/interior.gdshader"))
	position=origin+Vector3.UP*.43
	material.set_shader_parameter("focus",Vector3(250,0,250))
	body.collision_layer=INDOORS
	body.collision_mask=0
	visible=false
	rng.seed=1219
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.49,.74,.81,.21)
	glass.roughness=.107
	glass.metallic=.18
	_room()
	_provisions()
	_counter()
	_pickup()
	flush()
	add_child(seller)
	seller.position=Vector3(-1.41,0.,-1.715)
	seller.build()
	seller.set_process(false)

func b(x: float,y: float,z: float,w: float,h: float,d: float,col: String,kind:=0) -> void:
	box(Vector3(x,y,z),Vector3(w,h,d),col,kind)

func _glass(pos: Vector3,size: Vector3) -> void:
	var panel:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	panel.mesh=mesh
	panel.material_override=glass
	panel.position=pos
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)

func _light(at: Vector3,tone: Color,power: float,shadows:=false) -> void:
	var bulb:=OmniLight3D.new()
	bulb.position=at
	bulb.light_color=tone
	bulb.light_energy=power
	bulb.light_specular=.48
	bulb.omni_range=5.75
	bulb.shadow_enabled=shadows
	bulb.shadow_blur=1.6
	add_child(bulb)

func _room() -> void:
	box(Vector3(0,-.31,0),Vector3(8.98,.61,7.66),"827565",3,Vector3.ZERO,true)
	for i in 18:
		for j in 15:
			b((i-8.5)*.49,-.009,(j-7)*.49,.487,.018,.487,"b9ab90" if (j+i)%2 else "96896f",3)
	for s: float in [-1.,1.]:
		collider(Vector3(4.41*s,1.42,0.),Vector3(.16,2.84,7.66))
		collider(Vector3(0.,1.42,3.75*s),Vector3(8.98,2.84,.16))
		b(s*4.405,.136,0.,.17,.272,7.66,PAINT)
		b(0.,.136,s*3.745,8.98,.272,.17,PAINT)
		b(s*4.405,.286,0.,.184,.038,7.66,TRIM)
		b(0.,.286,s*3.745,8.98,.038,.184,TRIM)
		b(s*3.82,.012,.51,1.02,.024,1.39,"53493b",29)
		for j in 9:b(s*3.82,.025,.51+(j-4)*.141,.92,.01,.024,"b5a07c")
	b(-4.4,1.58,0.,.16,2.65,7.66,"ebe1bc",3)
	b(0.,1.58,-3.75,8.98,2.65,.16,"ede0ba",3)
	b(-4.3,.73,.01,.07,1.27,7.44,"80a7a4",16)
	b(-4.24,1.38,.01,.09,.062,7.44,"456f70")
	b(-4.2,1.15,.51,.1,2.3,1.58,TRIM)
	b(-4.141,1.395,.51,.028,1.445,1.29,"798483",6)
	b(-4.118,1.12,-.07,.06,.24,.048,"e7dfc3")
	b(-4.207,1.59,2.46,.14,1.52,1.67,TRIM)
	b(-4.124,1.59,2.46,.04,1.36,1.53,"7393a6",6)
	for i in [-1,1]:b(-4.084,1.59,2.46+i*.25,.06,1.43,.05,TRIM)
	b(-4.065,1.91,2.46,.085,.056,1.63,TRIM)
	b(-4.08,.842,2.46,.28,.085,1.86,TRIM)
	# Fluorescent tubes tucked above the shelves, clear of the player's sight line.
	for x in [-2.84,-.38,2.59]:
		b(x,2.757,-3.28,1.51,.091,.314,TRIM)
		b(x,2.71,-3.28,1.38,.044,.21,"fff8d5",5)
	_light(Vector3(-1.02,2.79,-.56),Color("ffebc8"),3.65,true)
	_light(Vector3(2.42,2.43,-1.02),Color("eff2ff"),2.65)
	_light(Vector3(-2.87,2.12,2.27),Color("ffe7ba"),1.54)

func _provisions() -> void:
	# Enamelled shelves with offset rows of bottles, packets and tins.
	for section in 3:
		var center: float=-3.4+section*1.665
		b(center,1.26,-3.61,1.65,2.42,.09,"728989",16)
		for k in [-1.,1.]:b(center+k*.805,1.26,-3.353,.062,2.42,.553,PAINT)
		for row in 6:
			var y:=.26+.394*row
			b(center,y,-3.33,1.64,.048,.566,PAINT)
			b(center,y,-3.041,1.64,.026,.016,TRIM)
			for i in 10:
				var x:=center+(i-4.5)*.151
				var z:=-3.182+rng.randf_range(-.034,.024)
				var tint: String=TINS[(row*7+section*3+floori(i/3.))%TINS.size()]
				var h:=.219+.036*sin(section*6.+row)
				var base:=Vector3(x,y+.025,z)
				if row in [2,4,5]:
					var jar:=base+Vector3.UP*h
					rod(base,jar,.065,tint)
					rod(base+Vector3.UP*.037,jar-Vector3.UP*.062,.068,LABEL if i<5 else "c3ac65")
					rod(jar,jar+Vector3.UP*.013,.067,"dbc8a7")
					if row==5:
						rod(jar,jar+Vector3.UP*.091,.033,tint)
						rod(jar+Vector3.UP*.087,jar+Vector3.UP*.115,.035,"ded7c3")
				else:
					b(x,y+.174,z,.141,.295,.171,tint)
					b(x,y+.207,z+.088,.132,.068,.008,LABEL)
					b(x,y+.127,z+.088,.075,.042,.008,"983a20")
				if i%3==1:
					b(x,y-.009,-3.012,.154,.082,.009,LABEL)
					b(x,y-.012,-3.005,.074,.01,.007,"3a3123")
	# Low produce stand on the near wall.
	collider(Vector3(-1.32,.42,3.2),Vector3(3.21,.84,.83))
	for i in 4:
		var x: float=-2.51+i*.789
		b(x,.273,3.18,.77,.53,.73,"936139",14)
		for s: float in [-1.,1.]:
			b(x,.574,3.18+s*.338,.77,.207,.04,"bc9254",14)
			b(x+s*.36,.574,3.18,.04,.207,.7,"bc9254",14)
		for j in 25:
			var p:=Vector3(x+(j%5-2)*.124,.631+rng.randf_range(-.021,.04),3.18+(floori(j/5.)-2)*.12)
			rod(p-Vector3.UP*.055,p+Vector3.UP*.056,.071,["aab049","b73423","df8424","a27840"][i])
		b(x,.553,3.556,.168,.111,.017,LABEL)

func _counter() -> void:
	collider(Vector3(0,1.02,-2.16),Vector3(8.82,2.04,3.37))
	b(-1.78,.254,-.874,4.91,.51,.787,PAINT,16)
	for i in 3:
		var x: float=-3.37+i*1.59
		b(x,.493,-.87,1.58,.052,.77,"eae2ca")
		for j in 9:
			var xx:=x+(j-4)*.16
			rod(Vector3(xx,.59,-.57),Vector3(xx,.59,-1.06),.074,["b3904d","c88961","86382f"][i])
		_glass(Vector3(x,.745,-.48),Vector3(1.59,.465,.023))
		_glass(Vector3(x,.981,-.877),Vector3(1.59,.022,.78))
		for s: float in [-1.,1.]:b(x+.79*s,.743,-.48,.041,.506,.052,TRIM)
		b(x,.571,-.451,.235,.127,.013,LABEL)
	for y in [.11,.494,.992]:b(-1.78,y,-.469,4.94,.054,.072,TRIM)
	b(-1.78,.992,-1.23,4.94,.053,.08,TRIM)
	# Mechanical scale with a fan dial, a red needle and a steel tray.
	var teal:="53afb2"
	b(-2.28,1.075,-.872,.65,.107,.46,teal)
	b(-2.44,1.28,-.87,.19,.38,.16,teal)
	b(-2.44,1.475,-.87,.432,.282,.185,teal)
	b(-2.44,1.488,-.766,.39,.218,.027,LABEL)
	var pivot:=Vector3(-2.44,1.373,-.74)
	for j in 23:
		var axis:=Vector3(sin((j-11)*.086),cos((j-11)*.086),0.)
		rod(pivot+axis*(.171 if j%2==0 else .19),pivot+axis*.206,.004,"362e23")
	rod(pivot,pivot+Vector3(-.059,.185,.003),.008,"b22217")
	rod(Vector3(-2.06,1.12,-.86),Vector3(-2.06,1.27,-.86),.059,"94978e")
	b(-2.06,1.287,-.87,.371,.038,.39,"c4c6b8")
	b(-.39,1.044,-.806,.53,.062,.409,"593b22",14)
	for k in 7:
		var at:=Vector3(-.59+k*.067,1.086,-.972)
		rod(at,at+Vector3.BACK*.352,.005,"b8b2a1")
		for j in 10:
			var bead:=at+Vector3.BACK*(.022+j*.024+(.083 if j>k else 0.))
			rod(bead,bead+Vector3.BACK*.02,.024,"332b23" if j in [4,5] else "c3a169")

func _pickup() -> void:
	b(2.46,1.35,-3.583,3.766,2.69,.122,"843575")
	b(2.46,2.241,-3.462,3.7,.64,.04,"841072",5)
	Sign.face(self,Vector3(2.46,2.24,-3.425),0.,3.02,Sign.NAMEPLATE)
	for i in 5:
		var x:=.82+i*.816
		b(x,.965,-3.13,.052,1.91,.68,"696671")
		if i==4:continue
		for j in 4:
			var y:=.056+j*.467
			b(x+.405,y,-3.13,.812,.049,.68,"aba5aa")
			if (i+j*2)%7==0:continue
			var h:=rng.randf_range(.203,.388)
			b(x+.414,y+.023+h*.5,-3.083,.655,h,.549,"b8905f")
			b(x+.414,y+.027+h*.5,-3.083,.054,h+.013,.56,"997041")
			b(x+.551,y+.027+h*.5,-2.797,.171,.089,.009,"f0eadd")
	b(2.685,.47,-.905,3.161,.94,.783,"dedbd4")
	b(2.685,.969,-.905,3.24,.063,.825,"796678")
	b(2.685,.52,-.495,3.128,.684,.043,"a61184")
	Sign.face(self,Vector3(2.689,.52,-.465),0.,2.55,Sign.NAMEPLATE)
	b(1.658,1.031,-1.037,.389,.038,.256,"2a2630")
	b(1.658,1.209,-1.037,.083,.324,.095,"37323a")
	b(1.658,1.388,-1.037,.574,.371,.075,"38313b")
	b(1.658,1.388,-.994,.525,.309,.018,"251d29")
	Sign.face(self,Vector3(1.658,1.388,-.973),0.,.236,Sign.BLADE)
	# Customer parcels appear on the counter as each delivery becomes available.
	for i in 6:
		flush()
		var first:=get_child_count()
		var x:=2.385+(i%3)*.569
		var y:=1.133+floori(i/3.)*.265
		b(x,y,-.83,.519,.264,.436,"98508c")
		b(x,y,-.83,.063,.267,.441,"c596b5")
		b(x+.111,y,-.603,.151,.078,.01,"f4efdd")
		flush()
		var parcel:=get_child(first) as Node3D
		parcel.visible=false
		parcels.append(parcel)

func show_orders(count: int) -> void:
	for i in parcels.size():parcels[i].visible=i<count
