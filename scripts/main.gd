extends Node3D
const Land = preload("res://scripts/land.gd")
const Village = preload("res://scripts/village.gd")
const Car = preload("res://scripts/car.gd")
const ANGLE := deg_to_rad(34.)
var pitch:=ANGLE
var land := Land.new()
var village := Village.new()
var car := Car.new()
var driver:=preload("res://scripts/driver.gd").new()
var animals:=preload("res://scripts/animals.gd").new()
var photo_center:=Vector3.INF
var cam := Camera3D.new()
var lake_cam := Camera3D.new()
var mirror := SubViewport.new()
var zoom := 16.
var prev_zoom := 16.
var inspecting := false
var focal := Vector3.ZERO
var elapsed := 0.
var tick := 0
var env := Environment.new()
var args := OS.get_cmdline_user_args()
var single := ""
var testing := false
var preview := false
var muted_for_exit := false
var captures := false
var perf: Array[float]=[]
var travel := 0.
var peak := 0.
var reset_target:=Vector3.ZERO
var overlay
const Trade=preload("res://scripts/trade.gd")
var trade_menu:=preload("res://scripts/trade_menu.gd").new()
var inventory_menu:=preload("res://scripts/inventory_menu.gd").new()
var audio
const Homestead=preload("res://scripts/homestead.gd")
var life: Homestead
var survival:=false
var vehicle_probe: ReflectionProbe
var driver_fill:=OmniLight3D.new()
var paint_view: SubViewport
var paint_cam: Camera3D
var sun_source: Vector3
const SKY_RAY := Vector3(-.586218,.559193,-.586218)
const RADIANCE_SPAN := 10.0
var probe_points := [Vector2(-1,0),Vector2(-1,-55),Vector2(1,36),Vector2(6,84),Vector2(53,-62),Vector2(106,-66),Vector2(100,33)]
var headless := DisplayServer.get_name()=="headless"

func _ready() -> void:
	testing=args.has("--test")
	preview=args.has("--preview")
	if preview:args.append("--drive")
	for opt in args:
		if opt.begins_with("--view="):single=opt.trim_prefix("--view=")
	captures=single!=""
	var classic:=headless or testing or preview or captures or args.has("--drive") or args.has("--guest-garden") or args.has("--walk") or args.has("--clean") or args.has("--bench")
	survival=get_tree().get_meta("survival",args.has("--survival") or not classic)
	life=preload("res://scripts/survival.gd").new() if survival else Homestead.new()
	_inputs()
	_light()
	_camera()
	add_child(land)
	land.setup(mirror.get_texture())
	add_child(village)
	village.build(land)
	add_child(car)
	car.setup(land)
	add_child(driver)
	driver.setup(car,land)
	driver.shop=village.shop
	driver.home=village.home
	driver.garden=village.garden
	village.garden.setup(driver)
	add_child(animals)
	animals.setup(land,car,village,driver)
	driver.pet.animals=animals
	car.roof.visible=true
	car.auto_drive=testing or args.has("--drive") or captures
	if not headless: _probes()
	if preview:
		car.roof.visible=true
		zoom=5.75
	match single:
		"interior":
			car.roof.visible=false
			zoom=3.85
		"car":zoom=5.1
		"cows":_animal_view(7.43,13.4,8.85)
		"goats":_animal_view(6.88,.74,4.84)
		"pets":_animal_view(-5.55,1.99,3.75)
		"geese":_animal_view(-2.2,7.58,4.56)
		"swimming":
			_relocate(53.,-52.,.3)
			_animal_view(59.82,-62.96,6.1)
		"turn":
			zoom=5.75
			_relocate(-.8,3.8,1.93)
		"front":
			zoom=5.35
			_relocate(-.65,3.,-2.37)
		"rear":
			zoom=5.55
			_relocate(.35,5.,.22)
		"shade":
			zoom=6.2
			_relocate(-1.35,-8.25,-2.80)
		"lake":
			zoom=25.
			_relocate(56,-49,0.)
		"mud":
			zoom=16.
			_relocate(32,-21.65,-1.23)
		"shop":_relocate(105,-64,1.3)
		"stop":_relocate(.1,27,-2.)
	focal=car.position
	cam.size=zoom
	_follow(1.)
	_apps()
	print("VILLAGE READY  ",land.lots.size()," lots, ",RenderingServer.get_current_rendering_driver_name())

func _animal_view(x: float,z: float,span: float) -> void:
	zoom=span
	photo_center=Vector3(x,land.at(x,z)+.45,z)

func _apps() -> void:
	add_child(inventory_menu)
	add_child(trade_menu)
	var guest:=headless or car.auto_drive or args.has("--guest-garden") or args.has("--snapshots") or args.has("--shop-video")
	add_child(life)
	life.setup(self,trade_menu.trade)
	trade_menu.setup(driver,"" if guest else ("user://survival.cfg" if survival else "user://trade.cfg"))
	life.start()
	if not headless:
		audio=preload("res://scripts/audio.gd").new()
		add_child(audio)
		overlay=preload("res://scripts/dash.gd").new()
		add_child(overlay)
		overlay.driver=driver
		inventory_menu.visibility_changed.connect(func():overlay.canvas.visible=not inventory_menu.visible)
		trade_menu.visibility_changed.connect(func():overlay.canvas.visible=not trade_menu.visible)
		driver.hint.connect(overlay.flash)
		driver.sound.connect(audio.play_action)
		overlay.visible=not captures and not args.has("--clean")

func _inputs() -> void:
	var bindings:={"forward":[KEY_W,KEY_UP],"back":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"brake":[KEY_SPACE]}
	for action in bindings:
		if not InputMap.has_action(action):InputMap.add_action(action)
		for code in bindings[action]:
			var key:=InputEventKey.new()
			key.physical_keycode=code
			InputMap.action_add_event(action,key)

func _light() -> void:
	var dome:=PanoramaSkyMaterial.new()
	dome.panorama=preload("res://assets/ground/hausdorf_meadow.hdr")
	dome.energy_multiplier=.63
	var sky:=Sky.new()
	sky.sky_material=dome
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.57
	env.ambient_light_color=Color("849dc8")
	env.ambient_light_energy=.52
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=.985
	env.fog_enabled=true
	env.fog_light_color=Color("899db8")
	env.fog_density=.00225
	env.fog_light_energy=.31
	env.fog_sky_affect=.13
	env.ssao_enabled=true
	env.ssao_radius=1.57
	env.ssao_intensity=3.14
	env.ssao_power=1.78
	env.ssao_detail=.88
	env.ssil_enabled=true
	env.ssil_radius=2.5
	env.ssil_intensity=.56
	env.adjustment_enabled=true
	env.adjustment_saturation=.87
	env.adjustment_contrast=1.068
	env.glow_enabled=true
	env.glow_intensity=.52
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-18,-110,0)
	sun_source=sun.basis.z.normalized()
	sun.light_energy=.78
	sun.light_color=Color("f4dfcd")
	sun.light_angular_distance=3.1
	sun.shadow_enabled=true
	sun.shadow_blur=1.09
	sun.directional_shadow_max_distance=93.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias=.023
	sun.shadow_normal_bias=.53
	add_child(sun)
	# Soft sky fill on the driver and his gear only. Keep the parked car
	# and the ground in the same dusk light when he steps out.
	driver_fill.light_cull_mask=8
	driver_fill.light_color=Color("dfebff")
	driver_fill.light_specular=.18
	driver_fill.omni_range=5.8
	driver_fill.omni_attenuation=1.2
	driver_fill.visible=false
	add_child(driver_fill)

func _probes() -> void:
	# A world-aligned local probe samples the houses, wires and trees, excluding
	# the car itself (layer 4) and grass and reflective water/land (layer 2).
	vehicle_probe=ReflectionProbe.new()
	vehicle_probe.size=Vector3(17.,12.,17.)
	vehicle_probe.cull_mask=1
	vehicle_probe.reflection_mask=4
	vehicle_probe.max_distance=25.
	vehicle_probe.intensity=1.39
	vehicle_probe.box_projection=true
	vehicle_probe.update_mode=ReflectionProbe.UPDATE_ONCE
	vehicle_probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	vehicle_probe.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(vehicle_probe)
	vehicle_probe.position=car.position+Vector3.UP*.74
	# Local planar capture for near-horizontal surfaces. Limit to the solid
	# surroundings so there is no feedback from the car or the puddles.
	paint_view=SubViewport.new()
	paint_view.size=Vector2i(448,448)
	paint_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(paint_view)
	paint_view.world_3d=get_world_3d()
	paint_cam=Camera3D.new()
	paint_view.add_child(paint_cam)
	paint_cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	paint_cam.size=RADIANCE_SPAN
	paint_cam.cull_mask=1
	paint_cam.near=5.1
	paint_cam.far=34.
	paint_cam.environment=lake_cam.environment
	paint_cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	paint_cam.current=true
	car.enamel.set_shader_parameter("sky_view",paint_view.get_texture())
	car.enamel.set_shader_parameter("span",RADIANCE_SPAN)
	land.ground.set_shader_parameter("to_sun",sun_source)
	for pt in probe_points:
		var probe:=ReflectionProbe.new()
		probe.size=Vector3(53,21,54)
		probe.position=Vector3(pt.x,land.at(pt.x,pt.y)+2.35,pt.y)
		probe.cull_mask=1
		probe.reflection_mask=3
		probe.intensity=.82
		probe.max_distance=68.
		probe.box_projection=true
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		add_child(probe)

func _camera() -> void:
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.far=136.
	cam.current=true
	cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED if headless else SubViewport.UPDATE_ALWAYS
	add_child(mirror)
	mirror.world_3d=get_world_3d()
	mirror.add_child(lake_cam)
	lake_cam.current=true
	lake_cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	lake_cam.cull_mask=1|4
	lake_cam.far=136.
	lake_cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cheap:=env.duplicate() as Environment
	cheap.ssao_enabled=false
	cheap.ssil_enabled=false
	cheap.glow_enabled=false
	cheap.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	lake_cam.environment=cheap
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	var size:=get_viewport().get_visible_rect().size
	mirror.size=Vector2i((size*minf(.5,880./size.x)).round()).max(Vector2i(16,16))

func _follow(dt: float) -> void:
	var pose:=car.get_global_transform_interpolated() if not headless else car.global_transform
	var pos:=pose.origin
	if vehicle_probe:
		var center: Vector3=driver.position if driver.on_foot() else pos
		driver_fill.visible=driver.progress>.42 and not driver.indoors()
		if driver_fill.visible:
			var feet: Vector3=driver.position if driver.on_foot() else pose*(driver.rig.STAND-Vector3.UP*car.LIFT)
			driver_fill.position=feet+Vector3(.32,3.35,2.1)
			driver_fill.light_energy=2.8*smoothstep(.42,.93,driver.progress)
		land.traces.upload(Vector2(center.x,center.z))
		land.ground.set_shader_parameter("on_foot",driver.on_foot())
		if driver.on_foot():
			land.ground.set_shader_parameter("shoe_left",driver.rig.shoe_contact("_L"))
			land.ground.set_shader_parameter("shoe_right",driver.rig.shoe_contact("_R"))
			land.ground.set_shader_parameter("crouch",driver.pet.bend)
		for mat in [land.ground,village.forest.foliage]:
			mat.set_shader_parameter("mark_center",Vector2(land.traces.focus))
		var eye:=pos+Vector3.UP*.74
		# Box projection follows the vehicle within each radiance map. Limit
		# recapture to avoid paying for all six faces on every physics tick.
		if vehicle_probe.position.distance_squared_to(eye)>3.24:
			vehicle_probe.position=eye
		paint_cam.position=eye-SKY_RAY*5.
		paint_cam.look_at(eye,Vector3.UP)
		car.enamel.set_shader_parameter("capture_origin",eye)
		car.enamel.set_shader_parameter("capture_axes",paint_cam.global_basis.transposed())
		land.ground.set_shader_parameter("body_to_local",pose.affine_inverse())
	var goal:=pos+car.linear_velocity.limit_length(12.)*.14*clampf(zoom/15.,.19,1.)
	if driver.state!=driver.DRIVING:goal=driver.focus()
	if village.garden.target:
		goal=goal.lerp(village.garden.target.position+Vector3.UP*.43,.46)
	if village.shop.inside:
		goal=goal.lerp(village.shop.position+Vector3(0.,.9,0.),.86*smoothstep(4.,10.,zoom))
	if village.home.inside:
		var middle:=village.home.position+Vector3(.0,.82,.685)
		goal=goal.lerp(middle,.78*smoothstep(4.,10.,zoom))
	if life.busy():goal=life.viewpoint()
	if driver.on_foot() and not driver.pet.target and zoom<6.:
		# Keep the upper sash in frame on a close walk up to the window.
		for room in village.rooms:
			var offset: Vector3=goal-room.position
			var distance:=Vector2(offset.x,offset.z).length()
			if offset.x>0. and distance<2.8:
				goal.y+=.49*(1.-smoothstep(1.13,2.8,distance))*(1.-smoothstep(3.75,6.,zoom))
				break
	var serving:=trade_menu.mode==Trade.SHOP
	var collecting:=trade_menu.mode==Trade.PICKUP
	if serving or collecting:
		var subject:=Vector3(-1.41,1.21,-1.69) if serving else Vector3(2.46,1.18,-1.65)
		goal=village.shop.position+subject+Vector3(.78,0.,-.78)
	if goal.distance_to(focal)>8.:focal=goal
	focal=focal.lerp(goal,1.-exp(-dt*11.))
	if photo_center.is_finite():focal=photo_center
	if args.has("--fixed-pool-view"):focal=Vector3(-1.45,.65,6.42)
	var span:=minf(zoom,10.) if driver.indoors() else zoom
	if serving:span=2.75
	if collecting:span=4.5
	if village.garden.target:span=minf(span,4.73)
	if life.busy():span=minf(span,life.view_size())
	if driver.pet.target:
		var close:=3.3 if driver.pet.target.kind==animals.DOG else 2.85
		span=lerpf(zoom,minf(zoom,close),smoothstep(.0,.89,driver.pet.bend))
	cam.size=lerpf(cam.size,span,1.-exp(-dt*8.4))
	var cutaway:=inspecting or single=="interior"
	var target_pitch:=deg_to_rad(61.) if cutaway else ANGLE
	pitch=lerpf(pitch,target_pitch,1.-exp(-dt*7.))
	var axis:=Vector3(.70710678*cos(pitch),sin(pitch),.70710678*cos(pitch))
	cam.position=focal+axis*53.
	cam.look_at(focal,Vector3.UP)
	# Reflect the view about a horizontal plane. The shaders offset UVs by the
	# height of each fragment so that a sloping road can have small puddles.
	var plane_y: float=driver.position.y if driver.on_foot() else pos.y-.63
	lake_cam.size=cam.size
	lake_cam.position=cam.position
	lake_cam.position.y=2.*plane_y-cam.position.y
	var target:=focal
	target.y=2.*plane_y-focal.y
	lake_cam.look_at(target,Vector3.UP)
	land.reflect_at(plane_y,2.*cos(pitch)/cam.size)
	village.set_focus(goal,focal,axis)

func _inspect_car(held: bool) -> void:
	var stationary:=car.linear_velocity.length()<.28 and absf(car.drive)<.025
	var allowed:=held and stationary and not car.reset_requested and driver.state==driver.DRIVING
	if allowed!=inspecting:
		if allowed:
			prev_zoom=zoom
			zoom=3.85
		else:
			zoom=prev_zoom
		inspecting=allowed
	car.roof.visible=not inspecting

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and inspecting:
		_inspect_car(false)

func change_mode() -> void:
	if not trade_menu.trade.save():return
	get_tree().set_meta("survival",not survival)
	get_tree().reload_current_scene.call_deferred()

func _unhandled_input(e: InputEvent) -> void:
	if car.auto_drive:return
	if life.handle(e):return
	if e is InputEventKey and e.physical_keycode==KEY_C:
		if driver.state!=driver.DRIVING:return
		if not e.echo:
			_inspect_car(e.pressed)
			if e.pressed and not inspecting and overlay:overlay.flash("Для осмотра салона остановись и удерживай C")
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(3.75,zoom*pow(.884,e.factor))
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(39.,zoom*pow(1.13,e.factor))
	if e is InputEventMagnifyGesture:zoom=clampf(zoom/e.factor,3.75,39.)
	if not (e is InputEventKey and e.pressed and not e.echo):return
	match e.physical_keycode:
		KEY_F8:
			if not survival:change_mode()
		KEY_P:
			_inspect_car(false)
			trade_menu.open(Trade.PHONE)
		KEY_TAB:
			_inspect_car(false)
			inventory_menu.open(driver.inventory,driver.at_car())
		KEY_E:
			_inspect_car(false)
			driver.action=true
		KEY_1,KEY_2,KEY_3:
			var garden:=village.garden
			if garden.nearby and not garden.target: garden.crop=e.physical_keycode-KEY_1
		KEY_F1:
			if overlay:
				overlay.visible=true
				overlay.help=not overlay.help
		KEY_SHIFT:
			if driver.state!=driver.DRIVING:return
			car.low=not car.low
			if overlay:overlay.flash("Пониженная передача" if car.low else "Обычная передача")
		KEY_R:
			if driver.state!=driver.DRIVING:return
			car.reset_requested=true
			if overlay:overlay.flash("Машина на дороге")
		KEY_F:
			if driver.state!=driver.DRIVING:return
			car.lamps_on=not car.lamps_on
			car.update_lights()
		KEY_EQUAL:zoom=maxf(3.75,zoom*.83)
		KEY_MINUS:zoom=minf(39.,zoom*1.2)
		KEY_ESCAPE:get_tree().quit()
		KEY_F11:
			var win:=get_window()
			win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		KEY_H:
			if overlay:overlay.visible=not overlay.visible
		KEY_M:
			AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))

func _process(dt: float) -> void:
	elapsed+=dt
	if not car.auto_drive:
		var still_held:=inspecting and Input.is_physical_key_pressed(KEY_C) and get_window().has_focus()
		_inspect_car(still_held and not (Input.is_action_pressed("forward") or Input.is_action_pressed("back")))
	if preview:
		car.roof.visible=true
		zoom=lerpf(5.75,16.75,smoothstep(.35,3.8,elapsed))
		if elapsed>=14.81 and not muted_for_exit:
			muted_for_exit=true
			if audio:audio.silence()
	_follow(dt)
	if overlay:
		overlay.update_dash(car,elapsed)
		life.hud.visible=(overlay.visible and overlay.canvas.visible and not overlay.help) or life.journal
	if audio and not muted_for_exit:audio.mix_car(car,dt,driver.indoors())
	if muted_for_exit:animals.silence()
	if single!="":
		if tick==45: _shot(single)
		if tick>47:get_tree().quit()
		tick+=1
	if args.has("--bench") and elapsed>3.:
		perf.append(dt*1000.)
		if elapsed>=15.:
			perf.sort()
			print("BENCH frames=",perf.size()," median_ms=",perf[perf.size()/2]," p95_ms=",perf[int(perf.size()*.95)]," p99_ms=",perf[int(perf.size()*.99)])
			get_tree().quit()

func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	var path:=ProjectSettings.globalize_path("res://build/"+label+".png")
	print("Camera ",label," ",img.get_size()," ",img.save_png(path))

func _relocate(x: float,z: float,yaw: float) -> void:
	car.safe=Transform3D(Basis(Vector3.UP,yaw),Vector3(x,land.at(x,z)+.72,z))
	car.last_good=car.safe
	car.reset_requested=true

func _physics_process(dt: float) -> void:
	if not (testing or args.has("--drive")): return
	var t:=Engine.get_physics_frames()/120.
	if testing:
		if Engine.get_physics_frames()==67:
			var start_size:=zoom
			var closed:=car.roof.visible
			_inspect_car(true)
			var cabin_only:=not car.roof.visible and zoom<4.
			_inspect_car(false)
			var restored:=car.roof.visible and is_equal_approx(zoom,start_size)
			print("ROOF startup=",closed," inspect=",cabin_only," restored=",restored)
			if not (closed and cabin_only and restored):
				get_tree().quit(1)
				return
		if Engine.get_physics_frames()==361:
			_inspect_car(true)
			print("ROOF driving=",car.roof.visible)
			if not car.roof.visible:
				get_tree().quit(1)
				return
		_test(t,dt)
	else:
		var z:=car.position.z
		if Engine.get_physics_frames()%360==0:
			print("DRIVE t=",t," s, speed=",car.speed," pos=",car.position," camera=",cam.size," roof=",car.roof.visible)
		var goal_x:=smoothstep(12.,65.,absf(z+6.))*(6.*sin((z+6.)*.071)+3.*cos((z+6.)*.042))
		var to_point:=Vector3(goal_x,car.position.y,z+6.)-car.position
		var yaw:=(-car.basis.z).signed_angle_to(to_point.normalized(),Vector3.UP)
		car.command=Vector2(clampf(yaw*1.62,-1.,1.),clampf((7.5-car.speed)*.27,0.,.77) if t>1.3 and t<14. else 0.)

func _test(t: float,dt: float) -> void:
	if t<.79:return
	if t<3.8:
		car.command=Vector2(0.,.62)
		travel+=absf(car.speed)*dt
		peak=maxf(peak,absf(car.speed))
	elif t<4.2:
		car.command=Vector2.ZERO
		if tick==0:
			print("DRIVE distance=",travel," peak=",peak," position=",car.position)
			tick=1
			reset_target=car.safe.origin
			car.reset_requested=true
	elif tick==1:
		print("RESET ",car.position," expected=",reset_target," mud=",land.surface(32,-21.65))
		if car.position.distance_to(reset_target)>1. or land.surface(32,-21.65).y<.5:
			push_error("Reset or mud mask mismatch")
			get_tree().quit(1)
			return
		tick=2
		_relocate(32,-21.65,-1.23)
	elif t>4.9 and t<7.:
		car.command=Vector2(0,1)
	elif t>=7.:
		print("MUD slip=",car.slip," sink=",car.bog," position=",car.position)
		var ok: bool=car.roof.visible and car.bog.max()>.35 and car.slip>2. and travel>3. and peak>2. and car.position.is_finite() and car.wheels.size()==4 and car.basis.y.y>.5 and land.lots.size()>=10
		var deepest:=0.
		for pos in land.traces.last:
			if pos.is_finite():deepest=maxf(deepest,land.traces.at(pos).b)
		var no_reset_line: bool=land.traces.at(Vector2(15.,-9.)).a==0.
		var dirty: bool=car.panels.max()>.25 and car.coating.max()>.5
		print("TRACKS depth_m=",deepest*land.traces.MAX_DEPTH," tyres=",car.coating," body=",car.panels," reset=",no_reset_line)
		ok=ok and dirty and no_reset_line and deepest>.28
		print("TEST ", "PASS" if ok else "FAIL")
		get_tree().quit(0 if ok else 1)
