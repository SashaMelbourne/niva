# Plastic panel deformation in model coordinates (metres from road level).
# Jolt resolves the rigid-body collision. Each patch receives a share of the
# lost normal kinetic energy. Tangential motion under load abrades the paint.
extends RefCounted

const LIMIT:=12
const MARKS:=24
const OFFSET:=Vector3(0.,.63,0.)
var centres:=PackedVector4Array()
var pushes:=PackedVector4Array()
var starts:=PackedVector4Array()
var ends:=PackedVector4Array()
var dents:=0
var marks:=0
var oldest:=0
var depth:=0.
var total_work:=0.
var last_speed:=0.
var scrape_length:=0.
var sound_hit:=0.
var sound_rub:=0.
var impact_delay:=0.
var scratch_delay:=0.
var broken:=Vector2.ZERO
var alignment: Array[float]=[0.,0.,0.,0.]
var materials: Array[ShaderMaterial]=[]
var boxes: Array[AABB]=[]
var hulls: Array[CollisionShape3D]=[]
var outline: Array[AABB]=[]
var car: RigidBody3D
var dirty:=false

func setup(vehicle) -> void:
	car=vehicle
	centres.resize(LIMIT)
	pushes.resize(LIMIT)
	starts.resize(MARKS)
	ends.resize(MARKS)
	for child in car.get_children():
		if child is CollisionShape3D:
			var size: Vector3=child.shape.size
			boxes.append(AABB(child.position-size*.5,size))
	materials.append_array([car.enamel,car.glass,car.headlamp])

func trim(original: StandardMaterial3D) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/trim.gdshader")
	mat.set_shader_parameter("tint",original.albedo_color)
	mat.set_shader_parameter("rough",original.roughness)
	mat.set_shader_parameter("metal",original.metallic)
	if original.emission_enabled:
		mat.set_shader_parameter("glow",original.emission*original.emission_energy_multiplier)
	materials.append(mat)
	return mat

func contacts(state: PhysicsDirectBodyState3D) -> void:
	var dt:=state.step
	impact_delay-=dt
	scratch_delay-=dt
	sound_rub=move_toward(sound_rub,0.,dt*4.)
	var count:=state.get_contact_count()
	if count==0:return
	var inverse:=state.transform.affine_inverse()
	var total:=0.
	var work:=0.
	var centre:=Vector3.ZERO
	var axis:=Vector3.ZERO
	var contact:=Vector3.ZERO
	var slide:=Vector3.ZERO
	var pressure:=0.
	var points:=PackedVector3Array()
	for i in count:
		var normal:=state.get_contact_local_normal(i)
		var impulse:=absf(state.get_contact_impulse(i).dot(normal))
		if impulse<.08:continue
		var point:=inverse*state.get_contact_local_position(i)+OFFSET
		var inward:=inverse.basis*normal
		# Tyre loads, suspension bottoming and minor ground bumps are excluded.
		if inward.y>.66 and point.y<.56:continue
		var rel:=state.get_contact_local_velocity_at_position(i)-state.get_contact_collider_velocity_at_position(i)
		var approach:=maxf(0.,-rel.dot(normal))
		var tangent:=inverse.basis*rel.slide(normal)
		if approach>1.15 and impulse>8.:
			centre+=point*impulse
			axis+=inward*impulse
			total+=impulse
			work+=.5*impulse*approach
			points.append(point)
		if tangent.length()>.36 and impulse>pressure:
			pressure=impulse
			contact=point
			slide=tangent
	if work>480. and impact_delay<=0. and axis.length_squared()>1.:
		centre/=total
		axis=axis.normalized()
		var spread:=0.
		var across:=axis.cross(Vector3.UP).normalized()
		for q in points:spread=maxf(spread,absf((q-centre).dot(across)))
		last_speed=2.*work/total
		_impact(centre,axis,minf(spread,.82),work)
	if pressure>.26:
		_scratch(contact,slide,pressure,dt)

func _impact(point: Vector3, normal: Vector3, span: float, work: float) -> void:
	impact_delay=.115
	total_work+=work
	sound_hit=maxf(sound_hit,clampf(sqrt(work/43000.),.19,1.))
	# Effective stiffness in N/m. Pillars and sills yield less than the ends.
	var stiffness:=830000. if absf(normal.z)>.64 else 1230000.
	if point.y>1.12:stiffness*=1.53
	var crush:=clampf(sqrt(2.*work/stiffness)-.039,0.,.345)
	if crush<.005:return
	point.y=clampf(point.y,.52,1.48)
	var index:=dents
	var nearest:=INF
	for i in dents:
		var d:=point.distance_squared_to(_xyz(centres[i]))
		if d<nearest:
			index=i
			nearest=d
	if nearest>.08 and dents<LIMIT:
		index=dents
		dents+=1
	elif nearest>.08:
		# A fixed budget bounds shader cost. Keep all existing damage.
		if nearest>1.:return
	var previous:=_xyz(pushes[index])
	var amount:=sqrt(previous.length_squared()+crush*crush)
	var push:=(previous+normal*crush).normalized()*minf(amount,.37)
	if previous.length_squared()>.00001:
		point=_xyz(centres[index]).lerp(point,crush/(crush+previous.length()))
	var radius:=.376+push.length()*1.88
	span=maxf(span,pushes[index].w)
	centres[index]=Vector4(point.x,point.y,point.z,radius)
	pushes[index]=Vector4(push.x,push.y,push.z,span)
	depth=maxf(depth,push.length())
	if crush>.157:
		var glass_hit:=point
		glass_hit.y=1.19
		if absf(normal.z)>.66:
			glass_hit.z= -.521 if normal.z>0. else 1.704
			glass_hit.x=clampf(point.x,-.55,.55)
		else:glass_hit.x=signf(point.x)*.738
		car.glass.set_shader_parameter("fracture",Vector4(glass_hit.x,glass_hit.y,glass_hit.z,.21+crush*.71))
	if not dirty:
		dirty=true
		_rebuild.call_deferred()

func restore_body() -> void:
	dents=0
	marks=0
	oldest=0
	depth=0.
	total_work=0.
	scrape_length=0.
	broken=Vector2.ZERO
	centres.fill(Vector4.ZERO)
	pushes.fill(Vector4.ZERO)
	car.glass.set_shader_parameter("fracture",Vector4.ZERO)
	_publish_marks()
	scratch_delay=0.
	if not hulls.is_empty():_rebuild()

func _scratch(p: Vector3, tangent: Vector3, pressure: float, dt: float) -> void:
	# A box contact commonly lies on the bottom edge of the collision shape.
	p.y=clampf(p.y,.693,1.43)
	var distance:=minf(tangent.length()*dt,.23)
	scrape_length+=distance
	sound_rub=maxf(sound_rub,minf(1.,tangent.length()*.14)*clampf(pressure*.17,.25,1.))
	var finish:=p-tangent.normalized()*distance
	var last:=(oldest+MARKS-1)%MARKS
	var width:=clampf(.012+sqrt(pressure)*.003,.014,.042)
	if marks>0 and scratch_delay>0. and _xyz(ends[last]).distance_to(p)<.33:
		var delta:=finish-_xyz(starts[last])
		if delta.length_squared()<.001 or delta.normalized().dot(-tangent.normalized())>.71:
			ends[last]=Vector4(finish.x,finish.y,finish.z,maxf(width,ends[last].w))
			_publish_marks()
			return
	var slot:=oldest
	oldest=(oldest+1)%MARKS
	marks=mini(marks+1,MARKS)
	starts[slot]=Vector4(p.x,p.y,p.z,float(slot)*.713)
	ends[slot]=Vector4(finish.x,finish.y,finish.z,width)
	_publish_marks()

func _publish_marks() -> void:
	scratch_delay=.14
	car.enamel.set_shader_parameter("mark_count",marks)
	car.enamel.set_shader_parameter("mark_start",starts)
	car.enamel.set_shader_parameter("mark_end",ends)

func _xyz(q: Vector4) -> Vector3:
	return Vector3(q.x,q.y,q.z)

# Match the displacement field in shaders/crush.gdshaderinc. The collision
# volume needs the primary crush, not the small sheet-metal folds.
func offset_at(point: Vector3) -> Vector3:
	var shift:=Vector3.ZERO
	for i in dents:
		var push:=_xyz(pushes[i])
		var across:=push.cross(Vector3.UP).normalized()
		var d:=point-_xyz(centres[i])
		d-=across*clampf(d.dot(across),-pushes[i].w,pushes[i].w)
		d.y*=.82
		shift+=push*(1.-smoothstep(.0,centres[i].w,d.length()))
	return shift.limit_length(.39)

func _split_boxes() -> void:
	# Short convex sections make a recessed corner physically reachable.
	# Leave the original two boxes untouched until the first substantial dent.
	for child in car.get_children():
		if child is CollisionShape3D:child.disabled=true
	for box in boxes:
		var size:=box.size/Vector3(2.,1.,3.)
		for x in 2:
			for z in 3:
				var col:=CollisionShape3D.new()
				col.shape=ConvexPolygonShape3D.new()
				outline.append(AABB(box.position+size*Vector3(x,0,z),size))
				hulls.append(col)
				car.add_child(col)

func _rebuild() -> void:
	dirty=false
	for mat in materials:
		mat.set_shader_parameter("dent_count",dents)
		mat.set_shader_parameter("dent_centres",centres)
		mat.set_shader_parameter("dent_push",pushes)
	if hulls.is_empty():_split_boxes()
	for i in hulls.size():
		var vertices:=PackedVector3Array()
		for k in 8:
			var point:=outline[i].get_endpoint(k)
			vertices.append(point+offset_at(point+OFFSET))
		hulls[i].shape.points=vertices
	for i in 4:
		var anchor: Vector3=car.SLOTS[i]+OFFSET
		var shift:=offset_at(anchor)
		alignment[i]=clampf(shift.x*.55+shift.z*signf(anchor.x)*.19,-.103,.103)
	for i in 2:
		var base:=Vector3(-.556 if i==0 else .556,.679,-1.641)
		var shift:=offset_at(base)
		car.lights[i].position=base+shift-OFFSET
		if shift.length()>.107:broken[i]=1.
	car.headlamp.set_shader_parameter("broken",broken)
	car.update_lights()
