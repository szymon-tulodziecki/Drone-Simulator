class_name Arena
extends RefCounted

const FIELD_SIZE := 0.6
const DEFAULT_FIELDS := 8


static func field_center(x: int, z: int, height := 0.0) -> Vector3:
	return Vector3((x + 0.5) * FIELD_SIZE, height, (z + 0.5) * FIELD_SIZE)
