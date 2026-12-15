extends RigidBody3D

# Body origin is 63 cm above the road. Forces are applied at the tyre contacts.
const RADIUS := .315
const REST := .50
const GRAVITY_LOAD := 3020.
const LIFT := .63
const SLOTS := [Vector3(-.653,.09,-1.1),Vector3(.653,.09,-1.1),Vector3(-.653,.09,1.1),Vector3(.653,.09,1.1)]
const SPAWN := Vector3(-1.1,0,2.9)
var land
var wheels: Array[Node3D]=[]
var spin: Array[float]= [0.,0.,0.,0.]
var angle := [0.,0.,0.,0.]
var bog: Array[float]= [0.,0.,0.,0.]
var lengths := [.4,.4,.4,.4]
var coating: Array[float]=[0.,0.,0.,0.]
var rim_coating: Array[float]=[0.,0.,0.,0.]
var moisture: Array[float]=[0.,0.,0.,0.]
var panels: Array[float]=[0.,0.,0.,0.]
var wheel_meshes: Array[MeshInstance3D]=[]
var fresh_mud:=0.
var wake:=PackedVector4Array()
var wake_index:=0
var wake_delay: Array[float]=[0.,0.,0.,0.]
var wake_left:=0.
var grass_contact:=0.
var drive := 0.
var steering := 0.
var low := false
var parking := false
var mud := 0.
var wet := 0.
var slip := 0.
var bump := 0.
var rpm := 850.
var speed := 0.
var reset_requested := false
var safe := Transform3D.IDENTITY
var last_good := Transform3D.IDENTITY
var roof: Node3D
var door:=Node3D.new()
var steering_wheel:=Node3D.new()
const HINGE:=Vector3(-.788,.85,-.544)
const COLUMN:=Vector3(-.351,1.011,-.064)
const WHEEL_AXIS:=Vector3(0.,.6,.8)
var parked:=false
var auto_drive := false
var command := Vector2.ZERO
var motor_on := true
var lights: Array[Light3D]=[]
var splashes: Array[GPUParticles3D]=[]
var enamel := ShaderMaterial.new()
var glass := ShaderMaterial.new()
var headlamp:=ShaderMaterial.new()
var lamps_on:=true
var damage:=preload("res://scripts/damage.gd").new()
# Worn plugs lose torque under load. Worn tyres limit the friction circle.
var ignition:=1.
var tread:=1.
var tyre_health: Array=[]
var weather_grip:=1.
var hauling:=false

func update_lights() -> void:
	for i in lights.size():lights[i].visible=lamps_on and damage.broken[i]<.5
	headlamp.set_shader_parameter("switched_on",lamps_on)

func setup(terrain) -> void:
	land=terrain
	wake.resize(16)
	mass=1230
	linear_damp=.04
	angular_damp=.52
	continuous_cd=true
	max_contacts_reported=16
	can_sleep=false
	collision_layer=4
	collision_mask=1
	center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass=Vector3(0,-.105,-.023)
	physics_material_override=PhysicsMaterial.new()
	physics_material_override.friction=.35
	_box(Vector3(1.565,.66,3.62),Vector3(0,.067,.088))
	_box(Vector3(1.364,.603,2.06),Vector3(0,.673,.615))
	headlamp.shader=preload("res://shaders/headlamp.gdshader")
	enamel.shader=preload("res://shaders/enamel.gdshader")
	glass.shader=preload("res://shaders/glass.gdshader")
	damage.setup(self)
	_model(preload("res://assets/models/Niva.glb"),-LIFT)
	roof=_model(preload("res://assets/models/Roof.glb"),-LIFT)
	_pivot(door,HINGE,preload("res://assets/models/Door.glb"))
	_pivot(steering_wheel,COLUMN,preload("res://assets/models/Steering.glb"))
	for i in 4:
		var wheel := _model(preload("res://assets/models/Wheel.glb"),-.315)
		wheel.position=SLOTS[i]-Vector3.UP*.405
		wheels.append(wheel)
		var mesh:=wheel.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		wheel_meshes.append(mesh)
		for k in mesh.mesh.get_surface_count():
			var base:=mesh.mesh.surface_get_material(k) as StandardMaterial3D
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/tyre.gdshader")
			mat.set_shader_parameter("underlying",base.albedo_color)
			mat.set_shader_parameter("metal",base.metallic)
			mat.set_shader_parameter("original_roughness",base.roughness)
			mesh.set_surface_override_material(k,mat)
		_spray(i)
	for x in [-.556,.556]:
		var light := SpotLight3D.new()
		light.position=Vector3(x,.049,-1.641)
		light.rotation.x=-.163
		light.light_color=Color("ffdda1")
		light.light_energy=13.7
		light.spot_attenuation=1.54
		light.spot_range=12.
		light.spot_angle=26.
		light.shadow_enabled=true
		add_child(light)
		lights.append(light)
	var start:=SPAWN
	start.y=land.at(start.x,start.z)+LIFT+.05
	safe=Transform3D(Basis(Vector3.UP,-2.91),start)
	last_good=safe
	transform=safe

func _pivot(joint: Node3D,centre: Vector3,scene: PackedScene) -> void:
	add_child(joint)
	joint.position=centre-Vector3.UP*LIFT
	var piece:=_model(scene,-LIFT)
	piece.reparent(joint,false)
	piece.position= -centre

func hold_for_driver(hold: bool) -> void:
	parked=hold
	motor_on=not hold
	freeze=hold
	linear_velocity=Vector3.ZERO
	angular_velocity=Vector3.ZERO
	drive=0.
	speed=0.
	spin.fill(0.)
	parking=hold
	for i in 4:
		land.traces.lift(i)
		splashes[i].emitting=false

func _box(size: Vector3,p: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size=size
	var col := CollisionShape3D.new()
	col.shape=shape
	col.position=p
	add_child(col)

func _model(scene: PackedScene, offset: float) -> Node3D:
	var model := scene.instantiate() as Node3D
	add_child(model)
	model.position.y=offset
	for m in model.find_children("*","MeshInstance3D",true,false):
		m.layers=4
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in m.mesh.get_surface_count():
			var mat: Material=m.mesh.surface_get_material(i)
			if not mat: continue
			if mat.resource_name.begins_with("Эмаль") or mat.resource_name.begins_with("Крыша"):
				m.set_surface_override_material(i,enamel)
			elif mat.resource_name.begins_with("Стекло"):
				m.set_surface_override_material(i,glass)
			elif mat.resource_name.begins_with("Фара"):
				m.set_surface_override_material(i,headlamp)
			elif mat.resource_name in ["Дерматин","Пыльный велюр","Пыльная панель","Тряпка"]:
				var fabric:=ShaderMaterial.new()
				fabric.shader=preload("res://shaders/fabric.gdshader")
				fabric.set_shader_parameter("textile",mat.albedo_color)
				m.set_surface_override_material(i,fabric)
			elif offset== -LIFT and mat is StandardMaterial3D:
				m.set_surface_override_material(i,damage.trim(mat))
	return model

func _spray(i: int) -> void:
	var emitter := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction=Vector3(0,.48,1.)
	pm.spread=31.
	pm.initial_velocity_min=1.1
	pm.initial_velocity_max=4.2
	pm.scale_min=.17
	pm.scale_max=1.42
	pm.gravity=Vector3(0,-8,0)
	pm.gravity=Vector3(0,-9.81,0)
	pm.spread=31.
	pm.angular_velocity_min=-370.
	pm.angular_velocity_max=370.
	var clod:=SphereMesh.new()
	clod.radial_segments=5
	clod.rings=2
	clod.radius=.022
	clod.height=.063
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("504234")
	clod.material=mat
	emitter.draw_pass_1=clod
	emitter.process_material=pm
	emitter.amount=86
	emitter.lifetime=.62
	emitter.local_coords=false
	emitter.visibility_aabb=AABB(Vector3(-5,-1,-5),Vector3(10,4,10))
	emitter.position=SLOTS[i]+Vector3(0,-.659,.17)
	emitter.emitting=false
	add_child(emitter)
	splashes.append(emitter)

func _process(_dt: float) -> void:
	for i in wheel_meshes.size():
		wheel_meshes[i].set_instance_shader_parameter("soil_state",Vector3(coating[i],moisture[i],rim_coating[i]))
	enamel.set_shader_parameter("wheel_dirt",Vector4(panels[0],panels[1],panels[2],panels[3]))
	enamel.set_shader_parameter("fresh_mud",fresh_mud)
	land.ground.set_shader_parameter("rippling",wake_left>0.)
	if wake_left>0.:land.ground.set_shader_parameter("wake",wake)

func _soil_contact(i: int, hit: Vector3, fwd: Vector3, soil: Vector3, along: float,
		delta_v: float, lateral: float, load_n: float, dt: float) -> bool:
	var grass:=1.-soil.x
	var spin_rate:=absf(spin[i])*RADIUS
	var disturbance:=smoothstep(.48,3.8,absf(delta_v)+.56*absf(lateral))
	var clay:=clampf(soil.y+.22*soil.z+grass*(.092+.21*disturbance),0.,1.)
	var motion:=minf(13.,maxf(spin_rate,absf(along)))
	var wetness:=maxf(soil.z,.82*soil.y+.27*grass)
	var pressure:=clampf(load_n/GRAVITY_LOAD,0.,1.4)
	if soil.z>.32 and motion>.25 and wake_delay[i]<=0.:
		wake[wake_index]=Vector4(hit.x,hit.z,0.,soil.z*minf(1.,.22+.16*motion))
		wake_index=(wake_index+1)%wake.size()
		wake_delay[i]=clampf(.42/motion,.11,.21)
		wake_left=.7
	# Pick up clay as the tyre rotates. Clean gravel gradually releases it.
	var pickup:=motion*dt*pressure
	var transfer:=.05+.47*clay if coating[i]<clay else .024+.014*soil.x
	coating[i]=lerpf(coating[i],clay,1.-exp(-pickup*transfer))
	# The outer tread sheds mud over distance. Dried clay in recesses
	# on the rim survives much longer and washes off in cleaner water.
	rim_coating[i]=maxf(coating[i]*.89,rim_coating[i]-pickup*(.0012+.019*soil.z*(1.-clay)))
	moisture[i]=maxf(moisture[i],wetness*smoothstep(.03,1.4,motion))
	var spray:=smoothstep(.8,5.6,spin_rate)*clay*pressure
	panels[i]=minf(1.,panels[i]+dt*spray*(.26+.54*disturbance)*(.21+.79*smoothstep(.03,.44,clay)))
	fresh_mud=maxf(fresh_mud,wetness*smoothstep(.02,.31,spray))
	land.traces.contact(i,Vector2(hit.x,hit.z),Vector2(fwd.x,fwd.z),soil,coating[i],
		disturbance,pressure,dt)
	var intensity:=clampf(spray*(.66+.85*disturbance)+soil.z*.41*smoothstep(1.,6.,motion),0.,1.)
	if intensity<.065:return false
	var emitter:=splashes[i]
	var pm:=emitter.process_material as ParticleProcessMaterial
	var axis:=fwd*signf(spin[i])
	var outward:=global_basis.x*signf(SLOTS[i].x)
	emitter.global_position=hit+Vector3.UP*.075-axis*.14+outward*.061
	emitter.amount_ratio=intensity
	pm.direction=global_basis.inverse()*(-axis+outward*.44+Vector3.UP*(.62+disturbance*.38)).normalized()
	pm.initial_velocity_min=.68+intensity
	pm.initial_velocity_max=1.5+minf(spin_rate*.36,4.7)
	return true

func _physics_process(dt: float) -> void:
	if wake_left>0.:
		wake_left-=dt
		for k in wake.size():wake[k].z+=dt
	if parked:return
	var stick := command if auto_drive else Vector2(Input.get_axis("right","left"),Input.get_axis("back","forward"))
	if not motor_on: stick=Vector2.ZERO
	parking=Input.is_action_pressed("brake") or not motor_on
	var throttle_rate:=.83 if low else 1.63
	drive=move_toward(drive,stick.y,dt*(throttle_rate if absf(stick.y)>absf(drive) else 4.7))
	steering=move_toward(steering,stick.x*.577/(1.+.006*speed*speed),dt*(1.22 if stick.x else 2.8))
	steering_wheel.basis=Basis(WHEEL_AXIS,steering*1.52)
	var space := get_world_3d().direct_space_state
	var base := global_basis.orthonormalized()
	speed=linear_velocity.dot(-base.z)
	var reverse_brake := drive*speed<-.21
	var worst := 0.
	var wettest := 0.
	var spinning := 0.
	var kick := 0.
	var grounded := 0
	var wheel_speed := 0.
	grass_contact=0.
	fresh_mud=maxf(0.,fresh_mud-dt*.017)
	for i in 4:
		wake_delay[i]-=dt
		moisture[i]=maxf(0.,moisture[i]-dt*.052)
		var mount: Vector3=global_position+base*SLOTS[i]
		var query:=PhysicsRayQueryParameters3D.create(mount,mount-base.y*(REST+RADIUS+.086),1)
		var hit := space.intersect_ray(query)
		var turn := (steering if i<2 else 0.)+damage.alignment[i]
		var dist := REST+.06
		var lock := (parking and i>=2) or reverse_brake
		var torque := drive*(665. if low else 458.)*clampf(1.-absf(spin[i])/(24. if low else 64.),.04,1.)
		torque*=lerpf(.52,1.,ignition)*(.82 if hauling else 1.)
		var spray := false
		if not hit.is_empty() and hit.normal.dot(base.y)>.25:
			grounded+=1
			var point: Vector3=hit.position
			var n: Vector3=hit.normal
			var track: Color=land.traces.at(Vector2(point.x,point.z))
			var sink: float=track.b*land.traces.MAX_DEPTH
			dist=clampf(mount.distance_to(point)-RADIUS+sink,.16,REST+.06)
			var arm := point-global_position
			var vel := linear_velocity+angular_velocity.cross(arm-base*center_of_mass)
			var vertical := vel.dot(n)
			kick=maxf(kick,absf(dist-lengths[i]))
			var load_n := clampf((REST-dist)*32300.-vertical*3420.,0.,15100.)
			var fwd := (-base.z).rotated(base.y,turn).slide(n).normalized()
			var side := fwd.cross(n)
			var along := vel.dot(fwd)
			var lateral := vel.dot(side)
			var soil: Vector3=land.surface(point.x,point.z)
			var grass:=1.-soil.x
			grass_contact+=grass*.25
			var dirt:=clampf(soil.y+.23*track.b+.1*track.g,.0,1.)
			worst=maxf(worst,dirt)
			wettest=maxf(wettest,soil.z)
			var delta_v: float=spin[i]*RADIUS-along
			var churn:=smoothstep(.64,3.1,absf(delta_v))*smoothstep(.34,.9,dirt)
			# Deep lugs clear clay most effectively in low range under a measured throttle.
			var clearing:=0.
			if low and not tyre_health.is_empty():
				clearing=smoothstep(.52,.9,tyre_health[i])*(1.-smoothstep(.59,.96,absf(drive)))*weather_grip
				churn*=1.-.78*clearing
			var mat_slip:=grass*smoothstep(.59,3.55,absf(delta_v))
			bog[i]=clampf(bog[i]+dt*(churn*.83-.077-absf(along)*.12-(1.-dirt)*1.47),0.,1.)
			var friction:=lerpf(.438,.87,soil.x)*(1.-.69*dirt-.14*soil.z)*(1.-.54*bog[i])
			friction*=1.-.31*mat_slip-.11*coating[i]-.16*grass*track.a
			if low:friction*=1.+.22*(1.-churn)*dirt
			friction+=.14*dirt*clearing
			friction*=lerpf(.58,1.,tread if tyre_health.is_empty() else float(tyre_health[i]))*weather_grip
			var max_force := load_n*maxf(.08,friction)
			# A progressive slip curve. A spinning tyre loses bite on wet clay.
			var bite := 1.-churn*.46
			var traction := Vector2(delta_v*1200.,-lateral*2350.).limit_length(max_force*bite)
			if lock:
				traction.x=clampf(-along*2010.,-max_force,max_force)
			var resistance: float=load_n*(.017+.049*grass+dirt*.109+.31*bog[i]+.095*track.b)
			var drag := resistance*clampf(along*4.,-1.,1.)
			if absf(drive)<.01 and absf(along)<.8:
				drag+=clampf(along*2240.,-395.,395.)
			apply_force(n*load_n+fwd*(traction.x-drag)+side*traction.y,arm)
			torque-=traction.x*RADIUS
			spinning=maxf(spinning,absf(delta_v))
			if load_n>150.:
				spray=_soil_contact(i,point,fwd,soil,along,delta_v,lateral,load_n,dt)
			else:
				land.traces.lift(i)
		else:
			land.traces.lift(i)
		spin[i]=clampf(spin[i]+torque*dt/1.82,-70.,70.)
		if lock:
			spin[i]=move_toward(spin[i],0.,dt*970.)
		elif absf(drive)<.02:
			spin[i]=move_toward(spin[i],0.,dt*12.)
		wheel_speed+=absf(spin[i])*.25
		angle[i]=fmod(angle[i]-spin[i]*dt,TAU)
		lengths[i]=dist
		wheels[i].position=SLOTS[i]-Vector3.UP*dist
		wheels[i].basis=Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,angle[i])
		splashes[i].emitting=spray
	mud=worst
	wet=wettest
	slip=spinning
	bump=kick
	rpm=lerpf(rpm,clampf(820.+wheel_speed*(149. if low else 72.)+absf(drive)*630.,820,5150),dt*6.)
	apply_central_force(-linear_velocity*linear_velocity.length()*1.8)
	var p:=global_position
	if grounded==4 and worst<.16 and base.y.y>.97 and land.surface(p.x,p.z).x>.83 and p.distance_to(last_good.origin)>6.:
		safe=last_good
		last_good=Transform3D(Basis(Vector3.UP,rotation.y),p+Vector3.UP*.19)
	var in_pond:=Vector2((p.x-56.)/25.,(p.z+72.)/17.).length()<1.1 and p.y<-.31
	if maxf(absf(p.x),absf(p.z))>198. or p.y< -4. or in_pond:reset_requested=true

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not reset_requested:
		damage.contacts(state)
		return
	last_good=safe
	state.transform=safe
	state.linear_velocity=Vector3.ZERO
	state.angular_velocity=Vector3.ZERO
	spin.fill(0.)
	bog.fill(0.)
	for i in 4:land.traces.lift(i)
	drive=0.
	steering=0.
	reset_requested=false
	reset_physics_interpolation()
