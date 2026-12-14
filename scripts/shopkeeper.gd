extends Node3D
# Profile rows are height, half-width, depth and forward offset in metres.
const BODY:=[
	[.46,.292,.239,.01],[.55,.283,.227,.018],[.81,.306,.23,.012],
	[.933,.288,.238,.018],[1.01,.26,.221,.024],[1.075,.257,.206,.024],
	[1.154,.278,.234,.046],[1.206,.274,.227,.044],[1.264,.255,.20,.02],
	[1.321,.255,.163,.003],[1.372,.211,.12,0.],[1.405,.098,.088,0.]
]
const PORTRAIT=preload("res://assets/shop/valentina.png")
var head:=Node3D.new()
var shoulder:=Node3D.new()
var hands: Array[Node3D]=[]
var cloth: Dictionary={}
var time:=0.
var looking:=.34
var gesture:=0.

func _material(color: String) -> Material:
	if cloth.has(color):return cloth[color]
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.83
	if color=="face":
		mat.albedo_texture=PORTRAIT
	elif color in ["blouse","scarf","apron"]:
		var textile:=ShaderMaterial.new()
		textile.shader=preload("res://shaders/calico.gdshader")
		textile.set_shader_parameter("pattern",["blouse","scarf","apron"].find(color))
		cloth[color]=textile
		return textile
	else:mat.albedo_color=Color(color)
	cloth[color]=mat
	return mat

func _piece(parent: Node3D,shape: Mesh,material_name: String) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=shape
	part.material_override=_material(material_name)
	parent.add_child(part)
	return part

func _oval(parent: Node3D,p: Vector3,radii: Vector3,col: String) -> MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radial_segments=18
	mesh.rings=10
	var part:=_piece(parent,mesh,col)
	part.position=p
	part.scale=radii*2.
	return part

func _limb(parent: Node3D,a: Vector3,b: Vector3,r: float,col: String) -> void:
	var mesh:=CapsuleMesh.new()
	mesh.radius=r
	mesh.height=(b-a).length()+r*2.
	mesh.radial_segments=20
	mesh.rings=6
	var part:=_piece(parent,mesh,col)
	part.position=(a+b)*.5
	part.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func _bell(x: float,y: float,rx: float,ry: float) -> float:
	return exp(-x*x/(rx*rx)-y*y/(ry*ry))

func _point(row: Array,a: float,col: String) -> Vector3:
	var x: float=row[1]*sin(a)
	var y: float=row[0]
	var z: float=row[3]+row[2]*cos(a)
	if col=="face" and cos(a)>0.:
		var relief:=.026*_bell(x,y-.102,.018,.022)+.014*_bell(x,y-.128,.013,.047)
		relief+=.012*_bell(absf(x)-.049,y-.103,.033,.031)
		relief-=.008*_bell(absf(x)-.04,y-.145,.024,.014)
		relief+=.009*_bell(x,y-.063,.036,.014)
		z+=relief*cos(a)
	elif col=="scarf":
		y+=.056*cos(a)*clampf((.275-y)/.098,0.,1.)
		z+=.002*sin(17.*a)
	elif col=="apron":
		z+=.008+.004*cos(a*14.)+.003*sin(y*44.)
		x*=1.02
	return Vector3(x,y,z)

func _surface(parent: Node3D,rows: Array,col: String,span:=PI,n:=36) -> void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size():
		for j in n+1:
			var a:=span*(2.*j/n-1.)
			var p:=_point(rows[i],a,col)
			if col=="face":
				mesh.set_uv(Vector2(.505+p.x*1.976,.618-p.y*1.976))
			else:
				mesh.set_uv(Vector2(a*.22,p.y))
			mesh.add_vertex(p)
			if i*j==0:continue
			var idx:=i*(n+1)+j
			for k in [idx-n-2,idx-1,idx,idx-n-2,idx,idx-n-1]:mesh.add_index(k)
	mesh.generate_normals()
	_piece(parent,mesh.commit(),col)

func _head() -> void:
	shoulder.add_child(head)
	head.position=Vector3(0.,1.414,.058)
	var rows: Array=[]
	var profile:=[[.0,.021,.036,.056],[.012,.051,.056,.043],[.043,.081,.079,.023],
		[.087,.099,.099,.002],[.137,.105,.106,-.004],[.179,.101,.108,-.009],
		[.221,.079,.093,-.012],[.253,.034,.052,-.013],[.26,.002,.003,-.014]]
	for i in profile.size()-1:
		for j in 6:
			var row: Array=[]
			for k in 4:row.append(lerpf(profile[i][k],profile[i+1][k],j/6.))
			rows.append(row)
	_surface(head,rows,"face",PI,60)
	_oval(head,Vector3(0,.141,-.046),Vector3(.113,.128,.093),"5d4535")
	for s: float in [-1.,1.]:
		_oval(head,Vector3(s*.099,.102,-.007),Vector3(.016,.03,.021),"c18a6b")
		_oval(head,Vector3(s*.108,.083,.012),Vector3(.006,.008,.006),"efc586")
		_oval(head,Vector3(s*.084,.195,.019),Vector3(.024,.054,.041),"635044").rotation.z=s*.51
	_surface(head,[[.146,.115,.141,-.025],[.161,.124,.143,-.025],[.195,.122,.128,-.028],
		[.229,.106,.113,-.03],[.251,.08,.084,-.033],[.275,.003,.003,-.04]],"scarf")
	_oval(head,Vector3(.0,.087,-.138),Vector3(.054,.041,.046),"scarf")
	for s: float in [-1.,1.]:
		_oval(head,Vector3(.051*s,.006,-.147),Vector3(.043,.106,.025),"scarf").rotation.z=s*.42

func build() -> void:
	add_child(shoulder)
	for s: float in [-1.,1.]:
		_limb(self,Vector3(s*.136,.118,.0),Vector3(s*.117,.616,.0),.088,"4c3933")
		_oval(self,Vector3(.14*s,.075,.051),Vector3(.099,.073,.158),"302525")
	_surface(self,[[.346,.294,.237,.0],[.65,.301,.234,.0],[.84,.302,.233,.0]],"453039")
	_surface(shoulder,BODY,"blouse")
	_limb(shoulder,Vector3(0.,1.341,.027),Vector3(.0,1.423,.014),.087,"c88c6a")
	_surface(shoulder,BODY.slice(0,9),"apron",1.24)
	_surface(shoulder,[[.972,.277,.234,.025],[1.026,.272,.229,.025]],"apron")
	for row: Array in [BODY[8],BODY[0]]:
		for i in 16:
			var a:=-1.24+i*.155
			_limb(shoulder,_point(row,a,"apron"),_point(row,a+.155,"apron"),.0045,"f0e2c3")
	for s: float in [-1.,1.]:
		var strap:=_oval(shoulder,Vector3(s*.177,1.317,.12),Vector3(.048,.125,.025),"263153")
		strap.rotation.x=-.96
		_limb(shoulder,Vector3(s*.142,1.261,.205),Vector3(s*.141,1.386,.049),.005,"f0e2c3")
		_limb(shoulder,Vector3(s*.252,1.264,.012),Vector3(s*.325,.996,.128),.101,"blouse")
		var arm:=Node3D.new()
		shoulder.add_child(arm)
		hands.append(arm)
		arm.position=Vector3(s*.325,.996,.128)
		_limb(arm,Vector3.ZERO,Vector3(-s*.041,.053,.138),.081,"blouse")
		_limb(arm,Vector3(-s*.042,.055,.137),Vector3(-s*.083,.08,.26),.057,"c88868")
		_oval(arm,Vector3(-s*.097,.081,.308),Vector3(.054,.033,.067),"d29a78")
		for i in 4:
			var x: float=-s*(.061+i*.021)
			_limb(arm,Vector3(x,.08,.346),Vector3(x-s*.015,.066,.397+.011*sin(i)),.012,"d29877")
		_limb(arm,Vector3(-s*.133,.089,.296),Vector3(-s*.172,.072,.35),.017,"d29978")
	_head()

func watch(player: Vector3) -> void:
	var delta:=player-position
	looking=clampf(atan2(delta.x,delta.z),-.62,.76)

func _process(dt: float) -> void:
	time+=dt
	gesture=maxf(0.,gesture-dt)
	var reach:=sin(gesture*PI)
	head.rotation.y=lerp_angle(head.rotation.y,looking+.039*sin(time*1.2),dt*4.)
	head.rotation.x=-.113+.05*sin(time*1.91)+.164*reach
	shoulder.position.y=.005*sin(time*2.7)
	hands[1].rotation.y=.12+.64*reach
	hands[1].rotation.x=-.19*reach
	hands[0].rotation.x=.049*sin(time*2.)
