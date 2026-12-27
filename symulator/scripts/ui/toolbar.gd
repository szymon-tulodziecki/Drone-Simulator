class_name Toolbar
extends PanelContainer

signal sidebar_toggled
signal step_mode_toggled(enabled: bool)
signal next_step_pressed
signal run_pressed
signal reset_pressed

const LOGO := preload("res://assets/icon/icon.svg")
const MENU_ICON := preload("res://assets/icons/menu.svg")
const PLAY_ICON := preload("res://assets/icons/play.svg")
const STEP_ICON := preload("res://assets/icons/step.svg")
const RESET_ICON := preload("res://assets/icons/reset.svg")

var tabs := ViewTabs.new()

var _step_switch: CheckButton


func _init() -> void:
	UiStyle.apply_panel(self)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	var menu := UiStyle.button("", sidebar_toggled.emit, MENU_ICON)
	menu.tooltip_text = "Show or hide the sidebar"
	row.add_child(menu)
	row.add_child(_create_logo())
	row.add_child(UiStyle.label("Drone Simulator", UiStyle.TEXT, 16))
	row.add_child(UiStyle.spacer())
	row.add_child(tabs)
	row.add_child(UiStyle.spacer())

	_step_switch = UiStyle.switch("Step mode", false, step_mode_toggled.emit)
	_step_switch.tooltip_text = "Execute one command at a time"
	row.add_child(_step_switch)
	var next := UiStyle.colored_button(
		"Next step", UiStyle.AMBER, next_step_pressed.emit, STEP_ICON
	)
	next.tooltip_text = "Execute the next command (turns step mode on if needed)"
	row.add_child(next)
	row.add_child(UiStyle.colored_button("Run", UiStyle.GREEN, run_pressed.emit, PLAY_ICON))
	row.add_child(UiStyle.colored_button("Reset", UiStyle.RED, reset_pressed.emit, RESET_ICON))


func is_step_mode() -> bool:
	return _step_switch.button_pressed


func enable_step_mode() -> void:
	_step_switch.button_pressed = true


func _create_logo() -> TextureRect:
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.custom_minimum_size = Vector2(34, 34)
	return logo
