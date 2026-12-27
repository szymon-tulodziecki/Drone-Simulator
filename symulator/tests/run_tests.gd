extends SceneTree

const VALID_SCRIPTS := [
	["d = tello.Tello()\nd.takeoff()\nd.land()", ["takeoff", "land"]],
	["for i in range(2):\n    d.forward(50)\n    d.cw(90)", ["forward 50", "cw 90", "forward 50", "cw 90"]],
	["x = 3\nif x > 5:\n    d.up(1)\nelif x == 3:\n    d.up(2)\nelse:\n    d.up(3)", ["up 2"]],
	["x = 2\nwhile x > 0:\n    d.up(x)\n    x -= 1", ["up 2", "up 1"]],
	["a = [1, 2]\na.append(4)\na[0] += 8\nfor v in a:\n    d.up(v)\nd.up(a[-1])", ["up 9", "up 2", "up 4", "up 4"]],
	["d.up(-7 % 5 + 7 // 2)", ["up 6"]],
	["x = 0\nif x != 0 and 5 / x > 1:\n    d.up(1)\nd.land()", ["land"]],
	["if not 1 == 2 and 0 < 1 < 2:\n    pass\nd.up(min(5, 3, 4))", ["up 3"]],
	["for i in range(2):\n    if i == 1:\n        d.up(1)\n    else:\n        d.up(2)\nd.land()", ["up 2", "up 1", "land"]],
	["n = 0 or 50\nd.up(n)\nd.up(3 and 7)\nif not (0 or []):\n    d.up(1)", ["up 50", "up 7", "up 1"]],
	["d.go(1, 2, 3, 4)\nd.curve(50, 50, 8, 0, 100, 15, 50)", ["go 1 2 3 4", "curve 50 50 8 0 100 15 50"]],
	["import time\nd.streamon()\nd.flip('l')\nd.rc_control(0, 50, 0, 0)\ntime.sleep(1.5)\nd.wait(2)\nd.streamoff()", ["streamon", "flip l", "rc_control 0 50 0 0", "wait 1.5", "wait 2.0", "streamoff"]],
]
const LIMIT_SCRIPTS := [
	["d.takeoff()\nd.up(20)\nd.go(0, 100, 0, 50)\nd.curve(50, 50, 8, 0, 100, 15, 50)", -1],
	["d.takeoff()\nd.up(20)\nd.up(10)", 2], ["d.up(50)", 0], ["d.takeoff()\nd.land()\nd.flip('l')", 2], ["d.cw(400)", 0], ["d.set_speed(150)", 0],
	["d.go(5, 5, 5, 50)", 0], ["d.go(50, 0, 0, 200)", 0], ["d.curve(20, 20, 0, 40, 0, 0, 30)", 0],
]
const INVALID_SCRIPTS := [
	["d.up(x)", 0], ["d.up()", 0], ["foo bar", 0], ["d.up(5 / 0)", 0], ["d.up((5)", 0],
	["d.up(5 5)", 0], ["d.up('a')", 0], ["d.up(abs())", 0], ["d.flip(1)", 0], ["d.flip('x')", 0], ["d.dance()", 0], ["1x = 5", 0],
	["a = [1]\nwhile True:\n    a = a + a", 2], ["s = 'a'\nwhile True:\n    s = s + s", 2], ["while True:\n    b = range(100000)", 1], ["a = range(999999999)", 0],
	["while True:\n    x = 1", 1], ["d.land()\nif 1 > 0\n    d.up(1)", 1],
	["d.up(1)\n    d.up(2)", 1], ["for i in range(2):\nd.up(1)", 0], ["else:\n    d.up(1)", 0],
]

var _failures := 0
var _checks := 0
var _main: Node
var _drone: Drone
var _collisions: Array[String] = []


func _initialize() -> void:
	_test_interpreter()
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		printerr("FAIL: the main scene does not load")
		quit(1)
		return
	_main = scene.instantiate()
	root.add_child(_main)
	_run_scene_tests()


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: ", description)


func _test_interpreter() -> void:
	var interpreter := PyInterpreter.new()
	for entry: Array in VALID_SCRIPTS:
		var result := interpreter.run(entry[0])
		_check(result.error == "" and result.commands == entry[1], "%s -> %s" % [entry[0], result])
	for entry: Array in LIMIT_SCRIPTS:
		var result := interpreter.run(entry[0])
		_check(result.error == "" and result.warning_line == entry[1], "%s -> %s" % [entry[0], result])
	for entry: Array in INVALID_SCRIPTS:
		var result := interpreter.run(entry[0])
		_check(result.error != "" and result.error_line == entry[1], "%s -> %s" % [entry[0], result])


func _run_scene_tests() -> void:
	await physics_frame
	root.size = Vector2i(1280, 720)
	await process_frame
	_drone = _main.get_node("Fleet").drones[0]
	_drone.collision_occurred.connect(func(obstacle: String) -> void: _collisions.append(obstacle))
	await _test_flights()
	await _test_tello_features()
	await _test_collisions()
	await _test_curve()
	await _test_crash_details()
	await _test_live_check()
	await _test_rendering()
	await _test_scroll()
	await _test_split()
	await _test_camera_window()
	await _test_start_map()
	await _test_rotors()
	await _test_swarm()
	await _test_swarm_steps()
	print("%d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _fly(commands: Array, start: Vector3) -> void:
	_drone.reset(0, 0)
	_collisions.clear()
	await physics_frame
	await physics_frame
	_drone.position = start
	for command: String in commands:
		_drone.queue_command(command)
	for i in 3000:
		await physics_frame
		if _drone.is_idle():
			break
	_check(_drone.is_idle(), "flight finishes: %s" % [commands])


func _test_flights() -> void:
	var start := Vector3(2.4, 0.05, 0.3)
	await _fly(["takeoff", "forward 60", "ccw 90", "forward 60", "back 60", "cw 90", "back 60", "land"], start)
	_check(_drone.position.is_equal_approx(start), "round trip returns to the start: %s" % _drone.position)
	await _fly(["takeoff", "go 30 40 20 50", "down 500"], start)
	_check(_drone.position.is_equal_approx(start + Vector3(0.4, 0, 0.3)), "go and ground limit: %s" % _drone.position)
	_drone.set_cruise_speed(5.0)
	await _fly(["takeoff", "forward 37", "set_speed 100", "curve 20 20 0 40 0 0 60"], start)
	_check(_drone.position.is_equal_approx(start + Vector3(0, 0.8, 0.77)), "fast flight is exact: %s" % _drone.position)
	_drone.set_cruise_speed(Drone.DEFAULT_SPEED)


func _test_tello_features() -> void:
	var start := Vector3(2.4, 0.05, 0.3)
	var ui: MainUi = _main.get_node("UI")
	await _fly(["streamoff"], start)
	_check(not ui._camera_view.visible, "streamoff hides the camera preview")
	await _fly(["streamon", "takeoff", "flip l", "flip f"], start)
	_check(ui._camera_view.visible, "streamon shows the camera preview")
	_check(_drone.position.is_equal_approx(start + Vector3.UP * 0.8), "flips do not move the drone")
	_check(_drone._model.transform.is_equal_approx(Transform3D.IDENTITY), "the drone is level after a flip")
	_check(_drone.telemetry().height == 80, "telemetry reports the height")
	_check(_drone.telemetry().time >= 1, "telemetry reports the flight time")
	var forward := -_drone.camera_mount.global_basis.z
	_check(forward.is_equal_approx(Vector3.BACK), "the camera looks forward: %s" % forward)
	await _fly(["takeoff", "rc_control 0 50 0 0", "wait 1.0", "rc_control 0 0 0 0", "wait 1.0"], start)
	_check(_drone.position.distance_to(start + Vector3(0, 0.8, 0.5)) < 0.01, "rc_control moves during wait: %s" % _drone.position)
	await _fly(["takeoff", "emergency", "up 50"], start)
	_check(_drone.position.is_equal_approx(start), "emergency drops the drone and cancels the flight")


func _test_collisions() -> void:
	await _fly(["left 100"], Vector3(3.1, 1.52, 2.37))
	_check(_collisions.is_empty(), "flies through a wall ring")
	for degrees in range(0, 360, 15):
		var angle := deg_to_rad(degrees + 7.5)
		var rim := Vector3(0, sin(angle), cos(angle)) * 0.35
		await _fly(["left 60"], Vector3(3.3, 1.52, 2.37) + rim)
		_check(_collisions.size() == 1, "clips the wall ring at %d degrees" % degrees)
	await _fly(["left 100"], Vector3(-0.1, 0.875, 2.7))
	_check(_collisions.is_empty(), "flies through a corner gate")
	await _fly(["forward 100"], Vector3(0.9, 1.8, 2.7))
	_check(_collisions.is_empty(), "flies through the other corner gate")
	await _fly(["left 100"], Vector3(-0.1, 1.0, 2.215))
	_check(_collisions == ["the corner gates"], "hits a pole: %s" % [_collisions])
	var gates: ObstacleCourse = _main.get_node("CornerGates")
	gates.set_active(false)
	await _fly(["left 100"], Vector3(-0.1, 1.0, 2.215))
	_check(_collisions.is_empty(), "hidden obstacles do not collide")
	gates.set_active(true)


func _scroll(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_DOWN
	event.pressed = true
	event.position = at
	event.global_position = at
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await process_frame


func _test_scroll() -> void:
	var camera: CameraRig = _main.get_node("CameraRig")
	var before := camera.distance
	await _scroll(Vector2(100, 200))
	_check(camera.distance == before, "scrolling over the sidebar does not zoom the camera")
	before = camera.distance
	await _scroll(Vector2(400, 20))
	_check(camera.distance == before, "scrolling over the toolbar does not zoom the camera")
	await _scroll(Vector2(700, 400))
	_check(camera.distance > before, "scrolling over the scene zooms the camera")


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	root.push_input(event, true)
	await process_frame


func _drag_split(to_x: float) -> void:
	var ui: MainUi = _main.get_node("UI")
	ui._toolbar.tabs.select(ViewTabs.View.SPLIT)
	await process_frame
	var from := ui._split_handle.get_global_rect().get_center()
	await _mouse_button(from, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = Vector2(to_x, from.y)
	motion.global_position = motion.position
	root.push_input(motion, true)
	await process_frame
	await _mouse_button(motion.position, false)


func _test_split() -> void:
	var ui: MainUi = _main.get_node("UI")
	await _drag_split(900.0)
	_check(ui._toolbar.tabs.view == ViewTabs.View.SPLIT, "a normal drag keeps the split view")
	_check(absf(ui._split_handle.get_global_rect().get_center().x - 900.0) < 2.0, "the divider follows the mouse")
	_check(absf(ui._code_panel.get_global_rect().position.x - 907.0) < 2.0, "the editor follows the divider")
	await _drag_split(1270.0)
	_check(ui._toolbar.tabs.view == ViewTabs.View.SCENE, "dragging right collapses the editor")
	await _drag_split(290.0)
	_check(ui._toolbar.tabs.view == ViewTabs.View.CODE, "dragging left collapses the scene")


func _fly_swarm(source: String) -> void:
	var fleet: Fleet = _main.get_node("Fleet")
	var result := PyInterpreter.new().run(source, fleet.drones.size())
	_check(result.error == "", "swarm script compiles: %s" % result.error)
	fleet.load_programs(result.programs)
	for i in 3000:
		await physics_frame
		if fleet.is_idle():
			break
	_check(fleet.is_idle(), "swarm flight finishes")


func _test_swarm() -> void:
	var ui: MainUi = _main.get_node("UI")
	var fleet: Fleet = _main.get_node("Fleet")
	var grid: ArenaGrid = _main.get_node("Grid")
	var interpreter := PyInterpreter.new()
	var result := interpreter.run("a = tello.Tello()\nb = tello.Tello()\na.up(20)\nb.up(30)\nswarm.sync()\nfor d in drones:\n    d.land()\ndrones[1].cw(90)", 2)
	_check(result.programs == [["up 20", "sync", "land"], ["up 30", "sync", "land", "cw 90"]], "swarm programs: %s" % result)
	_check(interpreter.run("a = tello.Tello()\nb = tello.Tello()\nc = tello.Tello()", 2).error_line == 2, "too many drones")
	_check(interpreter.run("x = 1\nx.up(20)", 2).error_line == 1, "a number is not a drone")

	ui._on_swarm_toggled(true)
	_check(fleet.drones.size() == 3 and grid.fields == 16, "swarm mode uses its own grid")
	_check(not ui._sidebar._grid_box.visible, "single drone settings are hidden")
	ui._sidebar._swarm_size.value = 50
	_check(fleet.drones.size() == Fleet.MAX_DRONES, "the swarm size is limited")
	for formation in SwarmFormation.NAMES:
		var fields := SwarmFormation.create(formation, Fleet.MAX_DRONES)
		var unique := {}
		for field in fields:
			unique[field] = Rect2i(0, 0, 16, 16).has_point(field)
		_check(unique.size() == Fleet.MAX_DRONES and not unique.values().has(false), "valid formation: " + formation)

	ui._sidebar._swarm_size.value = 2
	ui._apply_swarm_fields([Vector2i(9, 2), Vector2i(12, 2)])
	ui._on_swarm_edit_requested()
	for i in 3:
		await process_frame
	var map: ArenaMap = ui._swarm_editor._map
	var to_global := map.get_global_transform()
	await _mouse_button(to_global * map.field_position(Vector2i(12, 2)), true)
	await _mouse_button(to_global * map.field_position(Vector2i(10, 6)), false)
	_check(fleet.fields == [Vector2i(9, 2), Vector2i(10, 6)], "dragging moves a drone: %s" % [fleet.fields])
	_check(fleet.selected == 1, "dragging selects the drone")
	_check(fleet.drones[1].position.is_equal_approx(Arena.field_center(10, 6, 0.05)), "the drone moves in the scene")

	var crashes: Array[int] = []
	fleet.collision_occurred.connect(func(number: int, _obstacle: String) -> void: crashes.append(number))
	await _fly_swarm("swarm.takeoff()\nswarm.sync()\ndrones[0].up(100)\nswarm.sync()\ndrones[1].forward(60)\nswarm.land()")
	_check(fleet.trail._points.is_empty() and fleet.trail._segments.get_child_count() == 0 and not fleet.trail.visible, "swarm flights draw no trail")
	_check(not ui._sidebar._trail_card.visible, "swarm mode hides the trail settings")
	_check(not ui._camera_view.visible and not ui._sidebar._camera_switch.visible, "swarm mode has no camera preview")
	fleet.stream_toggled.emit(true)
	_check(not ui._camera_view.visible, "streamon does not open the preview in a swarm")
	_check(crashes.is_empty(), "a coordinated flight does not crash")
	_check(fleet.drones[1].position.is_equal_approx(Arena.field_center(10, 7, 0.05)), "each drone follows its own program")
	ui._apply_swarm_fields([Vector2i(9, 2), Vector2i(9, 6)])
	await _fly_swarm("swarm.takeoff()\nswarm.sync()\ndrones[0].forward(240)")
	crashes.sort()
	_check(crashes == [1, 2], "drones crash into each other: %s" % [crashes])

	ui._on_swarm_toggled(false)
	_check(fleet.drones.size() == 1 and grid.fields == 8, "single mode restores its grid")
	_check(not ui._swarm_editor.visible and ui._sidebar._grid_box.visible, "single mode hides the editor")
	_check(fleet.trail.visible and ui._sidebar._trail_card.visible, "single mode brings the trail back")
	_check(ui._camera_view.visible, "single mode brings the preview back")
	_drone = fleet.drones[0]
	await _fly(["takeoff", "forward 60"], Vector3(2.7, 0.05, 0.3))
	_check(fleet.trail._segments.get_child_count() > 0, "single flights draw a trail")


func _drag(from: Vector2, to: Vector2) -> void:
	await _mouse_button(from, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = to
	motion.global_position = to
	motion.relative = to - from
	root.push_input(motion, true)
	await process_frame
	await _mouse_button(to, false)


func _test_camera_window() -> void:
	var ui: MainUi = _main.get_node("UI")
	ui._toolbar.tabs.select(ViewTabs.View.SCENE)
	ui._sidebar.set_camera_enabled(true)
	await process_frame
	var view := ui._camera_view
	var docked := view.position
	_check(view.get_rect().end.is_equal_approx(Vector2(1280 - 14, 690 - 14)), "the preview is docked: %s" % view.get_rect())
	var grip := view.position + Vector2(140, 22)
	await _drag(grip, grip + Vector2(-200, -150))
	_check(view.position.distance_to(docked + Vector2(-200, -150)) < 1.0, "the preview can be moved: %s" % view.position)
	grip = view.position + Vector2(140, 22)
	await _drag(grip, grip + Vector2(190, 140))
	_check(view.position.is_equal_approx(docked), "the preview snaps to the edges: %s" % view.position)


func _test_start_map() -> void:
	var ui: MainUi = _main.get_node("UI")
	var fleet: Fleet = _main.get_node("Fleet")
	var grid: ArenaGrid = _main.get_node("Grid")
	var map := ui._sidebar._map
	ui._sidebar.get_child(0).scroll_vertical = 0
	await process_frame
	var to_global := map.get_global_transform()
	await _mouse_button(to_global * map.field_position(Vector2i(6, 3)), true)
	await _mouse_button(to_global * map.field_position(Vector2i(6, 3)), false)
	_check(fleet.fields == [Vector2i(6, 3)], "clicking the map sets the start: %s" % [fleet.fields])
	_check(_drone.position.is_equal_approx(Arena.field_center(6, 3, 0.05)), "the drone moves to the clicked field")
	_check(ui._sidebar._position_label.text == "X 6   Y 3", "the label shows the start position")
	grid.rebuild(16)
	await process_frame
	await _drag(to_global * map.field_position(Vector2i(6, 3)), to_global * map.field_position(Vector2i(14, 12)))
	_check(fleet.fields == [Vector2i(14, 12)], "dragging works on the large grid: %s" % [fleet.fields])
	grid.rebuild(8)
	_check(fleet.fields == [Vector2i(7, 7)], "the start stays inside a smaller grid: %s" % [fleet.fields])


func _test_rotors() -> void:
	var rotors := _drone._rotors
	_check(rotors._rotors.size() == 4, "the drone has four rotors")
	for pivot in DroneRotors._pivots:
		_check(absf(pivot.x) > 1.2 and absf(pivot.z) > 0.8, "rotor sits on an arm: %s" % pivot)
	await _fly(["takeoff"], Vector3(2.7, 0.05, 0.3))
	var before := rotors._rotors[0].rotation.y
	await process_frame
	await process_frame
	_check(not is_equal_approx(before, rotors._rotors[0].rotation.y), "rotors spin in flight")
	await _fly(["takeoff", "land"], Vector3(2.7, 0.05, 0.3))
	for i in 90:
		await process_frame
	_check(is_zero_approx(rotors._throttle), "rotors stop after landing")


func _test_curve() -> void:
	var start := Vector3(2.7, 0.05, 0.3)
	var middle := start + Vector3(0.5, 0.8, 0.5)
	var nearest := [INF]
	var track := func(at: Vector3) -> void: nearest[0] = minf(nearest[0], at.distance_to(middle))
	_drone.position_changed.connect(track)
	await _fly(["takeoff", "curve 50 50 0 100 0 0 60"], start)
	_drone.position_changed.disconnect(track)
	_check(nearest[0] < 0.01, "a curve passes through its first point: %f" % nearest[0])
	_check(_drone.position.is_equal_approx(start + Vector3(0, 0.8, 1.0)), "a curve ends at its second point: %s" % _drone.position)
	var trail: FlightTrail = _main.get_node("Fleet").trail
	_check(trail._labels.back().text == "157 cm", "a curve is labelled with its length: %s" % trail._labels.back().text)
	var straight := ArcPath.new(Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT * 3.0)
	_check(straight.point(0.5).is_equal_approx(Vector3.RIGHT * 1.5) and is_equal_approx(straight.length, 3.0), "a straight curve works")


func _test_crash_details() -> void:
	var ui: MainUi = _main.get_node("UI")
	await _fly(["up 20", "emergency"], Vector3(3.6, 2.3, 2.7))
	_check(_collisions.size() > 0 and is_equal_approx(_drone.position.y, 0.05), "an emergency fall ends on the ground: %s" % _drone.position)
	ui._sidebar._manual_switch.button_pressed = true
	await physics_frame
	await physics_frame
	_check(_drone._rotors.is_powered, "keyboard control restarts the rotors")
	ui._sidebar._grid_buttons[16].pressed.emit()
	_check(not _drone.is_manual(), "changing the grid ends keyboard control")
	ui._sidebar._grid_buttons[8].pressed.emit()
	_drone.set_cruise_speed(5.0)
	Engine.max_physics_steps_per_frame = 1
	_drone.reset(0, 0)
	_collisions.clear()
	await physics_frame
	await physics_frame
	_drone.position = Vector3(3.3, 1.0, 1.2)
	_drone._landed = false
	_drone.queue_command("left 100")
	_drone._process(0.0)
	_drone._process(0.12)
	_check(_collisions == ["the ring wall"], "a fast drone cannot jump over a pole: %s" % [_collisions])
	Engine.max_physics_steps_per_frame = 8
	_drone.set_cruise_speed(Drone.DEFAULT_SPEED)
	_drone.reset(0, 0)


func _test_live_check() -> void:
	var ui: MainUi = _main.get_node("UI")
	var panel := ui._code_panel
	panel._editor.text = "while 1 < 2:\n    x = 1"
	var before := Time.get_ticks_msec()
	panel._check()
	_check(Time.get_ticks_msec() - before < 300, "live checks of endless loops are short")
	_check(panel._message.text.contains("never ends"), "endless loops are reported: " + panel._message.text)
	panel._editor.text = ""
	var editor := ui._sidebar._swarm_size.get_line_edit()
	ui._sidebar._swarm_box.show()
	editor.grab_focus()
	_check(root.gui_get_focus_owner() == editor, "the field has the focus")
	await _mouse_button(Vector2(700, 200), true)
	await _mouse_button(Vector2(700, 200), false)
	_check(root.gui_get_focus_owner() == null, "clicking the scene releases the focus")
	ui._sidebar._swarm_box.hide()


func _test_rendering() -> void:
	var ui: MainUi = _main.get_node("UI")
	ui._toolbar.tabs.select(ViewTabs.View.CODE)
	_check(root.disable_3d, "the code view does not render the scene")
	ui._toolbar.tabs.select(ViewTabs.View.SCENE)
	_check(not root.disable_3d, "the scene view renders the scene")
	_check(ui._camera_view._viewport.size == Vector2i(320, 240), "the preview renders at its displayed size: %s" % ui._camera_view._viewport.size)
	var yard: Node = _main.get_node("IndustrialYard")
	_check(yard.find_children("*", "MeshInstance3D", true, false).size() < 150, "the yard is batched")
	var lines: Array[PackedVector2Array] = ui._sidebar._map._obstacles
	_check(lines.size() == 11 and is_equal_approx(lines[0][0].x, 0.415), "the map shows the real obstacles: %s" % [lines])
	_check(_main.get_node("Dimensions").get_child(0).position.is_equal_approx(Vector3(0.415, 2.4, 2.215)), "labels follow the obstacles")


func _test_swarm_steps() -> void:
	var ui: MainUi = _main.get_node("UI")
	var fleet: Fleet = _main.get_node("Fleet")
	ui._toolbar.enable_step_mode()
	ui._on_swarm_toggled(true)
	ui._apply_swarm_fields([Vector2i(9, 2), Vector2i(12, 2)])
	fleet.load_programs([["takeoff", "sync", "forward 60", "up 40"], ["takeoff", "sync", "forward 60", "up 40"]])
	fleet.set_step_mode(true)
	fleet.next_step()
	fleet.next_step()
	for i in 90:
		await physics_frame
	_check(fleet.pending_steps() == 2, "new drones wait between steps: %d" % fleet.pending_steps())
	ui._toolbar._step_switch.button_pressed = false
	ui._on_swarm_edit_requested()
	ui._toolbar.tabs.select(ViewTabs.View.CODE)
	_check(not ui._swarm_editor.visible, "the code view hides the swarm map")
	ui._toolbar.tabs.select(ViewTabs.View.SCENE)

	ui._apply_swarm_fields([Vector2i(9, 2), Vector2i(12, 2)])
	var hits: Array[int] = []
	var record := func(number: int, _obstacle: String) -> void: hits.append(number)
	fleet.collision_occurred.connect(record)
	fleet.select(0)
	fleet.current().set_manual_mode(true)
	var home := fleet.drones[0].position
	for i in 2:
		fleet.drones[0].position = fleet.drones[1].position + Vector3(0.1, 0, 0)
		await process_frame
		await process_frame
		await process_frame
		fleet.drones[0].position = home
		await process_frame
		await process_frame
	_check(hits == [1, 1], "every manual crash is reported once: %s" % [hits])
	fleet.collision_occurred.disconnect(record)
	ui._on_swarm_toggled(false)
