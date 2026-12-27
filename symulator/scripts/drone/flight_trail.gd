class_name FlightTrail
extends Node3D

const LINE_COLOR := Color("14e08c")
const LABEL_COLOR := Color(1.0, 1.0, 0.0)
const MIN_POINT_DISTANCE := 0.015
const MIN_SEGMENT_LENGTH := 0.01
const TANGENT_DISTANCE := 0.02
const HEAD_LENGTH := 0.06
const HEAD_RADIUS := 0.025
const SHAFT_RADIUS := 0.008
const LABEL_OFFSET := Vector3(0.0, 0.08, 0.0)

var drone: Drone
var is_recording := true

var _points: Array[Vector3] = []
var _labels: Array[Label3D] = []
var _show_lengths := true
var _segment_first_point := 0
var _line := ImmediateMesh.new()
var _segments := Node3D.new()
var _arrow_material := MeshFactory.unshaded_material(LINE_COLOR)


func _ready() -> void:
	add_child(MeshFactory.instance(_line, MeshFactory.unshaded_material(LINE_COLOR.darkened(0.15))))
	add_child(_segments)
	MeshFactory.mark_as_overlay(self)
	drone.position_changed.connect(_on_position_changed)
	drone.segment_finished.connect(_on_segment_finished)
	drone.was_reset.connect(clear)


func clear() -> void:
	for segment in _segments.get_children():
		segment.queue_free()
	_labels.clear()
	_points.clear()
	_segment_first_point = 0
	_line.clear_surfaces()


func set_show_lengths(enabled: bool) -> void:
	_show_lengths = enabled
	for label in _labels:
		label.visible = enabled


func _on_position_changed(point: Vector3) -> void:
	if not is_recording:
		return
	if _points.is_empty() or _points[-1].distance_to(point) > MIN_POINT_DISTANCE:
		_points.append(point)
		_redraw_line()


func _redraw_line() -> void:
	_line.clear_surfaces()
	if _points.size() < 2:
		return
	_line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for point in _points:
		_line.surface_add_vertex(point)
	_line.surface_end()


@warning_ignore("integer_division")
func _on_segment_finished(from: Vector3, to: Vector3, command: String, length: float) -> void:
	var middle := (from + to) / 2.0
	var is_curved := command.begins_with("curve") or command.begins_with("wait")
	if is_curved and not _points.is_empty():
		middle = _points[(_segment_first_point + _points.size()) / 2]
	_segment_first_point = maxi(_points.size() - 1, 0)
	if not is_recording or length < MIN_SEGMENT_LENGTH:
		return
	if is_curved:
		_add_arrow_head(to, _end_tangent(to - from))
	else:
		_add_shaft(from, to)
		_add_arrow_head(to, to - from)
	_add_length_label(middle, length)


func _add_shaft(from: Vector3, to: Vector3) -> void:
	var direction := to - from
	var length := maxf(direction.length() - HEAD_LENGTH, 0.01)
	var shaft := MeshFactory.cylinder(SHAFT_RADIUS, SHAFT_RADIUS, length, _arrow_material)
	shaft.position = (from + to) / 2.0 - direction.normalized() * HEAD_LENGTH / 2.0
	shaft.basis = MeshFactory.basis_along(direction)
	MeshFactory.mark_as_overlay(shaft)
	_segments.add_child(shaft)


func _add_arrow_head(tip: Vector3, direction: Vector3) -> void:
	var head := MeshFactory.cylinder(0.0, HEAD_RADIUS, HEAD_LENGTH, _arrow_material)
	head.position = tip - direction.normalized() * HEAD_LENGTH / 2.0
	head.basis = MeshFactory.basis_along(direction)
	MeshFactory.mark_as_overlay(head)
	_segments.add_child(head)


func _add_length_label(middle: Vector3, length: float) -> void:
	var text := "%d cm" % roundi(length * 100.0)
	var label := MeshFactory.label(text, LABEL_COLOR, 64, 0.002)
	label.position = middle + LABEL_OFFSET
	label.visible = _show_lengths
	MeshFactory.mark_as_overlay(label)
	_segments.add_child(label)
	_labels.append(label)


func _end_tangent(fallback: Vector3) -> Vector3:
	for i in range(_points.size() - 2, -1, -1):
		if _points[-1].distance_to(_points[i]) >= TANGENT_DISTANCE:
			return _points[-1] - _points[i]
	return fallback
