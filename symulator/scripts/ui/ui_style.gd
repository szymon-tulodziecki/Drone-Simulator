class_name UiStyle
extends RefCounted

const BACKGROUND := Color("0f1723")
const PANEL := Color("152030")
const CARD := Color("1c2a3d")
const FIELD := Color("0f1826")
const BORDER := Color("2a3b53")
const HOVER := Color("26374e")
const TEXT := Color("e3ebf5")
const TEXT_MUTED := Color("8fa3bc")
const ACCENT := Color("14b8a6")
const GREEN := Color("159a68")
const RED := Color("b83a4b")
const AMBER := Color("b7741a")
const SUCCESS := Color("4ade9f")
const WARNING := Color("f5c04e")
const ERROR := Color("ff8a8a")
const ERROR_LINE := Color("5a1f2b")
const WARNING_LINE := Color("4a3a16")

const SIDEBAR_WIDTH := 272
const TOOLBAR_HEIGHT := 56
const STATUS_BAR_HEIGHT := 30
const RADIUS := 8

const UI_FONT := preload("res://assets/fonts/Inter.ttf")
const CODE_FONT := preload("res://assets/fonts/JetBrainsMono.ttf")
const SWITCH_ON := preload("res://assets/icons/switch_on.svg")
const SWITCH_OFF := preload("res://assets/icons/switch_off.svg")


static func create_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = UI_FONT
	theme.default_font_size = 14
	theme.set_color("font_color", "Label", TEXT)

	theme.set_stylebox("normal", "Button", box(CARD, 12, 7, BORDER))
	theme.set_stylebox("hover", "Button", box(HOVER, 12, 7, BORDER))
	theme.set_stylebox("pressed", "Button", box(ACCENT.darkened(0.35), 12, 7, ACCENT))
	theme.set_stylebox("hover_pressed", "Button", box(ACCENT.darkened(0.25), 12, 7, ACCENT))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_constant("h_separation", "Button", 8)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		theme.set_color(state, "Button", TEXT)
	theme.set_color("font_hover_pressed_color", "Button", Color.WHITE)

	var switch_box := StyleBoxEmpty.new()
	switch_box.content_margin_top = 3
	switch_box.content_margin_bottom = 3
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		theme.set_stylebox(state, "CheckButton", switch_box)
	theme.set_icon("checked", "CheckButton", SWITCH_ON)
	theme.set_icon("unchecked", "CheckButton", SWITCH_OFF)
	theme.set_color("font_color", "CheckButton", TEXT)
	theme.set_color("font_pressed_color", "CheckButton", TEXT)
	theme.set_color("font_hover_color", "CheckButton", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "CheckButton", Color.WHITE)

	theme.set_stylebox("normal", "LineEdit", box(FIELD, 10, 6, BORDER))
	theme.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, 10, 6, ACCENT))
	theme.set_color("font_color", "LineEdit", TEXT)

	theme.set_stylebox("panel", "PopupMenu", box(CARD, 8, 8, BORDER))
	theme.set_stylebox("hover", "PopupMenu", box(HOVER, 4, 2))
	theme.set_color("font_color", "PopupMenu", TEXT)

	theme.set_stylebox("panel", "TooltipPanel", box(CARD, 10, 6, BORDER))
	theme.set_color("font_color", "TooltipLabel", TEXT)

	for bar: String in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", bar, box(Color.TRANSPARENT, 3, 3))
		theme.set_stylebox("grabber", bar, box(BORDER, 3, 3))
		theme.set_stylebox("grabber_highlight", bar, box(TEXT_MUTED, 3, 3))
		theme.set_stylebox("grabber_pressed", bar, box(ACCENT, 3, 3))
	return theme


static func apply_panel(panel: PanelContainer, margin_x := 12, margin_y := 8) -> void:
	var style := box(PANEL, margin_x, margin_y)
	style.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_force_pass_scroll_events = false


static func label(text: String, color := TEXT, font_size := 14) -> Label:
	var result := Label.new()
	result.text = text
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_theme_color_override("font_color", color)
	result.add_theme_font_size_override("font_size", font_size)
	return result


static func button(text: String, on_pressed: Callable, icon: Texture2D = null) -> Button:
	var result := Button.new()
	result.text = text
	result.icon = icon
	result.focus_mode = Control.FOCUS_NONE
	if on_pressed.is_valid():
		result.pressed.connect(on_pressed)
	return result


static func colored_button(
	text: String, color: Color, on_pressed: Callable, icon: Texture2D
) -> Button:
	var result := button(text, on_pressed, icon)
	result.add_theme_stylebox_override("normal", box(color, 14, 7))
	result.add_theme_stylebox_override("hover", box(color.lightened(0.12), 14, 7))
	result.add_theme_stylebox_override("pressed", box(color.darkened(0.2), 14, 7))
	return result


static func switch(text: String, enabled: bool, on_toggled: Callable) -> CheckButton:
	var result := CheckButton.new()
	result.text = text
	result.button_pressed = enabled
	result.focus_mode = Control.FOCUS_NONE
	result.toggled.connect(on_toggled)
	return result


static func spin_box(minimum: float, maximum: float, step: float, value: float) -> SpinBox:
	var result := SpinBox.new()
	result.min_value = minimum
	result.max_value = maximum
	result.step = step
	result.value = value
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var editor := result.get_line_edit()
	result.value_changed.connect(func(_value: float) -> void: editor.release_focus.call_deferred())
	return result


static func spacer() -> Control:
	var result := Control.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	return result


static func box(
	color: Color, margin_x: int, margin_y: int, border := Color.TRANSPARENT
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(RADIUS)
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	style.content_margin_top = margin_y
	style.content_margin_bottom = margin_y
	if border.a > 0.0:
		style.border_color = border
		style.set_border_width_all(1)
	return style
