class_name PyExpression
extends RefCounted

const MAX_ITEMS := 200000
const COMPARISONS := ["==", "!=", "<", ">", "<=", ">="]
const KEYWORDS := [
	"and", "or", "not", "if", "elif", "else", "for", "while", "in", "pass", "True", "False",
]

var error := ""
var item_count := 0

var _tokenizer := PyTokenizer.new()
var _tokens: Array[Dictionary] = []
var _pos := 0
var _vars := {}
var _skip_depth := 0


func evaluate(source: String, variables: Dictionary) -> Variant:
	error = ""
	_vars = variables
	_pos = 0
	_skip_depth = 0
	_tokens = _tokenizer.tokenize(source)
	if _tokenizer.error != "":
		error = _tokenizer.error
		return null
	if _tokens.is_empty():
		error = "Missing expression"
		return null
	var value: Variant = _parse_or()
	if error == "" and _pos < _tokens.size():
		_syntax_error("Unexpected token: " + str(_tokens[_pos].v))
	return value if error == "" else null


static func is_truthy(value: Variant) -> bool:
	if value is Array or value is String:
		return not value.is_empty()
	if value == null:
		return false
	if value is Object:
		return true
	return value != 0 if not value is bool else value


static func is_number(value: Variant) -> bool:
	return value is float or value is int or value is bool


func _is_op(op: String) -> bool:
	return _pos < _tokens.size() and _tokens[_pos].t == "op" and _tokens[_pos].v == op


func _is_op_in(ops: Array) -> bool:
	return _pos < _tokens.size() and _tokens[_pos].t == "op" and _tokens[_pos].v in ops


func _is_keyword(word: String) -> bool:
	return _pos < _tokens.size() and _tokens[_pos].t == "id" and _tokens[_pos].v == word


func _advance() -> Variant:
	var value: Variant = _tokens[_pos].v
	_pos += 1
	return value


func _expect(op: String) -> void:
	if _is_op(op):
		_pos += 1
	else:
		_syntax_error("Missing '%s'" % op)


func _syntax_error(message: String) -> void:
	if error == "":
		error = message


func _runtime_error(message: String) -> void:
	if error == "" and _skip_depth == 0:
		error = message


func _number(value: Variant) -> float:
	if is_number(value):
		return float(value)
	_runtime_error("Expected a number")
	return 0.0


func _reserve(items: int) -> bool:
	item_count += items
	if item_count > MAX_ITEMS:
		_syntax_error("The script uses too many list items")
	return error == ""


func _parse_or() -> Variant:
	var left: Variant = _parse_and()
	while error == "" and _is_keyword("or"):
		_advance()
		var decided := is_truthy(left)
		var right: Variant = _parse_operand(_parse_and, decided)
		left = left if decided else right
	return left


func _parse_and() -> Variant:
	var left: Variant = _parse_not()
	while error == "" and _is_keyword("and"):
		_advance()
		var decided := not is_truthy(left)
		var right: Variant = _parse_operand(_parse_not, decided)
		left = left if decided else right
	return left


func _parse_operand(parser: Callable, skip: bool) -> Variant:
	if not skip:
		return parser.call()
	_skip_depth += 1
	var value: Variant = parser.call()
	_skip_depth -= 1
	return value


func _parse_not() -> Variant:
	if _is_keyword("not"):
		_advance()
		return not is_truthy(_parse_not())
	return _parse_comparison()


func _parse_comparison() -> Variant:
	var left: Variant = _parse_sum()
	if error != "" or not _is_op_in(COMPARISONS):
		return left
	var result := true
	while error == "" and _is_op_in(COMPARISONS):
		var op: String = _advance()
		var right: Variant = _parse_sum()
		result = _compare(op, left, right) and result
		left = right
	return result


func _compare(op: String, left: Variant, right: Variant) -> bool:
	if op == "==":
		return _equals(left, right)
	if op == "!=":
		return not _equals(left, right)
	var order := 0
	if left is String and right is String:
		order = left.casecmp_to(right)
	else:
		var a := _number(left)
		var b := _number(right)
		order = int(a > b) - int(a < b)
	match op:
		"<": return order < 0
		">": return order > 0
		"<=": return order <= 0
		_: return order >= 0


func _equals(left: Variant, right: Variant) -> bool:
	if is_number(left) and is_number(right):
		return float(left) == float(right)
	return typeof(left) == typeof(right) and left == right


func _parse_sum() -> Variant:
	var left: Variant = _parse_product()
	while error == "" and _is_op_in(["+", "-"]):
		var op: String = _advance()
		left = apply_operator(op, left, _parse_product())
	return left


func _parse_product() -> Variant:
	var left: Variant = _parse_unary()
	while error == "" and _is_op_in(["*", "/", "//", "%"]):
		var op: String = _advance()
		left = apply_operator(op, left, _parse_unary())
	return left


func apply_operator(op: String, left: Variant, right: Variant) -> Variant:
	if op == "+" and ((left is Array and right is Array) or (left is String and right is String)):
		var total: int = (
			left.size() + right.size() if left is Array else left.length() + right.length()
		)
		return left + right if _reserve(total) else left
	var a := _number(left)
	var b := _number(right)
	match op:
		"+": return a + b
		"-": return a - b
		"*": return a * b
	if b == 0.0:
		_runtime_error("Division by zero")
		return 0.0
	match op:
		"/": return a / b
		"//": return floorf(a / b)
		_: return a - b * floorf(a / b)


func _parse_unary() -> Variant:
	if _is_op("-"):
		_advance()
		return -_number(_parse_unary())
	if _is_op("+"):
		_advance()
		return _number(_parse_unary())
	return _parse_postfix()


func _parse_postfix() -> Variant:
	var value: Variant = _parse_primary()
	while error == "" and _is_op("["):
		_advance()
		var index: Variant = _parse_or()
		_expect("]")
		if error != "":
			return null
		if not value is Array:
			_runtime_error("Only lists can be indexed")
			return null
		var i := resolve_index(value, index)
		value = value[i] if i >= 0 else null
	return value


func resolve_index(array: Array, index: Variant) -> int:
	var requested := int(_number(index))
	var i := requested + array.size() if requested < 0 else requested
	if i >= 0 and i < array.size():
		return i
	_runtime_error("Index out of range: %d" % requested)
	return -1


func _parse_primary() -> Variant:
	if _pos >= _tokens.size():
		_syntax_error("Incomplete expression")
		return null
	if _is_op("["):
		_advance()
		return _parse_items("]")
	if _is_op("("):
		_advance()
		var inner: Variant = _parse_or()
		_expect(")")
		return inner
	var token := _tokens[_pos]
	_advance()
	match token.t:
		"num", "str":
			return token.v
		"id":
			return _parse_name(token.v)
	_syntax_error("Unexpected token: " + str(token.v))
	return null


func _parse_items(closing: String) -> Array:
	var items := []
	while error == "" and not _is_op(closing):
		items.append(_parse_or())
		if not _is_op(","):
			break
		_advance()
	_expect(closing)
	return items


func _parse_name(name: String) -> Variant:
	if name == "True":
		return true
	if name == "False":
		return false
	if name in KEYWORDS:
		_syntax_error("Unexpected token: " + name)
		return null
	if _is_op("("):
		_advance()
		var args := _parse_items(")")
		return _call_builtin(name, args) if error == "" else null
	if _vars.has(name):
		return _vars[name]
	_runtime_error("Unknown variable: " + name)
	return null


func _call_builtin(name: String, args: Array) -> Variant:
	match name:
		"range":
			return _range(args)
		"len":
			if args.size() == 1 and args[0] is Array:
				return float(args[0].size())
			if args.size() == 1 and args[0] is String:
				return float(args[0].length())
			_runtime_error("len: expected a list or string")
		"abs":
			if args.size() == 1:
				return absf(_number(args[0]))
			_runtime_error("abs: expected 1 argument")
		"min", "max":
			return _extreme(name, args)
		_:
			_runtime_error("Unknown function: " + name)
	return null


func _range(args: Array) -> Array:
	var items := []
	if args.is_empty() or args.size() > 3:
		_runtime_error("range: expected 1-3 arguments")
		return items
	var start := int(_number(args[0])) if args.size() > 1 else 0
	var stop := int(_number(args[1] if args.size() > 1 else args[0]))
	var step := int(_number(args[2])) if args.size() == 3 else 1
	if step == 0:
		_runtime_error("range: step cannot be zero")
		return items
	var count := maxi(ceili(float(stop - start) / step), 0)
	if _skip_depth > 0 or not _reserve(count):
		return items
	for i in count:
		items.append(float(start + i * step))
	return items


func _extreme(name: String, args: Array) -> Variant:
	var values: Array = args[0] if args.size() == 1 and args[0] is Array else args
	if values.is_empty():
		_runtime_error(name + ": missing arguments")
		return null
	var best := _number(values[0])
	for value: Variant in values:
		best = minf(best, _number(value)) if name == "min" else maxf(best, _number(value))
	return best
