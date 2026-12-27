class_name Segmented
extends HBoxContainer

signal selected(index: int)

var _buttons: Array[Button] = []


func _init(options: Array[String] = []) -> void:
	add_theme_constant_override("separation", 6)
	set_options(options)


func set_options(options: Array[String], colors: Array[Color] = []) -> void:
	for button in _buttons:
		remove_child(button)
		button.queue_free()
	_buttons.clear()
	for i in options.size():
		var button := UiStyle.button(options[i], _on_pressed.bind(i))
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i < colors.size():
			button.add_theme_color_override("font_color", colors[i])
			for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
				var base := UiStyle.CARD if state == "normal" else UiStyle.HOVER
				var border := colors[i] if state.contains("pressed") else UiStyle.BORDER
				button.add_theme_stylebox_override(state, UiStyle.box(base, 4, 7, border))
		add_child(button)
		_buttons.append(button)
	mark(0)


func mark(index: int) -> void:
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)


func _on_pressed(index: int) -> void:
	mark(index)
	selected.emit(index)
