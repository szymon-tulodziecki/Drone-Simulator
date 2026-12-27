class_name WorldAxes
extends Node3D

const AXIS_LENGTH := 0.5
const AXIS_RADIUS := 0.015
const HEAD_LENGTH := 0.08


func _ready() -> void:
	_add_axis(Vector3(1, 0, 0), Color(1.0, 0.2, 0.2), "X")
	_add_axis(Vector3(0, 0, 1), Color(0.2, 1.0, 0.2), "Y")
	_add_axis(Vector3(0, 1, 0), Color(0.3, 0.5, 1.0), "Z")
	MeshFactory.mark_as_overlay(self)


func _add_axis(direction: Vector3, color: Color, text: String) -> void:
	var surface := MeshFactory.unshaded_material(color)
	var shaft := MeshFactory.cylinder(AXIS_RADIUS, AXIS_RADIUS, AXIS_LENGTH, surface)
	shaft.position = direction * AXIS_LENGTH / 2.0
	shaft.basis = MeshFactory.basis_along(direction)
	add_child(shaft)

	var head := MeshFactory.cylinder(0.0, AXIS_RADIUS * 2.5, HEAD_LENGTH, surface)
	head.position = direction * AXIS_LENGTH
	head.basis = shaft.basis
	add_child(head)

	var label := MeshFactory.label(text, color, 48, 0.002)
	label.position = direction * (AXIS_LENGTH + 0.1)
	add_child(label)
