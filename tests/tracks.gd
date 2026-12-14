extends SceneTree

var marks:=preload("res://scripts/tracks.gd").new()
var failed:=false

func check(result: bool, message: String) -> void:
	if not result:
		push_error(message)
		failed=true

func _initialize() -> void:
	var meadow:=Vector3.ZERO
	var clay:=Vector3(1.,.98,.67)
	var pos:=Vector2(-8.04,-.04)
	# Roll from negative into positive coordinates across two page edges.
	for k in 50:
		marks.contact(0,pos+Vector2.RIGHT*k*.04,Vector2.RIGHT,meadow,.09,.0,1.,1./120.)
	check(marks.at(Vector2(-8.01,-.04)).a>.65,"Missed page edge")
	check(marks.at(Vector2(-7.99,.01)).a>.65,"Missed adjacent page")
	check(marks.at(Vector2(-7.,.3)).a==0.,"Track too wide")
	check(marks.at(Vector2(-7.,-.04)).b<.22,"Meadow sank too deeply")
	var start:=Vector2(7.99,8.)
	marks.lift(0)
	for k in 80:
		marks.contact(0,start,Vector2.RIGHT,clay,1.,0.,1.,1./120.)
	check(marks.at(start).a==0.,"Stationary wheel excavated clay")
	for k in 120:
		marks.contact(0,start,Vector2.RIGHT,clay,1.,1.,1.,1./120.)
	var hole:=marks.at(start)
	check(hole.b>.65 and hole.g>.9,"Wheelspin did not excavate clay")
	marks.lift(0)
	var other:=start+Vector2(112.,112.)
	for k in 8:
		marks.contact(0,other+Vector2.RIGHT*k*.055,Vector2.RIGHT,meadow,.45,0.,1.,1./120.)
	check(marks.at(start)==hole,"Another world tile overwrote a rut")
	check(marks.at(Vector2(64.,64.)).a==0.,"Teleport left a track")
	# A shoe crossing the rolling cache boundary is still one footprint.
	var edge:=Vector2(-16.,16.)
	marks.footprint(edge,Vector2.UP,true,.74)
	for offset in [Vector2(-.02,-.02),Vector2(.02,.02),Vector2(.02,-.02),Vector2(-.02,.02)]:
		var point: Vector2=edge+offset
		var cell:=Vector2i((point/8.).floor())
		var texel:=Vector2i((point*marks.SHOE_PPM).floor())-cell*marks.SHOE_SIZE
		check(marks.soles.has(cell),"Shoe lost at tile boundary")
		if not marks.soles.has(cell):continue
		var data:=marks.soles[cell].get_pixelv(texel)
		var center:=(Vector2(texel)+Vector2.ONE*.5)/marks.SHOE_PPM+Vector2(cell)*8.
		center+=(Vector2(data.r,data.g)-Vector2.ONE*.5)*.5
		check(center.distance_to(edge)<.002 and data.a>.8,"Shoe centre or wetness mismatch")
		check(marks.at(point).a>.5 and marks.at(point).b==0.,"Shoe should flatten grass without making tyre ruts")
	marks.footprint(edge+Vector2(112.,112.),Vector2.RIGHT,false,.05)
	check(marks.at(edge).a>.5,"Distant step overwrote shoe")
	marks.footprint(start,Vector2.UP,true,.2)
	check(marks.at(start).b==hole.b,"Shoe changed a wheel rut")
	if not failed:print("TRACK MAP PASS")
	quit(1 if failed else 0)
