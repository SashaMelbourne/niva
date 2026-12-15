extends "res://scripts/kit.gd"

var sim
var sun: DirectionalLight3D
var rain_cloud:=GPUParticles3D.new()
var snow_cloud:=GPUParticles3D.new()
var parts: Dictionary={}
var boundaries: Dictionary={}
var trailer:=Node3D.new()
var scarf:=BoneAttachment3D.new()
var clock_update:=0.
var breath:=AudioStreamPlayer.new()
var moon:=Color("8ca5d8")
var warm:=Color("ffcb97")

func finish_group(id: String,parent: Node3D=self) -> void:
	var node:=Node3D.new()
	parent.add_child(node)
	var first:=get_child_count()
	flush()
	for part in get_children().slice(first):part.reparent(node,false)
	parts[id]=node

func build(owner_life) -> void:
	sim=owner_life
	setup()
	material.set_shader_parameter("focus",Vector3(-200,0,200))
	for child in sim.game.get_children():
		if child is DirectionalLight3D:sun=child
	var p: Vector3=sim.location(12)+Vector3.FORWARD*.79
	box(p,Vector3(1.15,.16,.96),"827c71",6,Vector3.ZERO,true)
	rod(p,p+Vector3.UP*1.16,.098,"34798b")
	for y in [.18,.87,1.14]:rod(p+Vector3.UP*y,p+Vector3.UP*(y+.057),.135,"284d54")
	rod(p+Vector3.UP*1.06,p+Vector3(0,1.06,.39),.057,"477e8b")
	rod(p+Vector3(0,1.06,.39),p+Vector3(0,.92,.39),.055,"75644a")
	rod(p+Vector3(-.14,1.24,0),p+Vector3(.51,1.01,0),.029,"464d48")
	rod(p+Vector3(.42,1.04,0),p+Vector3(.66,.944,0),.046,"a95730")
	rod(p+Vector3(-.26,.1,.3),p+Vector3(-.26,.39,.3),.15,"777e79")
	rod(p+Vector3(-.26,.389,.3),p+Vector3(-.26,.401,.3),.135,"253537")
	collider(p+Vector3.UP*.48,Vector3(.33,1.2,.27))
	sign_at(p,"ВОДА",1.77)
	p=sim.location(15)+Vector3.FORWARD*1.1
	for level in 4:
		for i in 5-level:
			var a:=p+Vector3((i-2+level*.5)*.331,.14+level*.293,0)
			rod(a-Vector3.BACK*1.5,a+Vector3.BACK*.3,.16,"5f4734",7)
			rod(a+Vector3.BACK*.3,a+Vector3.BACK*.32,.14,"cd9962")
	collider(p+Vector3(0,.51,-.6),Vector3(1.7,1.25,1.9))
	sign_at(p,"ПИЛОРАМА",1.6)
	p=sim.location(14)+Vector3.FORWARD*1.19
	for i in 3:crate(p+Vector3((i-1)*.68,.04,0))
	collider(p+Vector3.UP*.2,Vector3(1.92,.56,.58))
	sign_at(p,"ПРИЁМКА",1.27)
	p=sim.location(18)+Vector3.FORWARD*1.24
	for i in 3:
		var hive: Vector3=p+Vector3(i*.93-.93,0,0)
		for j in 3:
			box(hive+Vector3.UP*(.155+.29*j),Vector3(.66,.283,.62),["d2a452","658170","cf9349"][i],14)
		box(hive+Vector3.UP*.914,Vector3(.76,.11,.744),"625e51",3)
		box(hive+Vector3(0,.27,.325),Vector3(.312,.044,.032),"382e1a")
	collider(p+Vector3.UP*.38,Vector3(2.51,1.14,.692))
	sign_at(p,"ПАСЕКА",1.56)
	p=sim.location(17)+Vector3.FORWARD*1.04
	sign_at(p,"МАСТЕРСКАЯ",1.47)
	flush()
	for key in ["garage","bath"]:
		var o:=p+Vector3(1.69 if key=="garage" else -1.69,0,-1.35)
		var timber: String="405951" if key=="garage" else "92613a"
		box(o+Vector3.UP*1.04,Vector3(3.34,2.18,2.73),timber,16)
		for j in [-1,1]:
			box(o+Vector3(.86*j,2.39,0),Vector3(1.84,.116,3.06),"534743",3,Vector3(0,0,-.35*j))
			box(o+Vector3(.54*j,.97,1.39),Vector3(1.055,1.98,.081),"534236",16)
			for y in [.24,1.69]:box(o+Vector3(.78*j,y,1.437),Vector3(.54,.083,.05),"2c312d")
		if key=="bath":rod(o+Vector3(.9,2,0),o+Vector3(.9,3.34,0),.14,"3a3b36")
		finish_group(key)
		collider(o+Vector3.UP*.94,Vector3(3.35,2.3,2.72))
		boundaries[key]=body.get_child(-1)
	var g: Vector3=sim.garden.beds[1].position
	for z in [-2.84,-1.13,1.13,2.84]:
		for side in [-1.,1.]:
			var foot:=g+Vector3(1.51*side,0,z)
			rod(foot,foot+Vector3.UP*1.56,.036,"639688")
			rod(foot+Vector3.UP*1.56,g+Vector3(0,2.39,z),.039,"99b3ae")
	for v in [Vector3(-1.51,1.56,0),Vector3(0,2.39,0),Vector3(1.51,1.56,0)]:
		rod(g+v+Vector3.FORWARD*2.84,g+v+Vector3.BACK*2.84,.045,"83a999")
	finish_group("greenhouse")
	var film:=StandardMaterial3D.new()
	film.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	film.cull_mode=BaseMaterial3D.CULL_DISABLED
	film.albedo_color=Color("accdc740")
	for side in [-1.,1.]:
		var surface:=MeshInstance3D.new()
		var pane:=BoxMesh.new()
		pane.size=Vector3(1.71,.016,5.74)
		pane.material=film
		surface.mesh=pane
		surface.position=g+Vector3(.76*side,1.979,0)
		surface.rotation.z=-.49*side
		parts.greenhouse.add_child(surface)
	var tank:=g+Vector3(-2.16,0,3.05)
	rod(tank,tank+Vector3.UP*1.47,.5,"426977")
	for y in [.15,.78,1.39]:rod(tank+Vector3.UP*y,tank+Vector3.UP*(y+.04),.523,"353939")
	finish_group("tank")
	var pen:=Vector3(-14.65,sim.yard.trough.y,10.76)
	box(pen+Vector3.UP*1.45,Vector3(2.59,.094,1.66),"83472e",5,Vector3(.17,0,0))
	for dx in [-1.,1.]:rod(pen+Vector3.RIGHT*dx,pen+Vector3(dx,1.47,0),.064,"735638")
	finish_group("pen")
	for i in 11:
		box(Vector3(1.2,.018+i*.0006,.18),Vector3(2.18-i*.118,.008,2.78-i*.118),["812f26","f2bc7e","582a23","756452"][i%4])
	finish_group("rug",sim.d.home)
	box(Vector3(.81,.784,4.63),Vector3(.61,.39,.25),"673619",16)
	box(Vector3(.75,.78,4.77),Vector3(.41,.21,.03),"cc995b")
	for y in [.71,.84]:rod(Vector3(1.01,y,4.76),Vector3(1.01,y,4.81),.046,"2f2922")
	finish_group("radio",sim.d.home)
	rod(Vector3(1.48,.89,-2.62),Vector3(1.48,1.58,-2.62),.031,"958064")
	rod(Vector3(1.48,1.58,-2.62),Vector3(1.48,1.58,-2.31),.031,"958064")
	rod(Vector3(1.48,1.58,-2.31),Vector3(1.48,1.45,-2.31),.03,"958064")
	finish_group("pump",sim.d.home)
	box(Vector3(-3.287,.85,1.964),Vector3(1.41,.2,1.699),"78493b",14)
	finish_group("mat",sim.d.home)
	vehicle()
	if sim.game.headless:
		for unused in [rain_cloud,snow_cloud,scarf,breath]:unused.free()
		return
	make_weather(rain_cloud,false)
	make_weather(snow_cloud,true)
	var bones: Skeleton3D=sim.d.rig.bones
	bones.add_child(scarf)
	scarf.bone_name="neck"
	var wool:=TorusMesh.new()
	wool.inner_radius=.097
	wool.outer_radius=.169
	var yarn:=StandardMaterial3D.new()
	yarn.albedo_color=Color("823929")
	wool.material=yarn
	var neck:=MeshInstance3D.new()
	neck.mesh=wool
	scarf.add_child(neck)
	# Filtered, irregular exhalation for low stamina.
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=16000
	var pcm:=PackedByteArray()
	pcm.resize(64000)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1804
	var last:=0.
	for i in 32000:
		var t:=i/16000.
		last=last*.8+rng.randf_range(-.2,.2)
		var envelope:=exp(-32.*(t-.43)**2)+.55*exp(-20.*(t-1.25)**2)
		pcm.encode_s16(i*2,roundi(last*envelope*7900.))
	stream.data=pcm
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=32000
	breath.stream=stream
	add_child(breath)

func sign_at(p: Vector3,label: String,y: float) -> void:
	var base:=p+Vector3(.72,0,-.23)
	rod(base,base+Vector3.UP*y,.038,"6c523f",7)
	box(base+Vector3.UP*y,Vector3(1.51,.371,.076),"285446")
	var letters:=Label3D.new()
	letters.text=label
	letters.position=base+Vector3(0,y,.048)
	letters.font_size=42
	letters.pixel_size=.0047
	letters.modulate=Color("f8dfaf")
	letters.outline_size=0
	add_child(letters)

func crate(p: Vector3) -> void:
	box(p+Vector3.UP*.21,Vector3(.62,.42,.49),"be8644",16)
	for side in [-1.,1.]:
		box(p+Vector3(.24*side,.211,0),Vector3(.048,.443,.512),"68472f")
		box(p+Vector3(0,.253,.251*side),Vector3(.212,.108,.015),"f6d69d")

func vehicle() -> void:
	for x in [-.58,.58]:
		for y in [1.01,1.16]:box(Vector3(x,y,.23),Vector3(.031,.035,1.73),"343a39")
		for z in [-.54,.23,1.]:box(Vector3(x,1.03,z),Vector3(.04,.275,.04),"43423b")
	for i in 7:box(Vector3(0,1.02,-.56+i*.26),Vector3(1.24,.037,.044),"494b44")
	finish_group("rack",sim.car)
	for i in 2:crate(Vector3(0,1.055,i*.59-.1))
	finish_group("roof_load",sim.car)
	crate(Vector3(0,.01,1.18))
	finish_group("boot",sim.car)
	add_child(trailer)
	box(Vector3(0,.58,0),Vector3(1.44,.14,1.86),"454949")
	for i in [-1.,1.]:
		rod(Vector3(.52*i,.55,-.84),Vector3(0,.46,-2.16),.048,"333331")
		box(Vector3(.71*i,.83,0),Vector3(.07,.46,1.86),"486863",16)
		box(Vector3(0,.83,.9*i),Vector3(1.39,.46,.068),"47635e",16)
		rod(Vector3(.63*i,.37,.11),Vector3(.912*i,.37,.11),.363,"262421")
		rod(Vector3(.895*i,.37,.11),Vector3(.92*i,.37,.11),.19,"aea89b")
		box(Vector3(.58*i,.772,.942),Vector3(.184,.088,.028),"b63228")
	finish_group("cart",trailer)
	for i in 8:
		var a:=Vector3((i%4-1.5)*.322,.817+floori(i/4.)*.296,0)
		rod(a-Vector3.BACK*.83,a+Vector3.BACK*.83,.139,"815136",7)
	finish_group("timber",trailer)
	for x in [-.338,.338]:
		for z in [-.312,.312]:crate(Vector3(x,.66,z))
	finish_group("cart_load",trailer)

func make_weather(node: GPUParticles3D,snow: bool) -> void:
	add_child(node)
	node.emitting=false
	node.amount=1550 if snow else 2700
	node.lifetime=5.1 if snow else .86
	node.visibility_aabb=AABB(Vector3(-20,-17,-20),Vector3(40,22,40))
	var mat:=ParticleProcessMaterial.new()
	mat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents=Vector3(14,1.,14)
	mat.direction=Vector3(-.13,-1.,.04)
	mat.spread=14. if snow else 2.
	mat.gravity=Vector3(.1,-.18 if snow else -6.,0)
	mat.initial_velocity_min=1.94 if snow else 16.
	mat.initial_velocity_max=2.86 if snow else 19.
	mat.scale_min=.51
	mat.scale_max=1.19
	node.process_material=mat
	var flake:=QuadMesh.new()
	flake.size=Vector2(.046,.044) if snow else Vector2(.009,.21)
	var tint:=StandardMaterial3D.new()
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color=Color("dce6f8b8" if snow else "b2c3da34")
	tint.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	flake.material=tint
	if snow:
		var bead:=SphereMesh.new()
		bead.radius=.024
		bead.height=.048
		bead.radial_segments=5
		bead.rings=2
		bead.material=tint
		tint.billboard_mode=BaseMaterial3D.BILLBOARD_DISABLED
		node.draw_pass_1=bead
	else:node.draw_pass_1=flake

func sync() -> void:
	for key in parts:parts[key].visible=sim.built(key)
	for key in boundaries:boundaries[key].set_deferred("disabled",not sim.built(key))
	trailer.visible=sim.s.attached
	parts.cart.visible=true
	parts.timber.visible=sim.s.timber
	parts.cart_load.visible=sim.s.cargo>0.
	parts.boot.visible=sim.s.cargo>0.
	parts.roof_load.visible=sim.s.cargo>0. and sim.built("rack")
	trailer.position=sim.car.to_global(Vector3(0,0,4.))
	var snow:=1. if sim.season()==1 else (.11 if sim.frost() else 0.)
	sim.d.land.ground.set_shader_parameter("snow_cover",snow)
	sim.d.land.ground.set_shader_parameter("rainfall",float(sim.rain()))
	sim.yard.grass.set_shader_parameter("snow_cover",snow)
	sim.yard.grass.set_shader_parameter("summer",float(sim.season()>=2))
	clock_update=0.
	snow_path()
	update_weather(0.)

func snow_path() -> void:
	if sim.season()==1:
		sim.yard.cut(500.)
		sim.yard.pile.visible=false
	sim.d.land.ground.set_shader_parameter("shovel_x",10.35 if sim.done("snow") else -500.)

func update_weather(dt: float) -> void:
	if trailer.visible:
		var hook: Vector3=sim.car.to_global(Vector3(0,-.15,1.91))
		var axis: Vector3=(trailer.position-hook).slide(Vector3.UP).normalized()
		var base: Vector3=sim.car.basis.z.slide(Vector3.UP).normalized()
		var yaw:=clampf(base.signed_angle_to(axis,Vector3.UP),-1.15,1.15)
		axis=base.rotated(Vector3.UP,yaw)
		var p: Vector3=hook+axis*2.16
		p.y=sim.d.land.at(p.x,p.z)
		trailer.position=p
		trailer.rotation.y=atan2(axis.x,axis.z)
	if sim.game.headless:return
	var inside: bool=sim.d.indoors()
	for node in [rain_cloud,snow_cloud]:node.position=sim.game.focal+Vector3.UP*9.
	clock_update-=dt
	if clock_update>0.:return
	clock_update=.25
	var rain: bool=sim.rain()
	var snow: bool=sim.sky()[0]=="Снег"
	rain_cloud.emitting=rain and not inside
	snow_cloud.emitting=snow and not inside
	rain_cloud.visible=not inside and rain
	snow_cloud.visible=not inside and snow
	scarf.visible=sim.frost() and not (sim.d.home.inside and sim.fire)
	var tired: bool=sim.s.strength<=25 and sim.d.on_foot()
	if tired and not breath.playing:breath.play()
	if not tired and breath.playing:breath.stop()
	var hour: float=sim.s.minute/60.
	var day:=smoothstep(5.5,9.,hour)*(1.-smoothstep(16.3,20.7,hour))
	var wet: bool=rain or snow
	var fog: bool=sim.sky()[0]=="Туман"
	var env: Environment=sim.game.env
	var dome: PanoramaSkyMaterial=env.sky.sky_material
	dome.energy_multiplier=.22+day*(.34 if wet else .53)
	env.ambient_light_energy=.39+.18*day
	env.fog_density=.009 if fog else (.0041 if wet else .0021)
	env.fog_light_color=Color("788da3").lerp(Color("acc1c5"),day)
	sun.light_energy=.17+day*(.29 if wet else .93)
	sun.light_color=moon.lerp(warm.lerp(Color("fffbef"),day),smoothstep(.0,.56,day))
	sun.rotation_degrees.x=-11.-day*23.
	sim.d.land.ground.set_shader_parameter("to_sun",sun.basis.z.normalized())
