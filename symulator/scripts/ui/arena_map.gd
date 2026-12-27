class_name ArenaMap
extends Control

signal fields_changed(fields: Array[Vector2i])
signal drone_selected(index: int)

const LARGE_CELL := 18.0

var fields: Array[Vector2i] = []
var side := SwarmFormation.GRID_FIELDS:
	set(value):
		side = value
		queue_redraw()

var _margin: float
var _obstacles: Array[PackedVector2Array] = []
var _helipads: Array[Vector2i] = []
var _selected := 0
var _dragged := -1
var _hovered_field := Vector2i(-1, -1)


func _init(extent := 440.0, margin := 24.0) -> void:
	custom_minimum_size = Vector2.ONE * extent
	_margin = margin
	mouse_exited.connect(_on_mouse_exited)


func show_landmarks(obstacles: Array[PackedVector2Array], helipads: Array[Vector2i]) -> void:
	_obstacles = obstacles
	_helipads = helipads
	queue_redraw()


func show_fields(new_fields: Array[Vector2i], selected: int) -> void:
	fields = new_fields.duplicate()
	_selected = selected
	queue_redraw()


func field_position(field: Vector2i) -> Vector2:
	return _origin() + (Vector2(field) + Vector2.ONE * 0.5) * _cell()


func _cell() -> float:
	return floorf((minf(size.x, size.y) - _margin) / side)


func _origin() -> Vector2:
	var used := _cell() * side + _margin
	return Vector2((size.x - used) / 2.0 + _margin, _margin).floor()


func _field_at(point: Vector2) -> Vector2i:
	var field := Vector2i(((point - _origin()) / _cell()).floor())
	return field if Rect2i(0, 0, side, side).has_point(field) else Vector2i(-1, -1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(_field_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var field := _field_at(event.position)
		if event.pressed:
			_dragged = fields.find(field)
			if fields.size() == 1 and field.x >= 0:
				_dragged = 0
			if _dragged >= 0:
				_selected = _dragged
				drone_selected.emit(_dragged)
		elif _dragged >= 0:
			_drop(field)
		_hovered_field = field
		queue_redraw()
		accept_event()


func _drop(field: Vector2i) -> void:
	var index := _dragged
	_dragged = -1
	if field.x < 0 or field == fields[index]:
		return
	var other := fields.find(field)
	if other >= 0:
		fields[other] = fields[index]
	fields[index] = field
	fields_changed.emit(fields.duplicate())


func _on_mouse_exited() -> void:
	_hover(Vector2i(-1, -1))


func _hover(field: Vector2i) -> void:
	if field == _hovered_field:
		return
	_hovered_field = field
	queue_redraw()


func _draw() -> void:
	var cell := _cell()
	var origin := _origin()
	for x in side:
		for y in side:
			var color := UiStyle.CARD if (x + y) % 2 == 0 else UiStyle.FIELD
			var field := Vector2i(x, y)
			if _helipads.has(field):
				color = Color(UiStyle.WARNING, 0.35)
			if field == _hovered_field:
				color = UiStyle.HOVER.lightened(0.15)
			draw_rect(Rect2(origin + Vector2(field) * cell, Vector2.ONE * (cell - 1.0)), color)
	var label_step := 1 if cell >= LARGE_CELL else 3
	for i in range(0, side, label_step):
		_draw_text(str(i), origin + Vector2((i + 0.5) * cell, -_margin * 0.42), Arena.X_COLOR, 11)
		_draw_text(str(i), origin + Vector2(-_margin * 0.5, (i + 0.5) * cell), Arena.Y_COLOR, 11)
	var scale_factor := cell / Arena.FIELD_SIZE
	for line in _obstacles:
		draw_line(
			origin + line[0] * scale_factor, origin + line[1] * scale_factor,
			UiStyle.ERROR, 3.0, true
		)
	for i in fields.size():
		var center := field_position(fields[i])
		if i == _dragged and _hovered_field.x >= 0:
			center = field_position(_hovered_field)
		_draw_drone(center, i, cell)


func _draw_drone(center: Vector2, index: int, cell: float) -> void:
	var radius := cell * 0.4
	var color := Fleet.COLORS[index]
	var nose := cell * 0.18
	var tip := center + Vector2.DOWN * (radius + nose * 1.2)
	draw_colored_polygon(PackedVector2Array([
		tip, center + Vector2(-nose, radius - 1.0), center + Vector2(nose, radius - 1.0)
	]), color)
	draw_circle(center, radius, color, true, -1.0, true)
	if index == _selected and fields.size() > 1:
		draw_arc(center, radius + 2.5, 0.0, TAU, 32, Color.WHITE, 2.0, true)
	if fields.size() > 1:
		_draw_text(str(index + 1), center, UiStyle.BACKGROUND, clampi(int(cell * 0.62), 9, 14))


func _draw_text(text: String, center: Vector2, color: Color, font_size: int) -> void:
	var font := UiStyle.UI_FONT
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := center + Vector2(-extent.x / 2.0, extent.y / 2.0 - font.get_descent(font_size))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
