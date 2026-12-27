class_name DroneCameraView
extends PanelContainer

signal layout_changed
signal closed

const STREAM_SIZE := Vector2i(960, 720)
const SMALL_SIZE := Vector2(320, 240)
const LARGE_SIZE := Vector2(640, 480)
const HEADER_HEIGHT := 34.0
const PADDING := 6.0
const DOCKED := Vector2.ONE
const SNAP_DISTANCE := 28.0
const DIAGONAL_FOV := 82.6
const ENLARGE_ICON := preload("res://assets/icons/enlarge.svg")
const CLOSE_ICON := preload("res://assets/icons/close.svg")

var mount: Node3D

var _title := UiStyle.label("Drone camera", UiStyle.TEXT, 12)
var _camera := Camera3D.new()
var _is_large := false
var _is_dragging := false
var _anchor := DOCKED
var _free_area := Rect2()


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL, int(PADDING), int(PADDING), UiStyle.BORDER))
	mouse_force_pass_scroll_events = false
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	tooltip_text = "Drag to move, double-click to dock"
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)

	var header := HBoxContainer.new()
	header.add_child(UiStyle.label("  ●", UiStyle.ERROR, 12))
	header.add_child(_title)
	header.add_child(UiStyle.spacer())
	header.add_child(_header_button(ENLARGE_ICON, "Enlarge or shrink the preview", _toggle_size))
	header.add_child(_header_button(CLOSE_ICON, "Close the preview", closed.emit))
	column.add_child(header)

	var viewport := SubViewport.new()
	viewport.size = STREAM_SIZE
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.add_child(_camera)
	add_child(viewport)

	var picture := TextureRect.new()
	picture.texture = viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE

	var diagonal := Vector2(STREAM_SIZE).length()
	var half_tangent := tan(deg_to_rad(DIAGONAL_FOV / 2.0)) * STREAM_SIZE.y / diagonal
	_camera.fov = rad_to_deg(2.0 * atan(half_tangent))
	_camera.near = 0.02
	_camera.far = 400.0
	_camera.set_cull_mask_value(MeshFactory.OVERLAY_LAYER, false)


func _process(_delta: float) -> void:
	if mount and visible:
		_camera.global_transform = mount.global_transform


func show_drone(drone: Drone, title: String) -> void:
	mount = drone.camera_mount
	_title.text = title


func fit_into(area: Rect2, margin: float) -> void:
	var wanted := LARGE_SIZE if _is_large else SMALL_SIZE
	var chrome := Vector2(PADDING * 2.0, PADDING * 2.0 + HEADER_HEIGHT)
	var available := area.size - Vector2.ONE * margin * 2.0 - chrome
	var factor := minf(1.0, minf(available.x / wanted.x, available.y / wanted.y))
	size = wanted * maxf(factor, 0.1) + chrome
	var inner := area.grow(-margin)
	_free_area = Rect2(inner.position, (inner.size - size).max(Vector2.ZERO))
	position = _free_area.position + _free_area.size * _anchor


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed and not event.double_click
		if event.double_click:
			_anchor = DOCKED
			layout_changed.emit()
		elif not event.pressed:
			_snap_to_edges()
		accept_event()
	elif event is InputEventMouseMotion and _is_dragging:
		_move_to(position + event.relative)
		accept_event()


func _move_to(target: Vector2) -> void:
	position = target.clamp(_free_area.position, _free_area.end)
	for axis in 2:
		if _free_area.size[axis] > 0.0:
			_anchor[axis] = (position[axis] - _free_area.position[axis]) / _free_area.size[axis]


func _snap_to_edges() -> void:
	for axis in 2:
		var distance := _anchor[axis] * _free_area.size[axis]
		if distance < SNAP_DISTANCE:
			_anchor[axis] = 0.0
		elif _free_area.size[axis] - distance < SNAP_DISTANCE:
			_anchor[axis] = 1.0
	layout_changed.emit()


func _toggle_size() -> void:
	_is_large = not _is_large
	layout_changed.emit()


func _header_button(icon: Texture2D, tooltip: String, on_pressed: Callable) -> Button:
	var button := UiStyle.button("", on_pressed, icon)
	button.tooltip_text = tooltip
	button.add_theme_stylebox_override("normal", UiStyle.box(Color.TRANSPARENT, 6, 4))
	button.add_theme_stylebox_override("hover", UiStyle.box(UiStyle.HOVER, 6, 4))
	button.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.CARD, 6, 4))
	return button
