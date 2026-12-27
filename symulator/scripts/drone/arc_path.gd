class_name ArcPath
extends RefCounted

var length := 0.0

var _start: Vector3
var _middle: Vector3
var _end: Vector3
var _center: Vector3
var _axis := Vector3.ZERO
var _angle := 0.0


func _init(start: Vector3, middle: Vector3, end: Vector3) -> void:
	_start = start
	_middle = middle
	_end = end
	var to_middle := middle - start
	var to_end := end - start
	var normal := to_middle.cross(to_end)
	if normal.length() < 0.0001:
		length = start.distance_to(middle) + middle.distance_to(end)
		return
	_center = start + (
		normal.cross(to_middle) * to_end.length_squared()
		+ to_end.cross(normal) * to_middle.length_squared()
	) / (2.0 * normal.length_squared())
	_axis = normal.normalized()
	_angle = fposmod((start - _center).signed_angle_to(end - _center, _axis), TAU)
	length = start.distance_to(_center) * _angle


func point(progress: float) -> Vector3:
	if not _axis.is_zero_approx():
		return _center + (_start - _center).rotated(_axis, _angle * progress)
	var travelled := progress * length
	var first := _start.distance_to(_middle)
	if travelled <= first:
		return _start.move_toward(_middle, travelled)
	return _middle.move_toward(_end, travelled - first)
