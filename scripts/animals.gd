extends Node3D

enum { COW, GOAT, DOG, CAT, GOOSE }
const SCENES := [
	preload("res://assets/models/Cow.glb"),preload("res://assets/models/Goat.glb"),
	preload("res://assets/models/Dog.glb"),preload("res://assets/models/Cat.glb"),
	preload("res://assets/models/Goose.glb"),preload("res://assets/models/Jersey.glb"),
	preload("res://assets/models/Kid.glb"),preload("res://assets/models/Boer.glb"),
	preload("res://assets/models/Gander.glb")]
const BREEDS := [[COW,5,5,COW],[GOAT,6,7],[DOG],[CAT],[GOOSE,8,GOOSE,GOOSE]]
const HEIGHT := [1.67,1.11,.813,.414,.85,1.74,1.11,1.11,.85]
const SPEED := [.54,.55,.91,.39,.61]
const STRIDE := [1.18,.72,.686,.35,.385]
const RADIUS := [1.01,.555,.443,.201,.374]
const FEET := [Vector3(.177,.52,-.54),Vector3(.102,.25,-.25),
	Vector3(.102,.243,-.242),Vector3(.04,.137,-.133),Vector3(.086,.0,.0)]
const FUR := preload("res://shaders/animals.gdshader")

class Animal:
	var mesh: MeshInstance3D
	var shadow: MeshInstance3D
	var kind: int
	var pasture: Rect2
	var swimming:=false
	var route:=PackedVector2Array()
	var waypoint:=0
	var reroute:=0.
	var outings:=0
	var blocked:=0.
	var recent_pos:=Vector2.INF
	var stalled:=0.
	var pos: Vector2
	var goal: Vector2
	var yaw:=0.
	var velocity:=0.
	var size:=1.
	var phase:=0.
	var turning:=0.
	var radius:=0.
	var pace:=0.
	var clock:=0.
	var idle:=0.
	var grazing:=0.
	var watch:=0.
	var alert:=0.
	var running:=false
	var leader: Animal
	var visiting:=false
	var face_yaw:=0.
	var affection:=0.

var herd: Array[Animal]=[]
var pets: Array[Animal]=[]
var purr: AudioStreamPlayer3D
var meshes: Array[Mesh]=[]
var rng:=RandomNumberGenerator.new()
var voice_rng:=RandomNumberGenerator.new()
var paths:=preload("res://scripts/animal_routes.gd").new()
var land
var car
var driver
var shadow_mesh:=PlaneMesh.new()
var listener: AudioListener3D
var voices: Array[AudioStreamPlayer3D]=[]
var call_delay: Array[float]=[5.2,12.5,1.35,8.2,.0]
var quiet:=0.
var pond_birds:=PackedVector4Array()
var near_pond:=false
var stopped:=.75

func setup(terrain,vehicle,village,person) -> void:
	driver=person
	paths.build(village)
	land=terrain
	car=vehicle
	rng.seed=451720
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().is_empty():rng.randomize()
	voice_rng.seed=64182
	for scene in SCENES:
		var model: Node=scene.instantiate()
		var geometry:=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		meshes.append(geometry.mesh)
		model.free()
	shadow_mesh.size=Vector2.ONE
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://shaders/animal_shadow.gdshader")
	shadow_mesh.material=shade

	# The gate, porch and roadside in front of the player's house.
	pets.append(add(DOG,-5.43,2.73,1.82,paths.AREA,1.,0))
	pets.append(add(CAT,-5.58,1.21,.05,paths.AREA,1.04,0))
	# Give the player time to get out and walk around the car to the gate.
	pets[0].idle=18.
	pets[1].idle=26.
	geese([
		Vector2(-1.29,7.36),Vector2(-2.01,7.03),Vector2(-2.24,7.92),
		Vector2(-2.98,7.51),Vector2(-3.29,8.42)],false)
	var east:=Rect2(4.44,-3.15,5.75,6.83)
	add(GOAT,5.94,.98,-.37,east,1.,0)
	add(GOAT,7.19,1.72,.35,east,.72,1)
	add(GOAT,7.63,-.17,1.87,east,1.04,2)

	# Pastures between the fences, away from the pole and the bus stop.
	var field:=Rect2(4.84,10.15,6.34,8.33)
	add(COW,5.6,12.7,.17,field,1.,0)
	add(COW,8.27,12.14,-1.34,field,1.04,1)
	add(COW,7.12,15.77,1.89,field,.95,2)
	add(COW,9.78,15.46,2.33,field,.73,3)
	var west:=Rect2(-11.6,13.43,6.71,7.)
	add(GOAT,-6.27,15.37,.35,west,.99,0)
	add(GOAT,-7.42,16.76,1.8,west,1.,2)
	add(GOAT,-5.46,17.4,-1.7,west,.7,1)

	# Neighbours farther along the loop.
	var north:=Rect2(-9.83,-40.54,5.36,6.1)
	add(COW,-7.84,-38.99,.74,north,.97,2)
	add(COW,-5.95,-36.92,-.88,north,1.03,0)
	var shop:=Rect2(96.8,-73.2,5.15,7.06)
	add(GOAT,99.62,-70.,1.4,shop,.98,0)
	add(GOAT,100.95,-68.5,-1.73,shop,.82,1)
	geese([
		Vector2(58.41,-62.47),Vector2(59.04,-63.23),Vector2(59.5,-62.23),
		Vector2(60.61,-61.94),Vector2(60.17,-63.62),Vector2(61.32,-62.91)],true)
	pond_birds.resize(11)
	if DisplayServer.get_name()!="headless":_voices()
	print("VILLAGE ANIMALS ",herd.size())

func _voices() -> void:
	# The orthographic camera is high above the road. Listen from the
	# car, with stereo aligned to the screen's horizontal axis.
	listener=AudioListener3D.new()
	add_child(listener)
	listener.rotation.y=PI/4.
	listener.make_current()
	for kind in 5:
		var speaker:=AudioStreamPlayer3D.new()
		var filename: String=["cow","goat","dog","cat","goose"][kind]
		speaker.stream=load("res://assets/sounds/"+filename+".wav")
		speaker.volume_db=[-19.,-23.,-21.,-23.,-22.][kind]
		speaker.max_db=speaker.volume_db
		speaker.unit_size=[8.,6.,5.,4.,5.][kind]
		speaker.max_distance=[32.,20.,21.,11.,22.][kind]
		add_child(speaker)
		voices.append(speaker)
	purr=AudioStreamPlayer3D.new()
	var loop:=load("res://assets/sounds/purr.wav") as AudioStreamWAV
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	purr.stream=loop
	purr.unit_size=1.5
	purr.max_distance=5.
	add_child(purr)

func _call(a: Animal, distance: float) -> void:
	if not listener:return
	if a.kind==CAT and quiet!=INF:
		if a.affection>.001:
			purr.position=a.mesh.position+Vector3.UP*.3
			purr.volume_db=linear_to_db(.23*a.affection)
			if not purr.playing:purr.play()
		elif purr.playing:purr.stop()
	if a.visiting or quiet>0. or call_delay[a.kind]>0.:return
	var speaker:=voices[a.kind]
	if distance>speaker.max_distance*.78:return
	if a.kind==GOOSE and not a.running and not a.swimming and distance>3.75:return
	if a.kind==DOG and distance>7.5:return
	speaker.position=a.mesh.position+Vector3.UP*(.5*a.size)
	speaker.pitch_scale=voice_rng.randf_range(.89,1.07)
	speaker.play()
	quiet=1.53 if a.running else 3.1
	call_delay[a.kind]=voice_rng.randf_range(17.,37.)
	a.alert=maxf(a.alert,.96)

func silence() -> void:
	quiet=INF
	if purr:purr.stop()
	for speaker in voices:speaker.stop()

func _exit_tree() -> void:
	silence()

func geese(positions: Array, floating: bool) -> void:
	var first: Animal
	for i in positions.size():
		var p: Vector2=positions[i]
		var bird:=add(GOOSE,p.x,p.y,rng.randf_range(.47,1.66),paths.AREA,
			rng.randf_range(.86,1.065),i%4,floating)
		bird.leader=first
		if floating:bird.idle*=.37
		if not first:first=bird

func add(kind: int,x: float,z: float,yaw: float,bounds: Rect2,size: float,coat: int,floating:=false) -> Animal:
	var animal:=Animal.new()
	animal.kind=kind
	animal.swimming=floating
	animal.size=size
	animal.radius=RADIUS[kind]*size
	animal.pos=Vector2(x,z)
	animal.goal=animal.pos
	animal.yaw=yaw
	animal.pasture=bounds
	animal.idle=rng.randf_range(.83,4.45)
	animal.phase=rng.randf_range(.0,TAU)
	animal.clock=rng.randf_range(.0,16.)
	animal.grazing=1. if kind<=GOAT and herd.size()%3==0 else .03
	animal.mesh=MeshInstance3D.new()
	animal.mesh.name=["Cow","Goat","Dog","Cat","Goose"][kind]+str(herd.size())
	var breed: int=BREEDS[kind][coat]
	animal.mesh.mesh=meshes[breed]
	animal.mesh.scale=Vector3.ONE*size
	animal.mesh.extra_cull_margin=.75
	var fur:=ShaderMaterial.new()
	fur.shader=FUR
	fur.set_shader_parameter("species",kind)
	var original:=meshes[breed].surface_get_material(0) as StandardMaterial3D
	fur.set_shader_parameter("hide_tex",original.albedo_texture)
	fur.set_shader_parameter("coat_normal",original.normal_texture)
	fur.set_shader_parameter("height",HEIGHT[breed])
	fur.set_shader_parameter("stride",STRIDE[kind])
	var tint:=Vector3(1.,.979,.927)*(.96+.12*sin(animal.clock))
	if kind==COW and coat==2:tint*=Vector3(.62,.42,.33)
	if kind==DOG or kind==CAT:tint*=1.24
	fur.set_shader_parameter("tint",tint)
	fur.set_shader_parameter("seed",animal.clock)
	animal.mesh.material_override=fur
	add_child(animal.mesh)
	animal.shadow=MeshInstance3D.new()
	animal.shadow.mesh=shadow_mesh
	animal.shadow.visible=not floating
	animal.shadow.layers=2
	animal.shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var breadth: float=[1.36,.74,.57,.316,.54][kind]
	animal.shadow.scale=Vector3(breadth,1.,breadth*1.94)*size
	var feet: Vector3=FEET[kind]
	animal.shadow.set_instance_shader_parameter("stance",Vector2(feet.x/breadth,feet.y/(breadth*1.94)))
	add_child(animal.shadow)
	herd.append(animal)
	_display(animal)
	return animal

func _choose(a: Animal) -> void:
	var rect:=a.pasture
	var target:=rect.position+Vector2(rng.randf(),rng.randf())*rect.size
	a.goal=target.clamp(rect.position+Vector2.ONE*.03,rect.end-Vector2.ONE*.03)
	a.idle=0.

func _plan_walk(a: Animal) -> void:
	var bird:=a.kind==GOOSE
	var far:=paths.destination(a.pos,bird,rng)
	if a.outings==0:
		# Start near home, then roam between yards and both village streets.
		if a.kind==DOG:far=Vector2(-3.,12.)
		elif a.kind==CAT:far=Vector2(-2.8,-6.)
		elif a.swimming:far=Vector2(64.,-64.)
		else:far=Vector2(-3.,17.)
	elif rng.randf()<.58:
		far=a.pos+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(3.,11.)
	if a.leader:
		far=a.leader.pos
		if a.pos.distance_to(far)<1.9:
			a.idle=rng.randf_range(.41,1.28)
			return
	for attempt in 8:
		var offset:=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.65,1.56)
		var target:=far+offset if a.leader or attempt>0 else far
		if a.pos.distance_squared_to(target)<.98:continue
		a.route=paths.route(a.pos,target,bird)
		if a.route.size()<2:continue
		a.waypoint=1
		a.reroute=rng.randf_range(1.13,2.01) if a.leader else 15.
		a.idle=0.
		a.outings+=1
		return
	a.idle=.64
	a.outings+=1

func _route_goal(a: Animal, dt: float) -> void:
	# Two animals can sidestep indefinitely opposite a narrow gate without
	# ever reaching zero speed. Replan if the leader is circling in place.
	if not a.leader and not a.route.is_empty() and a.idle<=0.:
		if a.pos.distance_to(a.recent_pos)>.78:
			a.recent_pos=a.pos
			a.stalled=0.
		else:
			a.stalled+=dt
			if a.stalled>9.:
				a.route.clear()
				a.stalled=0.
	a.reroute-=dt
	if a.leader and a.pos.distance_to(a.leader.pos)>2.6:a.idle=0.
	if a.idle>0.:return
	if a.route.is_empty() or (a.leader and a.reroute<0.):_plan_walk(a)
	if a.idle>0. or a.route.is_empty():return
	if a.pos.distance_to(a.route[-1])<.31:
		a.route.clear()
		a.idle=rng.randf_range(.52,1.52) if a.leader else rng.randf_range(1.86,5.47)
		return
	var last:=a.route.size()-1
	if a.pos.distance_to(a.route[a.waypoint])<.29:
		a.waypoint=mini(a.waypoint+1,last)
	# Look forward along clear stretches, taking tight turns one cell at a time.
	if a.pos.distance_to(a.route[a.waypoint])<.98 and a.blocked<=0.:
		for i in range(mini(last,a.waypoint+3),a.waypoint,-1):
			if paths.straight(a.pos,a.route[i],a.kind==GOOSE):
				a.waypoint=i
				break
	a.goal=a.route[a.waypoint]

func _can_move(a: Animal,p: Vector2) -> bool:
	if a.kind>GOAT and Rect2(-16.55,9.78,5.67,5.39).has_point(p):return false
	return a.kind<=GOAT or paths.clear(p,a.kind==GOOSE)

func _process(delta: float) -> void:
	var dt:=minf(.065,delta)
	var vehicle:=Vector2(car.position.x,car.position.z)
	var eye: Vector3=driver.position if driver.on_foot() else car.position
	var observer:=Vector2(eye.x,eye.z)
	var velocity:=Vector2(car.linear_velocity.x,car.linear_velocity.z)
	stopped=stopped+dt if velocity.length_squared()<.04 else 0.
	paths.park(vehicle if stopped>.65 else Vector2.INF,car.rotation.y)
	if listener:
		listener.position=eye
		quiet-=dt
		for k in call_delay.size():call_delay[k]-=dt
	var floating:=0
	for a in herd:
		var active:=a.pos.distance_squared_to(observer)<52.*52.
		if a.mesh.visible!=active:
			a.mesh.visible=active
			a.shadow.visible=active and not a.swimming
		# Pets and both flocks keep travelling off camera.
		if not active and a.kind<=GOAT:continue
		_step(a,vehicle,velocity,dt)
	_space_groups()
	for a in herd:
		if a.kind==GOOSE:
			var surface: float=land.at(a.pos.x,a.pos.y)
			# Some distant fields are lower than the water level at the pond.
			var afloat:=paths.by_pond(a.pos) and surface< -.075-.207*a.size
			if afloat!=a.swimming:
				a.swimming=afloat
				a.shadow.visible=a.mesh.visible and not afloat
		if not a.mesh.visible:continue
		_display(a)
		_call(a,observer.distance_to(a.pos))
		if a.swimming:
			pond_birds[floating]=Vector4(a.pos.x,a.pos.y,sin(a.yaw)*a.velocity,cos(a.yaw)*a.velocity)
			floating+=1
	if floating>0 or near_pond:
		near_pond=floating>0
		land.water.set_shader_parameter("bird_count",floating)
		land.water.set_shader_parameter("birds",pond_birds)

# Steering keeps the herd loose. Resolve the residual when birds converge
# on the same shoreline point, accounting for the fenced side of each yard.
func _space_groups() -> void:
	for iteration in 4:
		var touching:=false
		for i in herd.size():
			var a:=herd[i]
			if not a.mesh.visible and a.kind<=GOAT:continue
			for j in range(i):
				var b:=herd[j]
				if b.pasture!=a.pasture:continue
				var offset:=a.pos-b.pos
				var gap:=a.radius+b.radius
				if offset.length_squared()>=gap*gap:continue
				touching=true
				var push:=offset.normalized()*(gap-offset.length()) if offset.length_squared()>.00001 else Vector2.RIGHT*gap
				var lower:=a.pasture.position
				var upper:=a.pasture.end-Vector2.ONE*.001
				var share:=0. if a.visiting else (1. if b.visiting else .5)
				var first:=(a.pos+push*share).clamp(lower,upper)-a.pos
				var second:=(b.pos+first-push).clamp(lower,upper)-b.pos
				var new_a:=(a.pos+push+second).clamp(lower,upper)
				if not a.visiting and _can_move(a,new_a):a.pos=new_a
				if not b.visiting and _can_move(b,b.pos+second):b.pos+=second
		if not touching:break

func _step(a: Animal, vehicle: Vector2, velocity: Vector2, dt: float) -> void:
	var kind:=a.kind
	var away:=a.pos-vehicle
	var distance:=away.length()
	var approach:=clampf(away.dot(velocity)/maxf(velocity.length_squared(),.01),0.,1.65)
	var from_path:=away-velocity*approach
	var free:=kind>=DOG
	var close:=distance<2.8+a.radius
	if paths.parked.is_finite():
		var local:=away.rotated(car.rotation.y).abs()
		close=(local.x<1.04+a.radius and local.y<2.07+a.radius) or (distance<3.6 and free and not _can_move(a,a.pos))
	var danger: bool=not a.swimming and (close or
		(velocity.length()>1.1 and from_path.length()<2.12+a.radius))
	a.running=danger
	a.clock+=dt
	a.idle-=dt
	a.alert=maxf(a.alert-dt,0.)
	if kind==CAT or kind==DOG:
		# Return to roaming if the player drives off instead of visiting.
		if a.outings==0 and distance>8.:a.idle=minf(a.idle,1.)
		if driver.on_foot() and driver.pet.nearby==a and not a.visiting and not danger:
			a.idle=maxf(a.idle,.35)
	if a.visiting and not danger:
		var old:=a.yaw
		a.yaw=rotate_toward(old,a.face_yaw,dt*3.48)
		var turn:=angle_difference(old,a.yaw)*a.radius
		a.velocity=0.
		a.phase=fposmod(a.phase+TAU*absf(turn)/STRIDE[kind],TAU)
		a.pace=move_toward(a.pace,.77 if absf(turn)>.0001 else 0.,dt*6.4)
		a.turning=move_toward(a.turning,signf(turn),dt*8.)
		a.grazing=move_toward(a.grazing,0.,dt*2.)
		var eye:=Vector2(driver.position.x,driver.position.z)-a.pos
		var look:=clampf(angle_difference(a.yaw,atan2(eye.x,eye.y)),-.62,.62)
		a.watch=lerpf(a.watch,look,1.-exp(-dt*5.))
		return
	if danger:
		var dir:=from_path.normalized()
		if dir.length_squared()<.01:dir=Vector2(-1.,0.)
		var border:=a.pasture
		var goal:=(a.pos+dir*3.48).clamp(border.position,border.end)
		# When hemmed in at a fence, choose the clearer end of the field.
		if goal.distance_to(a.pos)<.38:
			var option:=Vector2(-dir.y,dir.x)
			var left:=(a.pos+option*3.).clamp(border.position,border.end)
			var right:=(a.pos-option*3.).clamp(border.position,border.end)
			goal=left if left.distance_squared_to(vehicle)>right.distance_squared_to(vehicle) else right
		if free:
			a.route.clear()
			if not paths.straight(a.pos,goal,kind==GOOSE):
				for turn in [PI*.25,-PI*.25,PI*.5,-PI*.5,0.]:
					var evade:=a.pos+dir.rotated(turn)*1.46
					if paths.straight(a.pos,evade,kind==GOOSE):
						goal=evade
						break
		a.goal=goal
		a.idle=0.
		a.alert=2.1
	elif free:
		_route_goal(a,dt)
	elif a.idle<0. and (a.idle> -dt or a.pos.distance_to(a.goal)<.12 or a.idle< -9.):
		_choose(a)
	if distance<5.6 and velocity.length()>1.:a.alert=1.84
	var delta:=a.goal-a.pos
	var desired:=delta.normalized()
	var separation:=Vector2.ZERO
	var straggler:=0.
	for b in herd:
		if b==a or b.pasture!=a.pasture:continue
		var diff:=a.pos-b.pos
		if b.leader==a:straggler=maxf(straggler,diff.length())
		var gap:=a.radius+b.radius
		var strength:=.35 if b.leader==a else 1.
		separation+=diff.normalized()*strength*(1.-smoothstep(.78*gap,1.48*gap,diff.length()))
	var direction:=desired+separation*1.52
	var walking:=a.idle<=0. and delta.length()>.12
	var target_speed: float=SPEED[kind]*a.size*(.64 if a.swimming else 1.)
	if kind==GOOSE and not danger:
		target_speed*=1.-.84*smoothstep(2.6,4.4,straggler)
	if a.leader:
		target_speed*=1.+.45*smoothstep(1.75,4.2,a.pos.distance_to(a.leader.pos))
	if a.alert>1. and not a.swimming:target_speed*=3.2 if kind!=COW else 2.2
	var old_yaw:=a.yaw
	if walking:
		var target_yaw:=atan2(direction.x,direction.y)
		a.yaw=rotate_toward(a.yaw,target_yaw,dt*(4.67 if danger else (1.04 if kind==COW else (1.23 if a.swimming else 2.14))))
		target_speed*=smoothstep(.05,.71,cos(target_yaw-a.yaw))*smoothstep(.04,.44,delta.length())
	else:
		target_speed=0.
	a.velocity=move_toward(a.velocity,target_speed,dt*(5.8 if danger else 1.94))
	var next:=a.pos+Vector2(sin(a.yaw),cos(a.yaw))*a.velocity*dt
	if free and not _can_move(a,next) and _can_move(a,a.pos):
		# Keep the destination while turning in a gateway. Allow motion along
		# the free axis instead of repeatedly selecting a new walk at a wall.
		var along_x:=Vector2(next.x,a.pos.y)
		var along_z:=Vector2(a.pos.x,next.y)
		if _can_move(a,along_x) and absf(along_x.x-a.pos.x)>.0001:next=along_x
		elif _can_move(a,along_z) and absf(along_z.y-a.pos.y)>.0001:next=along_z
		else:next=a.pos
		if not danger and not a.route.is_empty() and a.blocked<.01:
			a.route=paths.route(a.pos,a.route[-1],kind==GOOSE)
			a.waypoint=0
		a.velocity=0.
	if not free and walking and (next.distance_to(a.goal)<.13 or not a.pasture.has_point(next) or a.idle< -9.) and not danger:
		a.goal=next.clamp(a.pasture.position,a.pasture.end)
		a.idle=rng.randf_range(.5,2.42) if a.swimming else rng.randf_range(1.67,5.05)
	var distance_moved:=a.pos.distance_to(next)
	a.pos=next.clamp(a.pasture.position,a.pasture.end-Vector2.ONE*.001)
	if free and walking and not danger and distance_moved<.1*dt:
		a.blocked+=dt
		if a.blocked>2.72:
			a.route.clear()
			a.idle=.62
			a.blocked=0.
	else:a.blocked=maxf(0.,a.blocked-dt)
	var turn_step:=angle_difference(old_yaw,a.yaw)*a.radius*.42
	var travel:=distance_moved+absf(turn_step)
	a.turning=lerpf(a.turning,turn_step/maxf(travel,.00001),1.-exp(-dt*12.))
	var speed_fraction: float=travel/(maxf(dt,.00001)*SPEED[kind]*a.size)
	a.pace=move_toward(a.pace,smoothstep(.0,.68,speed_fraction),dt*6.)
	var stride: float=STRIDE[kind]*a.size*maxf(a.pace,.31)
	a.phase=fposmod(a.phase+TAU*travel/stride,TAU)
	var peek:=.24*sin(a.clock*1.39)
	if distance<6.6:peek=clampf(angle_difference(a.yaw,atan2(-away.x,-away.y)),-.68,.68)
	a.watch=lerpf(a.watch,peek,1.-exp(-dt*3.))
	var graze:=0.
	if a.alert<=0. and a.idle>.35:
		if kind<=GOAT:
			var chewing:=sin(a.clock*1.17+float(kind)*.81)
			graze=(.94+.037*sin(a.clock*5.))*(1.-smoothstep(.42,.79,chewing))
		elif kind==GOOSE:graze=.18 if a.swimming else .97*maxf(.0,sin(a.clock*3.54))
		elif sin(a.clock*.78)>.24 and distance>5.4:graze=.72
	a.grazing=move_toward(a.grazing,graze,dt*(3.3 if kind==GOOSE or danger else 1.02))

func _display(a: Animal) -> void:
	var p:=a.pos
	var y: float=land.at(p.x,p.y)
	var feet:=Vector4.ZERO
	if a.swimming:
		y=-.075-.207*a.size+.011*sin(2.4*a.clock)
	else:
		var dims: Vector3=FEET[a.kind]*a.size
		var heights:=Vector4.ZERO
		for i in 4:
			var pos:=p+Vector2(dims.x*(-1 if i%2==0 else 1),dims.y if i<2 else dims.z).rotated(-a.yaw)
			heights[i]=land.at(pos.x,pos.y)
		y=(heights.x+heights.y+heights.z+heights.w)*.25
		feet=(heights-Vector4.ONE*y)/a.size
		a.shadow.position=Vector3(p.x,y+.028,p.y)
		a.shadow.set_instance_shader_parameter("motion",a.pace)
		var slope_x: float=(land.at(p.x+.3,p.y)-land.at(p.x-.3,p.y))/.6
		var slope_z: float=(land.at(p.x,p.y+.3)-land.at(p.x,p.y-.3))/.6
		var up:=Vector3(-slope_x,1.,-slope_z).normalized()
		var length:=a.shadow.scale
		a.shadow.basis=(Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,a.yaw)).scaled_local(length)
	a.mesh.position=Vector3(p.x,y,p.y)
	a.mesh.rotation.y=a.yaw
	a.mesh.set_instance_shader_parameter("pose",Vector4(a.phase,0. if a.swimming else a.pace,a.grazing,a.watch))
	a.mesh.set_instance_shader_parameter("footing",feet)
	a.mesh.set_instance_shader_parameter("turning",a.turning)
	if a.kind==CAT or a.kind==DOG:a.mesh.set_instance_shader_parameter("affection",a.affection)
