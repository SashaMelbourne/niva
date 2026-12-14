# Interaction stays in walking mode, so the Niva remains parked throughout.
extends RefCounted

enum { FREE, ALIGN, LOWER, RISE }
var state:=FREE
var animals
var nearby
var target
var spot: Vector3
var yaw:=0.
var side:=1.
var elapsed:=0.
var bend:=0.
var stroke_time:=0.
var held:=Vector2.ZERO
var pose:=preload("res://scripts/pet_pose.gd").new()

func prompt() -> String:
	if state==RISE:return ""
	if state==ALIGN:return "E    Отмена"
	if state==LOWER:return "E    Встать"
	if nearby:return "E    Погладить собаку" if nearby.kind==animals.DOG else "E    Погладить кота"
	return ""

func scan(body: CharacterBody3D) -> void:
	nearby=null
	var best:=1.52
	if body.near_door():best=minf(best,.56+body.position.distance_to(body._landing()))
	var eye:=body.position+Vector3.UP*.56
	for pet in animals.pets:
		var dist:=body.position.distance_to(pet.mesh.position)
		if dist>=best or pet.running or absf(pet.mesh.position.y-body.position.y)>.25:continue
		var point: Vector3=pet.mesh.position+Vector3.UP*.32
		var ray:=PhysicsRayQueryParameters3D.create(eye,point,1|4)
		if not body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		best=dist
		nearby=pet

func _choose_spot(body) -> bool:
	# Approach on the player's side. Prefer a profile view to avoid hiding
	# the smaller animal behind the player's back. Never move through a wall.
	var center: Vector3=nearby.mesh.position
	var toward: Vector3=(center-body.position).slide(Vector3.UP).normalized()
	if toward.length_squared()<.01:toward=body.basis.z
	var dog: bool=nearby.kind==animals.DOG
	var radius:=.61 if dog else .50
	var best:=INF
	for sweep in [0.,.39,-.39,.78,-.78,1.18,-1.18,1.57,-1.57]:
		var dir:=toward.rotated(Vector3.UP,sweep)
		var dest:=center-dir*radius
		dest.y=body.land.at(dest.x,dest.z)
		if absf(dest.y-center.y)>.095 or body._water(dest):continue
		var screen_depth:=dir.dot(Vector3(.707,0.,.707))
		var cost:=dest.distance_to(body.position)+2.1*absf(screen_depth-.17)+.05*absf(sweep)
		if cost>=best:continue
		var from: Transform3D=body.global_transform
		from.origin.y+=.12
		if body.test_move(from,dest-body.position):continue
		var ray:=PhysicsRayQueryParameters3D.create(dest+Vector3.UP*.36,center+Vector3.UP*.32,1|4)
		if not body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		best=cost
		spot=dest
		side=1. if dir.z>dir.x else -1.
		yaw=atan2(dir.x,dir.z)-side*.14
	return is_finite(best)

func interact(body) -> void:
	if state!=FREE:
		state=RISE
		return
	if not nearby or not _choose_spot(body):
		body.hint.emit("Подойди сбоку, здесь тесно")
		return
	target=nearby
	target.visiting=true
	target.face_yaw=yaw+side*(1.9 if target.kind==animals.DOG else 2.15)
	state=ALIGN
	elapsed=0.
	stroke_time=0.
	held=Input.get_vector("left","right","forward","back")

func _release() -> void:
	target.visiting=false
	target.affection=0.
	target.idle=1.65
	target=null
	nearby=null
	state=FREE

func advance(body,dt: float) -> void:
	var stick:=Input.get_vector("left","right","forward","back")
	# E works while walking up to a pet. A fresh movement cancels the visit.
	if stick.is_zero_approx():held=Vector2.ZERO
	elif stick!=held or elapsed>.6:state=RISE
	elapsed+=dt
	if state==ALIGN:
		var delta: Vector3=(spot-body.position).slide(Vector3.UP)
		if elapsed>2.65 or target.running:
			body.hint.emit("Подойди с другой стороны")
			_release()
			return
		if delta.length()>.017:
			body._move(delta.normalized(),minf(1.24,delta.length()*10.),dt)
			return
		body.velocity=Vector3.ZERO
		body.rotation.y=rotate_toward(body.rotation.y,yaw,dt*7.)
		body.rig.walk(body,dt)
		if absf(angle_difference(body.rotation.y,yaw))<.035 and absf(angle_difference(target.yaw,target.face_yaw))<.045:
			state=LOWER
		return
	bend=move_toward(bend,1. if state==LOWER else 0.,dt/(.94 if state==LOWER else .64))
	body.velocity=Vector3.ZERO
	body.rig.walk(body,dt)
	if bend<=0.:
		_release()
		return
	if bend>=1.:stroke_time+=dt
	target.affection=smoothstep(.57,.98,bend)
	pose.apply(body,target,side,bend,stroke_time,target.kind==animals.DOG)
