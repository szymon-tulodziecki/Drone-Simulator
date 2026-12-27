class_name Sidebar
extends PanelContainer

signal swarm_toggled(enabled: bool)
signal swarm_size_changed(count: int)
signal swarm_edit_requested
signal drone_selected(index: int)
signal start_fields_changed(fields: Array[Vector2i])
signal speed_changed(meters_per_second: float)
signal manual_mode_toggled(enabled: bool)
signal obstacles_toggled(enabled: bool)
signal helipads_toggled(enabled: bool)
signal dimensions_toggled(enabled: bool)
signal decor_toggled(enabled: bool)
signal grid_size_selected(fields: int)
signal trail_toggled(enabled: bool)
signal lengths_toggled(enabled: bool)
signal trail_cleared
signal camera_toggled(enabled: bool)
signal telemetry_toggled(enabled: bool)

const GRID_SIZES: Array[int] = [8, 16]
const MAP_SIZE := 226.0

var _sections := VBoxContainer.new()
var _map := ArenaMap.new(MAP_SIZE, 16.0)
var _position_label := UiStyle.label("", UiStyle.TEXT, 12)
var _mode := Segmented.new(["Single", "Swarm"])
var _drone_picker := Segmented.new()
var _swarm_size := UiStyle.spin_box(Fleet.MIN_SWARM, Fleet.MAX_DRONES, 1, 3)
var _swarm_box := VBoxContainer.new()
var _grid_box := VBoxContainer.new()
var _trail_card: Control
var _manual_switch: CheckButton
var _camera_switch: CheckButton
var _grid_buttons: Dictionary[int, Button] = {}


func _init() -> void:
	UiStyle.apply_panel(self, 10, 10)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections.add_theme_constant_override("separation", 10)
	scroll.add_child(_sections)

	_build_drone_section()
	_build_live_view_section()
	_build_environment_section()
	_build_trail_section()


func disable_manual_mode() -> void:
	_manual_switch.button_pressed = false


func set_camera_enabled(enabled: bool) -> void:
	_camera_switch.button_pressed = enabled


func set_swarm_mode(enabled: bool) -> void:
	_mode.mark(int(enabled))
	_swarm_box.visible = enabled
	_grid_box.visible = not enabled
	_trail_card.visible = not enabled
	_camera_switch.visible = not enabled


func swarm_size() -> int:
	return int(_swarm_size.value)


func show_landmarks(obstacles: Array[PackedVector2Array], helipads: Array[Vector2i]) -> void:
	_map.show_landmarks(obstacles, helipads)


func show_drones(fields: Array[Vector2i], selected_index: int) -> void:
	_map.show_fields(fields, selected_index)
	_position_label.text = "X %d   Y %d" % [fields[selected_index].x, fields[selected_index].y]
	var names: Array[String] = []
	for i in fields.size():
		names.append(str(i + 1))
	_drone_picker.set_options(names, Fleet.COLORS)
	_drone_picker.mark(selected_index)


func set_grid_size(fields: int) -> void:
	_map.side = fields
	for size_option in _grid_buttons:
		_grid_buttons[size_option].set_pressed_no_signal(size_option == fields)


func _build_drone_section() -> void:
	var section := _add_section("DRONE")
	_mode.selected.connect(func(index: int) -> void: swarm_toggled.emit(index == 1))
	section.add_child(_mode)

	section.add_child(_row([
		UiStyle.label("Start position", UiStyle.TEXT_MUTED, 12), UiStyle.spacer(), _position_label
	]))
	_map.tooltip_text = "Click a field or drag the drone to set the start position"
	_map.fields_changed.connect(start_fields_changed.emit)
	_map.drone_selected.connect(drone_selected.emit)
	section.add_child(_map)

	_swarm_box.add_theme_constant_override("separation", 6)
	_swarm_size.suffix = "drones"
	_swarm_size.value_changed.connect(
		func(value: float) -> void: swarm_size_changed.emit(int(value))
	)
	_swarm_box.add_child(UiStyle.label("Swarm size (max %d)" % Fleet.MAX_DRONES, UiStyle.TEXT_MUTED, 12))
	_swarm_box.add_child(_swarm_size)
	_swarm_box.add_child(UiStyle.button("Large map and formations", swarm_edit_requested.emit))
	_swarm_box.add_child(UiStyle.label("Active drone", UiStyle.TEXT_MUTED, 12))
	_drone_picker.selected.connect(drone_selected.emit)
	_swarm_box.add_child(_drone_picker)
	_swarm_box.visible = false
	section.add_child(_swarm_box)

	section.add_child(UiStyle.label("Flight speed", UiStyle.TEXT_MUTED, 12))
	var speed := UiStyle.spin_box(0.1, 5.0, 0.1, Drone.DEFAULT_SPEED)
	speed.suffix = "m/s"
	speed.value_changed.connect(speed_changed.emit)
	section.add_child(speed)

	_manual_switch = UiStyle.switch("Keyboard control", false, manual_mode_toggled.emit)
	section.add_child(_manual_switch)
	section.add_child(UiStyle.label(
		"W A S D  move\nQ / E  rotate\nSpace / Shift  up / down", UiStyle.TEXT_MUTED, 12
	))


func _build_live_view_section() -> void:
	var section := _add_section("LIVE VIEW")
	_camera_switch = UiStyle.switch("Drone camera", true, camera_toggled.emit)
	section.add_child(_camera_switch)
	section.add_child(UiStyle.switch("Telemetry", true, telemetry_toggled.emit))


func _build_environment_section() -> void:
	var section := _add_section("ENVIRONMENT")
	section.add_child(UiStyle.switch("Obstacles", true, obstacles_toggled.emit))
	section.add_child(UiStyle.switch("Helipads", true, helipads_toggled.emit))
	section.add_child(UiStyle.switch("Dimensions", false, dimensions_toggled.emit))
	section.add_child(UiStyle.switch("Decorations", true, decor_toggled.emit))

	_grid_box.add_child(UiStyle.label("Grid size", UiStyle.TEXT_MUTED, 12))
	var buttons: Array[Control] = []
	for size_option in GRID_SIZES:
		var button := UiStyle.button(
			"%d × %d" % [size_option, size_option], grid_size_selected.emit.bind(size_option)
		)
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid_buttons[size_option] = button
		buttons.append(button)
	_grid_box.add_child(_row(buttons))
	section.add_child(_grid_box)
	set_grid_size(Arena.DEFAULT_FIELDS)


func _build_trail_section() -> void:
	var section := _add_section("FLIGHT TRAIL")
	_trail_card = section.get_parent()
	section.add_child(UiStyle.switch("Trail", true, trail_toggled.emit))
	section.add_child(UiStyle.switch("Segment lengths", true, lengths_toggled.emit))
	section.add_child(UiStyle.button("Clear trail", trail_cleared.emit))


func _add_section(title: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.CARD, 12, 10))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_sections.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content.add_child(UiStyle.label(title, UiStyle.ACCENT.lightened(0.2), 11))
	card.add_child(content)
	return content


static func _row(controls: Array[Control]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for control in controls:
		row.add_child(control)
	return row
