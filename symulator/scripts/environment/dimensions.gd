class_name DimensionLabels
extends Node3D

const LABEL_COLOR := Color(0.3, 1.0, 1.0)
const POLE_OFFSET := Vector3(0.0, 0.15, 0.0)
const BAR_OFFSET := Vector3(0.0, 0.1, 0.0)
const LABELS: Array[Array] = [
	["Pole A\n≈225 cm", ["CornerGates/PoleA"]],
	["Pole B (shared)\n≈225 cm", ["CornerGates/PoleB"]],
	["Pole C\n≈225 cm", ["CornerGates/PoleC"]],
	["Lower ring\n≈Ø97 cm, h≈87 cm", ["CornerGates/LeftRingLower"]],
	["Upper ring\n≈Ø97 cm, h≈180 cm", ["CornerGates/LeftRingUpper"]],
	["Lower ring\n≈Ø97 cm, h≈87 cm", ["CornerGates/RightRingLower"]],
	["Upper ring\n≈Ø97 cm, h≈180 cm", ["CornerGates/RightRingUpper"]],
	["Pole 1\n≈190 cm", ["RingWall/Pole1"]],
	["Pole 2\n≈190 cm", ["RingWall/Pole2"]],
	["Crossbar\n≈300 cm", ["RingWall/Crossbar"]],
	["Upper row: 4× ≈Ø70 cm", ["RingWall/UpperRing1", "RingWall/UpperRing4"]],
	["Lower row: 3× ≈Ø70 cm", ["RingWall/LowerRing1", "RingWall/LowerRing3"]],
]


func _ready() -> void:
	for entry in LABELS:
		var label := MeshFactory.label(entry[0], LABEL_COLOR, 48, 0.0025)
		label.position = _anchor(entry[1])
		add_child(label)
	MeshFactory.mark_as_overlay(self)
	hide()


func _anchor(paths: Array) -> Vector3:
	var center := Vector3.ZERO
	for path: String in paths:
		center += _anchor_of(get_parent().get_node(path)) / paths.size()
	return center


func _anchor_of(obstacle: Node3D) -> Vector3:
	if not obstacle is PoleObstacle:
		return obstacle.global_position
	if absf(obstacle.global_basis.y.y) < 0.5:
		return obstacle.global_position + BAR_OFFSET
	return obstacle.global_position + POLE_OFFSET + Vector3.UP * obstacle.height / 2.0
