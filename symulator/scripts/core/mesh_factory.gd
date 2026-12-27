class_name MeshFactory
extends RefCounted

const OVERLAY_LAYER := 2

const CONCRETE_ALBEDO := preload("res://assets/textures/concrete_albedo.jpg")
const CONCRETE_NORMAL := preload("res://assets/textures/concrete_normal.jpg")
const CONCRETE_ARM := preload("res://assets/textures/concrete_arm.jpg")
const ASPHALT_ALBEDO := preload("res://assets/textures/asphalt_albedo.jpg")
const ASPHALT_NORMAL := preload("res://assets/textures/asphalt_normal.jpg")
const ASPHALT_ARM := preload("res://assets/textures/asphalt_arm.jpg")


static func material(color: Color, roughness := 1.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	return result


static func concrete(tint: Color, texture_size: float) -> StandardMaterial3D:
	var result := _textured(tint, texture_size, CONCRETE_NORMAL, CONCRETE_ARM)
	result.albedo_texture = CONCRETE_ALBEDO
	result.normal_scale = 0.5
	return result


static func asphalt(tint: Color, texture_size: float) -> StandardMaterial3D:
	var result := _textured(tint, texture_size, ASPHALT_NORMAL, ASPHALT_ARM)
	result.albedo_texture = ASPHALT_ALBEDO
	return result


static func _textured(
	tint: Color, texture_size: float, normal: Texture2D, arm: Texture2D
) -> StandardMaterial3D:
	var result := material(tint)
	result.metallic_specular = 0.15
	result.normal_enabled = true
	result.normal_texture = normal
	result.ao_enabled = true
	result.ao_texture = arm
	result.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	result.roughness_texture = arm
	result.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	result.uv1_triplanar = true
	result.uv1_world_triplanar = true
	result.uv1_scale = Vector3.ONE / texture_size
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return result


static func unshaded_material(color: Color) -> StandardMaterial3D:
	var result := material(color)
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return result


static func box(size: Vector3, surface: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return instance(mesh, surface)


static func cylinder(
	top_radius: float, bottom_radius: float, height: float, surface: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	return instance(mesh, surface)


static func instance(mesh: Mesh, surface: Material) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	result.mesh = mesh
	result.material_override = surface
	return result


static func model(scene: PackedScene, scale_factor: float) -> Node3D:
	var result: Node3D = scene.instantiate()
	result.scale = Vector3.ONE * scale_factor
	return result


static func mark_as_overlay(node: Node) -> void:
	if node is VisualInstance3D:
		node.layers = 1 << (OVERLAY_LAYER - 1)
	for child in node.get_children():
		mark_as_overlay(child)


static func label(text: String, color: Color, font_size: int, pixel_size: float) -> Label3D:
	var result := Label3D.new()
	result.text = text
	result.modulate = color
	result.font_size = font_size
	result.pixel_size = pixel_size
	result.outline_size = 8
	result.outline_modulate = Color.BLACK
	result.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	result.no_depth_test = true
	return result


static func basis_along(direction: Vector3) -> Basis:
	if direction.is_zero_approx():
		return Basis.IDENTITY
	var target := direction.normalized()
	if target.dot(Vector3.UP) < -0.999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.UP, target))
