extends RefCounted

var rng:=RandomNumberGenerator.new()
var st: SurfaceTool
var grove: Dictionary={}

var kit
var foliage:=ShaderMaterial.new()
var land

func branch(a: Vector3,b: Vector3,r: float,end: float,sides: int) -> void:
	var axis:=(b-a).normalized()
	var left:=axis.cross(Vector3.FORWARD).normalized()
	var back:=left.cross(axis)
	for i in sides:
		var t:=TAU*i/sides
		var u:=TAU*(i+1)/sides
		var n:=cos(t)*left+sin(t)*back
		var m:=cos(u)*left+sin(u)*back
		st.set_normal((m+n).normalized())
		st.set_uv(Vector2(r,a.y))
		st.add_vertex(a+n*r)
		st.add_vertex(a+m*r)
		st.add_vertex(b+n*end)
		st.add_vertex(b+n*end)
		st.add_vertex(a+m*r)
		st.add_vertex(b+m*end)

func twig(base: Vector3,dir: Vector3,r: float,depth: int) -> void:
	var tip:=base+dir
	branch(base,tip,r,r*.49,4 if depth>1 else 3)
	if depth==0:return
	var axis:=dir.normalized()
	for i in 3:
		var skew:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.47,.72),rng.randf_range(-1.,1.))
		var growth:=(axis+skew*.97+Vector3.UP*.2).normalized()*dir.length()*rng.randf_range(.43,.88)
		twig(tip if i==0 else base.lerp(tip,rng.randf_range(.35,.94)),growth,r*.47,depth-1)

func tree() -> ArrayMesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=Vector3.DOWN*.31
	var lean:=rng.randf_range(-.093,.091)
	for i in 12:
		var q:=prev+Vector3(lean+rng.randf_range(-.19,.19),.8,rng.randf_range(-.139,.139))
		var r:=.218-i*.0171
		branch(prev,q,r,r-.016,8)
		if i>=2:
			var a:=i*2.39
			var reach:=rng.randf_range(1.46,2.38)*(1.-.049*i)
			twig(q,Vector3(cos(a)*reach,.31+reach*rng.randf(),sin(a)*reach),r*.397,3)
		prev=q
	return st.commit()

func grass() -> ArrayMesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 17:
		var a:=rng.randf()*TAU
		var n:=Vector3(sin(a),0,cos(a))
		var p:=n*rng.randf_range(.01,.24)-Vector3.UP*.032
		var h:=rng.randf_range(.116,.47)
		var w:=n.cross(Vector3.UP)*rng.randf_range(.011,.026)
		st.set_normal((Vector3.UP+n*.52).normalized())
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p-w)
		st.add_vertex(p+w)
		st.add_vertex(p+n*h*.48+Vector3.UP*h)
	return st.commit()

func add_tree(x: float,z: float,sz: float,birch: bool) -> void:
	var pos:=Vector3(x,land.at(x,z),z)
	var key:=Vector3i(floori(x/48),floori(z/48),rng.randi()%4)
	if not grove.has(key): grove[key]=[]
	var transform:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*sz),pos)
	grove[key].append([transform,Color("d4d0bc" if birch else "51473b").srgb_to_linear(),8])
	if sz>.54:
		kit.collider(pos+Vector3(0,1.63,0),Vector3(.34*sz,3.8,.34*sz))

func plant(builder,terrain) -> void:
	kit=builder
	foliage.shader=preload("res://shaders/vegetation.gdshader")
	foliage.set_shader_parameter("concrete_tex",kit.material.get_shader_parameter("concrete_tex"))
	foliage.set_shader_parameter("wheel_marks",terrain.traces.atlas)
	land=terrain
	rng.seed=341
	var species: Array=[tree(),tree(),tree(),tree()]
	for lot in land.lots:
		# Keep the approach to the pickup sign and the cutaway clear of branches.
		var shop: bool=lot==land.lots[10]
		add_tree(lot[0]-lot[2]*6.47,lot[1]-5.82,.94,true)
		add_tree(lot[0]+lot[2]*6.43,lot[1]+(17.2 if shop else 6.84),1.13,false)
		add_tree(lot[0]+lot[2]*(17.5 if shop else 12.75),lot[1]+6.24,.79,true)
	for pt in [Vector2(5,-13),Vector2(-4.3,12),Vector2(7.84,6.61),Vector2(11,-5),Vector2(-5.4,-9.6),Vector2(-8,-11.2)]:
		if builder.get_parent().survival and pt.y< -9. and pt.x<0.:pt.y-=4.2
		add_tree(pt.x,pt.y,rng.randf_range(.74,1.13),true)
	for i in 2150:
		var x:=rng.randf_range(-215.,215.)
		var z:=rng.randf_range(-215.,215.)
		if maxf(absf(x),absf(z))<135. and (absf(x)<28. or absf(x-104)<24. or rng.randf()<.71):continue
		if Vector2((x-56.)/25.,(z+72.)/17.).length()<1. or land.surface(x,z).x>.01:continue
		add_tree(x,z,rng.randf_range(.64,1.54),rng.randf()<.62)
	for key in grove:
		kit.batch(species[key.z],grove[key]).material_override=foliage
	var weeds:=grass()
	for cx in range(-9,9):
		for cz in range(-9,9):
			var entries: Array=[]
			for i in (1400 if abs(cx)<6 and abs(cz)<6 else 480):
				var x: float=(cx+rng.randf())*24.
				var z: float=(cz+rng.randf())*24.
				if land.surface(x,z).x>.15:continue
				var yard: Color=land.yard.get_pixel(int((x+220.)*land.WIDTH/440.),int((z+220.)*land.WIDTH/440.))
				if yard.r>.37 or yard.g>.63:continue
				var sy:=rng.randf_range(.61,1.66)*(.9+.49*cos(z*.74)*sin(x*.38))
				var pos:=Vector3(x,land.at(x,z),z)
				if pos.y< -1.27: continue
				var tint:=Color(["918263","86724e","756c47","716c4a","968461"][rng.randi()%5]).srgb_to_linear()
				var tr:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.,sy,1.)),pos)
				entries.append([tr,tint,9])
			kit.batch(weeds,entries,true).material_override=foliage
	grove.clear()
