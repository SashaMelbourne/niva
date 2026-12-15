extends "res://scripts/lot.gd"

# Built to the same street line. Each address has its own wall dimensions,
# eaves, ridge, roof layout, paint, casing and window spacing.
const DESIGNS:=[
	# length, width, eaves, rise, hip, ridge along street, material, wall, gable, trim, roof, street windows
	[8.75,6.56,3.06,2.52,0.,false,LOG,"998475","807e70","92b5b4","83857e",3],
	[7.2,8.94,3.56,2.21,2.93,true,BOARDS,"8bb2a6","91aea2","e7e1c3","667875",4],
	[7.44,10.36,3.36,2.29,3.02,true,BOARDS,"a2523b","984c37","f4e4c4","777d6d",5],
	[10.33,7.53,4.14,3.21,0.,false,LOG,"916e4d","837459","c2cec1","666963",4],
	[7.18,7.23,2.87,1.93,3.64,false,BRICK,"cebea0","ac916b","5b8f94","804c3a",3],
	[9.74,7.3,3.71,2.43,0.,false,BOARDS,"d1cdb9","8ca6af","ac6551","8e9293",3],
	[6.39,5.86,2.76,2.04,0.,true,LOG,"827566","807a6e","9f9982","73706c",3],
	[7.8,6.69,3.05,3.04,0.,false,BOARDS,"738eab","798f9e","ece0bf","5e7671",3],
	[8.88,8.76,3.38,1.73,2.31,true,BRICK,"b57554","aaa889","e0daba","735043",4],
	[9.66,6.48,3.32,2.74,0.,false,BOARDS,"73a29b","7c9f96","e8d5a5","737976",3],
	[8.98,7.66,3.3,1.05,2.22,true,BOARDS,"d9c198","97b3af","e2e4d7","5e7973",3]
]
const FABRICS:=["79544a","617960","954336","42665c","735672","a05b3f","64594a","62689d","7e433d","53827b"]
var depth: float
var width: float
var eave: float
var wall: String
var trim: String
var paint: String
var tin: int
var active: bool
var shop: bool
var front:=true
var sign_face:=1.

# Mirror the window joinery on both end walls and on the long sides.
func detail(x: float,y: float,z: float,dx: float,dy: float,dz: float,col: String,kind:=0,angle:=0.) -> void:
	if front:b(x*sign_face,y,z,dx,dy,dz,col,kind,Vector3(angle,0,0))
	else:b(z,y,x*sign_face,dz,dy,dx,col,kind,Vector3(0,0,-angle))

func window(x: float,y: float,z: float,w: float,h: float,lit: bool,ornate:=false,shutters:=false,room:=false) -> void:
	var lintel:=y+h*.5+.103
	var sill:=y-h*.5-.066
	var sash:="dccfb3" if id in [0,4,5,6,9] else trim
	if room:
		for s: float in [-1.,1.]:
			detail(x+.054,y,z+s*(w*.5+.039),.251,h+.18,.096,sash)
			detail(x+.053,y+s*(h*.5+.046),z,.248,.111,w+.17,trim)
	else:
		detail(x+.04,y,z,.11,h+.31,w+.31,"443c30")
		detail(x+.104,y,z,.068,h+.22,w+.22,trim,14)
		if shop or h<.9:
			detail(x+.148,y,z,.036,h,w,"e8ae69" if lit else "344348",5 if lit else 6)
		else:
			var pattern: int=(id+roundi(absf(z)*2.))%3
			detail(x+.148,y,z,.036,h,w,FABRICS[id],(22 if lit else 25)+pattern)
	var panes:=3 if w>1.06 else 2
	for j in range(1,panes):
		detail(x+.175,y,z+w*(float(j)/panes-.5)*(1.917 if room else 1.),.045,h,.042,sash)
	detail(x+.18,y+h*(.399 if room else .192),z,.05,.058,w+.056,sash)
	if not room and id in [2,3,6,7]:detail(x+.174,y-h*.16,z,.032,.031,w,sash)
	detail(x+.174,sill,z,.264,.098,w+.41,trim,14)
	detail(x+.191,lintel,z,.217,.117,w+.46,trim)
	for s: float in [-1.,1.]:
		var edge:=z+s*(w*.5+.062)
		detail(x+.17,y,edge,.084,h+.34,.096,trim)
		if shutters:
			detail(x+.113,y,z+s*(w*.75+.175),.079,h+.16,w*.46,trim,16)
			for k: float in [-.34,.34]:
				detail(x+.163,y+k*h,z+s*(w*.75+.175),.046,.077,w*.45,"685b4c")
		if ornate:
			detail(x+.206,sill-.085,edge,.063,.208,.111,trim)
			detail(x+.237,lintel+.122,edge,.048,.115,.115,sash,0,PI*.25)
			detail(x+.21,lintel+.155,z+s*w*.267,.098,.077,w*.61,trim,0,s*.245)
	if ornate:
		detail(x+.18,sill-.137,z,.074,.114,w+.22,trim)
		for j in 7:
			detail(x+.223,sill-.181,z+(j-3)*w/7.,.055,.084,.084,sash,0,PI*.25)
		detail(x+.221,lintel+.253,z,.087,.148,.148,trim,0,PI*.25)
	if id==0 and sign_face>0. and front and z>1. and h>1.1:
		v.flush()
		var before: int=v.get_child_count()
		for j in 2:detail(x+.263,y-.31+j*.426,z,.066,.192,w+.52,"897052",14,.174-j*.39)
		v.flush()
		for part in v.get_children().slice(before):part.reparent(v.home.boards,false)
	if id==6 and z<0.:
		detail(x+.23,y,z,.062,.17,w+.56,"645444",14,.28)

func lamp(x: float,y: float,z: float,energy: float) -> void:
	var spill:=OmniLight3D.new()
	spill.position=world(Vector3(x,y,z))
	spill.light_color=Color("ffb36e")
	spill.light_energy=energy
	spill.omni_range=3.65
	spill.light_specular=.28
	spill.distance_fade_enabled=true
	spill.distance_fade_begin=61.
	spill.distance_fade_length=13.
	v.add_child(spill)

func build() -> void:
	var plan: Array=DESIGNS[id]
	depth=plan[0]*.5
	width=plan[1]*.5
	eave=plan[2]
	var rise: float=plan[3]
	var turn: bool=plan[5]
	var cladding: int=plan[6]
	wall=plan[7]
	trim=plan[9]
	paint=plan[10]
	tin=SEAM if id in [1,4,7,8,10] else SLATE
	active=id not in [0,6]
	shop=id==10
	var base:=.85 if id in [3,5] else (.24 if id in [0,6] else .46)
	b(0.,(base-.33)*.5,0.,depth*2.+.13,base+.33,width*2.+.12,"968f85",3)
	block(0.,eave*.5-.1,0.,depth*2.+.07,eave+.22,width*2.+.06)
	var occupied:=id in [1,2,5,7,9]
	var y:=base+(eave-base)*.506
	var h:=minf(1.47,(eave-base)*.485)
	if occupied:
		b(-mirror*1.17,(base+eave)*.5,0.,depth*2.-2.34,eave-base,width*2.,wall,cladding)
		for s: float in [-1.,1.]:
			b(mirror*(depth-1.17),(base+eave)*.5,s*(width-.054),2.34,eave-base,.108,wall,cladding)
	elif cladding==LOG:
		log_walls(base)
	else:
		b(0.,(base+eave)*.5,0.,depth*2.,eave-base,width*2.,wall,cladding)
	for s: float in [-1.,1.]:
		b(s*(depth+.041),base+.072,0.,.157,.148,width*2.+.22,trim if id!=6 else wood,14)
		b(0.,base+.072,s*(width+.04),depth*2.+.27,.146,.119,trim if id!=6 else wood)
		for k: float in [-1.,1.]:
			if cladding!=LOG:b(depth*s,(base+eave)*.5,k*width,.17,eave-base,.17,trim,16)
		if id in [3,5]:
			b(0.,.428,width*s,depth*2.+.03,.82,.162,"733f32" if id==5 else wood,16)
			for j in [-1.96,1.96]:
				b(j,.473,s*(width+.09),.627,.394,.071,trim)
				b(j,.473,s*(width+.135),.51,.293,.051,"22201c",6)
	var over:=.53 if id in [0,3,9] else .385
	var fascia: String=trim if id not in [0,4,6] else "766958"
	roof(Vector3(0,eave,0),2.*(width if turn else depth),2.*(depth if turn else width),rise,plan[4],paint,tin,fascia,plan[8],turn,over,id==7)
	for f: bool in [true,false]:
		front=f
		var distance:=depth if f else width
		var span:=width if f else depth
		for s: float in [-1.,1.]:
			sign_face=s
			var count: int=plan[11] if f else (4 if depth>4.6 else 3)
			if f and s<0.:count=maxi(2,count-1)
			var pitch:=2.*(span-.35)/count
			var opening:=minf(1.16,pitch*.583)
			var extra:=.06 if cladding==LOG else 0.
			for j in count:
				var pos: float=(j-(count-1)*.5)*pitch
				if not f and s>0. and pos>.0:continue
				if shop and f:continue
				if id==8 and not f and j==0:continue
				var lit:=active and ((j+id+(1 if not f else 0))%3==0 or shop)
				var room:=occupied and f and s==mirror and j==floori(count*.5)
				var w:=minf(1.67,pitch-.48) if room else opening
				if room:interior(pos,y,base,w,h)
				window(distance+extra,y,pos,w,h,lit,id in [1,2,3,9] or (id==0 and f),id==4 or (id==9 and f),room)
			var band:=eave-.19
			detail(distance+.06,band,0.,.148,.105,span*2.+.14,trim)
			if id in [1,5,9]:
				detail(distance+.062,band-.126,0.,.1,.084,span*2.,trim,14)
			if plan[4]==0. and f!=turn:
				var dormer:=id==7 or id==3
				if dormer:
					for k in [-.72,.72]:window(distance,eave+rise*.36,k,.991,1.257,active and k>0.)
				else:
					window(distance,eave+rise*.32,0.,.72,.841,false)
				if id==5 or id==9:
					for j in range(-10,11):
						detail(distance+.145,eave+.013,j*.246,.076,.172,.172,trim,0,.785)
	if id in [1,2]:mezzanine()
	if shop:storefront()
	else:
		porch()
		b(depth+.184,2.39,width-.27,.097,.325,.472,"193846")
		v.letter(world(Vector3(depth+.24,2.39,width-.27)),str(7+id*2),mirror*PI/2.,.005)
		if active:lamp(depth+.83,1.92,(float(plan[11]-1)*.5-id%3)*1.31,1.24)
	if id!=8:chimney(rise)
	if id in [0,1,2,3,5,7,8,9]:
		gutters(turn,over,rise)
	if id in [0,3,7,9]:aerial(eave+rise)
	flush()

# Leave an actual aperture on the camera-facing end of an occupied house.
# The continuous collision volume keeps the building exterior-only.
func interior(z: float,y: float,base: float,w: float,h: float) -> void:
	var x:=mirror*(depth-.056)
	for s: float in [-1.,1.]:
		var edge:=z+s*w*.5
		var span:=absf(width*s-edge)
		b(x,(base+eave)*.5,(edge+width*s)*.5,.112,eave-base,span,wall,BOARDS)
		var top:=eave if s>0. else base
		var height:=absf(top-y)-h*.5
		b(x,top-s*height*.5,z,.112,height,w,wall,BOARDS)
	var room:=preload("res://scripts/evening.gd").new()
	room.position=world(Vector3(mirror*depth,base,z))
	v.add_child(room)
	room.setup(id,w,h,y-base,FABRICS[id])
	v.rooms.append(room)
	lamp(depth*mirror+.49*mirror,y,z,.78)

func log_walls(base: float) -> void:
	var rows:=roundi((eave-base)/.228)
	var step:=(eave-base)/rows
	b(0.,(base+eave)*.5,0.,depth*2.-.1,eave-base,width*2.-.1,"503e32")
	for j in rows:
		var y:=base+(j+.49)*step
		var extensions:=rng.randf_range(.173,.259) if j+1<rows else -.075
		var c:=Color(wall).darkened(rng.randf_range(0.,.144)).to_html(false)
		for s: float in [-1.,1.]:
			rod(Vector3(-depth-extensions,y,s*(width-.058)),Vector3(depth+extensions,y,s*(width-.058)),step*.59,c,LOG)
			rod(Vector3(s*(depth-.058),y,-width-extensions),Vector3(s*(depth-.058),y,width+extensions),step*.59,c,LOG)

func mezzanine() -> void:
	var w:=1.995 if id==2 else 1.24
	var h:=1.497 if id==2 else 1.255
	var x:=depth-.14
	b(x-1.42,eave+h*.46,0.,2.84,h*1.08,w*2.,wall,BOARDS)
	roof(Vector3(x-1.42,eave+h,0.),2.84,w*2.,1.04,0.,paint,tin,trim,wall,false,.23)
	front=true
	sign_face=1.
	var count:=3 if id==2 else 2
	for j in count:
		window(x,eave+h*.48,(j-(count-1)*.5)*w*.605,w*.401,h*.61,false,false)
	b(x+.121,eave+h-.062,0.,.144,.101,w*2.+.16,trim)
	b(x+.128,eave+h+.44,0.,.094,.265,.265,trim,0,Vector3(.785,0.,0.))

func porch() -> void:
	# Open stoops and glazed lean-tos share the same entrance from the yard.
	var open:=id in [3,4,7,9]
	var x:=depth-.303
	var length:=x+(.17 if id in [0,6] else 1.85)
	var mid:=x-length*.5
	var span:=1.73 if open else (2.43 if id in [1,5,8] else 1.975)
	var z:=width+span*.5-.045
	var high:=minf(eave-.165,3.015)
	if id==0:v.home.threshold=world(Vector3(x,.476,z))
	b(mid,.18,z,length,.59,span,"78634e",14)
	var y:=high-.19
	b(mid,high,z,length+.486,.147,span+.54,paint,2,Vector3(.158,0.,0.))
	b(mid,y,z+span*.5+.208,length+.478,.15,.117,trim)
	if open:
		for i in 4:
			var post:=x-i*length/3.
			b(post,high*.5,z+span*.47,.124,high-.28,.124,trim,16)
			for k: float in [-1.,1.]:
				beam(Vector3(post,high-.85,z+span*.47),Vector3(post+.41*k,high-.22,z+span*.47),.076,trim)
		for i in range(1,roundi(length*5.)):
			b(x-.2*i,.865,z+span*.475,.059,.815,.072,trim)
		b(mid,1.321,z+span*.475,length+.18,.088,.15,trim)
		b(x-1.02,1.51,width+.1,1.13,2.1,.135,"513c30",16)
		b(x-1.4,1.45,width+.208,.144,.05,.083,"24292a")
		block(mid,.51,z,length,1.07,span)
	else:
		b(mid,high*.5,z,length,high-.143,span,wall if id!=0 else "726353",VERTICAL,Vector3.ZERO,true)
		b(x+.034,1.477,z,.124,2.17,1.174,trim)
		b(x+.104,1.459,z,.073,1.993,.997,"625647" if id in [0,6] else "495f5b",VERTICAL)
		b(x+.169,1.467,z+.358,.094,.048,.161,"403f36")
		front=false
		sign_face=1.
		var count:=2 if id in [0,6] else 4
		for j in count:
			var at:=mid+(j-(count-1)*.5)*(length-.18)/count
			window(z+span*.5,1.697,at,(length-.22)/count-.22,1.026,active and j==2)
		if active:
			b(x+.19,2.584,z,.176,.111,.285,"ffc57a",5)
			lamp(x+.437,2.4,z,1.09)
	for j in 3:
		b(x+.154+j*.312,.186-j*.062,z,.343,.412-j*.111,1.46,wood,14)
	block(x+.465,.126,z,.922,.319,1.46)
	if id in [3,7,9]:
		for s: float in [-1.,1.]:
			b(x+.88,.461,z+.72*s,.093,1.044,.092,trim)
			beam(Vector3(x,1.36,z+.72*s),Vector3(x+.922,.983,z+.72*s),.079,trim)

func storefront() -> void:
	const Sign=preload("res://scripts/shop_sign.gd")
	front=true
	for s: float in [-1.,1.]:
		sign_face=s
		b(s*(depth+.15),1.43,0.,.196,2.37,1.41,"e8e4d8",16)
		b(s*(depth+.26),1.78,0.,.05,1.27,1.084,"f5ce92",5)
		b(s*(depth+.31),1.77,0.,.036,.35,.55,"286558")
		v.letter(world(Vector3(s*(depth+.34),1.77,0.)),"Открыто",s*mirror*PI/2.,.0028,false)
		b(s*(depth+.352),1.223,.48,.091,.35,.045,"545751")
		b(s*(depth+.55),.134,0.,1.31,.379,3.78,"9b9285",3,Vector3.ZERO,true)
		b(s*(depth+1.35),.032,0.,.34,.235,2.04,"aca595",3,Vector3.ZERO,true)
		b(s*(depth+.94),2.749,0.,1.99,.153,6.53,"496e6c",2)
		for k: float in [-1.,1.]:
			window(depth,1.64,2.19*k,1.79,1.48,true)
			b(s*(depth+1.79),1.36,2.941*k,.102,2.696,.102,"557775")
		b(s*(depth+1.924),3.074,0.,.115,.897,6.53,"345854")
		v.letter(world(Vector3(s*(depth+1.999),3.074,0.)),"ПРОДУКТЫ",s*mirror*PI/2.,.012,false)
		lamp(s*(depth+.93),2.3,0.,2.32)
	# The long wall is visible from the bend even at the fixed isometric angle.
	for x in [-1.77,1.77]:b(x,2.96,width+.235,.051,.48,.434,"4c4547")
	b(0.,2.96,width+.49,5.08,.88,.182,"522755")
	b(0.,2.96,width+.596,4.99,.815,.066,"920971",5)
	Sign.face(v,world(Vector3(0.,2.96,width+.637)),0.,4.57,Sign.NAMEPLATE,true)
	# Two faces on the metal bracket over the street entrance.
	b(depth+1.91,2.96,3.514,.134,.31,.69,"93968d")
	b(depth+1.89,2.96,3.232,.189,.624,.086,"879187")
	b(depth+1.91,2.96,4.28,.157,.913,.913,"aa157c")
	for s: float in [-1.,1.]:
		Sign.face(v,world(Vector3(depth+1.91+s*.085,2.96,4.28)),s*mirror*PI/2.,1.,Sign.BLADE,true)

func chimney(rise: float) -> void:
	var x: float=[-1.55,-.77,-1.24,.91,-.76,-1.31,-.27,-1.51,.0,-1.58,.73][id]
	var z: float=[.915,-2.14,2.268,-.63,.367,1.05,1.63,-.69,0.,.814,-2.05][id]
	var top:=eave+rise+.58
	var height:=rise+.69
	b(x,top-height*.5,z,.535,height,.486,"8b533c" if id%3!=1 else "cbc6ae",BRICK)
	b(x,top-.153,z,.666,.203,.582,"69564a",BRICK)
	b(x,top-.047,z,.71,.07,.622,"52493d")
	b(x,top-.006,z,.437,.035,.347,"24231b")
	if id in [0,1,7]:
		for k: float in [-1.,1.]:b(x+.233*k,top+.13,z,.031,.27,.39,"574e47")
		b(x,top+.29,z,.731,.046,.64,"6c736e",2,Vector3(.153,0,0))
	if active:v.smoke(world(Vector3(x,top+.135,z)))

func gutters(turn: bool,over: float,rise: float) -> void:
	var u:=_axis(turn)
	var a:=_axis(not turn)
	var span:=depth if turn else width
	var end:=width if turn else depth
	var h:=eave-over*rise/span-.081
	for s: float in [-1.,1.]:
		var start:=a*(span+over+.068)*s+Vector3.UP*h
		rod(start-u*(end+over),start+u*(end+over),.066,"736f63")
		var elbow:=start+u*(end-.21)
		var down:=elbow-a*s*over-Vector3.UP*.438
		rod(elbow,down,.062,"726f62")
		rod(down,Vector3(down.x,.285,down.z),.067,"807c6d")

func aerial(h: float) -> void:
	var mast:=Vector3(-depth+.55,h+1.865,.073)
	rod(mast-Vector3.UP*2.15,mast,.026,"504d41")
	rod(mast-Vector3.BACK*.74,mast+Vector3.BACK*.74,.018,"888680")
	for j in 6:
		var c:=mast+Vector3.BACK*(j*.233-.6)
		rod(c-Vector3.RIGHT*(.30+j*.069),c+Vector3.RIGHT*(.3+j*.069),.014,"888680")
	for s: float in [-1.,1.]:
		rod(mast-Vector3.UP*.37,mast+Vector3(1.1,-3.04,s*1.42),.006,"56534b")
