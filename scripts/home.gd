# Cutaway of No. 7. Coordinates are relative to the raised floor.
# Outside, the ordinary house collider always protects pets and vehicles.
extends "res://scripts/kit.gd"

const INDOORS:=8
var shell:=Node3D.new()
var threshold: Vector3
var outside: Vector3
var inside:=false
var near:=false
var worn:=Node3D.new()
var boards:=Node3D.new()
var rng:=RandomNumberGenerator.new()

func scan(player) -> void:
	var p: Vector3=player.position-threshold
	near=absf(p.z)<.86 and (p.x> -1.39 and p.x<0. if inside else p.x>.86 and p.x<1.98)

func cross_door(player) -> void:
	if not inside:outside=player.position
	inside=not inside
	shell.visible=not inside
	visible=inside
	player.collision_mask=INDOORS if inside else 1|4
	player.velocity=Vector3.ZERO
	player.position=threshold+Vector3(-.84,.018,0.) if inside else outside
	player.rotation.y=-PI*.5 if inside else PI*.5
	player.reset_physics_interpolation()
	player.sound.emit("open" if inside else "close")
	near=false

func build(origin: Vector3) -> void:
	setup(preload("res://shaders/interior.gdshader"))
	position=origin+Vector3.UP*.476
	body.collision_layer=INDOORS
	body.collision_mask=0
	visible=false
	rng.seed=417
	# Keep furniture opaque even when standing next to the cut walls.
	material.set_shader_parameter("focus",Vector3(-200,0,200))
	_floor(0.,0.,8.75,6.56)
	_floor(1.95,4.245,4.25,1.93)
	# Walls facing the camera stop at skirting height. Their collision
	# stays full height, leaving an actual opening into the vestibule.
	_wall(-4.29,0.,.17,6.56,true)
	_wall(0.,-3.19,8.75,.18,true)
	_wall(4.29,0.,.17,6.56,false)
	_wall(-1.32,3.21,6.11,.14,false)
	_wall(3.91,3.21,.93,.14,false)
	_wall(-.10,4.24,.15,1.98,true)
	_wall(1.95,5.15,4.25,.134,false)
	_wall(4.01,4.24,.135,1.98,false)
	for x in [1.73,3.45]:
		b(x,.521,3.214,.197,1.04,.21,"835f42",16)
	b(2.59,.015,3.21,1.54,.034,.243,"ab865a",14)
	b(3.97,.018,4.236,.29,.047,1.1,"ae875f",14)
	b(3.47,.021,4.236,.78,.035,1.14,"84745c",29)
	b(.68,.272,4.68,1.29,.544,.58,"736044",14,true)
	b(.68,.56,4.68,1.38,.074,.632,"938264",14)
	for x in [.52,.789]:
		r(x,.794,4.68,.084,.397,"3b3a31")
		b(x,.641,4.78,.17,.134,.32,"30312d")
	# Windows, old mouldings and a shelf with provisions.
	_window(Vector3(-4.16,1.43,-.946),true)
	for x in [.514,2.445]:_window(Vector3(x,1.43,-3.09),false)
	_stove()
	_bed()
	_sideboard()
	_table()
	b(.31,.013,.76,2.45,.024,3.56,"853429",29)
	for i in 45:
		for s in [-1.,1.]:
			b(-.886+i*.054,.017,.76+1.814*s,.021,.015,.091,"bfaa81")
	_icons()
	_keepsakes()
	flush()
	add_child(worn)
	var first:=get_child_count()
	_neglect()
	# Makeshift battens over the draughty back window.
	for j in 3:
		box(Vector3(.514,1.05+j*.32,-2.845),Vector3(1.48,.139,.043),"81583a",1,Vector3(0,0,.11-.12*j))
	flush()
	for item in get_children().slice(first):item.reparent(worn,false)
	# Sepia prints and a stopped clock.
	for x in [-2.89,-2.445]:
		b(x,2.081,-3.061,.406,.527,.072,"53392d")
		b(x,2.081,-3.018,.325,.437,.027,"cdc0a6")
		b(x,2.081,-2.996,.247,.347,.026,"736651",3)
	r(1.58,1.92,-3.051,.275,.14,"48362a",true)
	r(1.58,1.92,-2.973,.234,.02,"e1d4b8",true)
	for i in 12:
		var a:=TAU*i/12.
		b(1.58+.192*sin(a),1.92+.192*cos(a),-2.954,.016,.026,.016,"392e21")
	rod(Vector3(1.58,1.92,-2.936),Vector3(1.45,1.95,-2.936),.014,"28251f")
	rod(Vector3(1.58,1.92,-2.936),Vector3(1.62,1.76,-2.936),.009,"28251f")
	_lamp(Vector3(-2.39,1.611,.038),2.27,4.14,"ffb46e")
	_lamp(Vector3(1.596,2.42,-.19),1.44,4.83,"dfc091")
	_lamp(Vector3(2.46,2.18,4.12),1.03,3.1,"ffcd82")
	flush()

func b(x: float,y: float,z: float,dx: float,dy: float,dz: float,col: String,kind:=0,solid:=false) -> void:
	box(Vector3(x,y,z),Vector3(dx,dy,dz),col,kind,Vector3.ZERO,solid)

func r(x: float,y: float,z: float,radius: float,h: float,col: String,vertical:=false) -> void:
	var q:=Vector3(x,y,z)
	var axis: Vector3=(Vector3.BACK if vertical else Vector3.UP)*h*.5
	rod(q-axis,q+axis,radius,col)

func _floor(x: float,z: float,w: float,d: float) -> void:
	b(x,-.316,z,w,.601,d,"564539",14)
	collider(Vector3(x,-.15,z),Vector3(w,.30,d))
	var n:=roundi(d/.219)
	for i in n:
		var col:=Color("98684b").darkened(rng.randf_range(.0,.215))
		b(x,-.032,z-d*.5+d*(i+.5)/n,w,.064,d/n-.006,col.to_html(false),1)

func _wall(x: float,z: float,w: float,d: float,tall: bool) -> void:
	var h:=2.619 if tall else .416
	collider(Vector3(x,1.3,z),Vector3(w,2.6,d))
	b(x,h*.5,z,w,h,d,"a0997f" if tall else "635344",28 if tall else 14)
	b(x,.145,z,w+.095,.29,d+.095,"657165",14)
	b(x,h,z,w+.076,.084,d+.076,"735c44",14)
	if tall:
		b(x,.474,z,w+.052,.362,d+.052,"7e8d7c",16)
		b(x,.684,z,w+.094,.067,d+.094,"7c6f57",14)

func _window(at: Vector3,side: bool) -> void:
	var normal:=Vector3.RIGHT if side else Vector3.BACK
	var u:=Vector3.BACK if side else Vector3.RIGHT
	box(at,u*1.33+normal*.092+Vector3.UP*1.57,"b5c3b9",16)
	box(at+normal*.058,u*1.158+normal*.046+Vector3.UP*1.393,"547276",26)
	for k in [-1.,1.]:
		box(at+normal*.112+u*k*.194,u*.044+normal*.038+Vector3.UP*1.409,"c8caba")
	box(at+normal*.105+Vector3.UP*.28,u*1.17+normal*.051+Vector3.UP*.048,"c8caba")
	box(at+normal*.088-Vector3.UP*.76,u*1.54+normal*.332+Vector3.UP*.093,"cfccaf")
	rod(at+normal*.14+u*.85+Vector3.UP*.886,at+normal*.14-u*.85+Vector3.UP*.886,.029,"655342")
	for s in [-1.,1.]:
		for i in 5:
			var p: Vector3=at+u*s*(.572+.051*i)+normal*(.154+.037*sin(i*2.))
			box(p,u*.072+normal*.057+Vector3.UP*(1.71+.053*sin(i)),"815948" if i%2 else "8e7453",16)

func _stove() -> void:
	b(-1.29,.774,-2.214,1.578,1.548,1.536,"c1b292",32,true)
	b(-1.29,1.654,-2.25,1.66,.214,1.56,"b4a58c",3)
	b(-1.29,2.091,-2.492,1.194,.8,.936,"bcaf93",3)
	b(-1.29,2.54,-2.492,1.32,.121,1.045,"ddd0ac",3)
	b(-1.29,.817,-1.424,.842,.857,.114,"343536")
	b(-1.29,1.253,-1.368,.973,.064,.272,"575143",2)
	r(-1.041,.998,-1.301,.043,.125,"5b5146",true)
	b(-1.612,.861,-1.308,.054,.507,.062,"483d32")
	b(-1.29,.874,-1.358,.69,.512,.04,"201c1a")
	b(-1.29,.247,-1.398,.62,.178,.139,"544d42")
	b(-1.29,.095,-1.184,1.5,.19,.59,"b7ab96",3)
	for j in 4:
		b(-1.469+j*.12,.675,-1.319,.046,.057,.032,"141414")
	for j in 5:
		var x: float=-1.613+j*.159
		rod(Vector3(x,1.824,-2.056),Vector3(x+.08,1.823,-1.568),.068,"754732",15)
	b(-1.29,.21,-.941,1.435,.032,.492,"3b3a36",2)

func _bed() -> void:
	b(-3.287,.367,2.135,1.36,.652,2.037,"776045",14,true)
	b(-3.287,.681,2.135,1.338,.263,2.018,"d8caab",3)
	b(-3.287,.839,1.964,1.395,.189,1.684,"4d655c",31)
	box(Vector3(-3.32,.972,2.712),Vector3(.986,.12,.58),"d6c6a9",0,Vector3(.068,-.13,.054))
	for s in [-1.,1.]:
		var z: float=2.135+s*1.035
		rod(Vector3(-3.967,1.135,z),Vector3(-2.61,1.135,z),.034,"434033")
		for i in 8:r(-3.967+i*.194,.785,z,.022,.705,"433e32")

func _sideboard() -> void:
	b(2.72,.478,-2.73,2.495,.955,.686,"637768",14,true)
	b(2.72,.994,-2.73,2.589,.095,.8,"cca87a",1)
	for i in 4:
		var x:=1.812+i*.608
		b(x,.491,-2.361,.567,.771,.055,"92a699",16)
		b(x,.491,-2.324,.422,.573,.036,"638173",14)
		r(x+.193,.713,-2.257,.046,.093,"6d5737",true)
	for i in 4:
		var x:=1.792+i*.25
		var h:=.261+sin(i)*.047
		r(x,1.037+h*.5,-2.664,.107,h,["916240","5f7049","984437"][i%3])
		r(x,1.055+h,-2.664,.102,.037,"c7b178")
	b(3.78,.44,1.724,.784,.88,1.739,"73503a",16,true)
	for j in 2:
		var z:=1.312+j*.826
		b(3.365,.424,z,.059,.724,.769,"895e44",16)
		b(3.323,.646,z+.298*(1.-2.*j),.084,.146,.039,"362d25")
	b(3.78,.933,1.724,.84,.115,1.86,"513b2b",14)

func _table() -> void:
	b(-2.817,.764,.0,1.565,.082,1.26,"946b4a",14)
	b(-2.817,.819,.0,1.599,.041,1.296,"7d4938",31)
	collider(Vector3(-2.817,.416,0.),Vector3(1.551,.829,1.26))
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			b(-2.817+.664*s,.386,.522*k,.084,.772,.082,"624832",16)
		b(-2.817+.785*s,.686,0.,.045,.256,1.297,"814336",31)
		b(-2.817,.686,.621*s,1.593,.256,.049,"794439",31)
	b(-1.763,.243,.16,.422,.486,.425,"8d693e",14,true)
	b(-1.763,.52,.16,.464,.068,.461,"a27951",1)
	r(-3.04,.964,-.143,.133,.248,"617c77")
	r(-3.04,1.107,-.143,.149,.038,"405a56")
	r(-3.04,1.156,-.143,.041,.059,"443f33")
	rod(Vector3(-3.128,.977,-.143),Vector3(-3.311,1.086,-.143),.039,"617c77")
	for z in [.378,-.355]:
		r(-2.69,.872,z,.129,.054,"cfccab")
		r(-2.69,.956,z,.079,.141,"eee2be")
		r(-2.69,1.032,z,.068,.009,"645f54")
	r(-2.39,.861,.038,.108,.073,"67543f")
	r(-2.39,1.084,.038,.023,.467,"5a4331")
	b(-2.39,1.308,.038,.26,.238,.257,"edb967",5)
	r(-2.39,1.452,.038,.178,.051,"765437")

func _lamp(at: Vector3,power: float,radius: float,tint: String) -> void:
	var bulb:=OmniLight3D.new()
	bulb.position=at
	bulb.light_color=Color(tint)
	bulb.light_energy=power
	bulb.omni_range=radius
	bulb.light_specular=.36
	bulb.shadow_enabled=radius>4.
	add_child(bulb)

# The corner shelf, frames, woven towel, and unlit hanging lamp.
func _icons() -> void:
	var pose:=Basis(Vector3.UP,PI*.25)
	var base:=Vector3(-3.621,1.51,-2.523)
	var turn:=Vector3(0.,PI*.25,0.)
	box(base,Vector3(1.421,.076,.335),"775234",14,turn)
	for s: float in [-1.,1.]:
		var bracket:=base+pose.x*s*.449
		rod(bracket+pose.z*.097,bracket-Vector3.UP*.316-pose.z*.174,.034,"66462c")
		var center:=base+pose*Vector3(.269*s,.363,-.024)
		var w:=.368 if s<0. else .408
		box(center,Vector3(w+.084,.637,.067),"4d3222",1,turn)
		box(center+pose.z*.042,Vector3(w+.038,.586,.02),"b88a47",0,turn)
		var panel:=MeshInstance3D.new()
		var image:=QuadMesh.new()
		image.size=Vector2(w,.548)
		panel.mesh=image
		panel.rotation=turn
		panel.position=center+pose.z*.055
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=preload("res://assets/home/vladimir.jpg") if s<0. else preload("res://assets/home/spas.jpg")
		mat.albedo_color=Color("dfd0ac")
		mat.roughness=.69
		panel.material_override=mat
		add_child(panel)
		var cloth:=base+pose*Vector3(s*.581,-.143,.172)
		box(cloth,Vector3(.202,.394,.021),"c7b995",3,turn)
		for y in [-.147,-.092,.153]:
			box(cloth+Vector3.UP*y+pose.z*.017,Vector3(.204,.018,.012),"96382a",0,turn)
		for j in 9:
			var fringe:=cloth+pose.x*(j-4)*.0225-Vector3.UP*.187
			rod(fringe,fringe-Vector3.UP*(.074+.014*cos(j)),.005,"b8b195")
	var hook:=base+pose*Vector3(0.,.841,.057)
	var lamp:=base+pose*Vector3(0.,-.047,.305)
	for s in [-1.,1.]:rod(hook,lamp+pose.x*.064*s,.005,"88744d")
	r(lamp.x,lamp.y,lamp.z,.066,.122,"6c2925")
	r(lamp.x,lamp.y+.053,lamp.z,.073,.018,"b48a51")
	r(lamp.x,lamp.y-.068,lamp.z,.052,.025,"89703d")
	_lamp(base+pose*Vector3(0.,.56,1.24),.83,2.38,"ebc184")

func _keepsakes() -> void:
	# A faded wall rug, a worn runner, and a patched foot of the bed.
	b(-4.167,1.699,1.781,.052,1.453,2.56,"73342d",29)
	b(-4.127,2.479,1.781,.05,.056,2.681,"5f4e3b",14)
	for j in 38:
		b(-4.113,.961,.557+j*.066,.017,.106,.019,"988158")
	for j in 7:
		b(-3.29,.944,1.28+j*.06,1.392,.026,.057,["877656","6c5247","704435","594739"][j%4])
	b(2.511,.012,1.59,1.005,.024,3.126,"635748",33)
	# Old television, aerials and a shelf of paperbacks.
	b(3.383,1.411,-2.708,.864,.677,.52,"733f2b",14)
	b(3.383,1.401,-2.436,.793,.579,.059,"302d26")
	b(3.304,1.396,-2.391,.557,.473,.053,"506468",6)
	for i in 2:r(3.681,1.406+.166*i,-2.364,.059,.088,"947857",true)
	for i in 6:b(3.674,1.174+i*.024,-2.394,.129,.012,.021,"997d57")
	for s in [-1.,1.]:
		rod(Vector3(3.38,1.765,-2.713),Vector3(3.383+s*.449,2.349,-2.533),.01,"91886b")
	for j in 9:
		box(Vector3(3.692,1.001+j*.022,1.325),Vector3(.32,.021,.478),"a89c83",3,Vector3(0.,.217*sin(j),0.))
	for j in 4:
		b(3.794,1.038+.094*j,2.071,.511,.088,.632,"70503a" if j%2 else "6c6d55",31)
	b(-4.069,1.85,.231,.273,.056,.71,"75543f",1)
	for i in 9:
		var h:=.242+.031*sin(4.*i)
		var color: String=["604b3d","434e42","785345","997649"][i%4]
		var z:=.019+i*.056
		b(-4.047,1.879+h*.5,z,.194,h,.052,color)
		b(-3.946,1.879+h*.649,z,.01,.023,.042,"ceb47d")
	# A yellowed crossword and pencil left on the oilcloth.
	b(-3.22,.846,.284,.419,.01,.307,"c2b694")
	for j in 9:
		b(-3.219,.854,.181+j*.025,.362,.005,.004,"736149")
		b(-3.07-j*.027,.854,.278,.003,.004,.215,"736149")
	rod(Vector3(-3.4,.86,.472),Vector3(-3.185,.86,.421),.009,"896049")
	# Logs, ash bucket, fallen plaster, and old newspapers on the porch.
	for i in 8:
		var start:=Vector3(-.278+.145*(i%3),.101+.14*floori(i/3.),-2.67)
		rod(start,start+Vector3(.0,.0,.673+.081*sin(i)),.076,"744835",15)
	collider(Vector3(-.136,.236,-2.303),Vector3(.513,.471,.803))
	r(-2.409,.158,-1.538,.173,.316,"666860")
	r(-2.409,.317,-1.538,.181,.019,"878479")
	r(-2.409,.332,-1.538,.147,.009,"3e3a32")
	for i in 80:
		var x:=rng.randf_range(-3.9,3.92)
		var z:=rng.randf_range(-2.922,2.865)
		if absf(x)<2.13 and absf(z)<1.86:continue
		box(Vector3(x,.009,z),Vector3(rng.randf_range(.032,.118),.013,.044),"887a61",3,Vector3(0.,i*.62,0.))
	for i in 6:
		box(Vector3(.73,.014+i*.014,3.64),Vector3(.393,.012,.518),"ad9e7a",3,Vector3(0.,.163*sin(i),0.))


func _neglect() -> void:
	# Several strips of paper have curled away from the lime plaster.
	for x in [-3.34,-2.588,-.416,1.769,3.823]:
		var y:=rng.randf_range(1.012,2.34)
		for j in 8:
			var width:=rng.randf_range(.032,.039)
			var height:=rng.randf_range(.112,.36)
			var col: String=["827767","665e51","645b48"][j%3]
			b(x+j*.032,y-height*.5,-3.092,width,height,.014,col,3)
			box(Vector3(x+j*.032,y-.059,-3.068),Vector3(width,.126,.012),"a39574",3,Vector3(-.25,.04,0.))
	for k in 6:
		var low:=Vector3(1.626+k*.08,.013,1.614+.21*sin(k))
		box(low,Vector3(.167,.007,.264),"a09077",3,Vector3(.025,.485*k,0.))
	# A broken pane and fine webs at the lintel and in the cold stove recess.
	for i in 3:
		var crack:=Vector3(-3.988,1.54,-1.272)
		var issue:=Vector3(.0,(i-1)*.172,.152 if i%2 else -.114)
		rod(crack,crack+issue,.005,"8c9088")
		rod(crack+issue,crack+issue*1.6+Vector3.UP*.067,.004,"919081")
	_web(Vector3(-4.01,2.316,-.19),Vector3.FORWARD*.52,.46)
	_web(Vector3(-.38,1.946,-3.041),Vector3.RIGHT*.48,.603)
	_web(Vector3(3.96,2.52,-3.032),Vector3.LEFT*.79,.571)

func _web(corner: Vector3,across: Vector3,drop: float) -> void:
	var last:=corner+across
	for i in 8:
		var f:=i/7.
		var end:=corner+across*(1.-f)+Vector3.DOWN*drop*f
		rod(corner,end,.0029,"8a857a")
		for n in range(2,7):
			var t:=n/6.
			var a:=corner.lerp(end,t)
			var c:=corner.lerp(last,t)
			var mid:=a.lerp(c,.5)+Vector3.DOWN*.013
			rod(a,mid,.0022,"8a857a")
			rod(c,mid,.0022,"8a857a")
		last=end
