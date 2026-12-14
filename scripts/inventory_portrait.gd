# A private camera keeps the actual skinned driver visible in the cabin too.
extends SubViewport

const Inventory=preload("res://scripts/inventory.gd")
const ORIGIN:=Vector2(480,0)
const SIZE:=Vector2(480,900)
var rig:=preload("res://scripts/driver_pose.gd").new()
var luggage:=preload("res://scripts/luggage.gd").new()
var camera:=Camera3D.new()
var glance:=Vector2.ZERO

func setup(contents: Inventory) -> void:
	size=Vector2i(SIZE*1.5)
	transparent_bg=true
	own_world_3d=true
	msaa_3d=Viewport.MSAA_4X
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	rig.setup_model(self,true)
	luggage.attach(rig.bones,contents)
	rig.player.play("idle")
	rig.player.speed_scale=.83
	rig.player.advance(.46)
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c0cee6")
	env.ambient_light_energy=.54
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.07
	env.ssao_enabled=true
	env.ssao_radius=.096
	env.ssao_intensity=2.15
	env.ssao_detail=.8
	camera.environment=env
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.19
	add_child(camera)
	camera.position=Vector3(1.02,1.08,4.)
	camera.look_at(Vector3(0,.893,0))
	camera.current=true
	_light(Vector3(-2.6,3.2,3.),"ffe7d2",1.66,true)
	_light(Vector3(2.4,2.,-3.),"ffce91",2.85,false)
	_light(Vector3(3.,.5,2.),"a6c5e0",.46,false)

func _light(from: Vector3,tint: String,power: float,shadows: bool) -> void:
	var sun:=DirectionalLight3D.new()
	sun.light_color=Color(tint)
	sun.light_energy=power
	sun.shadow_enabled=shadows
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=6.
	sun.shadow_normal_bias=.58
	sun.light_angular_distance=2.
	add_child(sun)
	sun.look_at(-from)

func advance(dt: float,selected:=Vector2i(-1,-1)) -> void:
	rig.player.advance(dt)
	# Follow the chosen compartment with the head, keeping the idle motion.
	var target:=Vector2.ZERO
	if selected.x==Inventory.POCKETS:
		target=Vector2(.16 if selected.y%2 else -.16,.21 if selected.y>=2 else .14)
	elif selected.x>=0:
		target=Vector2(.21 if selected.x==Inventory.BACKPACK else -.21,.065)
	glance=glance.lerp(target,1.-exp(-dt*8.))
	var head: int=rig.indices.head
	var rot:=rig.bones.get_bone_pose_rotation(head)
	rig.bones.set_bone_pose_rotation(head,rot*Quaternion(Vector3.RIGHT,glance.y-.045)*Quaternion(Vector3.UP,glance.x-.025))

func draw(canvas: Control) -> void:
	canvas.draw_texture_rect(get_texture(),Rect2(ORIGIN,SIZE),false)

func _project(bone: String,offset: Vector3) -> Vector2:
	var pose:=rig.bones.get_bone_global_pose(rig.indices[bone])
	return ORIGIN+camera.unproject_position(rig.bones.to_global(pose*offset))*SIZE/Vector2(size)

func pocket(index: int) -> Vector2:
	var side:=1. if index%2 else -1.
	if index<2:return _project("spine",Vector3(.104*side,.045,.15))
	if index==3 and luggage.bag.visible:return _project("hips",Vector3(.078,-.195,.085))
	return _project("hips",Vector3(.132*side,-.094,.09))

func strap(place: int) -> Vector2:
	if place==Inventory.BACKPACK:return _project("chest",Vector3(.128,.126,.155))
	return _project("chest",Vector3(-.071,.129,.177))
