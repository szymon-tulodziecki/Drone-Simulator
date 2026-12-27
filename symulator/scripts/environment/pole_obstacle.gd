@tool
class_name PoleObstacle
extends StaticBody3D

@export var height := 2.0
@export var radius := 0.04
@export var color := Color(0.2, 0.2, 0.2)


func _ready() -> void:
	var shape := CylinderShape3D.new()
	shape.height = height
	shape.radius = radius
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	add_child(MeshFactory.cylinder(radius, radius, height, WeatheredMaterials.small_metal(color)))
