class_name Helipads
extends Node3D

const PAD_COLOR := Color(1.0, 0.85, 0.0)
const PAD_HEIGHT := 0.025

@export var fields: Array[Vector2i] = [Vector2i(1, 2), Vector2i(4, 1)]


func _ready() -> void:
	for field in fields:
		_add_helipad(Arena.field_center(field.x, field.y, PAD_HEIGHT))


func _add_helipad(center: Vector3) -> void:
	_add_box(center, Vector3(0.5, 0.005, 0.5), PAD_COLOR)
	var letter := center + Vector3.UP * 0.001
	_add_box(letter + Vector3.LEFT * 0.1, Vector3(0.05, 0.006, 0.3), Color.WHITE)
	_add_box(letter + Vector3.RIGHT * 0.1, Vector3(0.05, 0.006, 0.3), Color.WHITE)
	_add_box(letter, Vector3(0.25, 0.006, 0.05), Color.WHITE)


func _add_box(center: Vector3, size: Vector3, color: Color) -> void:
	var box := MeshFactory.box(size, MeshFactory.material(color))
	box.position = center
	add_child(box)
