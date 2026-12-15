extends CharacterBody3D

enum { DRIVING, LEAVING, WALKING, APPROACHING, BOARDING }
const DURATION:=2.04
var rig:=preload("res://scripts/driver_pose.gd").new()
var pet:=preload("res://scripts/petting.gd").new()
var inventory:=preload("res://scripts/inventory.gd").new()
var luggage:=preload("res://scripts/luggage.gd").new()
var state:=DRIVING
var action:=false
var progress:=0.
var door_ground:=0.
var approach_time:=0.
var car
var land
var home
var shop
var shopping:=false
signal trade_requested(mode: int)
var garden
var life
var capsule:=CapsuleShape3D.new()
var probe:=PhysicsShapeQueryParameters3D.new()
signal hint(message: String)
signal sound(event: String)

func setup(vehicle,terrain) -> void:
	car=vehicle
	land=terrain
	collision_layer=0
	collision_mask=1 # The on-foot capsule stays behind while the driver is seated.
	floor_snap_length=.29
	floor_max_angle=deg_to_rad(48.)
	capsule.radius=.256
	capsule.height=1.69
	var shape:=CollisionShape3D.new()
	shape.position.y=.86
	shape.shape=capsule
	add_child(shape)
	probe.collision_mask=1
	probe.shape=capsule
	rig.setup(car)
	rig.pose(0.,0.,0.)
	luggage.attach(rig.bones,inventory)
	luggage.visible=false

func on_foot() -> bool:
	return state==WALKING or state==APPROACHING

func focus() -> Vector3:
	if on_foot():
		var origin:=get_global_transform_interpolated().origin
		var point:=origin+Vector3.UP*.86
		if pet.target:
			var center:=origin.lerp(pet.target.mesh.position,.53)+Vector3.UP*.54
			return point.lerp(center,smoothstep(0.,.9,pet.bend))
		return point
	var frame: Transform3D=car.get_global_transform_interpolated()
	return frame*Vector3.ZERO.lerp(Vector3(rig.STAND.x,.24,rig.STAND.z),smoothstep(.2,.87,progress))

func near_door() -> bool:
	var local: Vector3=car.to_local(position)
	return local.x< -1. and local.z>-.85 and Vector2(local.x+.79,local.z-.21).length()<1.74 and absf(local.y+.63)<.7

func indoors() -> bool:
	return home.inside or shop.inside

func at_car() -> bool:
	return state==DRIVING or (state==WALKING and not indoors() and near_door())

func _landing() -> Vector3:
	var p: Vector3=car.to_global(rig.STAND-Vector3.UP*car.LIFT)
	p.y=land.at(p.x,p.z)+.012
	return p

func _clearance() -> bool:
	var ground:=_landing()
	door_ground=car.to_local(ground).y+car.LIFT
	if absf(door_ground)>.32 or car.global_basis.y.y<.89:return false
	if _water(ground):return false
	var space:=get_world_3d().direct_space_state
	probe.transform=Transform3D(Basis.IDENTITY,ground+Vector3.UP*1.)
	if not space.intersect_shape(probe,1).is_empty():return false
	var door_shape:=BoxShape3D.new()
	door_shape.size=Vector3(.17,.95,1.04)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.collision_mask=1
	query.shape=door_shape
	for i in range(1,8):
		var swing:=Basis(Vector3.UP,-1.285*i/7.)
		query.transform=car.global_transform*Transform3D(swing,car.HINGE-Vector3.UP*car.LIFT+swing*Vector3(0.,.07,.515))
		if not space.intersect_shape(query,1).is_empty():return false
	return true

func _water(point: Vector3) -> bool:
	return point.y< -.12 and ((Vector2(point.x,point.z)-Vector2(56.,-72.))/Vector2(24.,16.)).length_squared()<1.

func _interact() -> void:
	if state==DRIVING:
		if car.linear_velocity.length()>.24 or absf(car.drive)>.065 or car.reset_requested:
			hint.emit("Сначала останови Ниву")
			return
		if not _clearance():
			hint.emit("Дверь не открыть. Переставь Ниву")
			return
		car.hold_for_driver(true)
		rig.approach_yaw=PI*1.5
		state=LEAVING
		sound.emit("open")
	elif state==WALKING:
		if life and life.interact():return
		if shop.near:
			shop.cross_door(self)
			return
		if shop.inside:
			if shop.counter>=0:trade_requested.emit(shop.counter)
			else:hint.emit("Подойди к прилавку или к выходу")
			return
		if garden.nearby:
			garden.start(self)
			return
		if home.near:
			home.cross_door(self)
			return
		if home.inside:
			hint.emit("Выход через сени, у половика")
			return
		if pet.target or pet.nearby:
			pet.interact(self)
			return
		if not near_door():
			hint.emit("Подойди к Ниве, крыльцу дома № 7, грядке или питомцу")
			return
		if not _clearance():
			hint.emit("Проход к двери перекрыт")
			return
		approach_time=0.
		state=APPROACHING

func _physics_process(dt: float) -> void:
	if life and life.busy():
		action=false
		life.advance(dt)
		return
	if shopping:
		action=false
		velocity=Vector3.ZERO
		if on_foot():rig.walk(self,dt)
		return
	if garden.target:
		action=false
		garden.advance(self,dt)
		return
	if state==WALKING and not pet.target:
		home.scan(self)
		garden.scan(self)
		shop.scan(self)
		if life:life.scan()
		if indoors() or home.near or shop.near or garden.nearby or (life and life.nearby>=0):pet.nearby=null
		else:pet.scan(self)
	if action:
		action=false
		_interact()
	if pet.target:
		pet.advance(self,dt)
		return
	if on_foot():
		_walk(dt)
		return
	if state==DRIVING:
		rig.pose(0.,0.,dt)
		return
	progress=move_toward(progress,1. if state==LEAVING else 0.,dt/DURATION)
	var open:=smoothstep(.05,.296,progress)*(1.-smoothstep(.77,.98,progress))
	car.door.rotation.y=-1.285*open
	rig.pose(progress,door_ground,dt)
	if progress>=1.:
		state=WALKING
		collision_mask=1|4
		luggage.visible=true
		velocity=Vector3.ZERO
		position=_landing()
		rotation.y=car.rotation.y-PI*.5
		reset_physics_interpolation()
		rig.walk(self,dt)
		sound.emit("close")
	elif progress<=0.:
		state=DRIVING
		collision_mask=1
		car.hold_for_driver(false)
		sound.emit("close")

func _walk(dt: float) -> void:
	var direction:=Vector3.ZERO
	if state==APPROACHING:
		var delta:=(_landing()-position).slide(Vector3.UP)
		approach_time+=dt
		if delta.length()<.05:
			state=BOARDING
			luggage.visible=false
			rig.approach_yaw=rotation.y-car.rotation.y
			velocity=Vector3.ZERO
			sound.emit("open")
			rig.pose(1.,door_ground,dt)
			return
		if approach_time>1.91:
			state=WALKING
			hint.emit("Подойди ближе к ручке двери")
		direction=delta.normalized()
	else:
		var stick:=Input.get_vector("left","right","forward","back")
		direction=Vector3(stick.x,0.,stick.y).rotated(Vector3.UP,PI/4.)
	var pace:=1.53
	if life and life.survival and state==WALKING and not indoors():
		pace=life.walk_speed()
	_move(direction,pace,dt)

func _move(direction: Vector3,speed: float,dt: float) -> void:
	if direction.length_squared()>.001:
		rotation.y=rotate_toward(rotation.y,atan2(direction.x,direction.z),dt*8.)
	var want:=direction*speed
	var next:=position+want*dt
	next.y=land.at(next.x,next.z)
	if absf(next.x)>198. or absf(next.z)>198. or _water(next):want=Vector3.ZERO
	velocity.x=move_toward(velocity.x,want.x,dt*11.)
	velocity.z=move_toward(velocity.z,want.z,dt*11.)
	# Slide around a pet rather than passing through it on the last step.
	if not indoors() and not pet.target:
		for a in pet.animals.pets:
			var away:=Vector2(position.x,position.z)-Vector2(a.pos)
			var radius: float=.31+a.radius*.45
			var motion:=Vector2(velocity.x,velocity.z)
			if (away+motion*dt).length()<radius and away.dot(motion)<0.:
				motion=motion.slide(away.normalized())
				velocity.x=motion.x
				velocity.z=motion.y
	velocity.y=-.7 if is_on_floor() else velocity.y-16.*dt
	move_and_slide()
	var footfall:=rig.walk(self,dt)
	if footfall and is_on_floor() and velocity.slide(Vector3.UP).length()>.5:
		sound.emit("splash" if not indoors() and rig.print_step(land) else "step")
