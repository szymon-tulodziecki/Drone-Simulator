class_name EnvironmentDecor
extends Node3D

const FLOOR_COLOR := Color(0.95, 0.95, 0.97)
const FLOOR_TEXTURE_SIZE := 3.0
const FLOOR_TOP := -0.005
const FLOOR_THICKNESS := 0.3
const FLOOR_MARGIN := 1.1
const EDGE_WIDTH := 0.12
const EDGE_COLOR := Color("e8edf2")
const TAPE_WIDTH := 0.12
const TAPE_HEIGHT := 0.012
const TAPE_GAP := 0.02
const STRIPE_LENGTH := 0.15
const CONE_OFFSET := 0.55
const CONE_SCALE := 0.55
const CONE_MODEL := preload("res://assets/models/traffic_cone.glb")

@export var grid: ArenaGrid

var _tape_materials: Array[StandardMaterial3D] = [
	MeshFactory.material(Color(1.0, 0.85, 0.0), 0.6),
	MeshFactory.material(Color(0.05, 0.05, 0.05), 0.6),
]


func _ready() -> void:
	grid.rebuilt.connect(_rebuild)
	_rebuild(grid.fields)


func _rebuild(fields: int) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var side := fields * Arena.FIELD_SIZE
	_add_floor(side)
	_add_safety_tape(side)
	MeshBatcher.merge(self)
	for x: float in [-CONE_OFFSET, side + CONE_OFFSET]:
		for z: float in [-CONE_OFFSET, side + CONE_OFFSET]:
			_add_cone(Vector3(x, 0.0, z))


func _add_floor(side: float) -> void:
	var center := Vector3(side / 2.0, FLOOR_TOP - FLOOR_THICKNESS / 2.0, side / 2.0)
	var surface := MeshFactory.concrete(FLOOR_COLOR, FLOOR_TEXTURE_SIZE)
	var size := side + FLOOR_MARGIN * 2.0
	_add(MeshFactory.box(Vector3(size, FLOOR_THICKNESS, size), surface), center)
	var edge := MeshFactory.material(EDGE_COLOR, 0.6)
	var edge_size := size + EDGE_WIDTH * 2.0
	_add(
		MeshFactory.box(Vector3(edge_size, FLOOR_THICKNESS, edge_size), edge),
		center + Vector3.DOWN * 0.01
	)


func _add_safety_tape(side: float) -> void:
	var offset := side / 2.0 + TAPE_WIDTH / 2.0 + TAPE_GAP
	var length := side + TAPE_WIDTH * 2.0
	var center := Vector3(side / 2.0, TAPE_HEIGHT / 2.0 + 0.001, side / 2.0)
	for direction: float in [-1.0, 1.0]:
		_add_tape(center + Vector3.BACK * offset * direction, Vector3.RIGHT, length)
		_add_tape(center + Vector3.RIGHT * offset * direction, Vector3.BACK, length)


func _add_tape(center: Vector3, axis: Vector3, length: float) -> void:
	var count := int(length / STRIPE_LENGTH)
	var stripe := length / count
	var across := Vector3(axis.z, 0.0, axis.x)
	var size := axis * stripe + across * TAPE_WIDTH + Vector3.UP * TAPE_HEIGHT
	for i in count:
		var offset := (i - count / 2.0 + 0.5) * stripe
		var tape := MeshFactory.box(size, _tape_materials[i % 2])
		tape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(tape, center + axis * offset)


func _add_cone(base: Vector3) -> void:
	_add(MeshFactory.model(CONE_MODEL, CONE_SCALE), base)


func _add(node: Node3D, at: Vector3) -> void:
	node.position = at
	add_child(node)
