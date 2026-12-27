class_name SwarmFormation
extends RefCounted

const GRID_FIELDS := 16
const ORIGIN := Vector2i(8, 2)
const LINE := "Line"
const BLOCK := "Block"
const VEE := "V shape"
const NAMES: Array[String] = [LINE, BLOCK, VEE]


static func create(formation: String, count: int) -> Array[Vector2i]:
	var fields: Array[Vector2i] = []
	for i in count:
		match formation:
			BLOCK:
				fields.append(ORIGIN + Vector2i(1 + (i % 3) * 2, (i / 3) * 2))
			VEE:
				var side := 1 if i % 2 == 0 else -1
				var step := (i + 1) / 2
				fields.append(ORIGIN + Vector2i(3 + side * step, 4 - step))
			_:
				fields.append(ORIGIN + Vector2i(i, 0))
	return fields


static func resized(fields: Array[Vector2i], count: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = fields.slice(0, count)
	for x in range(ORIGIN.x, GRID_FIELDS):
		if result.size() >= count:
			break
		if not result.has(Vector2i(x, ORIGIN.y)):
			result.append(Vector2i(x, ORIGIN.y))
	var y := 0
	while result.size() < count:
		if not result.has(Vector2i(GRID_FIELDS - 1, y)):
			result.append(Vector2i(GRID_FIELDS - 1, y))
		y += 1
	return result
