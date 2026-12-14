# Equipment follows the driver's torso while walking and bending over.
extends BoneAttachment3D
const Inventory=preload("res://scripts/inventory.gd")
var inventory: Inventory
var backpack:=MultiMeshInstance3D.new()
var bag:=MultiMeshInstance3D.new()
var parts: Array=[]
var fabric:=ShaderMaterial.new()

func attach(bones: Skeleton3D,contents: Inventory) -> void:
	inventory=contents
	bones.add_child(self)
	bone_name="chest"
	fabric.shader=preload("res://shaders/luggage.gdshader")
	var cloth:=_rounded_box()
	_pack()
	_batch(backpack,cloth)
	_satchel()
	_batch(bag,cloth)
	inventory.equipment_changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	backpack.visible=inventory.carried[Inventory.BACKPACK]
	bag.visible=inventory.carried[Inventory.BAG]

func _rounded_box() -> ArrayMesh:
	var cube:=BoxMesh.new()
	cube.subdivide_width=5
	cube.subdivide_height=5
	cube.subdivide_depth=5
	var arrays:=cube.get_mesh_arrays()
	var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var inner:=points[i].clampf(-.34,.34)
		normals[i]=(points[i]-inner).normalized()
		points[i]=inner+normals[i]*.16
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,fabric)
	return mesh

func _batch(node: MultiMeshInstance3D,mesh: Mesh) -> void:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=parts.size()
	for i in parts.size():
		batch.set_instance_transform(i,parts[i][0])
		batch.set_instance_color(i,parts[i][1])
	parts.clear()
	node.multimesh=batch
	node.layers=4|8
	add_child(node)

func _piece(at: Vector3,size: Vector3,color: String,basis:=Basis.IDENTITY) -> void:
	parts.append([Transform3D(basis.scaled_local(size),at),Color(color).srgb_to_linear()])

# Sweep one curved strip per shoulder. The raised sides form the piping.
func _strap(parent: Node3D,points: Array[Vector3],width: float,color: String) -> void:
	var path:=PackedVector3Array()
	for i in points.size()-1:
		for j in 8:
			path.append(points[i].cubic_interpolate(points[i+1],points[maxi(i-1,0)],
				points[mini(i+2,points.size()-1)],float(j)/8.))
	path.append(points[-1])
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(fabric)
	var tint:=Color(color).srgb_to_linear()
	const PROFILE:=[-1.,-.92,-.78,.78,.92,1.]
	for i in path.size():
		var along:=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var across:=Vector3.RIGHT.slide(along).normalized()
		var normal:=along.cross(across)
		for j in PROFILE.size():
			var edge: float=PROFILE[j]
			var piping:=j==1 or j==4
			surface.set_color(tint.lightened(.045) if piping else tint)
			surface.set_uv(Vector2(.5+edge*.5,float(i)/(path.size()-1)))
			surface.set_normal(normal)
			surface.add_vertex(path[i]+across*width*.5*edge+normal*(.002 if piping else .0))
			if i and j:
				var k:=i*PROFILE.size()+j
				var prev:=k-PROFILE.size()
				for index in [prev-1,prev,k,k,k-1,prev-1]:surface.add_index(index)
	var strap:=MeshInstance3D.new()
	strap.mesh=surface.commit()
	strap.layers=4|8
	parent.add_child(strap)

func _pack() -> void:
	_piece(Vector3(0,0,-.196),Vector3(.32,.435,.194),"656747")
	_piece(Vector3(0,.141,-.202),Vector3(.343,.163,.219),"959364")
	_piece(Vector3(0,-.102,-.294),Vector3(.24,.176,.072),"7c8057")
	_piece(Vector3(0,-.041,-.304),Vector3(.254,.061,.071),"a1986b")
	for s: float in [-1.,1.]:
		_piece(Vector3(.17*s,-.106,-.198),Vector3(.066,.181,.144),"757550")
		_piece(Vector3(.091*s,.108,-.315),Vector3(.033,.183,.017),"65412e")
		_piece(Vector3(.091*s,.064,-.323),Vector3(.041,.032,.011),"c7a361")
		var x:=s*.128
		_strap(backpack,[Vector3(x,.119,-.159),Vector3(x,.221,-.041),Vector3(x,.222,.027),Vector3(x,.201,.084),
			Vector3(x,.123,.118),Vector3(x,-.024,.137),Vector3(s*.159,-.104,.126),
			Vector3(s*.177,-.146,.089),
			Vector3(s*.163,-.154,-.118)],.049,"756449")
		_piece(Vector3(x,.061,.132),Vector3(.058,.034,.012),"453a2c")
		_piece(Vector3(x,.061,.138),Vector3(.043,.013,.006),"a08658")

func _satchel() -> void:
	_strap(bag,[Vector3(.21,-.29,.118),Vector3(.182,-.22,-.077),Vector3(-.12,.157,-.15),
		Vector3(-.126,.231,.025),Vector3(-.095,.149,.143),Vector3(.015,-.062,.174),
		Vector3(.106,-.26,.224)],.034,"5b3727")
	_piece(Vector3(-.03,.04,.18),Vector3(.045,.03,.009),"b29460",Basis(Vector3.BACK,.44))
	_piece(Vector3(-.03,.04,.185),Vector3(.032,.016,.006),"503023",Basis(Vector3.BACK,.44))
	var tilt:=Basis(Vector3.UP,.65)*Basis(Vector3.BACK,.16)
	var center:=Vector3(.178,-.321,.177)
	_piece(center,Vector3(.233,.214,.088),"643927",tilt)
	_piece(center+tilt*Vector3(0,.044,.024),Vector3(.242,.13,.057),"45261c",tilt)
	_piece(center+tilt*Vector3(0,.049,.025),Vector3(.241,.125,.061),"855139",tilt)
	_piece(center+tilt*Vector3(0,-.013,.057),Vector3(.04,.087,.013),"4a2d21",tilt)
	_piece(center+tilt*Vector3(0,-.018,.066),Vector3(.047,.033,.011),"bc9862",tilt)
	_piece(center+tilt*Vector3(0,-.018,.072),Vector3(.029,.016,.006),"64412d",tilt)
