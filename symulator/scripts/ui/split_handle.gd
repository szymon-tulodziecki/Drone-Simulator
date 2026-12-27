class_name SplitHandle
extends Control

signal dragged(position_x: float)
signal released
signal reset_requested

const WIDTH := 14.0
const GRIP_SIZE := Vector2(4.0, 44.0)

var _is_dragging := false
var _is_hovered := false


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_HSIZE
	mouse_force_pass_scroll_events = false
	tooltip_text = "Drag to resize, drag to an edge to collapse, double-click to reset"
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.double_click:
			_is_dragging = false
			reset_requested.emit()
		elif event.pressed:
			_is_dragging = true
		elif _is_dragging:
			_is_dragging = false
			released.emit()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _is_dragging:
		dragged.emit(event.global_position.x)
		accept_event()


func _draw() -> void:
	var active := _is_dragging or _is_hovered
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.HOVER if active else UiStyle.PANEL)
	var grip := UiStyle.box(UiStyle.ACCENT if active else UiStyle.TEXT_MUTED, 0, 0)
	grip.set_corner_radius_all(2)
	draw_style_box(grip, Rect2((size - GRIP_SIZE) / 2.0, GRIP_SIZE))


func _set_hovered(hovered: bool) -> void:
	_is_hovered = hovered
	queue_redraw()
