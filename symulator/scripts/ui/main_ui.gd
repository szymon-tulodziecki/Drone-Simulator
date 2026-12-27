class_name MainUi
extends CanvasLayer

const DEFAULT_SPLIT := 0.5
const MIN_PANE_WIDTH := 260.0
const COLLAPSE_WIDTH := 120.0
const OVERLAY_MARGIN := 14.0

@export var fleet: Fleet
@export var camera_rig: CameraRig
@export var grid: ArenaGrid
@export var helipads: Helipads
@export var dimensions: DimensionLabels
@export var decor: EnvironmentDecor
@export var obstacles: Array[ObstacleCourse] = []

var _toolbar := Toolbar.new()
var _sidebar := Sidebar.new()
var _code_panel := CodePanel.new()
var _camera_view := DroneCameraView.new()
var _telemetry := TelemetryPanel.new()
var _camera_enabled := true
var _telemetry_enabled := true
var _swarm_editor := SwarmEditor.new()
var _swarm_mode := false
var _single_grid := Arena.DEFAULT_FIELDS
var _single_field := Vector2i.ZERO
var _swarm_fields: Array[Vector2i] = []
var _split_handle := SplitHandle.new()
var _split_ratio := DEFAULT_SPLIT
var _status := UiStyle.label("Ready", UiStyle.TEXT_MUTED, 12)


func _ready() -> void:
	_build_layout()
	_connect_signals()
	_show_landmarks()
	_show_selected_drone()
	_update_layout()


func _show_landmarks() -> void:
	var lines: Array[PackedVector2Array] = []
	for obstacle in obstacles:
		lines.append_array(obstacle.footprint())
	_sidebar.show_landmarks(lines, helipads.fields)
	_swarm_editor.show_landmarks(lines, helipads.fields)


func _build_layout() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiStyle.create_theme()
	add_child(root)

	root.add_child(_telemetry)
	root.add_child(_camera_view)
	_place(
		root, _code_panel, Control.PRESET_FULL_RECT,
		UiStyle.TOOLBAR_HEIGHT, -UiStyle.STATUS_BAR_HEIGHT
	)
	_place(
		root, _split_handle, Control.PRESET_LEFT_WIDE,
		UiStyle.TOOLBAR_HEIGHT, -UiStyle.STATUS_BAR_HEIGHT
	)
	_place(
		root, _sidebar, Control.PRESET_LEFT_WIDE,
		UiStyle.TOOLBAR_HEIGHT, -UiStyle.STATUS_BAR_HEIGHT
	)
	_sidebar.offset_right = UiStyle.SIDEBAR_WIDTH
	_swarm_editor.visible = false
	root.add_child(_swarm_editor)
	_place(root, _toolbar, Control.PRESET_TOP_WIDE, 0, UiStyle.TOOLBAR_HEIGHT)

	var status_bar := PanelContainer.new()
	UiStyle.apply_panel(status_bar, 14, 4)
	status_bar.add_child(_status)
	_place(root, status_bar, Control.PRESET_BOTTOM_WIDE, -UiStyle.STATUS_BAR_HEIGHT, 0)


func _place(
	root: Control, panel: Control, preset: Control.LayoutPreset, top: int, bottom: int
) -> void:
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset)
	panel.offset_top = top
	panel.offset_bottom = bottom


func _content_left() -> float:
	return _sidebar.size.x if _sidebar.visible else 0.0


func _content_width() -> float:
	return get_viewport().get_visible_rect().size.x - _content_left()


func _update_layout() -> void:
	var view := _toolbar.tabs.view
	var code_left := _content_left()
	var scene_right := get_viewport().get_visible_rect().size.x
	_code_panel.visible = view != ViewTabs.View.SCENE
	_split_handle.visible = view == ViewTabs.View.SPLIT
	if view == ViewTabs.View.SPLIT:
		var width := _content_width()
		var margin := minf(MIN_PANE_WIDTH, width / 2.0)
		var handle_x := code_left + roundf(clampf(width * _split_ratio, margin, width - margin))
		_split_handle.offset_left = handle_x - SplitHandle.WIDTH / 2.0
		_split_handle.offset_right = handle_x + SplitHandle.WIDTH / 2.0
		code_left = handle_x + SplitHandle.WIDTH / 2.0
		scene_right = handle_x - SplitHandle.WIDTH / 2.0
	_code_panel.offset_left = code_left
	_update_overlays(scene_right)


func _update_overlays(scene_right: float) -> void:
	var scene_visible := _toolbar.tabs.view != ViewTabs.View.CODE
	var top_left := Vector2(_content_left(), UiStyle.TOOLBAR_HEIGHT)
	var bottom := get_viewport().get_visible_rect().size.y - UiStyle.STATUS_BAR_HEIGHT
	get_viewport().disable_3d = not scene_visible
	if _toolbar.tabs.view != ViewTabs.View.SCENE:
		_swarm_editor.hide()
	_telemetry.visible = scene_visible and _telemetry_enabled
	_telemetry.position = top_left + Vector2.ONE * OVERLAY_MARGIN
	_camera_view.visible = scene_visible and _camera_enabled and not _swarm_mode
	var scene_area := Rect2(top_left, Vector2(scene_right, bottom) - top_left)
	_camera_view.fit_into(scene_area, OVERLAY_MARGIN)
	_swarm_editor.reset_size()
	_swarm_editor.position = (scene_area.get_center() - _swarm_editor.size / 2.0).max(top_left)


func _connect_signals() -> void:
	get_viewport().size_changed.connect(_update_layout)
	fleet.collision_occurred.connect(_on_drone_collision)
	fleet.selection_changed.connect(_show_selected_drone.unbind(1))
	grid.rebuilt.connect(_on_grid_rebuilt)

	_split_handle.dragged.connect(_on_split_dragged)
	_split_handle.released.connect(_on_split_released)
	_split_handle.reset_requested.connect(_reset_split)
	_toolbar.tabs.view_changed.connect(_update_layout.unbind(1))
	_toolbar.sidebar_toggled.connect(_on_sidebar_toggled)
	_toolbar.step_mode_toggled.connect(fleet.set_step_mode)
	_toolbar.next_step_pressed.connect(_on_next_step_pressed)
	_toolbar.run_pressed.connect(_on_run_pressed)
	_toolbar.reset_pressed.connect(_on_reset_pressed)

	fleet.stream_toggled.connect(_on_stream_toggled)
	_camera_view.closed.connect(_sidebar.set_camera_enabled.bind(false))
	_camera_view.layout_changed.connect(_update_layout)
	_sidebar.camera_toggled.connect(_on_camera_toggled)
	_sidebar.telemetry_toggled.connect(_on_telemetry_toggled)

	_sidebar.swarm_toggled.connect(_on_swarm_toggled)
	_sidebar.swarm_size_changed.connect(_on_swarm_size_changed)
	_sidebar.swarm_edit_requested.connect(_on_swarm_edit_requested)
	_sidebar.drone_selected.connect(_on_drone_selected)
	_swarm_editor.fields_changed.connect(_apply_swarm_fields)
	_swarm_editor.drone_selected.connect(_on_drone_selected)
	_swarm_editor.closed.connect(_swarm_editor.hide)

	_sidebar.resized.connect(_update_layout)
	_sidebar.start_fields_changed.connect(_on_start_fields_changed)
	_sidebar.speed_changed.connect(fleet.set_cruise_speed)
	_sidebar.manual_mode_toggled.connect(_on_manual_mode_toggled)
	_sidebar.obstacles_toggled.connect(_on_obstacles_toggled)
	_sidebar.helipads_toggled.connect(helipads.set_visible)
	_sidebar.dimensions_toggled.connect(dimensions.set_visible)
	_sidebar.decor_toggled.connect(decor.set_visible)
	_sidebar.grid_size_selected.connect(_on_grid_size_selected)
	_sidebar.trail_toggled.connect(fleet.set_trail_visible)
	_sidebar.lengths_toggled.connect(fleet.trail.set_show_lengths)
	_sidebar.trail_cleared.connect(fleet.trail.clear)


func _on_split_dragged(position_x: float) -> void:
	_split_ratio = clampf((position_x - _content_left()) / _content_width(), 0.0, 1.0)
	_update_layout()


func _on_split_released() -> void:
	var scene_width := _split_ratio * _content_width()
	var code_width := _content_width() - scene_width
	if scene_width >= COLLAPSE_WIDTH and code_width >= COLLAPSE_WIDTH:
		return
	_split_ratio = DEFAULT_SPLIT
	_toolbar.tabs.select(
		ViewTabs.View.SCENE if code_width < COLLAPSE_WIDTH else ViewTabs.View.CODE
	)


func _reset_split() -> void:
	_split_ratio = DEFAULT_SPLIT
	_update_layout()


func _on_sidebar_toggled() -> void:
	_sidebar.visible = not _sidebar.visible
	_update_layout()


func _on_grid_size_selected(new_fields: int) -> void:
	if new_fields == grid.fields:
		_sidebar.set_grid_size(new_fields)
	else:
		grid.rebuild(new_fields)


func _on_grid_rebuilt(new_fields: int) -> void:
	if not _swarm_mode:
		_sidebar.disable_manual_mode()
		_single_grid = new_fields
		_apply_single_field(_single_field.min(Vector2i.ONE * (new_fields - 1)))
	_sidebar.set_grid_size(new_fields)
	camera_rig.frame_arena(new_fields)


func _on_swarm_toggled(enabled: bool) -> void:
	if enabled == _swarm_mode:
		return
	_sidebar.disable_manual_mode()
	_swarm_mode = enabled
	_sidebar.set_swarm_mode(enabled)
	if enabled:
		grid.rebuild(SwarmFormation.GRID_FIELDS)
		_apply_swarm_fields(SwarmFormation.resized(_swarm_fields, _sidebar.swarm_size()))
	else:
		_swarm_editor.hide()
		grid.rebuild(_single_grid)
	_code_panel.drone_count = fleet.drones.size()
	_update_layout()
	_set_status("Swarm mode: %d drones" % fleet.drones.size() if enabled else "Single drone mode")


func _on_swarm_size_changed(count: int) -> void:
	_sidebar.disable_manual_mode()
	_apply_swarm_fields(SwarmFormation.resized(_swarm_fields, count))
	_code_panel.drone_count = count
	_set_status("Swarm mode: %d drones" % count)


func _on_swarm_edit_requested() -> void:
	if _toolbar.tabs.view != ViewTabs.View.SCENE:
		_toolbar.tabs.select(ViewTabs.View.SCENE)
	_swarm_editor.show()
	_update_layout()


func _on_start_fields_changed(new_fields: Array[Vector2i]) -> void:
	if _swarm_mode:
		_apply_swarm_fields(new_fields)
	else:
		_sidebar.disable_manual_mode()
		_apply_single_field(new_fields[0])
	var field := new_fields[fleet.selected]
	_set_status("Position set: (%d, %d)" % [field.x, field.y])


func _apply_single_field(field: Vector2i) -> void:
	_single_field = field
	fleet.set_fields([field])
	_show_selected_drone()


func _on_stream_toggled(enabled: bool) -> void:
	if not _swarm_mode:
		_sidebar.set_camera_enabled(enabled)


func _apply_swarm_fields(new_fields: Array[Vector2i]) -> void:
	_sidebar.disable_manual_mode()
	_swarm_fields = new_fields
	fleet.set_fields(new_fields)
	_show_selected_drone()


func _on_drone_selected(index: int) -> void:
	_sidebar.disable_manual_mode()
	fleet.select(index)


func _show_selected_drone() -> void:
	var number := fleet.selected + 1
	var title := "Drone %d" % number if _swarm_mode else ""
	_telemetry.show_drone(fleet.current(), title, Fleet.COLORS[fleet.selected])
	_camera_view.show_drone(fleet.current(), "Drone camera" + (" %d" % number if _swarm_mode else ""))
	_sidebar.show_drones(fleet.fields, fleet.selected)
	_swarm_editor.show_fields(fleet.fields, fleet.selected)


func _on_camera_toggled(enabled: bool) -> void:
	_camera_enabled = enabled
	_update_layout()


func _on_telemetry_toggled(enabled: bool) -> void:
	_telemetry_enabled = enabled
	_update_layout()


func _on_obstacles_toggled(enabled: bool) -> void:
	for obstacle in obstacles:
		obstacle.set_active(enabled)


func _on_manual_mode_toggled(enabled: bool) -> void:
	fleet.current().set_manual_mode(enabled)
	if enabled:
		get_viewport().gui_release_focus()
		_toolbar.tabs.select(ViewTabs.View.SCENE)
		_set_status("Manual control active (WSAD, Q/E, Space/Shift)")
	else:
		_set_status("Manual control disabled")


func _on_drone_collision(drone_number: int, obstacle_name: String) -> void:
	var prefix := "Drone %d: " % drone_number if _swarm_mode else ""
	_set_status(prefix + "COLLISION with %s!" % obstacle_name, UiStyle.ERROR)


func _on_reset_pressed() -> void:
	_sidebar.disable_manual_mode()
	fleet.reset()
	_set_status(
		"Swarm returned to the start positions" if _swarm_mode
		else "Drone returned to the start position"
	)


func _on_run_pressed() -> void:
	if not _load_program():
		return
	if _toolbar.tabs.view == ViewTabs.View.CODE:
		_toolbar.tabs.select(ViewTabs.View.SCENE)
	fleet.set_step_mode(_toolbar.is_step_mode())
	if _toolbar.is_step_mode():
		_set_status("Loaded %d steps - press 'Next step'" % fleet.pending_steps())
	else:
		_set_status(
			"Flight started: %d drones, up to %d commands each" % [fleet.drones.size(), fleet.pending_steps()]
			if _swarm_mode else "Flight started: %d commands" % fleet.pending_steps()
		)


func _on_next_step_pressed() -> void:
	if fleet.is_idle() and not _load_program():
		return
	_toolbar.enable_step_mode()
	_set_status("Step executed (%d remaining)" % maxi(fleet.pending_steps() - 1, 0))
	fleet.next_step()


func _load_program() -> bool:
	var result := _code_panel.compile()
	if result.error != "":
		_set_status("ERROR: " + result.error, UiStyle.ERROR)
		if _toolbar.tabs.view == ViewTabs.View.SCENE:
			_toolbar.tabs.select(ViewTabs.View.CODE)
		return false
	if result.commands.is_empty():
		_set_status("The code contains no commands")
		return false
	_on_reset_pressed()
	_swarm_editor.hide()
	fleet.load_programs(result.programs)
	return true


func _set_status(text: String, color := UiStyle.TEXT_MUTED) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
