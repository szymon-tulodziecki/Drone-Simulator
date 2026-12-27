class_name SwarmEditor
extends PanelContainer

signal fields_changed(fields: Array[Vector2i])
signal drone_selected(index: int)
signal closed

const CLOSE_ICON := preload("res://assets/icons/close.svg")

var _map := ArenaMap.new()


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, 16, 12, UiStyle.BORDER))
	mouse_force_pass_scroll_events = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)

	var header := HBoxContainer.new()
	header.add_child(UiStyle.label("Swarm positions", UiStyle.TEXT, 16))
	header.add_child(UiStyle.spacer())
	header.add_child(UiStyle.button("", closed.emit, CLOSE_ICON))
	column.add_child(header)
	column.add_child(UiStyle.label(
		"Drag a drone to another field. Dropping it on a drone swaps them.", UiStyle.TEXT_MUTED, 12
	))
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.fields_changed.connect(fields_changed.emit)
	_map.drone_selected.connect(drone_selected.emit)
	column.add_child(_map)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	footer.add_child(UiStyle.label("Formation", UiStyle.TEXT_MUTED, 12))
	for formation: String in SwarmFormation.NAMES:
		footer.add_child(UiStyle.button(formation, _apply_formation.bind(formation)))
	footer.add_child(UiStyle.spacer())
	footer.add_child(UiStyle.colored_button("Done", UiStyle.GREEN, closed.emit, null))
	column.add_child(footer)


func show_landmarks(obstacles: Array[PackedVector2Array], helipads: Array[Vector2i]) -> void:
	_map.show_landmarks(obstacles, helipads)


func show_fields(fields: Array[Vector2i], selected: int) -> void:
	_map.show_fields(fields, selected)


func _apply_formation(formation: String) -> void:
	fields_changed.emit(SwarmFormation.create(formation, _map.fields.size()))
