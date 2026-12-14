# Tour of the actual village at the gameplay angle. Only the framing and
# the starting phases of the evening routines are set for the recording.
extends SceneTree
var game
var frame:=0
var cuts: Array=[]

func _initialize() -> void:
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("_plan")

func lot(i: int) -> Vector3:
	var p: Array=game.land.lots[i]
	return Vector3(p[0],game.land.at(p[0],p[1]),p[1])

func window(i: int) -> Vector3:
	return game.village.rooms[i].position+Vector3(.14,1.453,0.)

func _plan() -> void:
	var home:=lot(0)
	var tea:=window(1)
	var kitchen:=window(4)
	cuts=[
		[0,home+Vector3(10.,1.02,2.1),home+Vector3(6.7,1.55,1.),13.5,9.8],
		[73,lot(2)+Vector3(-3.04,1.4,-1.7),lot(2)+Vector3(.58,1.73,.67),20.,15.4],
		[150,tea+Vector3(.24,.23,.78),tea+Vector3(.04,.11,.08),7.52,4.76],
		[201,tea+Vector3(.02,.07,.07),tea,2.92,2.38],
		[344,lot(1)+Vector3(7.84,1.5,.9),lot(1)+Vector3(4.,1.5,.29),14.7,12.61],
		[420,window(0)+Vector3(.16,.06,.23),window(0),3.7,2.73],
		[514,lot(9)+Vector3(3.82,1.,-.57),lot(9)+Vector3(5.72,1.59,1.15),18.6,13.7],
		[590,kitchen+Vector3(.02,.12,.19),kitchen-Vector3(0.,0.,.07),3.47,2.82],
		[682,lot(7)+Vector3(3.68,1.99,1.72),lot(7)+Vector3(1.11,1.73,.39),12.1,18.3],
		[765]
	]
	game.village.rooms[1].clock=8.2-201./30.
	game.village.rooms[0].clock=20.4-420./30.

func _process(_dt: float) -> bool:
	if cuts.is_empty():return false
	if frame==66:game.car.hold_for_driver(true)
	if frame>=cuts[1][0]:cuts.pop_front()
	var c: Array=cuts[0]
	var t:=smoothstep(float(c[0]),float(cuts[1][0]),frame)
	game.photo_center=c[1].lerp(c[2],t)
	game.zoom=lerpf(c[3],c[4],t)
	game.cam.size=game.zoom
	if frame==755:
		game.muted_for_exit=true
		if game.audio:game.audio.silence()
		print("HOUSES PASS")
	frame+=1
	return false
