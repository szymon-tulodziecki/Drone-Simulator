@tool
class_name RingObstacle
extends StaticBody3D

const COLLIDER_SEGMENTS := 24

@export var inner_radius := 0.34
@export var outer_radius := 0.36
@export var color := Color(0.9, 0.1, 0.1)


func _ready() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	add_child(MeshFactory.instance(mesh, WeatheredMaterials.small_metal(color)))
	_add_colliders()


func _add_colliders() -> void:
	var ring_radius := (inner_radius + outer_radius) / 2.0
	var tube_radius := (outer_radius - inner_radius) / 2.0
	var shape := CapsuleShape3D.new()
	shape.radius = tube_radius
	shape.height = 2.0 * ring_radius * sin(PI / COLLIDER_SEGMENTS) + 2.0 * tube_radius
	for i in COLLIDER_SEGMENTS:
		var angle := TAU * i / COLLIDER_SEGMENTS
		var outward := Vector3(cos(angle), 0.0, sin(angle))
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = outward * ring_radius
		collider.basis = MeshFactory.basis_along(outward.cross(Vector3.UP))
		add_child(collider)
