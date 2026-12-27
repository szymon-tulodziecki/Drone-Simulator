class_name CameraRig
extends Node3D

const MIN_DISTANCE := 1.0
const MAX_DISTANCE := 20.0
const MIN_PITCH := -80.0
const MAX_PITCH := -5.0

@export var target := Vector3(2.4, 0.0, 2.4)
@export var distance := 6.5
@export var yaw := 45.0
@export var pitch := -24.0
@export var mouse_sensitivity := 0.3
@export var zoom_speed := 0.5

var _is_rotating := false


func _ready() -> void:
	_update_transform()


func frame_arena(fields: int) -> void:
	var side := fields * Arena.FIELD_SIZE
	target = Vector3(side / 2.0, 0.0, side / 2.0)
	distance = clampf(2.5 + side * 0.833, MIN_DISTANCE, MAX_DISTANCE)
	_update_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed:
			get_viewport().gui_release_focus()
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				_is_rotating = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				_zoom(-zoom_speed)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(zoom_speed)
	elif event is InputEventMouseMotion and _is_rotating:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, MIN_PITCH, MAX_PITCH)
		_update_transform()


func _zoom(amount: float) -> void:
	distance = clampf(distance + amount, MIN_DISTANCE, MAX_DISTANCE)
	_update_transform()


func _update_transform() -> void:
	var direction := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0)).z
	position = target + direction * distance
	look_at(target, Vector3.UP)
