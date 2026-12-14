# Half-metre cells in the XZ plane. One graph includes the pond, the other
# follows dry ground. The two share all the village's solid footprints.
extends RefCounted

const AREA:=Rect2(-37.,-121.,178.,244.)
const CELL:=.5
const POND:=Vector2(56.,-72.)
var land_grid:=AStarGrid2D.new()
var bird_grid:=AStarGrid2D.new()
var places: Array[Vector2]=[]
var parked:=Vector2.INF
var parking_cells: Array[Vector2i]=[]
var dry_cells: Array[Vector2i]=[]

func build(village) -> void:
	for grid in [land_grid,bird_grid]:
		grid.region=Rect2i(AREA.position/CELL,AREA.size/CELL)
		grid.cell_size=Vector2.ONE*CELL
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		grid.update()
	for collider in village.body.get_children():
		var size: Vector3=collider.shape.size
		var extent: AABB=collider.transform*AABB(-size*.5,size)
		_block(Rect2(extent.position.x,extent.position.z,extent.size.x,extent.size.z))
	for lot in village.land.lots:
		var p:=Vector2(lot[0],lot[1])
		var facing:= -float(lot[2])
		places.append(p+Vector2(facing*6.66,3.04))
		places.append(p+Vector2(facing*9.96,6.18))
		# Decorative steps, open gate leaf and firewood have no car collider.
		_block(Rect2(p+Vector2(facing*4.68,4.59)-Vector2(.6,.81),Vector2(1.2,1.62)))
		if lot[3]!=5:
			_block(Rect2(p+Vector2(facing*7.9,5.91)-Vector2(.95,.5),Vector2(1.9,1.)))
			_block(Rect2(p+Vector2(-7.3*facing,2.52)-Vector2(.74,1.6),Vector2(1.48,3.2)))
	_block(Rect2(-7.6,-3.69,1.45,1.44))
	_block(Rect2(-5.6,-5.58,.6,.62))
	_block(Rect2(-5.42,22.89,.2,.2))
	places.append_array([Vector2(-5.,26.),Vector2(51.,-55.),Vector2(81.,-71.),
		Vector2(33.,-23.),Vector2(72.,-17.),Vector2(-3.,-101.)])
	for x in range(60,165):
		for z in range(-179,-107):
			var cell:=Vector2i(x,z)
			if by_pond(Vector2(cell)*CELL):
				land_grid.set_point_solid(cell)

func by_pond(p: Vector2) -> bool:
	return ((p-POND)/Vector2(22.,14.)).length_squared()<1.16*1.16

func _block(box: Rect2) -> void:
	var padded:=box.grow(.58)
	var first:=Vector2i((padded.position/CELL).ceil())
	var end:=Vector2i((padded.end/CELL).floor())+Vector2i.ONE
	var cells:=Rect2i(first,end-first).intersection(land_grid.region)
	if not cells.has_area():return
	land_grid.fill_solid_region(cells)
	bird_grid.fill_solid_region(cells)

func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p/CELL).round())

# Cache the parked vehicle on both grids. Restore only previously open cells
# once the car moves, including when it was beside a wall or in shallow water.
func park(pos: Vector2, yaw: float) -> void:
	if parked==pos or parked.distance_squared_to(pos)<.09:return
	for cell in parking_cells:bird_grid.set_point_solid(cell,false)
	for cell in dry_cells:land_grid.set_point_solid(cell,false)
	parking_cells.clear()
	dry_cells.clear()
	parked=pos
	if not pos.is_finite():return
	var centre:=_cell(pos)
	for dx in range(-6,7):
		for dz in range(-6,7):
			var cell:=centre+Vector2i(dx,dz)
			if not bird_grid.is_in_boundsv(cell):continue
			var offset:=(Vector2(cell)*CELL-pos).rotated(yaw).abs()
			if (offset.x>1.46 or offset.y>2.54) and offset.length()>2.35:continue
			if not bird_grid.is_point_solid(cell):
				bird_grid.set_point_solid(cell)
				parking_cells.append(cell)
			if not land_grid.is_point_solid(cell):
				land_grid.set_point_solid(cell)
				dry_cells.append(cell)

func clear(p: Vector2, bird: bool) -> bool:
	var grid:=bird_grid if bird else land_grid
	var cell:=_cell(p)
	return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)

func route(start: Vector2, target: Vector2, bird: bool) -> PackedVector2Array:
	var grid:=bird_grid if bird else land_grid
	if not clear(target,bird) or not clear(start,bird):return PackedVector2Array()
	return grid.get_point_path(_cell(start),_cell(target))

func destination(origin: Vector2, bird: bool, rng: RandomNumberGenerator) -> Vector2:
	# Prefer a nearby yard. Occasional longer trips connect both streets.
	var nearby: Array[Vector2]=[]
	for p in places:
		var d:=p.distance_squared_to(origin)
		if d>64. and d<36.*36.:nearby.append(p)
	var options:=places if nearby.is_empty() or rng.randf()<.12 else nearby
	var goal:=options[rng.randi_range(0,options.size()-1)]
	if bird and rng.randf()<.18:
		goal=POND+Vector2(rng.randf_range(-15.,15.),rng.randf_range(-9.,9.))
	return goal

# Do not cut the corner of a fence when looking ahead along a route.
func straight(start: Vector2, target: Vector2, bird: bool) -> bool:
	var n:=ceili(start.distance_to(target)/.2)
	for i in range(1,n+1):
		if not clear(start.lerp(target,float(i)/n),bird):return false
	return true
