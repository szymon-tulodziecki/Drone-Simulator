class_name DimensionLabels
extends Node3D

const LABEL_COLOR := Color(0.3, 1.0, 1.0)
const LABELS: Array[Array] = [
	[Vector3(0.415, 2.4, 2.215), "Pole A\n≈225 cm"],
	[Vector3(0.415, 2.4, 3.185), "Pole B (shared)\n≈225 cm"],
	[Vector3(1.385, 2.4, 3.185), "Pole C\n≈225 cm"],
	[Vector3(0.415, 0.875, 2.7), "Lower ring\n≈Ø97 cm, h≈87 cm"],
	[Vector3(0.415, 1.8, 2.7), "Upper ring\n≈Ø97 cm, h≈180 cm"],
	[Vector3(0.9, 0.875, 3.185), "Lower ring\n≈Ø97 cm, h≈87 cm"],
	[Vector3(0.9, 1.8, 3.185), "Upper ring\n≈Ø97 cm, h≈180 cm"],
	[Vector3(3.6, 2.05, 1.2), "Pole 1\n≈190 cm"],
	[Vector3(3.6, 2.05, 4.2), "Pole 2\n≈190 cm"],
	[Vector3(3.6, 2.0, 2.7), "Crossbar\n≈300 cm"],
	[Vector3(3.6, 1.52, 2.7), "Upper row: 4× ≈Ø70 cm"],
	[Vector3(3.6, 0.92, 2.7), "Lower row: 3× ≈Ø70 cm"],
]


func _ready() -> void:
	for entry in LABELS:
		var label := MeshFactory.label(entry[1], LABEL_COLOR, 48, 0.0025)
		label.position = entry[0]
		add_child(label)
	MeshFactory.mark_as_overlay(self)
	hide()
