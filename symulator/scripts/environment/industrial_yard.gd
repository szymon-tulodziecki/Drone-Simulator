class_name IndustrialYard
extends Node3D

const SEED := 11
const GROUND_LEVEL := -0.12
const GROUND_SIZE := 420.0
const ASPHALT_COLOR := Color(0.62, 0.64, 0.68)
const LINE_COLOR := Color("d9dde2")
const SAFETY_COLOR := Color("f2b61c")
const STEEL_COLOR := Color("5b6673")
const DARK_STEEL_COLOR := Color("2c333c")
const CRANE_COLOR := Color("ef8a17")
const CONCRETE_COLOR := Color(1.7, 1.7, 1.7)
const WINDOW_COLOR := Color("ffd98a")
const LAMP_COLOR := Color("fff3d0")
const STRIPE_RED := Color("c8402f")
const STRIPE_WHITE := Color("eceff1")
const TANK_COLOR := Color("d5dbe0")
const SHUTTER_COLOR := Color(1.05, 1.08, 1.12)
const CONTAINER_SIZE := Vector3(6.1, 2.6, 2.44)
const CONTAINER_COLORS: Array[Color] = [
	Color("b5412f"), Color("1f5f99"), Color("2f7d63"), Color("d98324"),
	Color("8b939c"), Color("28415f"), Color("d6b13a"),
]
const CONTAINER_ROWS := [
	[Vector3(-26.0, 0.0, -10.0), 90.0, 3, 2], [Vector3(-30.0, 0.0, -8.0), 90.0, 4, 3],
	[Vector3(-26.0, 0.0, 13.0), 90.0, 2, 2], [Vector3(-12.0, 0.0, -27.0), 0.0, 2, 2],
	[Vector3(-10.0, 0.0, -31.0), 0.0, 3, 3], [Vector3(11.0, 0.0, -28.0), 0.0, 3, 2],
	[Vector3(28.0, 0.0, -8.0), 90.0, 3, 2], [Vector3(29.0, 0.0, 14.0), 90.0, 2, 3],
	[Vector3(-10.0, 0.0, 29.0), 0.0, 3, 2], [Vector3(13.0, 0.0, 29.0), 0.0, 2, 3],
]
const BARRIER_MESH := preload("res://assets/models/road_barrier/road_barrier.res")
const BARREL_MODEL := preload("res://assets/models/traffic_barrel.glb")
const BARREL_SCALE := 1.3

var _random := RandomNumberGenerator.new()
var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _concrete := MeshFactory.concrete(CONCRETE_COLOR, 3.0)
var _brick := WeatheredMaterials.create(WeatheredMaterials.Surface.BRICK, Color.WHITE)
var _roof := WeatheredMaterials.create(WeatheredMaterials.Surface.ROOF, Color.WHITE)
var _shutter := WeatheredMaterials.create(WeatheredMaterials.Surface.SHUTTER, SHUTTER_COLOR)
var _glow_materials: Dictionary[Color, StandardMaterial3D] = {}


func _ready() -> void:
	_random.seed = SEED
	position.y = GROUND_LEVEL
	_add_ground()
	for row: Array in CONTAINER_ROWS:
		_add_container_row(row[0], row[1], row[2], row[3])
	_add_gantry_crane(Vector3(-28.0, 0.0, 2.5))
	_add_warehouse(Vector3(-24.0, 0.0, -48.0), 0.0, Vector3(34.0, 9.0, 20.0), _wall(Color("8296a8")))
	_add_warehouse(Vector3(18.0, 0.0, -46.0), 0.0, Vector3(30.0, 7.5, 18.0), _brick)
	_add_warehouse(Vector3(-54.0, 0.0, -4.0), 90.0, Vector3(40.0, 10.0, 20.0), _wall(Color("6f8a86")))
	_add_warehouse(Vector3(54.0, 0.0, 4.0), -90.0, Vector3(40.0, 9.0, 20.0), _brick)
	_add_warehouse(Vector3(0.0, 0.0, 54.0), 180.0, Vector3(44.0, 9.0, 20.0), _wall(Color("6f8a86")))
	_add_chimney(Vector3(-46.0, 0.0, -70.0), 38.0)
	_add_chimney(Vector3(-36.0, 0.0, -74.0), 31.0)
	_add_chimney(Vector3(66.0, 0.0, 34.0), 34.0)
	_add_silos(Vector3(-46.0, 0.0, -31.0))
	_add_silos(Vector3(40.0, 0.0, -32.0))
	_add_storage_tank(Vector3(40.0, 0.0, 36.0))
	_add_storage_tank(Vector3(-40.0, 0.0, 38.0))
	_add_pipe_rack(Vector3(-3.0, 0.0, -36.0), 66.0)
	for x: float in [-13.0, 13.0]:
		for z: float in [-13.0, 13.0]:
			_add_floodlight(Vector3(x, 0.0, z))
	MeshBatcher.merge(self)
	_add_barriers()


func _solid(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		_materials[color] = MeshFactory.material(color, 0.65)
	return _materials[color]


func _paint(color: Color) -> ShaderMaterial:
	return WeatheredMaterials.create(WeatheredMaterials.Surface.PAINT, color)


func _wall(color: Color) -> ShaderMaterial:
	return WeatheredMaterials.create(WeatheredMaterials.Surface.CORRUGATED, color)


func _glow(color: Color) -> StandardMaterial3D:
	if not _glow_materials.has(color):
		var result := MeshFactory.material(color, 0.4)
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = 0.9
		_glow_materials[color] = result
	return _glow_materials[color]


func _group(at: Vector3, turn := 0.0) -> Node3D:
	var result := Node3D.new()
	result.position = at
	result.rotation_degrees.y = turn
	add_child(result)
	return result


func _box(parent: Node3D, size: Vector3, at: Vector3, surface: Material) -> MeshInstance3D:
	var result := MeshFactory.box(size, surface)
	result.position = at
	parent.add_child(result)
	return result


func _tube(
	parent: Node3D, radius: float, height: float, at: Vector3, surface: Material, top_radius := -1.0
) -> MeshInstance3D:
	var result := MeshFactory.cylinder(
		radius if top_radius < 0.0 else top_radius, radius, height, surface
	)
	result.position = at
	parent.add_child(result)
	return result


func _beam(parent: Node3D, from: Vector3, to: Vector3, width: float, surface: Material) -> void:
	var beam := _box(parent, Vector3(width, from.distance_to(to), width), (from + to) / 2.0, surface)
	beam.basis = MeshFactory.basis_along(to - from)


func _flat_box(size: Vector3, at: Vector3, surface: Material) -> void:
	var box := _box(self, size, at, surface)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_ground() -> void:
	var asphalt := MeshFactory.asphalt(ASPHALT_COLOR, 5.0)
	_flat_box(Vector3(GROUND_SIZE, 0.1, GROUND_SIZE), Vector3.DOWN * 0.05, asphalt)
	for side: float in [-1.0, 1.0]:
		_flat_box(Vector3(27.0, 0.01, 0.14), Vector3(0.0, 0.005, side * 13.5), _solid(SAFETY_COLOR))
		_flat_box(Vector3(0.14, 0.01, 27.0), Vector3(side * 13.5, 0.005, 0.0), _solid(SAFETY_COLOR))
		for i in 28:
			var offset := (i - 13.5) * 4.0
			_flat_box(Vector3(1.8, 0.01, 0.14), Vector3(offset, 0.005, side * 16.0), _solid(LINE_COLOR))
			_flat_box(Vector3(0.14, 0.01, 1.8), Vector3(side * 16.0, 0.005, offset), _solid(LINE_COLOR))


func _add_container_row(at: Vector3, turn: float, columns: int, max_levels: int) -> void:
	var row := _group(at, turn)
	for column in columns:
		var x := (column - (columns - 1) / 2.0) * (CONTAINER_SIZE.x + 0.35)
		for level in _random.randi_range(maxi(max_levels - 1, 1), max_levels):
			var center := Vector3(x, (level + 0.5) * CONTAINER_SIZE.y, 0.0)
			_add_container(row, center + Vector3.RIGHT * _random.randf_range(-0.08, 0.08))


func _add_container(parent: Node3D, center: Vector3) -> void:
	var color := CONTAINER_COLORS[_random.randi() % CONTAINER_COLORS.size()]
	var half := CONTAINER_SIZE / 2.0
	var frame := _paint(color.darkened(0.35))
	_box(parent, CONTAINER_SIZE - Vector3.ONE * 0.12, center, _wall(color))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var corner := Vector3(x * (half.x - 0.08), 0.0, z * (half.z - 0.08))
			_box(parent, Vector3(0.16, CONTAINER_SIZE.y, 0.16), center + corner, frame)
		for y: float in [-1.0, 1.0]:
			var rail := Vector3(0.0, x * (half.y - 0.07), y * (half.z - 0.06))
			_box(parent, Vector3(CONTAINER_SIZE.x, 0.14, 0.12), center + rail, frame)
			var bar := Vector3(half.x - 0.04, 0.0, x * 0.35 + y * 0.18)
			_box(parent, Vector3(0.05, CONTAINER_SIZE.y - 0.3, 0.05), center + bar, _paint(TANK_COLOR))


func _add_warehouse(at: Vector3, turn: float, size: Vector3, facade: Material) -> void:
	var building := _group(at, turn)
	_box(building, size, Vector3.UP * size.y / 2.0, facade)
	_box(building, Vector3(size.x + 0.3, 1.0, size.z + 0.3), Vector3.UP * 0.5, _concrete)
	_box(
		building, Vector3(size.x + 0.4, 0.4, size.z + 0.4), Vector3.UP * size.y,
		_paint(DARK_STEEL_COLOR)
	)
	var bays := int(size.x / 7.0)
	var bay_width := size.x / bays
	var front := size.z / 2.0
	for bay in bays:
		var x := (bay - (bays - 1) / 2.0) * bay_width
		var tooth := PrismMesh.new()
		tooth.size = Vector3(bay_width, 2.2, size.z)
		tooth.left_to_right = 0.0
		var roof := MeshFactory.instance(tooth, _roof)
		roof.position = Vector3(x, size.y + 1.3, 0.0)
		building.add_child(roof)
		_add_window(building, Vector3(x, size.y - 1.7, front), Vector2(bay_width * 0.7, 1.3))
		_tube(
			building, 0.09, size.y - 1.2, Vector3(x - bay_width * 0.46, size.y / 2.0 + 0.4, front + 0.12),
			_paint(DARK_STEEL_COLOR)
		)
		if bay % 2 == 0:
			_box(building, Vector3(4.2, 4.6, 0.3), Vector3(x, 2.3, front + 0.2), _paint(SAFETY_COLOR))
			_box(building, Vector3(3.8, 4.4, 0.3), Vector3(x, 2.2, front + 0.28), _shutter)


func _add_window(building: Node3D, center: Vector3, size: Vector2) -> void:
	var frame := _paint(DARK_STEEL_COLOR)
	var parts: Array[MeshInstance3D] = [_box(building, Vector3(size.x, size.y, 0.12), center, _glow(WINDOW_COLOR))]
	for side: float in [-0.5, 0.0, 0.5]:
		var thickness := 0.06 if side == 0.0 else 0.14
		parts.append(_box(
			building, Vector3(size.x + 0.14, thickness, 0.24), center + Vector3.UP * side * size.y, frame
		))
	var panes := int(size.x / 0.8)
	for i in panes + 1:
		var x := (float(i) / panes - 0.5) * size.x
		parts.append(_box(building, Vector3(0.07, size.y, 0.2), center + Vector3.RIGHT * x, frame))
	for part in parts:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_chimney(at: Vector3, height: float) -> void:
	var chimney := _group(at)
	var bands := 8
	var band_height := height / bands
	for band in bands:
		var bottom := lerpf(2.1, 1.2, float(band) / bands)
		var top := lerpf(2.1, 1.2, float(band + 1) / bands)
		var surface: Material = _brick
		if band >= 3:
			surface = _paint(STRIPE_RED if band % 2 == 1 else STRIPE_WHITE)
		_tube(chimney, bottom, band_height, Vector3.UP * (band + 0.5) * band_height, surface, top)
	_tube(chimney, 1.4, 0.4, Vector3.UP * height, _paint(DARK_STEEL_COLOR))


func _add_silos(at: Vector3) -> void:
	var silos := _group(at)
	for i in 3:
		var x := (i - 1) * 5.0
		_tube(silos, 2.1, 9.0, Vector3(x, 6.0, 0.0), _wall(TANK_COLOR))
		_tube(silos, 2.2, 1.6, Vector3(x, 11.3, 0.0), _paint(STEEL_COLOR), 0.4)
		_tube(silos, 0.5, 1.6, Vector3(x, 0.8, 0.0), _paint(STEEL_COLOR), 2.0)
		for side: float in [-1.0, 1.0]:
			_box(silos, Vector3(0.3, 2.0, 0.3), Vector3(x + side * 1.7, 1.0, 0.9), _paint(DARK_STEEL_COLOR))
			_box(silos, Vector3(0.3, 2.0, 0.3), Vector3(x + side * 1.7, 1.0, -0.9), _paint(DARK_STEEL_COLOR))
	_box(silos, Vector3(14.0, 0.2, 1.2), Vector3(0.0, 12.2, 0.0), _paint(SAFETY_COLOR))


func _add_storage_tank(at: Vector3) -> void:
	var tank := _group(at)
	for i in 2:
		var x := i * 13.0
		_tube(tank, 5.5, 6.0, Vector3(x, 3.0, 0.0), _paint(TANK_COLOR))
		_tube(tank, 5.6, 1.2, Vector3(x, 6.6, 0.0), _paint(STEEL_COLOR), 1.0)
		_tube(tank, 5.55, 0.5, Vector3(x, 4.6, 0.0), _paint(STRIPE_RED))


func _add_pipe_rack(at: Vector3, length: float) -> void:
	var rack := _group(at)
	var colors: Array[Color] = [SAFETY_COLOR, TANK_COLOR, STRIPE_RED]
	for i in colors.size():
		var pipe := _tube(
			rack, 0.28, length, Vector3(0.0, 5.0, (i - 1) * 0.8), _paint(colors[i])
		)
		pipe.basis = MeshFactory.basis_along(Vector3.RIGHT)
	var supports := int(length / 8.0)
	for i in supports + 1:
		var x := (float(i) / supports - 0.5) * (length - 1.0)
		for side: float in [-1.3, 1.3]:
			_box(rack, Vector3(0.25, 4.7, 0.25), Vector3(x, 2.35, side), _paint(DARK_STEEL_COLOR))
		_box(rack, Vector3(0.25, 0.25, 2.9), Vector3(x, 4.6, 0.0), _paint(DARK_STEEL_COLOR))


func _add_gantry_crane(at: Vector3) -> void:
	var crane := _group(at)
	var paint := _paint(CRANE_COLOR)
	var height := 11.5
	for x: float in [-5.0, 5.0]:
		for z: float in [-2.6, 2.6]:
			_beam(crane, Vector3(x, 0.3, z * 1.25), Vector3(x, height, z * 0.5), 0.5, paint)
			_box(crane, Vector3(0.7, 0.6, 1.4), Vector3(x, 0.3, z * 1.25), _paint(DARK_STEEL_COLOR))
		_box(crane, Vector3(0.4, 0.4, 5.0), Vector3(x, 4.5, 0.0), paint)
	for z: float in [-1.2, 1.2]:
		_box(crane, Vector3(19.0, 0.9, 0.5), Vector3(1.5, height + 0.4, z), paint)
		_box(crane, Vector3(19.0, 0.08, 0.08), Vector3(1.5, height + 1.7, z), _paint(SAFETY_COLOR))
		for i in 11:
			_box(
				crane, Vector3(0.07, 0.9, 0.07), Vector3(-8.0 + i * 1.9, height + 1.3, z),
				_paint(SAFETY_COLOR)
			)
	_box(crane, Vector3(2.4, 1.0, 3.2), Vector3(1.0, height + 1.2, 0.0), _paint(DARK_STEEL_COLOR))
	_box(crane, Vector3(1.7, 1.7, 1.7), Vector3(3.4, height - 1.0, 0.0), _paint(STRIPE_WHITE))
	_box(crane, Vector3(1.74, 0.8, 1.74), Vector3(3.4, height - 0.8, 0.0), _paint(DARK_STEEL_COLOR))
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.7, 0.7]:
			_box(crane, Vector3(0.05, 2.0, 0.05), Vector3(1.0 + x, height - 1.0, z), _paint(DARK_STEEL_COLOR))
	_box(crane, Vector3(2.6, 0.3, 2.0), Vector3(1.0, height - 2.0, 0.0), _paint(SAFETY_COLOR))


func _add_floodlight(at: Vector3) -> void:
	var light := _group(at)
	light.look_at_from_position(at, Vector3.ZERO, Vector3.UP)
	_box(light, Vector3(0.9, 0.7, 0.9), Vector3.UP * 0.35, _concrete)
	_tube(light, 0.14, 8.5, Vector3.UP * 4.5, _paint(STEEL_COLOR), 0.09)
	_box(light, Vector3(2.4, 0.12, 0.12), Vector3.UP * 8.7, _paint(STEEL_COLOR))
	for x: float in [-0.9, 0.0, 0.9]:
		var housing := _box(
			light, Vector3(0.65, 0.5, 0.25), Vector3(x, 8.95, -0.1), _paint(DARK_STEEL_COLOR)
		)
		housing.rotation_degrees.x = -35.0
		_box(housing, Vector3(0.55, 0.4, 0.04), Vector3(0.0, 0.0, -0.13), _glow(LAMP_COLOR))


func _add_barriers() -> void:
	for side: float in [-1.0, 1.0]:
		for offset: float in [-9.0, -6.6, -4.2, 4.2, 6.6, 9.0]:
			_add_barrier(Vector3(offset, 0.0, side * 14.6), 0.0)
			_add_barrier(Vector3(side * 14.6, 0.0, offset), 90.0)
		for offset: float in [-2.4, 2.4]:
			_add_model(BARREL_MODEL, BARREL_SCALE, Vector3(offset, 0.0, side * 14.6), 0.0)
			_add_model(BARREL_MODEL, BARREL_SCALE, Vector3(side * 14.6, 0.0, offset), 0.0)


func _add_barrier(at: Vector3, turn: float) -> void:
	_group(at, turn).add_child(MeshFactory.instance(BARRIER_MESH, null))


func _add_model(scene: PackedScene, scale_factor: float, at: Vector3, turn: float) -> void:
	_group(at, turn).add_child(MeshFactory.model(scene, scale_factor))
