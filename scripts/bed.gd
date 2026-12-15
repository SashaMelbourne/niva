# A single plot, including its durable state and the geometry for each stage.
extends "res://scripts/kit.gd"
enum { FALLOW, DUG, SOWN, WET, RIPE }
const NAMES:=["Морковь","Свёкла","Лук"]
const TIMES:=[100.,120.,80.]
const ROOTS:=["d4762e","992e45","e1b854"]
const SIZE:=Vector2(2.51,.94)
var stage:=FALLOW
var crop:=0
var remaining:=0.
var soil:=ShaderMaterial.new()
var weeds:=Node3D.new()
var plants:=Node3D.new()
var marker:=Node3D.new()
var rng:=RandomNumberGenerator.new()
var index: int

func build(land,origin: Vector3,i: int) -> void:
	setup()
	index=i
	rng.seed=401+i
	position=origin
	position.y=land.at(origin.x,origin.z)
	var slope:=atan2(land.at(origin.x+1.25,origin.z)-land.at(origin.x-1.25,origin.z),2.5)
	rotation.z=slope
	material.set_shader_parameter("focus",Vector3(250,0,250))
	for side in [-1.,1.]:
		box(Vector3(0.,.04,.47*side),Vector3(2.52,.234,.046),"88725a",1)
		box(Vector3(1.25*side,.039,0),Vector3(.059,.239,.964),"947a62",16)
		for x in [-1.189,.0,1.189]:
			box(Vector3(x,.074,.505*side),Vector3(.056,.311,.061),"65523f",16)
	flush()
	# Vertex displacement exposes the freshly turned furrows.
	var surface:=MeshInstance3D.new()
	var grid:=PlaneMesh.new()
	grid.size=Vector2(2.485,.921)
	grid.subdivide_width=82
	grid.subdivide_depth=34
	surface.mesh=grid
	soil.shader=preload("res://shaders/soil.gdshader")
	soil.set_shader_parameter("dirt",preload("res://assets/ground/brown_mud_02.jpg"))
	soil.set_shader_parameter("relief",preload("res://assets/ground/brown_mud_02_n.jpg"))
	surface.material_override=soil
	surface.position.y=.117
	add_child(surface)
	add_child(weeds)
	add_child(plants)
	add_child(marker)
	var first:=get_child_count()
	for j in 71:
		var root:=Vector3(rng.randf_range(-1.183,1.183),.115,rng.randf_range(-.39,.39))
		var tip:=root+Vector3(rng.randf_range(-.115,.115),rng.randf_range(.046,.236),.018)
		rod(root,tip,.008,"837049")
		rod(root.lerp(tip,.5),tip+Vector3(.061,-.036,0.),.013,["887645","736743","857d55"][j%3])
	flush()
	for part in get_children().slice(first):part.reparent(weeds,false)
	plants.position.y=.139
	marker.position=Vector3(-1.091,.12,-.29)
	refresh()

func _sprouts() -> void:
	for node in plants.get_children():node.queue_free()
	for node in marker.get_children():node.queue_free()
	var first:=get_child_count()
	box(Vector3(0,.176,0),Vector3(.038,.366,.043),"a58661",16)
	box(Vector3(0,.322,0),Vector3(.229,.16,.031),"e0d1a7",14)
	box(Vector3(0,.326,.021),Vector3(.14,.08,.019),ROOTS[crop])
	flush()
	for piece in get_children().slice(first):piece.reparent(marker,false)
	first=get_child_count()
	rng.seed=237+crop
	var bulbs: Array=[]
	for lane in [-1.,1.]:
		for i in 8:
			if lane<0. and i==0:continue
			var q:=Vector3(-1.015+i*.29,0.,.215*lane+rng.randf_range(-.041,.041))
			var height:=rng.randf_range(.253,.39)
			var radius: float=[.047,.082,.064][crop]
			var tuber:=Transform3D(Basis.IDENTITY.scaled(Vector3(radius*2.,.18,radius*2.)),q+Vector3.UP*.012)
			bulbs.append([tuber,Color(ROOTS[crop]).srgb_to_linear(),0])
			for j in 7:
				var spread:=Vector3.RIGHT.rotated(Vector3.UP,j*2.39+i)*rng.randf_range(.069,.179)
				var end:=q+Vector3.UP*height*rng.randf_range(.48,1.11)+spread
				var mid:=q.lerp(end,.53)+Vector3.UP*.061
				var green: String=["618038","527738","89a155","678843"][j%4]
				rod(q,mid,.011,"8d3847" if crop==1 else green)
				if crop==1:
					var v:=end-mid
					box((mid+end)*.5,Vector3(.074,v.length(),.019),green,0,Basis(Quaternion(Vector3.UP,v.normalized())).get_euler())
				else:
					rod(mid,end,.009 if crop==0 else .015,green)
					if crop==0:
						for k in 3:
							var p:=mid.lerp(end,k*.24)
							rod(p,p+Vector3(.043 if k%2 else -.043,.046,.023),.012,green)
	var bulb:=SphereMesh.new()
	bulb.radial_segments=9
	bulb.rings=4
	bulb.height=1.
	bulb.radius=.5
	batch(bulb,bulbs)
	flush()
	for piece in get_children().slice(first):piece.reparent(plants,false)

func refresh() -> void:
	soil.set_shader_parameter("dug",float(stage>=DUG))
	soil.set_shader_parameter("planted",float(stage>=SOWN))
	soil.set_shader_parameter("watered",float(stage>=WET))
	weeds.visible=stage==FALLOW
	marker.visible=stage>=SOWN
	if marker.visible:_sprouts()
	_update_growth()

func _update_growth() -> void:
	var size:=1.-remaining/float(TIMES[crop])
	plants.visible=stage>=SOWN and remaining>0. and size>.055 or stage==RIPE
	plants.scale=Vector3(1.,maxf(.001,smoothstep(.0,.98,size)),1.)

func tick(dt: float) -> void:
	if stage!=WET:return
	remaining=maxf(0.,remaining-dt)
	if remaining<=0.:stage=RIPE
	_update_growth()

func advance(seed: int) -> void:
	match stage:
		FALLOW:stage=DUG
		DUG:
			crop=seed
			stage=SOWN
		SOWN:
			remaining=TIMES[crop]
			stage=WET
		RIPE:stage=FALLOW
	refresh()
