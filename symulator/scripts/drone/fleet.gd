class_name Fleet
extends Node3D

signal collision_occurred(drone_number: int, obstacle_name: String)
signal stream_toggled(enabled: bool)
signal selection_changed(index: int)

const MAX_DRONES := 6
const MIN_SWARM := 2
const CRASH_DISTANCE := 0.2
const DRONE_SCENE := preload("res://scenes/drone.tscn")
const COLORS: Array[Color] = [
	Color("14e08c"), Color("38b6ff"), Color("ff9f43"),
	Color("ff6b9d"), Color("c792ff"), Color("ffe14d"),
]
const TAG_HEIGHT := 0.16

var drones: Array[Drone] = []
var trail: FlightTrail
var fields: Array[Vector2i] = []
var selected := 0

var _tags: Array[Label3D] = []
var _show_trail := true
var _cruise_speed := Drone.DEFAULT_SPEED
var _step_mode := false
var _touching: Dictionary[Vector2i, bool] = {}


func _ready() -> void:
	set_fields([Vector2i.ZERO])
	trail = FlightTrail.new()
	trail.drone = drones[0]
	add_child(trail)


func _process(_delta: float) -> void:
	_release_sync()
	_check_crashes()


func set_fields(new_fields: Array[Vector2i]) -> void:
	fields = new_fields.slice(0, MAX_DRONES)
	while drones.size() > fields.size():
		_remove_last_drone()
	while drones.size() < fields.size():
		_add_drone()
	for tag in _tags:
		tag.visible = drones.size() > 1
	if selected >= drones.size():
		select(0)
	_update_trail()
	reset()


func select(index: int) -> void:
	current().set_manual_mode(false)
	selected = index
	selection_changed.emit(index)


func current() -> Drone:
	return drones[mini(selected, drones.size() - 1)]


func reset() -> void:
	for i in drones.size():
		drones[i].reset(fields[i].x, fields[i].y)


func load_programs(programs: Array) -> void:
	reset()
	for i in mini(drones.size(), programs.size()):
		for command: String in programs[i]:
			drones[i].queue_command(command)


func is_idle() -> bool:
	return drones.all(func(drone: Drone) -> bool: return drone.is_idle())


func pending_steps() -> int:
	var result := 0
	for drone in drones:
		result = maxi(result, drone.pending_count())
	return result


func next_step() -> void:
	_release_sync()
	for drone in drones:
		if not drone.is_waiting_for_sync():
			drone.next_step()
	_check_crashes()


func set_step_mode(enabled: bool) -> void:
	_step_mode = enabled
	for drone in drones:
		drone.set_step_mode(enabled)


func set_cruise_speed(speed: float) -> void:
	_cruise_speed = speed
	for drone in drones:
		drone.set_cruise_speed(speed)


func set_trail_visible(enabled: bool) -> void:
	_show_trail = enabled
	_update_trail()


func _update_trail() -> void:
	if not trail:
		return
	trail.is_recording = drones.size() == 1
	trail.visible = _show_trail and trail.is_recording


func _add_drone() -> void:
	var index := drones.size()
	var drone: Drone = DRONE_SCENE.instantiate()
	drone.name = "Drone%d" % (index + 1)
	add_child(drone)
	drone.set_cruise_speed(_cruise_speed)
	drone.set_step_mode(_step_mode)
	drone.collision_occurred.connect(
		func(obstacle: String) -> void: collision_occurred.emit(index + 1, obstacle)
	)
	drone.stream_toggled.connect(_on_stream_toggled.bind(index))
	drones.append(drone)

	var tag := MeshFactory.label(str(index + 1), COLORS[index], 72, 0.002)
	tag.position.y = TAG_HEIGHT
	MeshFactory.mark_as_overlay(tag)
	drone.add_child(tag)
	_tags.append(tag)


func _remove_last_drone() -> void:
	_tags.pop_back()
	drones.pop_back().queue_free()


func _release_sync() -> void:
	var waiting: Array[Drone] = []
	for drone in drones:
		if drone.is_waiting_for_sync():
			waiting.append(drone)
		elif not drone.is_idle():
			return
	for drone in waiting:
		drone.release_sync()


func _check_crashes() -> void:
	for i in drones.size():
		for j in range(i + 1, drones.size()):
			var pair := Vector2i(i, j)
			if drones[i].position.distance_to(drones[j].position) >= CRASH_DISTANCE:
				_touching.erase(pair)
				continue
			var is_new := not _touching.has(pair)
			_touching[pair] = true
			_report_crash(drones[i], j, is_new)
			_report_crash(drones[j], i, is_new)


func _report_crash(drone: Drone, other: int, is_new: bool) -> void:
	if is_new or not drone.is_manual():
		drone.collide_with("drone %d" % (other + 1))


func _on_stream_toggled(enabled: bool, index: int) -> void:
	if index == selected:
		stream_toggled.emit(enabled)
