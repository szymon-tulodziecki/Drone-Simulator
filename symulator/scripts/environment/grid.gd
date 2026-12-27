class_name ArenaGrid
extends Node3D

signal rebuilt(fields: int)

const TILE_HEIGHT := 0.02
const TEXTURE_SIZE := 1.2
const LIGHT_COLOR := Color(1.9, 1.9, 1.9)
const DARK_COLOR := Color(0.85, 0.95, 1.1)
const TAPE_COLOR := Color("16d3bd")
const TAPE_WIDTH := 0.035
const TAPE_THICKNESS := 0.004
const NUMBER_OFFSET := 0.42
const NUMBER_HEIGHT := 0.01

var fields := Arena.DEFAULT_FIELDS

var _tile_mesh := BoxMesh.new()
var _materials: Array[StandardMaterial3D] = [
	MeshFactory.concrete(LIGHT_COLOR, TEXTURE_SIZE),
	MeshFactory.concrete(DARK_COLOR, TEXTURE_SIZE),
]
var _tape_material := MeshFactory.material(TAPE_COLOR, 0.5)


func _ready() -> void:
	_tile_mesh.size = Vector3(Arena.FIELD_SIZE, TILE_HEIGHT, Arena.FIELD_SIZE)
	rebuild(fields)


func rebuild(new_fields: int) -> void:
	fields = new_fields
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for x in fields:
		for z in fields:
			_add_tile(x, z)
	_add_tape()
	MeshBatcher.merge(self)
	_add_numbers()
	rebuilt.emit(fields)


func _add_tile(x: int, z: int) -> void:
	var tile := MeshFactory.instance(_tile_mesh, _materials[(x + z) % 2])
	tile.position = Arena.field_center(x, z)
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tile)


func _add_tape() -> void:
	var side := fields * Arena.FIELD_SIZE
	var height := (TILE_HEIGHT + TAPE_THICKNESS) / 2.0
	for i in fields + 1:
		var offset := i * Arena.FIELD_SIZE
		var along_z := MeshFactory.box(Vector3(TAPE_WIDTH, TAPE_THICKNESS, side), _tape_material)
		along_z.position = Vector3(offset, height, side / 2.0)
		along_z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(along_z)
		var along_x := MeshFactory.box(Vector3(side, TAPE_THICKNESS, TAPE_WIDTH), _tape_material)
		along_x.position = Vector3(side / 2.0, height + 0.0005, offset)
		along_x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(along_x)


func _add_numbers() -> void:
	var side := fields * Arena.FIELD_SIZE
	for i in fields:
		var center := (i + 0.5) * Arena.FIELD_SIZE
		for edge: float in [-NUMBER_OFFSET, side + NUMBER_OFFSET]:
			_add_number("X%d" % i, Arena.X_COLOR, Vector3(center, NUMBER_HEIGHT, edge), 0.0)
			_add_number("Y%d" % i, Arena.Y_COLOR, Vector3(edge, NUMBER_HEIGHT, center), 90.0)


func _add_number(text: String, color: Color, at: Vector3, turn: float) -> void:
	var number := MeshFactory.label(text, color, 96, 0.0024)
	number.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	number.no_depth_test = false
	number.outline_size = 20
	number.position = at
	number.rotation_degrees = Vector3(-90.0, turn, 0.0)
	add_child(number)
