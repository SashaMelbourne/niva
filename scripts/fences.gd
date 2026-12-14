extends "res://scripts/lot.gd"

enum { PICKET, BOARD, MESH, STEEL, RAIL }
const WIRE:=21
const STREET:=8.74
const ENDS:=9.39
const REAR:=-17.84
const STYLES:=[
	# Road, between neighbours, height, paint, posts, gate
	[PICKET,BOARD,1.08,"8d806c","604e3c","63867e"],
	[PICKET,MESH,1.24,"649487","52534b","487975"],
	[BOARD,PICKET,1.43,"897360","786755","865042"],
	[BOARD,RAIL,1.56,"75634d","5d4936","687976"],
	[STEEL,MESH,1.67,"4a6f60","614638","4a7060"],
	[MESH,BOARD,1.26,"7b837c","865441","885346"],
	[PICKET,RAIL,.95,"746a57","5b5243","7a7263"],
	[STEEL,PICKET,1.63,"774337","774e38","744437"],
	[BOARD,STEEL,1.49,"789093","52463c","536e77"],
	[PICKET,MESH,1.15,"669995","61796a","4c7473"]
]

var style: Array
var worn: bool
var gate: String
var pole: String

func build() -> void:
	style=STYLES[id]
	worn=id in [0,6]
	gate=style[5]
	pole=style[4]
	# The driveway follows the baked lane. The wicket has its own posts
	# beside the two swinging leaves, never a crossbar over the road.
	run(Vector2(STREET,-ENDS),Vector2(STREET,-.21),style[0],style[2],style[3])
	run(Vector2(STREET,5.48),Vector2(STREET,ENDS),style[0],style[2],style[3])
	for s: float in [-1.,1.]:
		var color: String=wood if style[1]!=STEEL else style[3]
		run(Vector2(STREET,s*ENDS),Vector2(REAR,s*ENDS),style[1],1.28 if style[1]!=STEEL else 1.62,color)
	run(Vector2(REAR,-ENDS),Vector2(REAR,ENDS),RAIL if id%2==0 else BOARD,1.22,"796b55")
	wicket()
	for s: float in [-1.,1.]:gate_leaf(s)
	flush()

func _at(q: Vector2,offset: float) -> Vector3:
	return Vector3(q.x,ground(q.x,q.y)+offset,q.y)

func _post(q: Vector2,h: float,span: float,metal: bool) -> void:
	var y:=ground(q.x,q.y)
	var tilt:=rng.randf_range(-.044,.044) if worn else 0.
	b(q.x,h*.5+y-.096,q.y,span,h+.192,span,pole,0 if metal else VERTICAL,Vector3(tilt,0,0))
	b(q.x,y+h,q.y,span+.022,.044,span+.022,"4c493f" if metal else "91826b",0,Vector3(.09,0,0))

func run(a: Vector2,end: Vector2,type: int,h: float,color: String) -> void:
	var delta:=end-a
	var along:=delta.normalized()
	var out:=Vector2(along.y,-along.x)
	var across:=Vector3(along.x,0.,along.y)
	var normal:=Vector3(out.x,0.,out.y)
	var count:=ceili(delta.length()/(2.79 if type==RAIL else 2.45))
	var metal:=type==MESH or type==STEEL
	var rot:=Vector3(0.,atan2(along.x,along.y),0.)
	var mid:=a.lerp(end,.5)
	# One continuous collider for each stretch, inset from the tips of the slats.
	block(mid.x,ground(mid.x,mid.y)+.43,mid.y,absf(delta.x)+.115,h+.91,absf(delta.y)+.115)
	for j in count+1:
		var q:=a.lerp(end,float(j)/count)
		_post(q,h+.108 if not metal else h+.065,.072 if metal else .124,metal)
		if j==count:break
		var r:=a.lerp(end,float(j+1)/count)
		var d:=q.distance_to(r)
		var loose:=worn and type!=MESH and j==1
		var sag:=.19 if loose else (.055 if worn else .014)
		for y: float in [.29,h-.205]:
			var rail:=.08 if not metal else .039
			var start:=_at(q,y)-normal*.058
			var finish:=_at(r,y)-normal*.058
			if type==RAIL:
				rod(start-across*.109,finish+across*.101,rail*.58,color,LOG)
			else:
				beam(start,finish,rail,pole,0,rail*1.35)
		if type==RAIL:continue
		if metal:
			var base:=.062 if type==MESH else .038
			var m: int=WIRE if type==MESH else RIBBED
			face([_at(q,base),_at(r,base),_at(r,h),_at(q,h)],normal,across,color,m)
			if type==STEEL:beam(_at(q,h),_at(r,h),.047,pole)
			continue
		var pick:=type==PICKET
		var number:=roundi(d/(.193 if pick else .162))
		for k in number:
			if loose and k in [3,4]:continue
			if id==6 and rng.randf()<.115:continue
			var f:=(float(k)+.5)/number
			var at:=q.lerp(r,f)
			var breadth:=(d/number)*(.55 if pick else .944)
			var arc:=sin(PI*f)
			var high:=h-sag*arc+rng.randf_range(-.041,.039)*(1.43 if worn else .46)
			if id in [1,9] and pick:high+=.179*arc
			var lean:=(rng.randf_range(-.054,.054) if worn else rng.randf_range(-.012,.012))+.23*sag*cos(f*PI)
			if loose and k==5:lean=.233
			var tint:=Color(color).darkened(rng.randf_range(.0,.214 if worn else .129)).to_html(false)
			var size:=Vector3(.036,high-.065,breadth)
			var tilt:=rot+Vector3(lean,0.,.023*sin(j+f))
			b(at.x,ground(at.x,at.y)+.5*(high+.066),at.y,size.x,size.y,size.z,tint,VERTICAL,tilt)
			if pick and id in [1,9]:
				beam(_at(at,high)-across*breadth*.35,_at(at,high)+across*breadth*.35,breadth*.665,tint,0,.052)

func wicket() -> void:
	var x:=STREET
	var z:=.43
	var y:=ground(x,z)
	var steel: bool=style[0]==STEEL
	var post_h:=1.9 if worn else 2.087
	for k: float in [-.21,1.07,5.48]:
		_post(Vector2(x,k),post_h,.185 if not steel else .143,steel)
	var h:=1.5 if worn else 1.712
	if steel:
		b(x,y+h*.5+.09,z,.065,h,1.077,gate,RIBBED)
	else:
		for j in 8:
			var height:=h+sin(PI*(j+.5)/8.)*.122
			b(x,y+height*.5+.083,z+(j-3.5)*.136,.056,height,.124,gate,VERTICAL)
	block(x,y+.761,z,.141,1.72,1.19)
	for height in [.336,h-.127]:
		b(x-.046,y+height,z,.091,.087,1.11,pole)
		b(x+.042,y+height,z-.312,.026,.057,.509,"37362e")
	beam(Vector3(x-.095,y+.341,z-.475),Vector3(x-.095,y+h-.126,z+.475),.076,pole)
	b(x+.082,y+.96,z+.436,.116,.047,.208,"42413b")
	if id in [0,1,2,3,9]:
		b(x,y+post_h-.031,z,.177,.139,1.78,pole)
		for s: float in [-1.,1.]:
			b(x,y+post_h+.084,z+s*.433,.771,.079,.976,"706558",2,Vector3(s*.23,0,0))
	var mail_y:=ground(x,-.75)+1.08
	b(x+.111,mail_y,-.75,.194,.39,.455,["32586a","416d50","833f31"][id%3])
	b(x+.221,mail_y+.081,-.75,.028,.034,.335,"282921")
	b(x+.128,mail_y+.211,-.75,.265,.042,.511,"64665c",0,Vector3(0.,0.,-.13))
	var sign_y:=y+post_h-.254
	b(x+.132,sign_y,1.067,.044,.243,.338,"214052")
	v.letter(world(Vector3(x+.159,sign_y,1.067)),str(7+id*2),mirror*PI/2.,.0043)

func gate_leaf(s: float) -> void:
	var z:=1.07 if s<0. else 5.48
	var folded: bool=(s<0. and id in [0,1,5,8]) or id==6
	var dir:=Vector3(.211,0.,s*.977) if folded else Vector3(-.975,0.,s*.222)
	var n:=Vector3(dir.z,0.,-dir.x)
	var y:=ground(STREET,z)+.124
	var root:=Vector3(STREET,y,z)+dir*.081
	var end:=root+dir*2.016
	var metal: bool=style[0]==STEEL or id==5
	var h:=1.35 if worn else 1.616
	var angle:=atan2(dir.x,dir.z)
	var mid:=(root+end)*.5
	if metal:
		b(mid.x,y+.5*h,mid.z,.054,h,1.995,gate,RIBBED,Vector3(0.,angle,0.))
	else:
		for i in 14:
			var f:=(i+.5)/14.
			var at:=root.lerp(end,f)
			var sag:=f*.115 if worn else 0.
			b(at.x,y+h*.5-sag,at.z,.052,h,.131 if not worn else .108,gate,VERTICAL,Vector3(.021,angle,0.))
	for k in [.17,h-.19]:
		var p: Vector3=root+Vector3.UP*k
		beam(p+n*.046,end+Vector3.UP*(k-(.115 if worn else 0.))+n*.046,.081,pole)
		beam(p-n*.047,p-n*.047+dir*.586,.035,"403c31",0,.055)
		rod(p-Vector3.UP*.096,p+Vector3.UP*.096,.039,"332e26")
	beam(root+n*.059+Vector3.UP*.201,end+n*.059+Vector3.UP*(h-.273),.079,pole)
	v.collider(world(mid+Vector3.UP*.65),Vector3(.131,h,2.01),Basis(Vector3.UP,angle*mirror))
