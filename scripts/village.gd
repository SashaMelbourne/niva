extends "res://scripts/kit.gd"

var land
var rng:=RandomNumberGenerator.new()
var p:=Vector3.ZERO
var side:=1.
var lots: Array
var rooms: Array[Node3D]=[]
var signs: Array[Label3D]=[]
var storefront_materials: Array[ShaderMaterial]=[]
var smoke_mat:=ShaderMaterial.new()
var forest
var garden:=preload("res://scripts/garden.gd").new()
var shop:=preload("res://scripts/shop.gd").new()
var home:=preload("res://scripts/home.gd").new()

func build(terrain) -> void:
	land=terrain
	lots=land.lots
	rng.seed=16021988
	setup()
	smoke_mat.shader=preload("res://shaders/smoke.gdshader")
	for i in lots.size():
		var house:=preload("res://scripts/houses.gd").new(self,i)
		var first:=get_child_count()
		house.build()
		if i==0 or i==10:
			var room: Variant=home if i==0 else shop
			# Separate only the shell. Its colliders remain in the village body.
			flush()
			var exterior:=get_children().slice(first)
			add_child(room.shell)
			if i==0:room.shell.add_child(home.boards)
			if i==10:
				# The canopy is much closer to the pedestrian than the house roof.
				var facade:=material.duplicate() as ShaderMaterial
				storefront_materials.append(facade)
				for surface in storefront_materials:surface.set_shader_parameter("cutaway_scale",.49)
				for part in exterior:
					if part is MultiMeshInstance3D and part.material_override==material:
						part.material_override=facade
			for part in exterior:part.reparent(room.shell,false)
			add_child(room)
			room.build(house.origin)
			if i==0:add_child(garden)
		if i<10:preload("res://scripts/fences.gd").new(self,i).build()
		preload("res://scripts/yards.gd").new(self,i).build(house)
		flush()
	land.ground.set_shader_parameter("yard",ImageTexture.create_from_image(land.yard))
	wires()
	stop()
	pond()
	flush()
	forest=preload("res://scripts/trees.gd").new()
	forest.plant(self,land)

func b(x: float,y: float,z: float,dx: float,dy: float,dz: float,col: String,kind:=0,rot:=Vector3.ZERO,solid:=false) -> void:
	box(p+Vector3(x*side,y,z),Vector3(dx,dy,dz),col,kind,rot,solid)

func letter(pos: Vector3,title: String,yaw: float,scale_text: float,two_sided:=true) -> void:
	var label := Label3D.new()
	label.position=pos
	label.rotation.y=yaw
	label.text=title
	label.font_size=42
	label.outline_size=0
	label.pixel_size=scale_text
	label.modulate=Color("f9ecc6")
	label.shaded=true
	label.double_sided=two_sided
	add_child(label)
	signs.append(label)

func set_focus(goal: Vector3,focal: Vector3,axis: Vector3) -> void:
	for panel in storefront_materials:panel.set_shader_parameter("focus",goal)
	material.set_shader_parameter("focus",goal)
	wire.set_shader_parameter("focus",goal)
	forest.foliage.set_shader_parameter("focus",goal)
	# Labels and furniture are separate from the batches faded by the shader.
	for signboard in signs:
		var r:=signboard.position-goal
		signboard.visible=r.dot(axis)<=1.65 or r.slide(axis).length_squared()>5.29
	for room in rooms:
		var r:=room.position+Vector3.UP*1.45-goal
		room.visible=r.dot(axis)<=1.65 or r.slide(axis).length_squared()>5.29
		room.set_nearby(room.visible and room.position.distance_squared_to(focal)<39.*39.)

func wires() -> void:
	var prev:=Vector3.ZERO
	for j in range(-5,6):
		var z:=float(j)*27.-6.
		var x:=3.71+smoothstep(12.,65.,absf(z))*(6.*sin(.071*z)+3.*cos(.042*z))
		var foot:=Vector3(x,land.at(x,z),z)
		var top:=foot+Vector3(.125,7.73,0)
		rod(foot,top,.143,"99948b",3)
		collider(foot+Vector3(0,3.8,0),Vector3(.29,7.6,.29))
		rod(top+Vector3(-1.,0,0),top+Vector3(1.,0,0),.056,"45413c")
		rod(top+Vector3(0,-1.,0),top+Vector3(-1.31,-.54,0),.046,"555452")
		box(top+Vector3(-1.365,-.553,0),Vector3(.54,.155,.244),"676861")
		box(top+Vector3(-1.365,-.63,0),Vector3(.439,.057,.198),"ffcb84",5)
		for line in [-1,0,1]:
			var shift:=Vector3(line*.789,.203,0)
			rod(top+shift,top+Vector3(shift.x,0,0),.064,"373a33")
			if prev!=Vector3.ZERO:
				var a:=prev+shift
				for k in range(1,13):
					var factor:=k/12.
					var b2:=prev.lerp(top,factor)+shift-Vector3.UP*(.794*4*factor*(1.-factor))
					rod(a,b2,.013,"232622",10)
					a=b2
		prev=top

func stop() -> void:
	p=Vector3(-6.5,land.at(-6.5,26),26)
	side=1.
	b(0,.06,0,3.11,.25,5.32,"898780",3)
	b(-1.23,1.38,0,.23,2.76,4.71,"729196",3,Vector3.ZERO,true)
	for s in [-1,1]:
		b(-.38,1.38,2.26*s,1.85,2.76,.18,"77959a",3,Vector3.ZERO,true)
	b(0,2.86,0,3.25,.211,5.187,"89857c",3)
	b(-.636,.683,0,.51,.159,3.793,"705844",1,Vector3.ZERO,true)
	for s in [-1,1]: b(-.625,.4,s*1.52,.343,.584,.162,"423a30")
	b(1.58,2.982,0,.162,.542,3.994,"344f59")
	letter(p+Vector3(1.67,2.982,0),"БЕРЁЗОВКА",PI/2,.008)
	b(1.17,1.605,-3.01,.066,3.27,.066,"717575")
	b(1.17,2.84,-3.01,.61,.8,.059,"324b76")
	b(1.17,2.89,-3.05,.491,.553,.027,"e6e1d3")
	b(1.17,2.885,-3.075,.355,.215,.025,"253340")

func pond() -> void:
	for j in 59:
		var theta:=rng.randf()*TAU
		var clump:=Vector3(56.+21.76*cos(theta),0.,-72.+13.92*sin(theta))
		if absf(clump.x-56.)<2.:continue
		for k in 21:
			var base:=clump+Vector3(rng.randf_range(-1.,1.),-.33,rng.randf_range(-.78,.78))
			var tip:=base+Vector3(.158,rng.randf_range(.85,1.91),.082)
			rod(base,tip,.014,"8e804e")
			if k%3==0:rod(tip-Vector3.UP*.176,tip,.031,"5f452d")
	for i in 29:
		box(Vector3(56,.24,-64+i*.262),Vector3(2.27,.108,.246),"76634f",1,Vector3(0,rng.randf_range(-.013,.013),0))
	for i in 4:
		for dx in [-1,1]:
			rod(Vector3(56+dx,-1.7,-64+i*2),Vector3(56+dx,.549,-64+i*2),.118,"49392c",7)
	collider(Vector3(56,.13,-60.4),Vector3(2.28,.302,7.615))

func smoke(pos: Vector3) -> void:
	var particles:=GPUParticles3D.new()
	var pm:=ParticleProcessMaterial.new()
	pm.direction=Vector3(.49,1,.119)
	pm.initial_velocity_min=.69
	pm.initial_velocity_max=.95
	pm.gravity=Vector3(.193,-.014,.042)
	pm.spread=12
	pm.scale_min=.51
	pm.scale_max=1.08
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.11,.5,1.])
	ramp.colors=PackedColorArray([Color(1,1,1,.17),Color.WHITE,Color(1,1,1,.42),Color.TRANSPARENT])
	var tex:=GradientTexture1D.new()
	tex.gradient=ramp
	pm.color_ramp=tex
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.71,1.73)
	quad.material=smoke_mat
	particles.draw_pass_1=quad
	particles.process_material=pm
	particles.position=pos
	particles.amount=39
	particles.lifetime=6.
	particles.preprocess=5.
	particles.visibility_aabb=AABB(Vector3(-2,-2,-2),Vector3(13,11,7))
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
