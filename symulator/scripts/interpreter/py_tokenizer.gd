class_name PyTokenizer
extends RefCounted

const TWO_CHAR_OPS := ["==", "!=", "<=", ">=", "//"]
const ONE_CHAR_OPS := "+-*/%<>()[],"

var error := ""


func tokenize(source: String) -> Array[Dictionary]:
	error = ""
	var tokens: Array[Dictionary] = []
	var length := source.length()
	var i := 0
	while i < length:
		var c := source[i]
		if c == " " or c == "\t":
			i += 1
		elif c == "\"" or c == "'":
			var closing := source.find(c, i + 1)
			if closing == -1:
				error = "Unterminated string"
				return tokens
			tokens.append({"t": "str", "v": source.substr(i + 1, closing - i - 1)})
			i = closing + 1
		elif _is_digit(c) or (c == "." and i + 1 < length and _is_digit(source[i + 1])):
			var start := i
			while i < length and (_is_digit(source[i]) or source[i] == "."):
				i += 1
			var number := source.substr(start, i - start)
			if not number.is_valid_float() or (i < length and _is_identifier_char(source[i])):
				error = "Invalid number: " + source.substr(start)
				return tokens
			tokens.append({"t": "num", "v": number.to_float()})
		elif _is_identifier_char(c):
			var start := i
			while i < length and _is_identifier_char(source[i]):
				i += 1
			tokens.append({"t": "id", "v": source.substr(start, i - start)})
		elif source.substr(i, 2) in TWO_CHAR_OPS:
			tokens.append({"t": "op", "v": source.substr(i, 2)})
			i += 2
		elif ONE_CHAR_OPS.contains(c):
			tokens.append({"t": "op", "v": c})
			i += 1
		else:
			error = "Unexpected character: " + c
			return tokens
	return tokens


func _is_digit(c: String) -> bool:
	return c >= "0" and c <= "9"


func _is_identifier_char(c: String) -> bool:
	return _is_digit(c) or c.is_valid_unicode_identifier()
