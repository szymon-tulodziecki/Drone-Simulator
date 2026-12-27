class_name TelemetryPanel
extends PanelContainer

const FIELDS: Array[String] = ["Battery", "Height", "Speed", "Yaw", "Flight time"]
const LOW_BATTERY := 20

var drone: Drone

var _is_battery_low := false
var _title := UiStyle.label("", UiStyle.TEXT, 15)
var _values: Dictionary[String, Label] = {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.box(Color(UiStyle.PANEL, 0.88), 14, 8, UiStyle.BORDER))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_title.visible = false
	row.add_child(_title)
	for field in FIELDS:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(UiStyle.label(field, UiStyle.TEXT_MUTED, 11))
		_values[field] = UiStyle.label("", UiStyle.TEXT, 15)
		_values[field].custom_minimum_size.x = 66
		column.add_child(_values[field])
		row.add_child(column)


func show_drone(new_drone: Drone, title: String, color: Color) -> void:
	drone = new_drone
	_title.text = title
	_title.visible = title != ""
	_title.add_theme_color_override("font_color", color)


func _process(_delta: float) -> void:
	if not drone or not visible:
		return
	var state := drone.telemetry()
	_values["Battery"].text = "%d%%" % state.battery
	_mark_battery(state.battery < LOW_BATTERY)
	_values["Height"].text = "%d cm" % state.height
	_values["Speed"].text = "%d cm/s" % state.speed
	_values["Yaw"].text = "%d°" % state.yaw
	@warning_ignore("integer_division")
	_values["Flight time"].text = "%d:%02d" % [state.time / 60, state.time % 60]


func _mark_battery(is_low: bool) -> void:
	if is_low == _is_battery_low:
		return
	_is_battery_low = is_low
	_values["Battery"].add_theme_color_override(
		"font_color", UiStyle.ERROR if is_low else UiStyle.TEXT
	)
