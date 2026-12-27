class_name TelloLimits
extends RefCounted

const RANGES := {
	"up": [20, 500], "down": [20, 500], "left": [20, 500], "right": [20, 500],
	"forward": [20, 500], "back": [20, 500], "cw": [1, 360], "ccw": [1, 360],
	"set_speed": [10, 100], "rc_control": [-100, 100],
}
const MAX_OFFSET := 500
const MIN_OFFSET := 20
const GO_SPEED := [10, 100]
const CURVE_SPEED := [10, 60]
const ARC_RADIUS := [50.0, 1000.0]


static func violation(command: String, args: Array[float]) -> String:
	if RANGES.has(command):
		var limits: Array = RANGES[command]
		for value in args:
			if value < limits[0] or value > limits[1]:
				return "'%s' accepts %d to %d" % [command, limits[0], limits[1]]
	elif command == "go":
		return _point_violation(command, args.slice(0, 3), args[3], GO_SPEED)
	elif command == "curve":
		for point: Array[float] in [args.slice(0, 3), args.slice(3, 6)]:
			var message := _point_violation(command, point, args[6], CURVE_SPEED)
			if message != "":
				return message
		var radius := _arc_radius(
			Vector3(args[0], args[1], args[2]), Vector3(args[3], args[4], args[5])
		)
		if radius < ARC_RADIUS[0] or radius > ARC_RADIUS[1]:
			return "'curve' needs an arc radius of 0.5 to 10 m"
	return ""


static func _point_violation(
	command: String, point: Array[float], speed: float, speed_limits: Array
) -> String:
	var largest := 0.0
	for value in point:
		largest = maxf(largest, absf(value))
	if largest > MAX_OFFSET:
		return "'%s' accepts offsets up to %d cm" % [command, MAX_OFFSET]
	if largest < MIN_OFFSET:
		return "'%s' needs at least one offset of %d cm" % [command, MIN_OFFSET]
	if speed < speed_limits[0] or speed > speed_limits[1]:
		return "'%s' accepts a speed of %d to %d cm/s" % [command, speed_limits[0], speed_limits[1]]
	return ""


static func _arc_radius(middle: Vector3, end: Vector3) -> float:
	var doubled_area := middle.cross(end).length()
	if is_zero_approx(doubled_area):
		return INF
	return middle.length() * end.length() * middle.distance_to(end) / (2.0 * doubled_area)
