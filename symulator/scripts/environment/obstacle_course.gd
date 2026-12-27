class_name ObstacleCourse
extends Node3D

@export var display_name := ""


func set_active(active: bool) -> void:
	visible = active
	process_mode = PROCESS_MODE_INHERIT if active else PROCESS_MODE_DISABLED


func footprint() -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for child in get_children():
		if child is RingObstacle:
			var along: Vector3 = child.global_basis.y.cross(Vector3.UP).normalized() * child.outer_radius
			result.append(PackedVector2Array([
				_on_map(child.global_position - along), _on_map(child.global_position + along)
			]))
	return result


static func _on_map(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
