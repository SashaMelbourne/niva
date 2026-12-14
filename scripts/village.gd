extends "res://scripts/kit.gd"

const WALL := ["827862","69837c","899094","9d8257","5e797a","a5a08c"]
const TRIM := ["849b98","cadaaf","dae2d5","a7c6ba","cfbea1","b9d1c5"]
const ROOF := ["737473","754c3b","606562","6a7579","754831","4d635c"]
var land
var rng:=RandomNumberGenerator.new()
var p:=Vector3.ZERO
var side:=1.
var lots: Array
var smoke_mat:=ShaderMaterial.new()
var forest

func build(terrain) -> void:
	land=terrain
	lots=land.lots
	rng.seed=16021988
	setup()
	smoke_mat.shader=preload("res://shaders/smoke.gdshader")
	for lot in lots:
		p=Vector3(lot[0],land.at(lot[0],lot[1]),lot[1])
		side=-float(lot[2])
		house(int(lot[3]))
		flush()
	wires()
	stop()
	pond()
	flush()
	forest=preload("res://scripts/trees.gd").new()
	forest.plant(self,land)

func b(x: float,y: float,z: float,dx: float,dy: float,dz: float,col: String,kind:=0,rot:=Vector3.ZERO,solid:=false) -> void:
	box(p+Vector3(x*side,y,z),Vector3(dx,dy,dz),col,kind,rot,solid)

func house(style: int) -> void:
	var wall: String=WALL[style]
	var trim: String=TRIM[style]
	var roof: String=ROOF[style]
	var shop:=style==5
	b(0,.15,0,9,.72,7.36,"868179",3,Vector3.ZERO,true)
	b(0,1.96,0,8.94,3.04,7.27,wall,1,Vector3.ZERO,true)
	for j in 17:
		b(0,3.52+j*.132,0,8.94,.137,7.24-j*.414,wall,1)
	for i in [-1,1]:
		b(0,4.522,i*2.013,10.05,.146,4.94,roof,2,Vector3(i*.561,0,0))
		b(0,3.22,i*4.097,10.02,.16,.12,"595448",1)
		b(0,3.35,i*3.65,9.21,.19,.12,trim)
		for s in [-1,1]:
			b(s*4.48,1.932,i*3.612,.184,3.123,.164,trim)
			b(s*5,4.486,i*2.013,.105,.174,4.98,trim,1,Vector3(i*.561,0,0))
		for j in 11:
			b(j*.972-4.85,4.621,i*2.013,.033,.026,4.87,"6a6661",0,Vector3(i*.561,0,0))
	b(0,5.888,0,10.26,.15,.23,"565852")
	b(-1.81,5.61,1.04,.64,2.184,.522,"864f39",3)
	for j in 8:
		b(-1.81,5.64+j*.142,1.04,.657,.023,.541,"ab9783")
	b(-1.81,6.771,1.04,.795,.166,.681,"554d43",3)
	if style!=0:
		smoke(p+Vector3(-1.81*side,6.87,1.04))
	b(4.5,4.462,0,.088,.876,.744,trim)
	b(4.55,4.466,0,.07,.724,.617,"252b2b",6)
	b(4.596,4.46,0,.071,.752,.051,trim)
	for j in 3:
		var z: float=-2.31+j*2.31
		var lit: bool=style!=0 and (j==1 or shop)
		frame(z,trim,lit,style==0 and j==2)
		for s in [-1,1]:
			var x: float=j*2.69-2.67
			b(x,1.964,s*3.665,1.367,1.832,.085,trim)
			b(x,1.967,s*3.728,1.12,1.574,.052,"d79a5a" if lit else "2c393b",5 if lit else 6)
			b(x,1.972,s*3.777,.064,1.643,.05,trim)
			b(x,2.232,s*3.777,1.238,.077,.05,trim)
			b(x,1.047,s*3.77,1.487,.105,.222,trim)
	# Side porch and steps, weathered planks, door and latch
	b(2.31,1.524,4.561,3.47,2.71,1.95,wall,1,Vector3.ZERO,true)
	b(2.32,3.038,4.614,3.905,.171,2.51,roof,2,Vector3(.142,0,0))
	b(4.082,1.502,4.616,.091,2.29,1.17,"37332b")
	b(4.14,1.472,4.616,.082,2.093,1.03,trim,1)
	b(4.21,1.396,4.936,.121,.046,.183,"362f24")
	for j in 3: b(4.305+j*.328,.156-j*.073,4.595,.398,.49-j*.123,1.578,"716250",1)
	if shop:
		b(4.67,3.345,0,.22,.899,6.08,"424f45")
		letter(p+Vector3(4.801*side,3.362,0),"ПРОДУКТЫ",side*PI/2,.012)
	else:
		b(4.646,2.573,3.329,.078,.405,.586,"1d3946")
		letter(p+Vector3(4.69*side,2.573,3.329),str(7+lots.map(func(l):return float(l[1])).find(p.z)*2),side*PI/2,.006)
		fence(-9.45,1.08)
		fence(5.5,9.45)
		# Loose gate standing at an angle
		for i in 11:
			b(8.7-i*.164,.648,5.49+i*.084,.085,1.323,.148,wall,1,Vector3(0,side*.457,0))
		for s in [-1,1]:
			b(-4.83,.56,s*9.39,26.67,.156,.121,"6b5945",1)
			b(-4.83,.96,s*9.39,26.67,.154,.121,"655445",1)
			for j in 12:
				b(8.4-j*2.37,.587,s*9.39,.141,1.597,.155,"695741",1)
			collider(p+Vector3(-4.83*side,.61,s*9.39),Vector3(26.77,1.246,.18))
		# Shed and woodshed
		b(-10.49,1.045,-3.53,6.06,2.574,4.231,"665844",1,Vector3.ZERO,true)
		b(-10.49,2.427,-3.53,6.57,.108,4.943,"63564a",2,Vector3(.17,0,0))
		for j in 5:
			for k in range(10-j):
				var t:=p+Vector3(side*(-7.9+j*.145),.22+j*.241,1.26+k*.28)
				rod(t,t+Vector3(.722*side,0,0),.134,"866c48",7)
	if style==0:
		for j in 4:
			b(6.11,.26,-3.02,1.29,.168,.132,"6d6251",1,Vector3(0,j*.84,0))
		for j in 6:
			b(6.2,.057,1.89+j*.354,1.37,.09,.248,"7d6a53",1,Vector3(0,rng.randf_range(-.034,.046),0))
		# A dark, boarded window is the landmark on the way home
		b(7.7,.74,-5.27,.48,1.436,.534,"594233",2)
		b(7.7,1.462,-5.27,.54,.037,.58,"393c36")

func frame(z: float,trim: String,lit: bool,boarded: bool) -> void:
	b(4.515,1.962,z,.139,1.863,1.434,"443f35")
	b(4.6,1.971,z,.076,1.691,1.281,trim)
	b(4.65,1.971,z,.03,1.498,1.095,"d29c5d" if lit else "243137",5 if lit else 6)
	for s in [-1,1]:
		b(4.683,1.957,z+s*.692,.112,1.944,.112,trim)
		b(4.686,1.921,z+s*.232,.061,1.432,.044,trim)
		b(4.704,2.976,z+s*.357,.135,.087,.804,trim,0,Vector3(s*.183,0,0))
		b(4.691,1.067,z+s*.69,.086,.293,.123,trim)
	b(4.68,2.263,z,.077,.054,1.237,trim)
	b(4.71,2.86,z,.209,.132,1.657,trim)
	b(4.73,1.062,z,.317,.123,1.647,trim)
	if lit:
		var spill:=OmniLight3D.new()
		spill.position=p+Vector3(5.06*side,1.98,z)
		spill.light_color=Color("ffb16d")
		spill.light_energy=1.35
		spill.omni_range=3.85
		spill.light_specular=.36
		spill.distance_fade_enabled=true
		spill.distance_fade_begin=65.
		add_child(spill)
	if boarded:
		for j in 2:
			b(4.816,1.71+j*.41,z,.082,.217,1.786,"796953",1,Vector3(.203-j*.384,0,0))

func fence(start: float,end: float) -> void:
	var x:=p.x+8.74*side
	var middle:=(start+end)*.5
	var y: float=land.at(x,p.z+middle)
	for i in range(int((end-start)/.164)):
		var z:=start+i*.164
		if i==18 and side>0:continue
		var h:=rng.randf_range(1.19,1.45)
		var rot:=Vector3(rng.randf_range(-.06,.06),0,.072*sin(z*.729))
		box(Vector3(x,land.at(x,z+p.z)+h*.43,z+p.z),Vector3(.061,h,.145),["716655","736c5c","786956","675844","767064"][i%5],1,rot)
	for i in range(1+int((end-start)/2.1)):
		box(Vector3(x+.06*side,y+.62,p.z+start+i*2.1),Vector3(.164,1.655,.177),"554939",1)
	for h in [.33,.92]:
		box(Vector3(x-.06*side,y+h,p.z+middle),Vector3(.103,.118,end-start),"675749",1)
	collider(Vector3(x,y+.61,p.z+middle),Vector3(.179,1.4,end-start))

func letter(pos: Vector3,title: String,yaw: float,scale_text: float) -> void:
	var label := Label3D.new()
	label.position=pos
	label.rotation.y=yaw
	label.text=title
	label.font_size=42
	label.outline_size=0
	label.pixel_size=scale_text
	label.modulate=Color("f9ecc6")
	label.shaded=true
	add_child(label)

func wires() -> void:
	var prev:=Vector3.ZERO
	for j in range(-5,6):
		var z:=float(j)*27.-6.
		var x:=3.71+smoothstep(12.,65.,absf(z))*(6.*sin(.071*z)+3.*cos(.042*z))
		var foot:=Vector3(x,land.at(x,z),z)
		var top:=foot+Vector3(.125,7.73,0)
		rod(foot,top,.143,"99948b",3)
		collider(foot+Vector3(0,3.8,0),Vector3(.29,7.6,.29))
		rod(top+Vector3(-1.,0,0),top+Vector3(1.,0,0),.056,"45413c")
		rod(top+Vector3(0,-1.,0),top+Vector3(-1.31,-.54,0),.046,"555452")
		box(top+Vector3(-1.365,-.553,0),Vector3(.54,.155,.244),"676861")
		box(top+Vector3(-1.365,-.63,0),Vector3(.439,.057,.198),"ffcb84",5)
		for line in [-1,0,1]:
			var shift:=Vector3(line*.789,.203,0)
			rod(top+shift,top+Vector3(shift.x,0,0),.064,"373a33")
			if prev!=Vector3.ZERO:
				var a:=prev+shift
				for k in range(1,13):
					var factor:=k/12.
					var b2:=prev.lerp(top,factor)+shift-Vector3.UP*(.794*4*factor*(1.-factor))
					rod(a,b2,.013,"232622",10)
					a=b2
		prev=top

func stop() -> void:
	p=Vector3(-6.5,land.at(-6.5,26),26)
	side=1.
	b(0,.06,0,3.11,.25,5.32,"898780",3)
	b(-1.23,1.38,0,.23,2.76,4.71,"729196",3,Vector3.ZERO,true)
	for s in [-1,1]:
		b(-.38,1.38,2.26*s,1.85,2.76,.18,"77959a",3,Vector3.ZERO,true)
	b(0,2.86,0,3.25,.211,5.187,"89857c",3)
	b(-.636,.683,0,.51,.159,3.793,"705844",1,Vector3.ZERO,true)
	for s in [-1,1]: b(-.625,.4,s*1.52,.343,.584,.162,"423a30")
	b(1.58,2.982,0,.162,.542,3.994,"344f59")
	letter(p+Vector3(1.67,2.982,0),"БЕРЁЗОВКА",PI/2,.008)
	b(1.17,1.605,-3.01,.066,3.27,.066,"717575")
	b(1.17,2.84,-3.01,.61,.8,.059,"324b76")
	b(1.17,2.89,-3.05,.491,.553,.027,"e6e1d3")
	b(1.17,2.885,-3.075,.355,.215,.025,"253340")

func pond() -> void:
	for j in 59:
		var theta:=rng.randf()*TAU
		var clump:=Vector3(56.+21.76*cos(theta),0.,-72.+13.92*sin(theta))
		if absf(clump.x-56.)<2.:continue
		for k in 21:
			var base:=clump+Vector3(rng.randf_range(-1.,1.),-.33,rng.randf_range(-.78,.78))
			var tip:=base+Vector3(.158,rng.randf_range(.85,1.91),.082)
			rod(base,tip,.014,"8e804e")
			if k%3==0:rod(tip-Vector3.UP*.176,tip,.031,"5f452d")
	for i in 29:
		box(Vector3(56,.24,-64+i*.262),Vector3(2.27,.108,.246),"76634f",1,Vector3(0,rng.randf_range(-.013,.013),0))
	for i in 4:
		for dx in [-1,1]:
			rod(Vector3(56+dx,-1.7,-64+i*2),Vector3(56+dx,.549,-64+i*2),.118,"49392c",7)
	collider(Vector3(56,.13,-60.4),Vector3(2.28,.302,7.615))

func smoke(pos: Vector3) -> void:
	var particles:=GPUParticles3D.new()
	var pm:=ParticleProcessMaterial.new()
	pm.direction=Vector3(.49,1,.119)
	pm.initial_velocity_min=.69
	pm.initial_velocity_max=.95
	pm.gravity=Vector3(.193,-.014,.042)
	pm.spread=12
	pm.scale_min=.51
	pm.scale_max=1.08
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.11,.5,1.])
	ramp.colors=PackedColorArray([Color(1,1,1,.17),Color.WHITE,Color(1,1,1,.42),Color.TRANSPARENT])
	var tex:=GradientTexture1D.new()
	tex.gradient=ramp
	pm.color_ramp=tex
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.71,1.73)
	quad.material=smoke_mat
	particles.draw_pass_1=quad
	particles.process_material=pm
	particles.position=pos
	particles.amount=39
	particles.lifetime=6.
	particles.preprocess=5.
	particles.visibility_aabb=AABB(Vector3(-2,-2,-2),Vector3(13,11,7))
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
