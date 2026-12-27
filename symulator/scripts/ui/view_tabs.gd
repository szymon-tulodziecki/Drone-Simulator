class_name ViewTabs
extends PanelContainer

signal view_changed(view: View)

enum View { SCENE, CODE, SPLIT }

const TABS := {
	View.SCENE: ["Scene", preload("res://assets/icons/scene.svg")],
	View.CODE: ["Code", preload("res://assets/icons/code.svg")],
	View.SPLIT: ["Split", preload("res://assets/icons/split.svg")],
}

var view := View.SCENE

var _buttons: Dictionary[View, Button] = {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.FIELD, 3, 3, UiStyle.BORDER))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	add_child(row)
	for key: View in TABS:
		var tab := UiStyle.button(TABS[key][0], select.bind(key), TABS[key][1])
		tab.toggle_mode = true
		tab.add_theme_stylebox_override("normal", UiStyle.box(Color.TRANSPARENT, 14, 4))
		tab.add_theme_stylebox_override("hover", UiStyle.box(UiStyle.HOVER, 14, 4))
		tab.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.ACCENT.darkened(0.3), 14, 4))
		tab.add_theme_stylebox_override(
			"hover_pressed", UiStyle.box(UiStyle.ACCENT.darkened(0.2), 14, 4)
		)
		row.add_child(tab)
		_buttons[key] = tab
	_update_buttons()


func select(new_view: View) -> void:
	view = new_view
	_update_buttons()
	view_changed.emit(view)


func _update_buttons() -> void:
	for key in _buttons:
		_buttons[key].set_pressed_no_signal(key == view)
