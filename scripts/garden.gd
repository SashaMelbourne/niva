extends Node3D
const Bed=preload("res://scripts/bed.gd")
const SAVE:="user://garden.cfg"
const DURATION:=[2.92,2.13,2.88,0.,2.08]
var beds: Array=[]
var nearby
var target
var pose:=preload("res://scripts/work_pose.gd").new()
var crop:=0
var stores: Array[int]=[0,0,0]
var destination:=Vector3.ZERO
var yaw:=0.
var time:=0.
var approach:=false
var last_beat:=-1
var survival
var save_path:=""
var shared_save:=Callable()
var message:=""
var message_time:=0.

func build(village,center: Vector3) -> void:
	for i in 3:
		var bed:=Bed.new()
		add_child(bed)
		bed.build(village.land,center+Vector3(0.,0.,(i-1)*2.02),i)
		var at:=bed.position
		village.collider(at+Vector3.UP*.016,Vector3(Bed.SIZE.x,.32,Bed.SIZE.y),bed.basis)
		village.land.yard_patch(at,Bed.SIZE*.5,.92,.28)
		beds.append(bed)
	var args:=OS.get_cmdline_user_args()
	if not village.get_parent().survival and DisplayServer.get_name()!="headless" and not args.has("--garden-video") and not args.has("--guest-garden"):
		save_path=SAVE
		restore()

func setup(player) -> void:
	player.add_child(pose)
	pose.build()

func restore() -> void:
	var file:=ConfigFile.new()
	if save_path.is_empty() or file.load(save_path)!=OK:return
	read_from(file)

func read_from(file: ConfigFile) -> void:
	var now:=Time.get_unix_time_from_system()
	for i in beds.size():
		var bed=beds[i]
		var key:=str(i)
		bed.stage=clampi(int(file.get_value(key,"stage",0)),Bed.FALLOW,Bed.RIPE)
		bed.crop=clampi(int(file.get_value(key,"crop",0)),0,2)
		stores[i]=maxi(0,int(file.get_value("food",key,0)))
		if survival:
			bed.remaining=file.get_value(key,"growth",0.)
		elif bed.stage==Bed.WET:
			var ready:=float(file.get_value(key,"ripe",now))
			bed.remaining=clampf(ready-now,0.,Bed.TIMES[bed.crop])
			bed.tick(0.)
		bed.refresh()

func write_to(file: ConfigFile) -> void:
	var now:=Time.get_unix_time_from_system()
	for i in beds.size():
		var bed=beds[i]
		file.set_value(str(i),"stage",bed.stage)
		file.set_value(str(i),"crop",bed.crop)
		if survival:file.set_value(str(i),"growth",bed.remaining)
		else:file.set_value(str(i),"ripe",now+bed.remaining)
		file.set_value("food",str(i),stores[i])

func save() -> bool:
	if shared_save.is_valid():return shared_save.call()
	if save_path.is_empty():return true
	var file:=ConfigFile.new()
	write_to(file)
	var tmp:=save_path+".tmp"
	if file.save(tmp)!=OK:return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(save_path))==OK

func _physics_process(dt: float) -> void:
	message_time=maxf(.0,message_time-dt)
	if not survival:
		for bed in beds:bed.tick(dt)

func scan(player) -> void:
	nearby=null
	var best:=.946
	for bed in beds:
		var offset: Vector3=player.position-bed.position
		if absf(offset.y)>.48:continue
		var distance: float=(Vector2(offset.x,offset.z).abs()-Bed.SIZE*.5).max(Vector2.ZERO).length()
		if distance>=best:continue
		nearby=bed
		best=distance

func label() -> String:
	if not nearby:return ""
	return "Грядка № %d"%[nearby.index+1]

func prompt() -> String:
	if not nearby:return ""
	if target:
		if approach:return "Подойти к грядке"
		return ["Перекапываю землю…","Сажаю…","Поливаю…","","Собираю урожай…"][target.stage]
	if survival:return survival.plot_prompt(nearby)
	var name_of_crop: String=Bed.NAMES[nearby.crop]
	match nearby.stage:
		Bed.FALLOW:return "E    Вскопать"
		Bed.DUG:return "E    Посадить     ·     "+Bed.NAMES[crop]
		Bed.SOWN:return "E    Полить     ·     "+name_of_crop
		Bed.WET:return "%s    ·    Полито    ·    До сбора %d с"%[name_of_crop,ceili(nearby.remaining)]
		Bed.RIPE:return "E    Собрать урожай     ·     "+name_of_crop
	return ""

func start(player) -> void:
	if not nearby or nearby.stage==Bed.WET:return
	if survival and not survival.can_garden(nearby):return
	var center: Vector3=nearby.position
	var local: Vector3=player.position-center
	var best:=INF
	# Work from the nearest reachable side, including either short end.
	for s: float in [-1.,1.]:
		for offset: Vector3 in [Vector3(clampf(local.x,-.94,.94),0.,s*.867),Vector3(s*1.666,0.,0.)]:
			var place:=center+offset
			place.y=player.land.at(place.x,place.z)
			var from: Transform3D=player.global_transform
			from.origin.y+=.117
			var distance:=place.distance_to(from.origin)
			if distance>=best or player.test_move(from,place-player.position):continue
			best=distance
			destination=place
			yaw=atan2(-s,0.) if offset.z==0. else atan2(0.,-s)
	if not is_finite(best):
		player.hint.emit("Подойди к грядке с другой стороны")
		return
	target=nearby
	last_beat=-1
	approach=true
	time=0.

func advance(player,dt: float) -> void:
	time+=dt
	if approach:
		var delta: Vector3=(destination-player.position).slide(Vector3.UP)
		if time>2.6:
			target=null
			player.hint.emit("Проход к грядке занят")
			return
		if delta.length()>.025:
			player._move(delta.normalized(),minf(1.33,delta.length()*10.),dt)
			return
		player.velocity=Vector3.ZERO
		player.rotation.y=rotate_toward(player.rotation.y,yaw,dt*7.)
		player.rig.walk(player,dt)
		if absf(angle_difference(player.rotation.y,yaw))<.035:
			approach=false
			time=0.
		return
	player.velocity=Vector3.ZERO
	player.rig.walk(player,dt)
	var duration: float=DURATION[target.stage]
	var progress:=clampf(time/duration,0.,1.)
	pose.apply(player,target.stage,time,duration)
	var beat:=floori((progress-.263)*2.)
	if beat>=0 and last_beat!=beat:
		last_beat=beat
		player.sound.emit("splash" if target.stage==Bed.SOWN else ("dig" if target.stage==Bed.FALLOW else "rustle"))
	var param: String=["dug","planted","watered","",""][target.stage]
	if param!="":target.soil.set_shader_parameter(param,smoothstep(.22,.85,progress))
	if progress<1.:return
	pose.visible=false
	if survival:
		var plot=target
		target=null
		survival.finish_plot(plot)
		return
	if target.stage==Bed.RIPE:
		stores[target.crop]+=1
		message="%s    ·    Урожай отнесён в дом"%Bed.NAMES[target.crop]
		message_time=3.
	target.advance(crop)
	target=null
	if not save():
		message="Не удалось сохранить огород"
		message_time=5.
