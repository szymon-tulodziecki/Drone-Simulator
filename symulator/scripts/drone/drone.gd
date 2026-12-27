class_name Drone
extends Node3D

signal position_changed(position: Vector3)
signal segment_finished(from: Vector3, to: Vector3, command: String, length: float)
signal collision_occurred(obstacle_name: String)
signal was_reset
signal stream_toggled(enabled: bool)

enum Motion { NONE, LINEAR, ROTATION, CURVE, FLIP, WAIT, SYNC }

const CM := 0.01
const GROUND_HEIGHT := 0.05
const TAKEOFF_HEIGHT := 0.8
const DEFAULT_SPEED := 1.5
const ROTATION_SPEED := 120.0
const MANUAL_SPEED := 1.0
const MANUAL_ROTATION_SPEED := 90.0
const CURVE_PREVIEW_STEPS := 24
const PREVIEW_TIME_STEP := 0.05
const FLIP_DURATION := 0.7
const FLIP_HOP := 0.18
const EMERGENCY_FALL_SPEED := 4.0
const MAX_FLIGHT_TIME := 780.0
const CAMERA_OFFSET := Vector3(0.0, 0.035, 0.11)
const OBSTACLE_LAYER := 1
const COLLISION_RADIUS := 0.04

const DIRECTIONS := {
	"up": Vector3.UP,
	"down": Vector3.DOWN,
	"forward": Vector3.BACK,
	"back": Vector3.FORWARD,
	"left": Vector3.RIGHT,
	"right": Vector3.LEFT,
}
const FLIP_AXES := {
	"f": Vector3.RIGHT,
	"b": Vector3.LEFT,
	"l": Vector3.FORWARD,
	"r": Vector3.BACK,
}
const MANUAL_KEYS := {
	KEY_W: "forward",
	KEY_S: "back",
	KEY_A: "left",
	KEY_D: "right",
	KEY_SPACE: "up",
	KEY_SHIFT: "down",
}

var camera_mount := Node3D.new()

var _rotors := DroneRotors.new()
var _queue: Array[String] = []
var _motion := Motion.NONE
var _command := ""
var _landed := true
var _collided := false
var _manual_mode := false
var _step_mode := false
var _waiting_for_step := false

var _cruise_speed := DEFAULT_SPEED
var _speed := DEFAULT_SPEED
var _segment_speed := DEFAULT_SPEED

var _yaw := 0.0
var _target_yaw := 0.0
var _segment_start := Vector3.ZERO
var _segment_length := 0.0
var _target := Vector3.ZERO
var _curve: ArcPath
var _curve_progress := 0.0
var _flip_axis := Vector3.RIGHT
var _flip_progress := 0.0
var _wait_left := 0.0
var _rc_velocity := Vector3.ZERO
var _rc_turn := 0.0
var _flight_time := 0.0
var _measured_speed := 0.0

var _sweep := PhysicsShapeQueryParameters3D.new()

@onready var _model: Node3D = $DroneModel


func _ready() -> void:
	place_at(0, 0)
	_add_collision_area()
	camera_mount.position = CAMERA_OFFSET
	camera_mount.rotation_degrees.y = 180.0
	_model.add_child(camera_mount)
	_rotors.setup($DroneModel/MeshInstance3D)
	_model.add_child(_rotors)


func _process(delta: float) -> void:
	var previous := position
	_update_motion(delta)
	if previous.distance_to(position) > COLLISION_RADIUS:
		_sweep_obstacles(previous)
	if delta > 0.0:
		_measured_speed = previous.distance_to(position) / delta
	_rotors.is_powered = not _landed and not _is_falling()
	if not _landed:
		_flight_time += delta


func _update_motion(delta: float) -> void:
	if _manual_mode:
		_process_manual(delta)
		return
	match _motion:
		Motion.LINEAR:
			_process_linear(delta)
		Motion.ROTATION:
			_process_rotation(delta)
		Motion.CURVE:
			_process_curve(delta)
		Motion.FLIP:
			_process_flip(delta)
		Motion.WAIT:
			_process_wait(delta)
		Motion.NONE:
			if not _queue.is_empty() and not _waiting_for_step:
				_execute(_queue.pop_front())


func queue_command(command: String) -> void:
	_queue.append(command)


func pending_count() -> int:
	return _queue.size()


func is_idle() -> bool:
	return _motion == Motion.NONE and _queue.is_empty()


func telemetry() -> Dictionary:
	return {
		"battery": ceili(100.0 * maxf(1.0 - _flight_time / MAX_FLIGHT_TIME, 0.0)),
		"height": roundi((position.y - GROUND_HEIGHT) / CM),
		"speed": roundi(_measured_speed / CM),
		"yaw": roundi(wrapf(-_yaw, -180.0, 180.0)),
		"time": int(_flight_time),
	}


func place_at(field_x: int, field_z: int) -> void:
	position = Arena.field_center(field_x, field_z, GROUND_HEIGHT)
	_target = position
	_set_yaw(0.0)


func reset(field_x: int, field_z: int) -> void:
	_stop()
	_waiting_for_step = false
	_command = ""
	_landed = true
	_collided = false
	_flight_time = 0.0
	_speed = _cruise_speed
	place_at(field_x, field_z)
	was_reset.emit()


func set_cruise_speed(speed: float) -> void:
	_cruise_speed = speed
	_speed = speed
	_segment_speed = speed


func is_waiting_for_sync() -> bool:
	return _motion == Motion.SYNC


func release_sync() -> void:
	_motion = Motion.NONE
	_waiting_for_step = _step_mode


func collide_with(obstacle_name: String) -> void:
	if _landed or (_collided and not _manual_mode):
		return
	if not _manual_mode:
		_collided = true
		if not _is_falling():
			_stop()
	collision_occurred.emit(obstacle_name)


func is_manual() -> bool:
	return _manual_mode


func _is_falling() -> bool:
	return _command == "emergency"


func set_step_mode(enabled: bool) -> void:
	_step_mode = enabled
	_waiting_for_step = enabled and _motion == Motion.NONE


func next_step() -> void:
	_complete_motion()
	if not _queue.is_empty():
		_execute(_queue.pop_front())
		_complete_motion()
	_waiting_for_step = true


func set_manual_mode(enabled: bool) -> void:
	_manual_mode = enabled
	if not enabled:
		return
	_stop()
	_waiting_for_step = false
	_command = ""
	_collided = false
	if _landed:
		position.y = GROUND_HEIGHT + TAKEOFF_HEIGHT
		_landed = false


func _execute(command: String) -> void:
	var parts := command.split(" ", false)
	if parts.is_empty():
		return
	var args: Array[float] = []
	for i in range(1, parts.size()):
		args.append(parts[i].to_float())

	_command = command
	_segment_start = position
	_segment_length = 0.0
	_segment_speed = _speed

	match parts[0]:
		"takeoff":
			_landed = false
			_move_to(position + Vector3.UP * TAKEOFF_HEIGHT)
		"land":
			_move_to(Vector3(position.x, GROUND_HEIGHT, position.z))
		"up", "down", "forward", "back", "left", "right" when args.size() == 1:
			_landed = false
			_move_to(position + _to_world(DIRECTIONS[parts[0]] * args[0] * CM))
		"cw" when args.size() == 1:
			_rotate_by(-args[0])
		"ccw" when args.size() == 1:
			_rotate_by(args[0])
		"flip" when parts.size() == 2 and FLIP_AXES.has(parts[1]):
			if not _landed:
				_flip_axis = FLIP_AXES[parts[1]]
				_flip_progress = 0.0
				_motion = Motion.FLIP
		"rc_control" when args.size() == 4:
			_rc_velocity = Vector3(-args[0], args[2], args[1]) * CM
			_rc_turn = -args[3]
		"wait" when args.size() == 1:
			_wait_left = args[0]
			_motion = Motion.WAIT
		"sync":
			_motion = Motion.SYNC
		"streamon":
			stream_toggled.emit(true)
		"streamoff":
			stream_toggled.emit(false)
		"emergency":
			_stop()
			_segment_speed = EMERGENCY_FALL_SPEED
			_move_to(Vector3(position.x, GROUND_HEIGHT, position.z))
		"set_speed" when args.size() == 1:
			_speed = _speed_or_current(args[0])
		"go" when args.size() >= 3:
			_landed = false
			if args.size() > 3:
				_segment_speed = _speed_or_current(args[3])
			_move_to(position + _sdk_offset(args[0], args[1], args[2]))
		"curve" when args.size() >= 6:
			_landed = false
			if args.size() > 6:
				_segment_speed = _speed_or_current(args[6])
			_curve_through(
				position + _sdk_offset(args[0], args[1], args[2]),
				position + _sdk_offset(args[3], args[4], args[5])
			)
		_:
			push_warning("Ignoring invalid drone command: '%s'" % command)


func _speed_or_current(cm_per_second: float) -> float:
	return cm_per_second * CM if cm_per_second > 0.0 else _speed


func _move_to(target: Vector3) -> void:
	_target = _above_ground(target)
	_segment_length = _segment_start.distance_to(_target)
	_motion = Motion.LINEAR


func _rotate_by(degrees: float) -> void:
	_target_yaw = _yaw + degrees
	_motion = Motion.ROTATION


func _curve_through(middle: Vector3, target: Vector3) -> void:
	_target = _above_ground(target)
	_curve = ArcPath.new(_segment_start, middle, target)
	_segment_length = _curve.length
	_curve_progress = 0.0
	_motion = Motion.CURVE


func _above_ground(point: Vector3) -> Vector3:
	return Vector3(point.x, maxf(point.y, GROUND_HEIGHT), point.z)


func _sdk_offset(x: float, y: float, z: float) -> Vector3:
	return _to_world(Vector3(y, z, x) * CM)


func _to_world(local: Vector3) -> Vector3:
	return local.rotated(Vector3.UP, deg_to_rad(_yaw))


func _set_yaw(degrees: float) -> void:
	_yaw = degrees
	_target_yaw = degrees
	rotation_degrees = Vector3(0.0, degrees, 0.0)


func _stop() -> void:
	_queue.clear()
	_motion = Motion.NONE
	_rc_velocity = Vector3.ZERO
	_rc_turn = 0.0
	_level_model()


func _level_model() -> void:
	_model.transform = Transform3D.IDENTITY


func _process_linear(delta: float) -> void:
	position = position.move_toward(_target, _segment_speed * delta)
	position_changed.emit(position)
	if position.is_equal_approx(_target):
		_finish_motion()


func _process_rotation(delta: float) -> void:
	_yaw = move_toward(_yaw, _target_yaw, ROTATION_SPEED * delta)
	rotation_degrees.y = _yaw
	if is_equal_approx(_yaw, _target_yaw):
		_finish_motion()


func _process_curve(delta: float) -> void:
	_curve_progress = minf(_curve_progress + _segment_speed * delta / maxf(_segment_length, CM), 1.0)
	position = _curve_point(_curve_progress)
	position_changed.emit(position)
	if _curve_progress >= 1.0:
		_finish_motion()


func _process_flip(delta: float) -> void:
	_flip_progress = minf(_flip_progress + delta / FLIP_DURATION, 1.0)
	_model.basis = Basis(_flip_axis, TAU * smoothstep(0.0, 1.0, _flip_progress))
	_model.position.y = sin(PI * _flip_progress) * FLIP_HOP
	if _flip_progress >= 1.0:
		_finish_motion()


func _process_wait(delta: float) -> void:
	_drift(minf(delta, _wait_left))
	_wait_left -= delta
	if _wait_left <= 0.0:
		_finish_motion()


func _drift(duration: float) -> void:
	if _landed or (_rc_velocity.is_zero_approx() and is_zero_approx(_rc_turn)):
		return
	var previous := position
	position = _above_ground(position + _to_world(_rc_velocity) * duration)
	_segment_length += previous.distance_to(position)
	_set_yaw(_yaw + _rc_turn * duration)
	position_changed.emit(position)


func _curve_point(t: float) -> Vector3:
	return _above_ground(_curve.point(t))


func _complete_motion() -> void:
	if _motion == Motion.CURVE:
		for i in range(1, CURVE_PREVIEW_STEPS):
			var t := lerpf(_curve_progress, 1.0, float(i) / CURVE_PREVIEW_STEPS)
			position_changed.emit(_curve_point(t))
	elif _motion == Motion.WAIT:
		while _wait_left > 0.0:
			_drift(minf(PREVIEW_TIME_STEP, _wait_left))
			_wait_left -= PREVIEW_TIME_STEP
	if _motion != Motion.NONE and _motion != Motion.SYNC:
		_finish_motion()


func _finish_motion() -> void:
	var finished := _motion
	_motion = Motion.NONE
	_waiting_for_step = _step_mode
	if finished == Motion.ROTATION:
		_set_yaw(_target_yaw)
		return
	if finished == Motion.FLIP:
		_level_model()
		return
	if finished == Motion.WAIT:
		segment_finished.emit(_segment_start, position, _command, _segment_length)
		return
	position = _target
	if _command == "land" or _command == "emergency":
		_landed = true
	position_changed.emit(position)
	segment_finished.emit(_segment_start, position, _command, _segment_length)


func _process_manual(delta: float) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is TextEdit or focused is LineEdit:
		return
	var direction := Vector3.ZERO
	for key: Key in MANUAL_KEYS:
		if Input.is_key_pressed(key):
			direction += DIRECTIONS[MANUAL_KEYS[key]]
	if not direction.is_zero_approx():
		var offset := _to_world(direction.normalized()) * MANUAL_SPEED * delta
		position = _above_ground(position + offset)
		position_changed.emit(position)
	var turn := int(Input.is_key_pressed(KEY_Q)) - int(Input.is_key_pressed(KEY_E))
	if turn != 0:
		_set_yaw(_yaw + turn * MANUAL_ROTATION_SPEED * delta)


func _add_collision_area() -> void:
	var shape := SphereShape3D.new()
	shape.radius = COLLISION_RADIUS
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var area := Area3D.new()
	area.name = "CollisionArea"
	area.collision_layer = 0
	area.collision_mask = OBSTACLE_LAYER
	area.add_child(collider)
	area.body_entered.connect(_on_body_entered)
	add_child(area)
	_sweep.shape = shape
	_sweep.collision_mask = OBSTACLE_LAYER


func _sweep_obstacles(from: Vector3) -> void:
	if _manual_mode or _landed or _collided or _is_falling():
		return
	var space := get_world_3d().direct_space_state
	_sweep.transform = Transform3D(Basis.IDENTITY, from)
	_sweep.motion = position - from
	var reach := space.cast_motion(_sweep)[1]
	if reach >= 1.0:
		return
	_sweep.transform.origin = from + _sweep.motion * reach
	_sweep.motion = Vector3.ZERO
	var hits := space.intersect_shape(_sweep, 1)
	if hits.is_empty():
		return
	position = _sweep.transform.origin
	_on_body_entered(hits[0].collider)


func _on_body_entered(body: Node3D) -> void:
	var course := body.get_parent() as ObstacleCourse
	collide_with(course.display_name if course else String(body.name))
