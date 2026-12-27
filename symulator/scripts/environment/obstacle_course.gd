class_name ObstacleCourse
extends Node3D

@export var display_name := ""


func set_active(active: bool) -> void:
	visible = active
	process_mode = PROCESS_MODE_INHERIT if active else PROCESS_MODE_DISABLED
