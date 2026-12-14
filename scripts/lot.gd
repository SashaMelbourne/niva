# Metres in plot space. +X faces the street on either side of the road.
extends RefCounted

const SLATE:=11
const SEAM:=12
const BRICK:=13
const BOARDS:=14
const LOG:=15
const VERTICAL:=16
const GLASS:=17
const EARTH:=18
const RIBBED:=19
const SHEET:=20

var v
var id: int
var origin: Vector3
var mirror: float
var rng:=RandomNumberGenerator.new()
var panels: SurfaceTool
var wood:="77644f"

func _init(village,index: int) -> void:
	v=village
	id=index
	var plot: Array=v.lots[id]
	origin=Vector3(plot[0],v.land.at(plot[0],plot[1]),plot[1])
	mirror=-float(plot[2])
	rng.seed=1234+id*197

func world(q: Vector3) -> Vector3:
	return origin+Vector3(q.x*mirror,q.y,q.z)

func ground(x: float,z: float) -> float:
	return v.land.at(origin.x+x*mirror,origin.z+z)-origin.y

func b(x: float,y: float,z: float,dx: float,dy: float,dz: float,col: String,kind:=0,rot:=Vector3.ZERO,solid:=false) -> void:
	v.box(world(Vector3(x,y,z)),Vector3(dx,dy,dz),col,kind,rot*Vector3(1.,mirror,mirror),solid)

func patch(x: float,z: float,dx: float,dz: float,dirt: float,shade: float) -> void:
	v.land.yard_patch(world(Vector3(x,0,z)),Vector2(dx,dz)*.5,dirt,shade)

func block(x: float,y: float,z: float,dx: float,dy: float,dz: float) -> void:
	v.collider(world(Vector3(x,y,z)),Vector3(dx,dy,dz))
	patch(x,z,dx,dz,0.,.77)

func rod(a: Vector3,end: Vector3,r: float,col: String,kind:=0) -> void:
	v.rod(world(a),world(end),r,col,kind)

func beam(a: Vector3,end: Vector3,w: float,col: String,kind:=0,h:=-1.) -> void:
	var axis:=world(end)-world(a)
	if axis.length_squared()<.00001:return
	var up:=Vector3.UP if absf(axis.normalized().y)<.97 else Vector3.RIGHT
	var rot:=Basis.looking_at(axis,up)
	v.box(world((a+end)*.5),Vector3(w,h if h>0. else w,axis.length()),col,kind,rot.get_euler())

# A plot's non-rectangular pieces share a single draw. UVs are in metres,
# with the vertical axis of roof textures following the run of rainwater.
func face(points: Array,normal: Vector3,horizontal: Vector3,col: String,kind: int) -> void:
	if not panels:
		panels=SurfaceTool.new()
		panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: Vector3=normal.normalized()*Vector3(mirror,1.,1.)
	var u:=horizontal.normalized()
	var across:=normal.normalized().cross(u)
	if across.y<0.:across=-across
	var a: Vector3=world(points[1])-world(points[0])
	var b2: Vector3=world(points[2])-world(points[0])
	var reverse:=a.cross(b2).dot(n)>0.
	for i in range(1,points.size()-1):
		for j in ([0,i+1,i] if reverse else [0,i,i+1]):
			var q: Vector3=points[j]
			panels.set_uv(Vector2(q.dot(u),q.dot(across)))
			panels.set_uv2(Vector2(kind,0.))
			panels.set_normal(n)
			panels.set_color(Color(col).srgb_to_linear())
			panels.add_vertex(world(q))

func flush() -> void:
	if panels:
		panels.generate_tangents()
		v.batch(panels.commit(),[[Transform3D.IDENTITY,Color.WHITE,SHEET]])
		panels=null

func _axis(turn: bool) -> Vector3:
	return Vector3.BACK if turn else Vector3.RIGHT

# Roof dimensions exclude overhangs. A hip shortens both ends of the ridge.
# The optional break makes the lower pair of pitches steeper on mansards.
func roof(center: Vector3,length: float,width: float,rise: float,hip: float,paint: String,
		kind: int,edge: String,gable: String,turn:=false,over:=.42,mansard:=false) -> void:
	var u:=_axis(turn)
	var z:=_axis(not turn)
	var l:=length*.5+over
	var w:=width*.5+over
	var crest:=center+Vector3.UP*rise
	var foot:=center-Vector3.UP*(over*rise/(width*.5))
	var ridge:=maxf(.08,l-hip)
	var knee:=foot.lerp(crest,.705)
	for s: float in [-1.,1.]:
		var bottom:=foot+z*s*w
		var kink:=knee+z*s*w*.66
		var top:=kink if mansard else crest
		var r:=l if mansard else ridge
		face([bottom-u*l,bottom+u*l,top+u*r,top-u*r],Vector3.UP+z*s*(top.y-foot.y)/absf((top-bottom).dot(z)),u,paint,kind)
		beam(bottom-u*l,bottom+u*l,.105,edge,0,.165)
		if mansard:
			face([kink-u*l,kink+u*l,crest+u*l,crest-u*l],Vector3.UP+z*s*(crest.y-knee.y)/(w*.66),u,paint,kind)
			beam(kink-u*l,kink+u*l,.083,paint)
		if hip>.001:
			var a:=foot+u*s*l
			var apex:=crest+u*s*ridge
			face([a-z*w,a+z*w,apex],Vector3.UP+u*s*(crest.y-foot.y)/hip,z,paint,kind)
			beam(a-z*w,a+z*w,.114,edge,0,.16)
			for k: float in [-1.,1.]:beam(a+z*w*k,apex,.103,paint)
		else:
			var end:=center+u*s*(length*.5+.002)
			var outline: Array=[end-z*w-Vector3.UP*(center.y-foot.y),end+z*w-Vector3.UP*(center.y-foot.y)]
			if mansard:outline.append(end+z*w*.66+Vector3.UP*(knee.y-center.y))
			outline.append(end+Vector3.UP*rise)
			if mansard:outline.append(end-z*w*.66+Vector3.UP*(knee.y-center.y))
			face(outline,u*s,z,gable,VERTICAL)
			for k: float in [-1.,1.]:
				var end_shift:=u*k*l
				beam(bottom+end_shift,top+end_shift,.119,edge,0,.17)
				if mansard:beam(kink+end_shift,crest+end_shift,.119,edge,0,.15)
	beam(crest-u*(ridge+.075),crest+u*(ridge+.075),.19,paint,0,.128)
