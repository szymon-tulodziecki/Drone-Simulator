class_name PyInterpreter
extends RefCounted

const DRONE_COMMANDS := {
	"takeoff": 0, "land": 0,
	"up": 1, "down": 1, "forward": 1, "back": 1, "left": 1, "right": 1,
	"cw": 1, "ccw": 1, "go": 4, "curve": 7, "set_speed": 1,
	"flip": 1, "rc_control": 4, "wait": 1, "streamon": 0, "streamoff": 0, "emergency": 0,
}
const IGNORED_COMMANDS: Array[String] = ["command", "close"]
const FLIP_DIRECTIONS: Array[String] = ["l", "r", "f", "b"]
const MAX_STEPS := 50000
const GROUNDED_COMMANDS: Array[String] = [
	"takeoff", "land", "emergency", "wait", "streamon", "streamoff", "rc_control", "set_speed",
]
const SWARM_NAME := "swarm"
const DRONES_NAME := "drones"
const TAB_WIDTH := 4

var _vars := {}
var _commands: Array[String] = []
var _programs: Array[Array] = []
var _drone_count := 1
var _constructed := 0
var _targets: Array[int] = []
var _warning := ""
var _warning_line := -1
var _program: Array[Dictionary] = []
var _error := ""
var _error_line := -1
var _current_line := -1
var _step_count := 0
var _max_steps := MAX_STEPS
var _is_truncated := false
var _airborne: Array[bool] = []

var _expression := PyExpression.new()
var _for_regex := RegEx.create_from_string("^for\\s+(\\w+)\\s+in\\s+(.+)$")
var _call_regex := RegEx.create_from_string("^(\\w+(?:\\[.+?\\])?)\\.(\\w+)\\s*\\((.*)\\)$")
var _constructor_regex := RegEx.create_from_string("^(\\w+)\\s*=\\s*(?:\\w+\\.)*Tello\\(.*\\)$")
var _assign_regex := RegEx.create_from_string(
	"^([^\\W\\d]\\w*)\\s*(?:\\[(.+?)\\]\\s*)?(\\+|-|\\*|//|/|%)?=(?!=)(.*)$"
)


func run(source: String, drone_count := 1, max_steps := MAX_STEPS) -> Dictionary:
	_max_steps = max_steps
	_is_truncated = false
	_expression.item_count = 0
	_airborne = []
	_airborne.resize(drone_count)
	_vars = {}
	_drone_count = drone_count
	_constructed = 0
	_commands = []
	_programs = []
	var references := []
	for i in drone_count:
		_programs.append([])
		references.append(DroneReference.new(i))
	if drone_count > 1:
		_vars[DRONES_NAME] = references
	_warning = ""
	_warning_line = -1
	_error = ""
	_error_line = -1
	_current_line = -1
	_step_count = 0
	_targets = _all_drones()
	_program = _read_lines(source)
	_exec_block(0, _program.size())
	return {
		"commands": _commands, "programs": _programs, "error": _error, "error_line": _error_line,
		"warning": _warning, "warning_line": _warning_line,
		"truncated": _is_truncated,
	}


func _read_lines(source: String) -> Array[Dictionary]:
	var program: Array[Dictionary] = []
	var lines := source.split("\n")
	for number in lines.size():
		var text := _strip_comment(lines[number]).strip_edges()
		if text.is_empty() or _is_boilerplate(text):
			continue
		program.append({"indent": _indent_of(lines[number]), "text": text, "line": number})
	return program


func _is_boilerplate(text: String) -> bool:
	return text.begins_with("from ") or text.begins_with("import ")


func _strip_comment(line: String) -> String:
	var quote := ""
	for i in line.length():
		var c := line[i]
		if quote != "":
			if c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "#":
			return line.left(i)
	return line


func _indent_of(line: String) -> int:
	var width := 0
	for c in line:
		if c == " ":
			width += 1
		elif c == "\t":
			width += TAB_WIDTH
		else:
			break
	return width


func _fail(message: String) -> void:
	if _error == "":
		_error = message
		_error_line = _current_line


func _evaluate(source: String) -> Variant:
	var value: Variant = _expression.evaluate(source, _vars)
	if _expression.error != "":
		_fail(_expression.error)
	return value


func _tick() -> bool:
	_step_count += 1
	if _step_count > _max_steps:
		_is_truncated = true
		_fail("Step limit exceeded (possible infinite loop)")
	return _error == ""


func _exec_block(start: int, end: int) -> void:
	if start >= end:
		return
	var indent: int = _program[start].indent
	var i := start
	while i < end and _error == "":
		var line := _program[i]
		_current_line = line.line
		if not _tick():
			return
		if line.indent != indent:
			_fail("Unexpected indentation")
			return
		var text: String = line.text
		match _keyword_of(text):
			"for":
				i = _exec_for(i, end)
			"while":
				i = _exec_while(i, end)
			"if":
				i = _exec_if(i, end)
			"elif", "else":
				_fail("'%s' without a matching 'if'" % _keyword_of(text))
			"pass":
				i += 1
			_:
				_exec_simple(text)
				i += 1


func _keyword_of(text: String) -> String:
	for keyword: String in ["for", "while", "if", "elif"]:
		if text.begins_with(keyword + " ") or text.begins_with(keyword + "("):
			return keyword
	if text == "else" or text.begins_with("else:") or text.begins_with("else "):
		return "else"
	return "pass" if text == "pass" else ""


func _header(index: int) -> String:
	var text: String = _program[index].text
	if not text.ends_with(":"):
		_fail("Missing ':' at the end of the line")
		return ""
	return text.left(-1).strip_edges()


func _body_end(header_index: int, end: int) -> int:
	var i := header_index + 1
	while i < end and _program[i].indent > _program[header_index].indent:
		i += 1
	if i == header_index + 1:
		_fail("Expected an indented block after ':'")
	return i


func _exec_for(index: int, end: int) -> int:
	var header := _header(index)
	if _error != "":
		return end
	var found := _for_regex.search(header)
	if found == null:
		_fail("Invalid for loop: " + header)
		return end
	var body_end := _body_end(index, end)
	if _error != "":
		return end
	var iterable: Variant = _evaluate(found.get_string(2))
	if _error != "":
		return end
	if not iterable is Array:
		_fail("for: expected a list or range")
		return end
	for item: Variant in iterable:
		_vars[found.get_string(1)] = item
		_exec_block(index + 1, body_end)
		if _error != "":
			return end
	return body_end


func _exec_while(index: int, end: int) -> int:
	var condition := _header(index).trim_prefix("while")
	if _error != "":
		return end
	var body_end := _body_end(index, end)
	while _error == "":
		_current_line = _program[index].line
		if not _tick() or not PyExpression.is_truthy(_evaluate(condition)):
			break
		_exec_block(index + 1, body_end)
	return body_end


func _exec_if(index: int, end: int) -> int:
	var indent: int = _program[index].indent
	var done := false
	var i := index
	while i < end and _program[i].indent == indent:
		var keyword := _keyword_of(_program[i].text)
		if i > index and keyword != "elif" and keyword != "else":
			break
		_current_line = _program[i].line
		var condition := _header(i).trim_prefix(keyword).strip_edges()
		var body_end := _body_end(i, end)
		if _error != "":
			return end
		if keyword == "else" and condition != "":
			_fail("Invalid statement: " + _program[i].text)
			return end
		if not done and (keyword == "else" or PyExpression.is_truthy(_evaluate(condition))):
			done = true
			_exec_block(i + 1, body_end)
		if _error != "":
			return end
		i = body_end
		if keyword == "else":
			break
	return i


func _exec_simple(text: String) -> void:
	var constructor := _constructor_regex.search(text)
	if constructor:
		_exec_constructor(constructor.get_string(1))
		return
	var assignment := _assign_regex.search(text)
	if assignment:
		_exec_assignment(assignment)
		return
	var method_call := _call_regex.search(text)
	if method_call:
		_exec_call(method_call)
		return
	_fail("Invalid statement: " + text)


func _exec_call(found: RegExMatch) -> void:
	var target := found.get_string(1)
	var method := found.get_string(2)
	var args: Variant = _evaluate("[%s]" % found.get_string(3))
	if _error != "":
		return
	if _vars.has(target) and _vars[target] is Array:
		_call_list_method(_vars[target], method, args)
	elif target == "time" and method == "sleep":
		_emit_command("wait", args)
	elif method in IGNORED_COMMANDS:
		return
	elif method == "sync" and (target == SWARM_NAME or _drone_count == 1):
		_emit("sync")
	elif DRONE_COMMANDS.has(method):
		_targets = _resolve_targets(target)
		if _error == "":
			_emit_command(method, args)
		_targets = _all_drones()
	else:
		_fail("Unknown command: " + method)


func _emit_command(method: String, args: Array) -> void:
	if args.size() != DRONE_COMMANDS[method]:
		_fail("'%s' takes %d argument(s), got %d" % [method, DRONE_COMMANDS[method], args.size()])
		return
	if method == "flip":
		_emit_flip(args[0])
		return
	var parts := PackedStringArray([method])
	var numbers: Array[float] = []
	for arg: Variant in args:
		if not PyExpression.is_number(arg):
			_fail("'%s' requires numeric arguments" % method)
			return
		numbers.append(float(arg))
		parts.append(str(float(arg)) if method == "wait" else str(roundi(float(arg))))
	if method == "wait" and numbers[0] < 0.0:
		_fail("'wait' requires a positive time")
		return
	_warn(TelloLimits.violation(method, numbers))
	_track_takeoff(method)
	_emit(" ".join(parts))


func _emit(command: String) -> void:
	if command == "sync" and _drone_count == 1:
		return
	_commands.append(command)
	for index in _targets:
		_programs[index].append(command)


func _all_drones() -> Array[int]:
	var result: Array[int] = []
	result.assign(range(_drone_count))
	return result


func _resolve_targets(target: String) -> Array[int]:
	if _drone_count == 1 or target == SWARM_NAME:
		return _all_drones()
	var reference: Variant = _evaluate(target)
	if _error == "" and not reference is DroneReference:
		_fail("'%s' is not a drone" % target)
	if _error != "":
		return []
	return [reference.index]


func _exec_constructor(name: String) -> void:
	if _drone_count == 1:
		return
	if _constructed >= _drone_count:
		_fail("The swarm has only %d drones" % _drone_count)
		return
	_vars[name] = DroneReference.new(_constructed)
	_constructed += 1


func _emit_flip(direction: Variant) -> void:
	if not (direction is String and direction in FLIP_DIRECTIONS):
		_fail("'flip' requires 'l', 'r', 'f' or 'b'")
		return
	_track_takeoff("flip")
	_emit("flip " + direction)


func _track_takeoff(method: String) -> void:
	for index in _targets:
		if method == "takeoff":
			_airborne[index] = true
		elif method == "land" or method == "emergency":
			_airborne[index] = false
		elif not (_airborne[index] or method in GROUNDED_COMMANDS):
			_warn("'%s' before takeoff()" % method)


func _warn(message: String) -> void:
	if message != "" and _warning == "":
		_warning = message
		_warning_line = _current_line


func _call_list_method(list: Array, method: String, args: Array) -> void:
	var expected := {"append": 1, "remove": 1, "pop": 0}
	if not expected.has(method):
		_fail("Unknown list method: " + method)
		return
	if args.size() != expected[method]:
		_fail("'%s' takes %d argument(s), got %d" % [method, expected[method], args.size()])
		return
	match method:
		"append":
			list.append(args[0])
		"remove":
			if not list.has(args[0]):
				_fail("remove: item not in list")
			list.erase(args[0])
		"pop":
			if list.is_empty():
				_fail("pop: list is empty")
			list.pop_back()


func _exec_assignment(found: RegExMatch) -> void:
	var name := found.get_string(1)
	var index_source := found.get_string(2)
	var operator := found.get_string(3)
	if name in PyExpression.KEYWORDS:
		_fail("Invalid variable name: " + name)
		return
	var value: Variant = _evaluate(found.get_string(4))
	if _error != "":
		return

	var index := -1
	if index_source != "":
		if not (_vars.has(name) and _vars[name] is Array):
			_fail("Unknown list: " + name)
			return
		var requested: Variant = _evaluate(index_source)
		if _error == "":
			index = _expression.resolve_index(_vars[name], requested)
	elif operator != "" and not _vars.has(name):
		_fail("Unknown variable: " + name)
	if _error == "" and operator != "" and _expression.error == "":
		var current: Variant = _vars[name][index] if index >= 0 else _vars[name]
		value = _expression.apply_operator(operator, current, value)
	if _expression.error != "":
		_fail(_expression.error)
	if _error != "":
		return

	if index >= 0:
		_vars[name][index] = value
	else:
		_vars[name] = value
