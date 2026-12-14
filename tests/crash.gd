extends SceneTree
var game
var frame:=0
var car
var initial_depth:=0.
var failed:=false
# Keep the approach clear of the back fence and bathhouse at No. 17.
const ORIGIN:=Vector3(41.,0.,39.)

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("_start")

func _start() -> void:
	car=game.car
	car.auto_drive=true
	var start:=ORIGIN
	start.y=game.land.at(start.x,start.z)+car.LIFT
	var basis:=Basis(Vector3.UP,.76)
	car.global_transform=Transform3D(basis,start)
	car.linear_velocity= -basis.z*11.
	car.spin.fill(11./car.RADIUS)
	var wall:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(3.,2.,.3)
	wall.add_child(shape)
	root.add_child(wall)
	wall.global_transform=Transform3D(basis,start-basis.z*2.85)

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed=true

func _physics_process(_dt: float) -> bool:
	frame+=1
	if frame==5:check(car.damage.depth==0.,"Deformation before impact")
	if frame==68:
		var damage=car.damage
		initial_depth=damage.depth
		check(damage.dents==1,"Expected one collision patch")
		check(initial_depth>.20 and initial_depth<.39,"Unexpected frontal crush")
		check(damage.total_work>35000. and damage.total_work<100000.,"Implausible impact energy")
		check(damage.pushes[0].z>.2 and absf(damage.pushes[0].x)<.05,"Bad local impact direction")
		check(damage.hulls.size()==12,"Collision hulls not rebuilt")
		var moved:=0.
		for i in damage.hulls.size():
			var points: PackedVector3Array=damage.hulls[i].shape.points
			for j in 8:
				moved=maxf(moved,points[j].distance_to(damage.outline[i].get_endpoint(j)))
		check(moved>.13,"Undeformed physical shape")
		check(damage.broken==Vector2.ONE,"Both front lamps should break")
		car.lamps_on=false
		car.update_lights()
		car.lamps_on=true
		car.update_lights()
		check(not car.lights[0].visible and not car.lights[1].visible,"Broken light came on")
		print("IMPACT depth=",initial_depth," work=",damage.total_work," collision displacement=",moved)
		car.reset_requested=true
	if frame==110:
		check(car.damage.depth==initial_depth and car.damage.dents==1,"Damage lost or changed after reset")
		check(car.position.is_finite() and car.global_basis.y.y>.85,"Unstable after impact")
		print("CRASH ","FAIL" if failed else "PASS")
		quit(1 if failed else 0)
	return false
