# Tool coordinates and IK targets share the driver's local frame (+Z forward).
extends "res://scripts/kit.gd"

var props: Dictionary={}
var current: Node3D
var pivot:=Node3D.new()

func prop(id: String) -> void:
	var start:=get_child_count()
	flush()
	var tool:=Node3D.new()
	pivot.add_child(tool)
	for mesh in get_children().slice(start):mesh.reparent(tool,false)
	props[id]=tool

func build() -> void:
	setup()
	add_child(pivot)
	material.set_shader_parameter("focus",Vector3(250,0,250))
	rod(Vector3(0,0,-.17),Vector3(0,0,.499),.023,"a97442",15)
	box(Vector3(0,0,.446),Vector3(.073,.112,.123),"535455",2)
	box(Vector3(0,-.076,.445),Vector3(.045,.117,.15),"81807a",2)
	box(Vector3(0,-.138,.444),Vector3(.015,.03,.165),"c9c6ba")
	prop("axe")
	rod(Vector3(0,0,-.092),Vector3(0,0,.325),.018,"975c32",15)
	box(Vector3(0,0,.282),Vector3(.053,.184,.064),"655b52",2)
	box(Vector3(0,-.081,.282),Vector3(.062,.04,.067),"afada2")
	prop("hammer")
	rod(Vector3(0,0,-.238),Vector3(0,0,.139),.019,"a9adae",2)
	rod(Vector3(-.081,0,.12),Vector3(.08,0,.12),.036,"c8c0ab",2)
	rod(Vector3(0,0,-.235),Vector3(0,0,-.043),.025,"b34e2c")
	prop("wrench")
	rod(Vector3(0,0,-.26),Vector3(0,0,1.34),.018,"a7a69b",2)
	rod(Vector3(0,0,-.278),Vector3(0,0,-.082),.069,"df6326")
	rod(Vector3(0,0,.27),Vector3(.01,.21,.27),.017,"252b2b")
	rod(Vector3(-.143,.21,.27),Vector3(.109,.21,.27),.022,"2e302a")
	rod(Vector3(0,-.062,1.32),Vector3(0,.067,1.32),.077,"b3471b")
	box(Vector3(0,.05,1.26),Vector3(.297,.033,.204),"db6626")
	for angle in 4:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,angle*.76)*.237
		rod(Vector3(0,-.055,1.32)-v,Vector3(0,-.055,1.32)+v,.004,"a8b999")
	prop("trimmer")
	for s in [-1.,1.]:
		var tilt:=Vector3(0,0,.164*s)
		box(Vector3(.092*s,-.019,0),Vector3(.194,.015,.243),"773427",1,tilt)
		box(Vector3(.093*s,0,0),Vector3(.173,.025,.225),"ead9ac",0,tilt)
		for j in 17:
			box(Vector3(.091*s,.015,(j-8)*.011),Vector3(.117+.014*sin(j),.002,.003),"624631",0,tilt)
	prop("diary")
	rod(Vector3.ZERO,Vector3(0,-.21,.12),.013,"b48242",15)
	rod(Vector3(0,-.225,.115),Vector3(0,-.237,.151),.038,"c9b380")
	prop("spoon")
	rod(Vector3(0,-.17,0),Vector3(0,.021,0),.133,"597977",2)
	rod(Vector3(0,.02,0),Vector3(0,.035,0),.139,"adb1aa")
	rod(Vector3(0,.036,0),Vector3(0,.049,0),.112,"b89341")
	prop("bucket")
	rod(Vector3(0,0,-.17),Vector3(0,0,2.52),.013,"d29857")
	rod(Vector3(0,0,-.17),Vector3(0,0,.24),.029,"49382a")
	rod(Vector3(0,0,2.52),Vector3(0,-1.85,2.86),.004,"efdcb5")
	rod(Vector3(0,-1.85,2.86),Vector3(0,-1.72,2.86),.023,"e13819")
	prop("pole")
	rod(Vector3(0,0,-.61),Vector3(0,0,.66),.022,"a4763c")
	box(Vector3(0,0,.771),Vector3(.58,.064,.37),"436881")
	box(Vector3(0,.067,.623),Vector3(.58,.15,.035),"38576b")
	box(Vector3(0,0,.965),Vector3(.59,.051,.041),"b1b8c2")
	prop("shovel")
	box(Vector3(0,0,0),Vector3(.56,.379,.45),"b88349",16)
	for side in [-1,1]:box(Vector3(side*.21,0,0),Vector3(.041,.395,.464),"553e27")
	prop("box")
	visible=false

func place(id: String,pos: Vector3,rot:=Vector3.ZERO) -> void:
	current=props[id]
	current.visible=true
	pivot.position=pos
	pivot.rotation=rot

func apply(d,id: String,t: float,f: float) -> void:
	visible=true
	for p in props.values():p.visible=false
	var rig=d.rig
	var bones: Skeleton3D=rig.bones
	if id=="sleep":
		d.rotation.y=0.
		var rot:=Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,PI)
		var origin: Vector3=d.home.position+Vector3(-3.29,1.143+.007*sin(t*4.),1.226)-d.position
		rig.model.transform=Transform3D(rot.scaled(Vector3.ONE*rig.SCALE),origin)
		return
	var seated:=id in ["read","sit"]
	var kneel:=id in ["tires","heat","feed","breed","kid","milk","body"]
	var hip:=Vector3(0.,.528 if kneel else .861,-.064)
	var phase:=TAU*f*3.
	var swing:=sin(phase)
	var bend:=.39 if kneel else .15
	var right:=Vector3(-.258,1.02,.428)
	var left:=Vector3(.239,.977,.388)
	var turn:=0.
	if seated:
		hip=Vector3(-.14,.638,.578)
		bend=.145+.035*sin(t*1.72)
		right=Vector3(-.271,.95,.931)
		left=Vector3(.161,.89,.954)
		if id=="read":
			place("diary",Vector3(-.046,1.009+.01*sin(t*2.),.945),Vector3(-.64,0,0))
			left=pivot.transform*Vector3(.185,0,.012)
			right=pivot.transform*Vector3(-.185,0,.012)
	elif id=="catch":
		var cast:=.26+.23*smoothstep(.71,.91,f)+.027*swing
		place("pole",Vector3(-.18,1.116,.476),Vector3(-cast,.054*sin(t),0))
		right=pivot.position
		left=pivot.transform*Vector3(0,0,.207)
	elif id=="snow":
		var lift:=smoothstep(.19,.62,fposmod(f*3.,1.))-smoothstep(.76,1.,fposmod(f*3.,1.))
		bend=.24+.21*(1.-lift)
		place("shovel",Vector3(-.038,.78+.157*lift,.402),Vector3(.83-lift*.51,.32*lift,0))
		right=pivot.transform*Vector3(0,0,-.38)
		left=pivot.transform*Vector3(0,0,.058)
	elif id in ["load","unload","shift","stack","timber","seedling"]:
		bend=.16+.18*absf(swing)
		place("box",Vector3(0,.92+swing*.19,.39),Vector3(0,.38*sin(phase),0))
		left=pivot.transform*Vector3(.276,-.06,0)
		right=pivot.transform*Vector3(-.276,-.06,0)
	elif id=="wood":
		var u:=fposmod(f*2.,1.)
		var down:=smoothstep(.283,.561,u)-smoothstep(.69,1.,u)
		bend=.08+down*.472
		hip.y-=.105*down
		place("axe",Vector3(0,1.63-.625*down,.326+.063*down),Vector3(-1.06+1.419*down,0,0))
		right=pivot.position+Vector3(-.052,0,0)
		left=pivot.transform*Vector3(.045,0,.118)
	elif id=="mow":
		turn=sin(f*TAU*4.)*.52
		place("trimmer",Vector3(-.096,.957,.164),Vector3(.677,turn,0))
		right=pivot.position
		left=pivot.transform*Vector3(.121,.211,.27)
	elif id in ["house","fence","body"]:
		var strike:=smoothstep(.22,.56,fposmod(f*3.,1.))-smoothstep(.64,.99,fposmod(f*3.,1.))
		var y:=1.52 if id=="house" else (.654 if id=="body" else .974)
		place("hammer",Vector3(-.084,y+.173*(1.-strike),.306+.111*strike),Vector3(-1.+1.172*strike,0,0))
		right=pivot.position
		left=Vector3(.213,y-.076,.602)
	elif id in ["tires","plugs"]:
		bend=.546
		var y:=.413 if kneel else .974
		place("wrench",Vector3(-.079,y,.506),Vector3(.33,0,swing*.87))
		right=pivot.position
		left=Vector3(.161,y+.061,.542)
	elif id=="cook":
		place("spoon",Vector3(.31+.104*sin(phase),1.747,.525+.062*cos(phase)))
		left=pivot.position
		right=Vector3(-.16,1.288,.388)
	elif id in ["feed","milk"]:
		place("bucket",Vector3(0,.701,.54),Vector3(.62+.749*smoothstep(.16,.53,f),0,0))
		right=pivot.transform*Vector3(-.16,0,0)
		left=pivot.transform*Vector3(.16,0,0)
	else:
		right=Vector3(-.051,.862+.146*swing,.506+.089*cos(phase))
		left=Vector3(.174,.86,.625)
	if id!="mow":
		bones.reset_bone_poses()
		bones.set_bone_pose_position(rig.indices.hips,hip/rig.SCALE)
	rig._rotate("spine",Vector3.RIGHT,bend)
	rig._rotate("chest",Vector3.UP,turn*.61)
	rig._rotate("neck",Vector3.RIGHT,.29 if id=="read" or kneel else .122)
	rig._rotate("head",Vector3.UP,.085*sin(t*2.))
	for s: float in [1.,-1.]:
		var suffix:="_L" if s>0. else "_R"
		if id!="mow":
			var foot:=Vector3(.16*s,.089,.111*s)
			if seated:foot+=Vector3(-.14,0,.874)
			rig.reach_local("thigh"+suffix,"calf"+suffix,"foot"+suffix,foot/rig.SCALE,Vector3(.54*s,.26,1.))
		var goal:=right if s<0. else left
		rig.reach_local("upperarm"+suffix,"forearm"+suffix,"hand"+suffix,goal/rig.SCALE,Vector3(.72*s,-.89,-.64))
		rig._orient(rig.indices["hand"+suffix],Vector3(-.46*s,-.14,.79))
		for finger in ["index","middle","ring","pinky"]:
			for j in range(1,4):rig._rotate(finger+"_0"+str(j)+suffix,Vector3.RIGHT,-.49)
