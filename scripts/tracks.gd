extends RefCounted

# A sparse map of 8 m squares, one texel every 3.125 cm. Physics samples
# the same B channel as the ground shader. RGBA = tread, clay, rut, crush.
const PPM := 32
const SIZE := 256
const PAD := 2
const EXTENT := SIZE + 2 * PAD
const RING := 14
const MAX_DEPTH := .145
var pages: Dictionary[Vector2i,Image]={}
var changed: Dictionary[Vector2i,bool]={}
var resident: Dictionary[int,Vector2i]={}
var atlas:=Texture2DArray.new()
# One descriptor per 6.25 cm cell. The fragment shader reconstructs the
# full sole at screen resolution, independently from the tyre height map.
const SHOE_PPM:=16
const SHOE_SIZE:=8*SHOE_PPM
var soles: Dictionary[Vector2i,Image]={}
var shoes:=Texture2DArray.new()
var empty_shoe:=Image.create_empty(SHOE_SIZE,SHOE_SIZE,false,Image.FORMAT_RGBA8)
var blank:=Image.create_empty(EXTENT,EXTENT,false,Image.FORMAT_RGBA8)
var focus:=Vector2i(999,999)
var last: Array[Vector2]=[Vector2.INF,Vector2.INF,Vector2.INF,Vector2.INF]
var spin_time: Array[float]=[0.,0.,0.,0.]
var roll: Array[float]=[0.,0.,0.,0.]

func setup() -> void:
	if DisplayServer.get_name()=="headless":return
	var layers: Array[Image]=[]
	layers.resize(RING*RING)
	layers.fill(blank)
	var err:=atlas.create_from_images(layers)
	if err!=OK:push_error("Track map initialisation failed %s"%err)
	layers.fill(empty_shoe)
	err=shoes.create_from_images(layers)
	if err!=OK:push_error("Footprint map initialisation failed %s"%err)

func slot(cell: Vector2i) -> int:
	return posmod(cell.y,RING)*RING+posmod(cell.x,RING)

func upload(center: Vector2) -> void:
	var cell:=Vector2i((center/8.).floor())
	if cell!=focus:
		focus=cell
		# Refill only slots crossing the edge of the GPU window. The CPU
		# copy stays in world coordinates, even after returning to the road.
		for ix in range(-7,7):
			for iy in range(-7,7):
				var key:=cell+Vector2i(ix,iy)
				var index:=slot(key)
				if resident.get(index)!=key:
					if (resident.has(index) and pages.has(resident[index])) or pages.has(key):
						changed[key]=true
					resident[index]=key
	for key in changed:
		var index:=slot(key)
		if resident.get(index)==key:
			atlas.update_layer(pages.get(key,blank),index)
			shoes.update_layer(soles.get(key,empty_shoe),index)
	changed.clear()

func at(p: Vector2) -> Color:
	var cell:=Vector2i((p/8.).floor())
	if not pages.has(cell):return Color(0,0,0,0)
	var texel:=Vector2i((p*PPM).floor())-cell*SIZE+Vector2i(PAD,PAD)
	return pages[cell].get_pixelv(texel)

func footprint(center: Vector2, axis: Vector2, left: bool, wet: float) -> void:
	var direction:=axis.normalized()
	var across:=direction.orthogonal()
	var angle:=roundi(fposmod(direction.angle(),TAU)*255./TAU)
	var pressure:=1+roundi(clampf(wet,0.,1.)*126.)+(128 if left else 0)
	var lo:=Vector2i(((center-Vector2.ONE*.21)*SHOE_PPM).floor())
	var hi:=Vector2i(((center+Vector2.ONE*.21)*SHOE_PPM).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var cell:=Vector2i(x,z)
			var pixel:=(Vector2(cell)+Vector2.ONE*.5)/SHOE_PPM
			var offset:=center-pixel
			if absf(offset.dot(direction))>.195 or absf(offset.dot(across))>.112:continue
			var key:=Vector2i((pixel/8.).floor())
			if not soles.has(key):soles[key]=empty_shoe.duplicate()
			if not pages.has(key):pages[key]=blank.duplicate()
			changed[key]=true
			var local:=cell-key*SHOE_SIZE
			var data:=offset*2.+Vector2.ONE*.5
			soles[key].set_pixelv(local,Color(data.x,data.y,angle/255.,pressure/255.))
			# Flatten blades under the shoe without cutting a wheel rut.
			for i in 2:
				for j in 2:
					var sub:=Vector2i(i,j)
					var rel:=offset-(Vector2(sub)-Vector2.ONE*.5)/PPM
					var r:=Vector2(rel.dot(across)/.078,rel.dot(direction)/.162)
					var crush:=(1.-smoothstep(.72,1.14,r.length()))*.84
					var index:=local*2+sub+Vector2i(PAD,PAD)
					var value:=pages[key].get_pixelv(index)
					if crush>value.a:
						value.a=crush
						pages[key].set_pixelv(index,value)

func lift(i: int) -> void:
	last[i]=Vector2.INF
	spin_time[i]=0.

func contact(i: int, p: Vector2, axis: Vector2, soil: Vector3, coating: float,
		slip: float, load_ratio: float, dt: float) -> void:
	if not last[i].is_finite() or p.distance_squared_to(last[i])>1.:
		last[i]=p
	var distance:=p.distance_to(last[i])
	spin_time[i]+=dt
	if distance<.032 and (slip<.12 or spin_time[i]<.05):return
	var count:=maxi(1,ceili(distance/.039))
	var grass:=1.-soil.x
	var softness:=maxf(soil.y,.45*grass+.22*soil.z)
	var force:=clampf(load_ratio,.24,1.35)
	var churn:=slip*minf(spin_time[i],.065)/count
	# Add compaction per metre and excavation per second. A spinning
	# wheel still digs at zero road speed. Hard gravel has a shallow cap.
	var cut:=(distance/count*(.044+.76*softness)+churn*softness*2.35)*force
	var limit:=.028+.23*grass+.95*soil.y+.09*soil.z
	var spread:=.103+.026*slip+.015*softness
	var direction:=axis.normalized()
	var across:=direction.orthogonal()
	var step:=distance/count
	for j in count:
		var center:=last[i].lerp(p,float(j+1)/count)
		roll[i]=fposmod(roll[i]+step*signf((p-last[i]).dot(direction)),.133)
		var lo:=Vector2i(((center-Vector2.ONE*.28)/8.).floor())
		var hi:=Vector2i(((center+Vector2.ONE*.28)/8.).floor())
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				var key:=Vector2i(x,y)
				if not pages.has(key):pages[key]=blank.duplicate()
				changed[key]=true
				var pixel:=(center-Vector2(key)*8.)*PPM+Vector2.ONE*(PAD-.5)
				_stamp(pages[key],pixel,direction,across,spread,cut,limit,roll[i],coating,slip)
	last[i]=p
	spin_time[i]=0.

func _stamp(page: Image, center: Vector2, axis: Vector2, across: Vector2, width: float,
		cut: float, limit: float, phase: float, coating: float, slip: float) -> void:
	var reach:=.065+.063*slip
	var extent:=Vector2i(((axis.abs()*reach+across.abs()*(width+.035))*PPM).ceil())
	var origin:=Vector2i(center.round())
	for y in range(maxi(0,origin.y-extent.y),mini(EXTENT,origin.y+extent.y+1)):
		for x in range(maxi(0,origin.x-extent.x),mini(EXTENT,origin.x+extent.x+1)):
			var offset:=(Vector2(x,y)-center)/PPM
			var a:=absf(offset.dot(across))
			var b:=offset.dot(axis)
			if a>width+.035 or absf(b)>reach:continue
			var press:=(1.-smoothstep(width-.019,width+.029,a))*(1.-smoothstep(reach*.36,reach,absf(b)))
			if press<.018:continue
			var lug:=absf(fposmod(phase+b-a*.58,.133)-.0665)
			var bite:=lerpf(.32+.68*smoothstep(.018,.049,lug),.91,slip)
			var prev:=page.get_pixel(x,y)
			var depth:=maxf(prev.b,minf(limit,prev.b+press*cut*(.4+.6*bite)))
			page.set_pixel(x,y,Color(maxf(prev.r,press*bite),maxf(prev.g,press*coating),
				minf(depth,1.),maxf(prev.a,press)))
