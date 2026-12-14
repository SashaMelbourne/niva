# Recorded with live physics. Only the steering, pedals and camera are scripted.
extends SceneTree
var extra:=.334
var game
var frame:=0
var hit:=-1.
var diagram:=Control.new()
var paint:=CanvasLayer.new()
var snapshots:=OS.get_cmdline_user_args().has("--snapshots")

func _initialize() -> void:
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--approach="):extra=option.trim_prefix("--approach=").to_float()
	game=preload("res://main.tscn").instantiate()
	game.zoom=8.5
	root.add_child(game)
	if DisplayServer.get_name()!="headless":
		root.add_child(paint)
		paint.add_child(diagram)
		diagram.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		diagram.draw.connect(_draw_hulls)

func _process(_dt: float) -> bool:
	if not game.is_node_ready():return false
	var car=game.car
	car.auto_drive=true
	var t:=frame/30.
	var x: float=car.position.x
	var z: float=car.position.z
	var damage=car.damage
	var look:=4.1
	var lane:= -1.1+(3.99+extra)*smoothstep(3.,19.35,z+look)
	lane+=.31*smoothstep(19.8,25.,z+look)
	lane-=1.4*smoothstep(25.,34.,z+look)
	var pole:=3.71+smoothstep(12.,65.,48.)*(6.*sin(48.*.071)+3.*cos(48.*.042))
	lane=lerpf(lane,pole-.48,smoothstep(32.,46.,z+look))
	var aim:=Vector3(lane-x,0,look).normalized()
	var steer: float=(-car.basis.z).signed_angle_to(aim,Vector3.UP)
	var desired:=5.26+5.88*smoothstep(25.,34.,z)
	var gas:=clampf((desired-car.speed)*.43,0.,.85)
	game.zoom=7.1+6.85*smoothstep(.35,2.1,t)-7.38*smoothstep(12.,19.,z)+3.36*smoothstep(23.,31.,z)
	car.command=Vector2(clampf(steer*1.78,-1.,1.),gas if t>1.08 else 0.)
	if z>19.38 and z<20.82:car.command.x=.91
	if z>=20.82 and z<22.02:car.command.x= -.86
	if damage.depth>.12 and hit<0.:hit=t
	if hit>=0.:
		var s:=t-hit
		car.command=Vector2(0.,-.56 if s>1.02 and s<2.66 else (minf(-car.speed*.6,.8) if s>=2.66 and car.speed<-.06 else 0.))
		game.zoom=9.91-6.02*smoothstep(.1,2.9,s)
	if frame%15==0 or (z>18.8 and z<23.):
		print("DRIVE ",t," xy ",Vector2(x,z).snapped(Vector2(.01,.01))," v ",snappedf(car.speed,.01)," marks ",damage.marks," slide ",snappedf(damage.scrape_length,.001)," dent ",snappedf(damage.depth,.001)," lamps ",damage.broken)
	if snapshots and (frame%30==15 or frame in [187,200,215,320,332,355,490]):game._shot("ride"+str(frame))
	if frame==428:
		print("IMPACT m/s=",damage.last_speed," J=",damage.total_work," m=",damage.depth," scrape=",damage.scrape_length)
		if damage.scrape_length>1. and damage.depth>.14 and damage.broken==Vector2(1.,0.):
			print("PREVIEW PASS")
	if frame>=474 and diagram.is_inside_tree():
		diagram.modulate.a=smoothstep(15.8,16.42,t)*(1.-smoothstep(20.24,21.,t))
		diagram.queue_redraw()
	if frame>=647 and not game.muted_for_exit:
		game.muted_for_exit=true
		if game.audio:game.audio.silence()
	frame+=1
	return false

# Illustrate the actual convex pieces from this run only in the review film.
func _draw_hulls() -> void:
	if frame<474:return
	var damage=game.car.damage
	var world: Transform3D=game.car.get_global_transform_interpolated()
	var font:=ThemeDB.fallback_font
	var seen: Dictionary={}
	var hot:=Color("ff9856")
	var white:=Color("fdedce")
	for i in damage.hulls.size():
		var box: AABB=damage.outline[i]
		var verts: PackedVector3Array=damage.hulls[i].shape.points
		for k in 8:
			for bit in [1,2,4]:
				if k&bit:continue
				var j: int=k|bit
				var point:=verts[k]
				var other:=verts[j]
				var centre:=(point+other)*.5
				if seen.has(centre):continue
				seen[centre]=true
				var a: Vector2=game.cam.unproject_position(world*point)
				var b: Vector2=game.cam.unproject_position(world*other)
				var old:=box.get_endpoint(k)
				var end:=box.get_endpoint(j)
				var strain:=maxf(old.distance_to(point),end.distance_to(other))
				var hue:=Color(white,.42)
				if strain>.039:
					hue=hot
					var c: Vector2=game.cam.unproject_position(world*old)
					var d: Vector2=game.cam.unproject_position(world*end)
					diagram.draw_dashed_line(c,d,Color(white,.78),1.6,6.,true,true)
				diagram.draw_line(a,b,hue,2.4 if strain>.039 else 1.12,true)
				if old.distance_to(point)>.03:diagram.draw_circle(a,4.,hot,true,-1.,true)
				if end.distance_to(other)>.03:diagram.draw_circle(b,4.,hot,true,-1.,true)
	var h:=diagram.size.y
	diagram.draw_rect(Rect2(36.,h-139.,725.,106.),Color(.034,.04,.038,.87))
	diagram.draw_rect(Rect2(36.,h-139.,4.,106.),hot)
	diagram.draw_string(font,Vector2(63.,h-102.),"ФОРМА СТОЛКНОВЕНИЙ    /    ПУНКТИР — ДО УДАРА",HORIZONTAL_ALIGNMENT_LEFT,-1,18,white)
	var label:="Удар %.0f км/ч     ·     %.1f кДж     ·     Смятие %.0f см"%[damage.last_speed*3.6,damage.total_work/1000.,damage.depth*100.]
	diagram.draw_string(font,Vector2(62.,h-60.),label,HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color.WHITE)
