# Exercise the authored ranges and normal village drive without a display.
extends SceneTree
var game
var frame:=0
var closest:=100.
var pose_changes:=0
var reactions:=0
var phases: Array[float]=[]
var contacts:=0
var tightest:=10.
var first: Array[Vector2]=[]
var failed:=false

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)

func check(ok: bool, message: String) -> void:
	if not ok:
		if not failed:push_error(message)
		failed=true

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var animals=game.animals
	if frame==0:
		var counts: Array[int]=[0,0,0,0,0]
		for a in animals.herd:
			first.append(a.pos)
			phases.append(a.phase)
			counts[a.kind]+=1
			check(a.mesh.mesh.get_surface_count()==1,"Expected a single surface per animal")
			var fur:=a.mesh.material_override as ShaderMaterial
			check(fur.get_shader_parameter("hide_tex") is Texture2D,"Missing animal colour texture")
			check(fur.get_shader_parameter("coat_normal") is Texture2D,"Missing animal normal map")
			check(a.mesh.mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_COLOR!=0,"Missing motion masks")
		check(counts==[6,10,1,1,11],"Unexpected population")
		check(game.life.yard.herd.size()==2,"Missing household goats")
		print("COUNTS ",counts)
	if frame==480:game._relocate(53.,-52.,.3)
	for i in animals.herd.size():
		var a=animals.herd[i]
		check(a.pos.is_finite() and a.pasture.grow(.002).has_point(a.pos),"Animal out of bounds")
		check(a.mesh.position.is_finite(),"Invalid placement")
		if not a.mesh.visible:continue
		for j in range(i):
			var b=animals.herd[j]
			if a.pasture==b.pasture:
				tightest=minf(tightest,a.pos.distance_to(b.pos)/(a.radius+b.radius))
		if a.running:reactions+=1
		if a.swimming:
			check(absf(a.mesh.position.y+.075+.207*a.size)<.012,"Wrong goose waterline")
		if absf(a.phase-phases[i])>.15:pose_changes+=1
		var point: Vector3=game.car.to_local(a.mesh.position)
		var clearance:=maxf(absf(point.x)-.82,absf(point.z-.09)-1.87)
		if clearance<closest:closest=clearance
		if clearance<.0:contacts+=1
	frame+=1
	if frame==840:
		var moved: Array[bool]=[false,false,false,false,false]
		for i in animals.herd.size():
			var a=animals.herd[i]
			if a.pos.distance_to(first[i])>.16:moved[a.kind]=true
		check(not moved.has(false),"Stationary animal group")
		check(reactions>0 and pose_changes>120,"Motion or reaction missing")
		check(contacts==0,"Animal intersects car on test drive")
		print("TIGHTEST GAP RATIO ",tightest)
		check(tightest>.945,"Animal group overlapping")
		print("HERD moved=",moved," reactions=",reactions," closest=",closest," contacts=",contacts)
		print("ANIMALS ", "FAIL" if failed else "PASS")
		quit(1 if failed else 0)
	return false
