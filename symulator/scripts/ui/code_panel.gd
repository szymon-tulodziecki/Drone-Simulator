class_name CodePanel
extends PanelContainer

const PLACEHOLDER := """# Paste your Python flight code
my_drone.takeoff()
my_drone.forward(100)
my_drone.land()"""

const SWARM_PLACEHOLDER := """swarm.takeoff()
swarm.sync()
for i in range(len(drones)):
    drones[i].up(20 + i * 20)
swarm.sync()
drones[0].flip('l')
swarm.land()"""

const NUMBER_COLOR := Color("b5cea8")
const FUNCTION_COLOR := Color("dcdcaa")
const VARIABLE_COLOR := Color("9cdcfe")
const COMMAND_COLOR := Color("4ec9b0")
const KEYWORD_COLOR := Color("c586c0")
const COMMENT_COLOR := Color("6a9955")
const STRING_COLOR := Color("ce9178")

const KEYWORDS := [
	"from", "import", "for", "in", "while", "if", "elif", "else", "pass",
	"and", "or", "not", "True", "False", "range",
]

const CHECK_DELAY := 0.3
const CHECK_STEPS := 3000

var drone_count := 1:
	set(value):
		drone_count = value
		_editor.placeholder_text = PLACEHOLDER if value == 1 else SWARM_PLACEHOLDER
		if _editor.text != "":
			_check()

var _editor := CodeEdit.new()
var _message := UiStyle.label("Paste or type a flight script", UiStyle.TEXT_MUTED, 13)
var _interpreter := PyInterpreter.new()
var _check_timer := Timer.new()


func _init() -> void:
	UiStyle.apply_panel(self, 14, 12)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor.placeholder_text = PLACEHOLDER
	_editor.gutters_draw_line_numbers = true
	_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_editor.syntax_highlighter = _create_highlighter()
	_editor.add_theme_font_override("font", UiStyle.CODE_FONT)
	_editor.add_theme_font_size_override("font_size", 15)
	_editor.add_theme_constant_override("line_spacing", 6)
	_editor.add_theme_color_override("font_placeholder_color", UiStyle.TEXT_MUTED.darkened(0.2))
	_editor.add_theme_stylebox_override(
		"normal", UiStyle.box(UiStyle.BACKGROUND, 10, 12, UiStyle.BORDER)
	)
	_editor.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_editor.add_theme_color_override("font_color", UiStyle.TEXT)
	_check_timer.wait_time = CHECK_DELAY
	_check_timer.one_shot = true
	_check_timer.timeout.connect(_check)
	add_child(_check_timer)
	_editor.text_changed.connect(_check_timer.start)
	box.add_child(_editor)
	box.add_child(_message)


func compile() -> Dictionary:
	_check_timer.stop()
	var result := _interpreter.run(_editor.text, drone_count)
	_show_result(result)
	return result


func _check() -> void:
	var result := _interpreter.run(_editor.text, drone_count, CHECK_STEPS)
	if result.truncated:
		_highlight_line(-1, Color.TRANSPARENT)
		_show_message("The script is long or never ends. Run checks it in full.", UiStyle.TEXT_MUTED)
	else:
		_show_result(result)


func _show_result(result: Dictionary) -> void:
	if result.error != "":
		_highlight_line(result.error_line, UiStyle.ERROR_LINE)
		_show_message(_with_line(result.error, result.error_line), UiStyle.ERROR)
	elif result.warning != "":
		_highlight_line(result.warning_line, UiStyle.WARNING_LINE)
		_show_message(
			"A real Tello would reject this: " + _with_line(result.warning, result.warning_line),
			UiStyle.WARNING
		)
	else:
		_highlight_line(-1, Color.TRANSPARENT)
		_show_message("Code is valid (%d commands)" % result.commands.size(), UiStyle.SUCCESS)


func _with_line(message: String, line: int) -> String:
	return "%s (line %d)" % [message, line + 1] if line >= 0 else message


func _show_message(text: String, color: Color) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)


func _highlight_line(marked_line: int, marked_color: Color) -> void:
	for line in _editor.get_line_count():
		var color := marked_color if line == marked_line else Color.TRANSPARENT
		_editor.set_line_background_color(line, color)


func _create_highlighter() -> CodeHighlighter:
	var highlighter := CodeHighlighter.new()
	highlighter.number_color = NUMBER_COLOR
	highlighter.symbol_color = UiStyle.TEXT
	highlighter.function_color = FUNCTION_COLOR
	highlighter.member_variable_color = VARIABLE_COLOR
	for command: String in PyInterpreter.DRONE_COMMANDS:
		highlighter.add_keyword_color(command, COMMAND_COLOR)
	for keyword: String in KEYWORDS:
		highlighter.add_keyword_color(keyword, KEYWORD_COLOR)
	for name_: String in ["my_drone", "dron", "drone", "swarm", "drones"]:
		highlighter.add_keyword_color(name_, VARIABLE_COLOR)
	for type: String in ["tello", "Tello"]:
		highlighter.add_keyword_color(type, COMMAND_COLOR)
	highlighter.add_color_region("#", "", COMMENT_COLOR, true)
	highlighter.add_color_region("\"", "\"", STRING_COLOR)
	highlighter.add_color_region("'", "'", STRING_COLOR)
	return highlighter
