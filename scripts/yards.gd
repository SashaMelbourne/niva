extends "res://scripts/lot.gd"

func build(house) -> void:
	rng.seed+=6149
	if id==10:
		patch(5.96,0.,4.7,9.,1.,0.)
		bench(5.34,-3.36,"688078")
		bench(5.34,3.36,"688078")
		shed(-10.52,-5.62,4.7,6.3,true,"737773")
		flush()
		return
	patch(5.72,3.53,1.26,4.52,.88,0.)
	patch(-.67,7.44,12.76,.74,.61,0.)
	if id in [0,2,5,7,9]:
		for i in 12:
			var x:=5.97+.19*sin(i*.344)
			var at:=1.736+i*.353
			if id==0 and i==7:continue
			b(x,ground(x,at)+.045,at,1.27,.079,.311,"96816a" if id!=5 else "887e69",14,Vector3(.0,rng.randf_range(-.047,.048),0.))
	if id!=6:
		bench(5.49 if id!=3 else 5.85,-1.89,house.trim)
		patch(5.98,-1.86,1.18,2.4,.51,0.)
	for k in (6 if id==6 else 3):
		shrub(7.92,-8.59+1.97*k,rng.randf_range(.41,.89))
	match id:
		0:
			shed(-10.52,-3.75,5.63,3.74,false,"77604b")
			stack(-10.57,-1.21,4.55)
			well(6.52,-4.17,"6a7872")
			kennel(4.09,7.91,"80654a")
			barrel(1.46,5.96,"63584a")
			v.garden.build(v,world(Vector3(-9.87,0.,3.12)))
			shrub(5.49,-6.75,1.15)
			outhouse(-15.82,-7.41)
		1:
			greenhouse(-10.59,2.14,6.41)
			beds(-11.,-2.85,7.28,4)
			well(5.91,-7.45,"698a84")
			bench(7.71,7.48,"839888")
			barrel(-6.51,.94,"496c86")
			beds(.6,-6.58,5.81,2)
		2:
			shed(-10.92,-4.24,5.26,4.03,true,"8a5845")
			stack(-10.81,-1.545,4.53)
			bath(-10.,3.17)
			well(6.41,7.81,"994939")
			barrel(4.11,-6.12,"587978")
			clothes(-.5,-7.)
		3:
			shed(-11.89,-3.63,5.95,5.06,false,"736655")
			stack(-11.9,-.424,5.66)
			stack(-1.32,-5.02,6.13)
			outhouse(-15.82,5.41)
			kennel(4.18,7.45,"786950")
			well(-8.99,3.52,"635941")
		4:
			shed(-1.16,-6.33,6.55,3.75,true,"966751")
			beds(-10.7,-3.247,8.48,4)
			greenhouse(-10.76,2.14,6.99)
			barrel(-6.37,2.04,"607e91")
			clothes(-1.72,6.86)
		5:
			greenhouse(-.7,-6.3,6.54)
			beds(-10.51,-3.96,6.55,5)
			bath(-9.4,2.51)
			outhouse(-15.45,7.31)
			well(6.97,7.58,"965442")
		6:
			shed(-9.81,-2.36,5.67,4.61,false,"696354")
			outhouse(-14.97,-6.72)
			barrel(5.45,-3.6,"79523d")
			beds(.08,-5.4,4.76,2,true)
			for i in range(13):
				shrub(rng.randf_range(-4.2,3.81),rng.randf_range(5.8,8.1),rng.randf_range(.53,1.47))
				b(-5.64+i*.047,.06+i*.052,1.47,2.46,.096,.17,"847054",14,Vector3(.0,.56*sin(i*.534),.0))
		7:
			bath(-10.22,-5.23)
			stack(-10.52,-2.58,3.18)
			greenhouse(-10.91,2.41,5.31)
			beds(-.25,-6.42,5.94,3)
			barrel(-7.23,1.69,"464e63")
			kennel(6.58,7.66,"875147")
		8:
			shed(-10.8,-1.71,6.6,4.77,true,"8b5948")
			outhouse(-15.38,-6.52)
			clothes(-9.1,4.79)
			barrel(-7.64,1.63,"426269")
			stack(.24,-5.77,5.47)
			beds(-.55,7.45,5.03,1)
		9:
			shed(-10.65,-4.53,5.17,4.46,false,"717059")
			beds(-10.48,1.064,6.07,3)
			greenhouse(.16,-6.14,6.337)
			kennel(4.04,7.26,"658383")
			well(-8.91,5.67,"6b7970")
			barrel(5.11,-5.28,"68514a")
	flush()

func shed(x: float,z: float,l: float,w: float,garage: bool,col: String) -> void:
	var y:=ground(x,z)
	var h:=2.68 if garage else 2.19
	b(x,y+h*.5-.19,z,l,h+.363,w,col,BRICK if garage else VERTICAL,Vector3.ZERO,true)
	patch(x,z,l,w,.41,.88)
	patch(x+l*.5+1.13,z,2.42,w*.59,.84,0.)
	if garage:
		roof(Vector3(x,y+h,z),l,w,.88,0.,"737373",SLATE,"767164",col,false,.264)
	else:
		b(x,y+h+.021,z,l+.61,.124,w+.58,"726457",2,Vector3(.126,0,0))
		for s: float in [-1.,1.]:b(x,y+h-.156,z+s*w*.496,l,.46,.177,col,VERTICAL)
	var front:=x+l*.5+.054
	for s: float in [-1.,1.]:
		var d:=1.362 if garage else .821
		var m:=z+d*s*.508
		b(front,y+h*.46,m,.099,h*.896,d,"4d615d" if garage else "5d5044",RIBBED if garage else VERTICAL)
		for dy in [.275,h*.812]:
			b(front+.072,y+dy,m,.063,.112,d,"433834")
		if not garage:
			beam(Vector3(front+.086,y+.32,m-d*.45),Vector3(front+.086,y+h*.78,m+d*.45),.074,"826a4c")
		b(front+.13,y+.89,z+.073*s,.085,.153,.045,"37332e")
	if not garage:
		for i in 6:
			b(x-l*.4+i*l*.153,y+1.074,z+w*.506,.086,2.45,.105,"514739",16)
		for j in 3:
			b(x-.64+j*.29,y+.687,z+w*.5+.276,.206,1.654,.081,"998468",16,Vector3(-.32,0.,.07*j))

func stack(x: float,z: float,l: float) -> void:
	var y:=ground(x,z)
	b(x,y+.589,z,l,1.389,.603,"524531",14,Vector3.ZERO,true)
	patch(x,z,l,.97,.45,.83)
	for k: float in [-1.,1.]:
		b(x+k*l*.49,y+.746,z,.122,1.86,.13,"574738",16)
	b(x,y+1.649,z,l+.48,.093,1.226,"746955",2,Vector3(.133,0,0))
	var columns:=floori(l/.186)
	for j in 8:
		for i in columns:
			var q:=x-l*.5+.11+i*.185+.057*(j%2)
			var top:=1.24+.19*sin(i*.51)+.06*cos(i*.177)
			if .177*j>top:continue
			var a:=Vector3(q,y+.125+j*.177,z-.369)
			var end:=a+Vector3(.0,.01,rng.randf_range(.734,.841))
			var r:=rng.randf_range(.078,.106)
			rod(a,end,r,"826649",7)
			rod(end,end+Vector3.BACK*.015,r*.85,["c6a575","a3875e","b69970","d4bc8c"][rng.randi()%4])

func bath(x: float,z: float) -> void:
	var y:=ground(x,z)
	b(x,y+1.025,z,4.27,2.51,3.82,"796452",14,Vector3.ZERO,true)
	patch(x,z,4.27,3.82,.14,.77)
	roof(Vector3(x,y+2.25,z),4.27,3.82,1.19,0.,"83756a",SLATE,"8a7a69","776854",false,.265)
	b(x+2.17,y+1.,z+.589,.088,1.97,1.034,"584333",16)
	b(x+2.181,y+1.395,z-.829,.092,.782,.811,"bda88a")
	b(x+2.255,y+1.395,z-.829,.052,.587,.628,"344548",6)
	rod(Vector3(x-.755,y+2.74,z+.589),Vector3(x-.755,y+3.99,z+.589),.104,"453e35")
	barrel(x+2.59,z-1.6,"65513d")

func outhouse(x: float,z: float) -> void:
	var y:=ground(x,z)
	b(x,y+.961,z,1.39,2.36,1.172,"7a6a55",16,Vector3.ZERO,true)
	b(x,y+2.192,z,1.746,.11,1.462,"737069",2,Vector3(.0,.0,.104))
	b(x+.724,y+.958,z,.066,1.932,.876,"615747",16)
	b(x+.774,y+1.636,z,.054,.209,.207,"262821",0,Vector3(.785,0.,0.))
	beam(Vector3(x+.778,y+.39,z-.387),Vector3(x+.778,y+1.31,z+.379),.081,"86735b")

func kennel(x: float,z: float,col: String) -> void:
	var y:=ground(x,z)
	b(x,y+.381,z,1.271,.812,1.041,col,14,Vector3.ZERO,true)
	roof(Vector3(x,y+.775,z),1.271,1.041,.41,0.,"735545",SLATE,wood,col,false,.134)
	b(x+.659,y+.314,z,.054,.62,.498,"241f19")
	b(x+.88,y+.05,z,.544,.103,.837,wood,14)
	patch(x+.736,z,2.32,1.3,.857,.34)
	barrel(x+1.47,z-.626,"9c9b8a",.133,.176)

func barrel(x: float,z: float,col: String,h:=.892,r:=.283) -> void:
	var base:=Vector3(x,ground(x,z)-.024,z)
	rod(base,base+Vector3.UP*h,r,col)
	for f: float in [.21,.741,.97]:
		var a:=base+Vector3.UP*h*f
		rod(a,a+Vector3.UP*.021,r+.012,"514c41")
	var top:=base+Vector3.UP*h
	rod(top,top+Vector3.UP*.016,r-.023,"303b3c",6)
	if h>.42:block(x,base.y+h*.5,z,r*1.73,h,r*1.73)


func bench(x: float,z: float,col: String) -> void:
	var y:=ground(x,z)
	for s: float in [-1.,1.]:
		b(x,y+.164,z+.689*s,.321,.496,.124,wood,14)
		b(x-.184,y+.68,z+.689*s,.084,.736,.075,wood,16,Vector3(0.,0.,.175))
	for j in 3:
		b(x-.148+j*.148,y+.472,z,.136,.072,1.93,col,14)
		b(x-.167-j*.025,y+.652+j*.144,z,.067,.117,1.924,col,14,Vector3(0.,0.,.175))
	block(x,y+.423,z,.426,.921,1.915)

func well(x: float,z: float,col: String) -> void:
	var y:=ground(x,z)
	for j in 6:
		b(x,y+.061+j*.14,z,1.28,.136,1.284,"8c7354",14)
	b(x,y+.854,z,1.07,.041,1.039,"322f25")
	for s: float in [-1.,1.]:
		b(x,y+1.213,z+s*.569,.118,2.428,.128,col,16)
		b(x+s*.659,y+.846,z,.156,.085,1.46,wood)
		b(x,y+.841,z+s*.656,1.25,.112,.159,wood)
	roof(Vector3(x,y+2.,z),1.656,1.49,.663,0.,col,SEAM,"957d59",col,true,.194)
	rod(Vector3(x,y+1.482,z-.68),Vector3(x,y+1.482,z+.789),.142,wood,LOG)
	rod(Vector3(x,y+1.482,z+.806),Vector3(x,y+1.163,z+.806),.03,"443f36")
	rod(Vector3(x,y+1.163,z+.806),Vector3(x,y+1.163,z+1.062),.034,"473f36")
	rod(Vector3(x+.124,y+1.46,z),Vector3(x+.124,y+.832,z),.014,"443b2b")
	block(x,y+.733,z,1.41,1.88,1.43)
	patch(x,z,2.32,2.41,.84,.16)

func beds(x: float,z: float,length: float,number: int,fallow:=false) -> void:
	for i in number:
		var row:=z+1.209*(i-(number-1)*.5)
		var count:=ceili(length/1.49)
		var piece:=length/count
		for j in count:
			var q:=x-length*.5+piece*(j+.5)
			var y:=ground(q,row)
			var tilt:=atan2(ground(q+piece*.5,row)-ground(q-piece*.5,row),piece)
			b(q,y-.016,row,piece+.013,.231,.812,"4b3930" if not fallow else "655041",EARTH,Vector3(0.,0.,tilt))
			for s: float in [-1.,1.]:
				b(q,y+.046,row+s*.413,piece,.179,.046,wood,14,Vector3(0.,0.,tilt+.046*sin(j) if fallow else tilt))
			for k in 6:
				var stem:=q+piece*(k-2.5)/6.
				var p:=Vector3(stem,ground(stem,row)+.098,row+rng.randf_range(-.248,.248))
				rod(p,p+Vector3(.028,rng.randf_range(.046,.213),-.042),.012,"8b7545")
				if k%3==0:
					rod(p,p+Vector3(.084,.092,.04),.038,"786e38")
		for s: float in [-1.,1.]:
			b(x+s*length*.5,ground(x+s*length*.5,row)+.042,row,.055,.193,.853,"726655")
		patch(x,row,length,.886,.84,.31)
	if not fallow:
		for s: float in [-1.,1.]:
			var p:=Vector3(x+s*(length*.5-.183),ground(x,z)+.034,z)
			rod(p,p+Vector3(-.133*s,1.42,.022),.035,"8d795c")

func greenhouse(x: float,z: float,l: float) -> void:
	var base:=ground(x,z)
	var samples: Array[Vector3]=[]
	samples.append(Vector3(x,base-.17,z+1.36))
	for i in 11:
		var t:=PI*i/10.
		samples.append(Vector3(x,base+.769+1.363*sin(t),z+1.36*cos(t)))
	samples.append(Vector3(x,base-.17,z-1.36))
	var half:=Vector3.RIGHT*l*.5
	var arches:=roundi(l/.935)
	for i in range(1,samples.size()):
		var a:=samples[i-1]
		var b2:=samples[i]
		var n:=Vector3.RIGHT.cross(b2-a).normalized()
		face([a-half,b2-half,b2+half,a+half],n,Vector3.RIGHT,"99aaa2",GLASS)
		for j in arches+1:
			var offset:=half*(float(j)*2./arches-1.)
			rod(a+offset,b2+offset,.028,"6f766d")
		if i in [1,6,11]:rod(b2-half,b2+half,.033,"727666")
	for s: float in [-1.,1.]:
		var points: Array=[]
		for point in samples:points.append(point+half*s)
		face(points,Vector3.RIGHT*s,Vector3.BACK,"8d9f99",GLASS)
		for k in [-.51,.51]:b(x+(l*.5+.026)*s,base+.987,z+k,.061,1.985,.054,"737871")
		b(x+(l*.5+.026)*s,base+1.94,z,.061,.061,1.08,"737871")
	block(x,base+.939,z,l,2.132,2.69)

func clothes(x: float,z: float) -> void:
	var y:=ground(x,z)
	for s: float in [-1.,1.]:
		b(x+2.356*s,y+.896,z,.104,2.487,.105,wood,16,Vector3.ZERO,true)
	var a:=Vector3(x-2.36,y+1.923,z)
	for j in 12:
		var t:=(j+1)/12.
		var q:=Vector3(x-2.36+4.72*t,y+1.923-.229*sin(PI*t),z)
		rod(a,q,.012,"b5aa87")
		a=q
	for j in 4:
		var dx:=(j-1.5)*.903
		var h:=1.116 if j%2==1 else .641
		b(x+dx,y+1.71+dx*dx*.037-h*.5,z,.746,h,.036,["aea18c","7c8e98","935d48","d7cdb5"][j],0,Vector3(.074,0.,dx*.075))

func shrub(x: float,z: float,height: float) -> void:
	var root:=Vector3(x,ground(x,z),z)
	for i in 9:
		var angle:=i*2.399
		var tip:=root+Vector3(cos(angle)*.54,rng.randf_range(.66,1.24),sin(angle)*.56)*height
		rod(root,tip,.017,"614e3a")
		for j in 3:
			var q:=tip+Vector3(.222*cos(angle+j*2.),.256,.246*sin(angle+j*2.))*height
			rod(root.lerp(tip,.624),q,.009,"756147")
			if j==1:
				rod(q-Vector3.UP*.034,q,.032,"a44e2e")
