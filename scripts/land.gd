extends Node3D
const GRID := 881
const WIDTH := 2048
var heights: PackedFloat32Array
var masks: PackedByteArray
var lots: Array
var ground := ShaderMaterial.new()
var water := ShaderMaterial.new()
# Red is foot traffic, green is shelter at the base of walls and hedges.
var yard:=Image.create_empty(WIDTH,WIDTH,false,Image.FORMAT_RG8)
var traces := preload("res://scripts/tracks.gd").new()

var foot_waves:=PackedVector4Array()
var wave_cursor:=0
var wave_time:=0.
var soles_wet:=[0.,0.]

func step_at(center: Vector2,axis: Vector2,left: bool) -> bool:
	var soil:=surface(center.x,center.y)
	var toe:=center+axis*.104
	var heel:=center-axis*.092
	var depth:=maxf(soil.z,maxf(surface(toe.x,toe.y).z,surface(heel.x,heel.y).z))
	var index:=0 if left else 1
	var splash:=depth>.32
	if splash:
		foot_waves[wave_cursor]=Vector4(center.x,center.y,0.,smoothstep(.25,.78,depth))
		wave_cursor=(wave_cursor+1)%foot_waves.size()
		wave_time=1.14
	soles_wet[index]=maxf(smoothstep(.22,.7,depth),maxf(.68*soil.y,soles_wet[index]*.58))
	traces.footprint(center,axis,left,soles_wet[index])
	return splash

func _physics_process(dt: float) -> void:
	if wave_time<=0.:return
	wave_time=maxf(wave_time-dt,0.)
	for i in foot_waves.size():foot_waves[i].z+=dt
	ground.set_shader_parameter("foot_waves",foot_waves)
	ground.set_shader_parameter("walking_in_water",wave_time>0.)

func at(x: float, z: float) -> float:
	var u := clampf(x*2+440,0,879.999)
	var v := clampf(z*2+440,0,879.999)
	var i := int(v)*GRID+int(u)
	var a := u-floorf(u)
	return lerpf(lerpf(heights[i],heights[i+1],a),lerpf(heights[i+GRID],heights[i+GRID+1],a),v-floorf(v))

func surface(x: float,z: float) -> Vector3:
	var i := clampi(int((z+220)*WIDTH/440),0,WIDTH-1)*WIDTH+clampi(int((x+220)*WIDTH/440),0,WIDTH-1)
	return Vector3(masks[i*4],masks[i*4+2],masks[i*4+3])/255.

func yard_patch(pos: Vector3,extent: Vector2,traffic: float,shade: float) -> void:
	var scale:=WIDTH/440.
	var center:=(Vector2(pos.x,pos.z)+Vector2.ONE*220.)*scale
	var reach:=Vector2i(((extent+Vector2.ONE)*scale).ceil())
	for x in range(int(center.x)-reach.x,int(center.x)+reach.x+1):
		for z in range(int(center.y)-reach.y,int(center.y)+reach.y+1):
			var q:=(Vector2(x+.5,z+.5)-center).abs()/scale-extent
			var weight:=1.-smoothstep(-.16,.54,q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.))
			if weight>.001:
				var c:=yard.get_pixel(x,z)
				yard.set_pixel(x,z,Color(maxf(c.r,weight*traffic),maxf(c.g,weight*shade),0.))

func setup(mirror: Texture2D) -> void:
	var file := FileAccess.open("res://assets/land.bin",FileAccess.READ)
	heights=file.get_buffer(4*GRID*GRID).to_float32_array()
	masks=file.get_buffer(4*WIDTH*WIDTH)
	if get_parent().get("survival"):preload("res://scripts/village_map.gd").clear_lane(masks,WIDTH)
	lots=JSON.parse_string(FileAccess.get_file_as_string("res://assets/lots.json"))
	var body := StaticBody3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width=GRID
	shape.map_depth=GRID
	shape.map_data=heights
	var col := CollisionShape3D.new()
	col.shape=shape
	body.add_child(col)
	body.scale=Vector3(.5,1,.5)
	add_child(body)
	var field := Image.create_from_data(WIDTH,WIDTH,false,Image.FORMAT_RGBA8,masks)
	field.generate_mipmaps()
	var elevation := Image.create_from_data(GRID,GRID,false,Image.FORMAT_RF,heights.to_byte_array())
	ground.shader=preload("res://shaders/land.gdshader")
	traces.setup()
	ground.set_shader_parameter("wheel_marks",traces.atlas)
	ground.set_shader_parameter("shoe_marks",traces.shoes)
	foot_waves.resize(4)
	ground.set_shader_parameter("tracks",ImageTexture.create_from_image(field))
	ground.set_shader_parameter("altitude",ImageTexture.create_from_image(elevation))
	var textures := {"mud":"brown_mud_02","gravel":"gravel_road","grass":"withered_grass","leaves":"forest_leaves_02"}
	for key in textures:
		var path: String="res://assets/ground/"+textures[key]
		ground.set_shader_parameter(key,load(path+".jpg"))
		if key!="leaves":
			ground.set_shader_parameter(key+"_n",load(path+"_n.jpg"))
	ground.set_shader_parameter("reflection",mirror)
	for ix in 11:
		for iz in 11:
			var tile := PlaneMesh.new()
			tile.size=Vector2(40,40)
			tile.subdivide_width=79
			tile.subdivide_depth=79
			var mesh := MeshInstance3D.new()
			mesh.mesh=tile
			mesh.custom_aabb=AABB(Vector3(-20,-5,-20),Vector3(40,23,40))
			mesh.material_override=ground
			mesh.position=Vector3((ix-5)*40,0,(iz-5)*40)
			mesh.layers=2
			add_child(mesh)
	water.shader=preload("res://shaders/pond.gdshader")
	water.set_shader_parameter("reflection",mirror)
	water.set_shader_parameter("ripples",load("res://assets/ground/brown_mud_02_n.jpg"))
	var pond := MeshInstance3D.new()
	var pool := PlaneMesh.new()
	pool.size=Vector2(52,35)
	pond.mesh=pool
	pond.position=Vector3(56,-.075,-72)
	pond.layers=2
	pond.material_override=water
	pond.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pond)

func reflect_at(y: float, scale_y: float) -> void:
	for mat in [ground,water]:
		mat.set_shader_parameter("water_level",y)
		mat.set_shader_parameter("pixel_scale",scale_y)
