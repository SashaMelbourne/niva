extends Node3D
# Each cluster of architecture is drawn in two instanced batches.
var material := ShaderMaterial.new()
var rows: Array=[[],[],[]]
var wire:=ShaderMaterial.new()
var box_mesh := BoxMesh.new()
var tube := CylinderMesh.new()
var body := StaticBody3D.new()

func setup(surface: Shader=preload("res://shaders/village.gdshader")) -> void:
	wire.shader=preload("res://shaders/wires.gdshader")
	material.shader=surface
	var tex := {"planks":"weathered_plank_siding","timber_n":"weathered_plank_siding_n","iron":"rusty_corrugated_iron","iron_n":"rusty_corrugated_iron_n","concrete_tex":"dirty_concrete","bark_tex":"bark_brown_01"}
	for key in tex:
		material.set_shader_parameter(key,load("res://assets/ground/"+tex[key]+".jpg"))
	tube.radial_segments=7
	tube.rings=0
	tube.height=1.
	tube.top_radius=.5
	tube.bottom_radius=.5
	add_child(body)

func box(pos: Vector3,size: Vector3,color: String,kind:=0,rot:=Vector3.ZERO,solid:=false) -> void:
	var basis:=Basis.from_euler(rot)
	rows[0].append([Transform3D(basis.scaled_local(size),pos),Color(color).srgb_to_linear(),kind])
	if solid: collider(pos,size,basis)

func rod(a: Vector3,b: Vector3,r: float,color: String,kind:=0) -> void:
	var axis := b-a
	if axis.length_squared()<.000001:return
	var rot:=Basis(Quaternion(Vector3.UP,axis.normalized()))
	rows[2 if kind==10 else 1].append([Transform3D(rot.scaled_local(Vector3(2*r,axis.length(),2*r)),(a+b)*.5),Color(color).srgb_to_linear(),kind])

func collider(pos: Vector3,size: Vector3,rot:=Basis.IDENTITY) -> void:
	var shape:=BoxShape3D.new()
	shape.size=size
	var node:=CollisionShape3D.new()
	node.shape=shape
	node.transform=Transform3D(rot,pos)
	body.add_child(node)

func flush() -> void:
	for i in 3:
		if not rows[i].is_empty():
			batch([box_mesh,tube,tube][i],rows[i],false,i==2)
			rows[i]=[]

func batch(mesh: Mesh, entries: Array, density:=false,is_wire:=false) -> MultiMeshInstance3D:
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.use_custom_data=true
	multi.mesh=mesh
	multi.instance_count=entries.size()
	for i in entries.size():
		var data: Array=entries[i]
		multi.set_instance_transform(i,data[0])
		multi.set_instance_color(i,data[1])
		multi.set_instance_custom_data(i,Color(data[2],0,0,1))
	var instance:=MultiMeshInstance3D.new()
	instance.multimesh=multi
	instance.material_override=wire if is_wire else material
	if density:
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.layers=2
		instance.visibility_range_end=77.
		instance.visibility_range_end_margin=7.
	add_child(instance)
	return instance
