class_name WeatheredMaterials
extends RefCounted

enum Surface { PAINT, CORRUGATED, BRICK, SHUTTER, ROOF }

const SHADER := preload("res://assets/shaders/weathered.gdshader")
const RUST := preload("res://assets/textures/rust.webp")
const SURFACES := {
	Surface.PAINT: {
		"normal_map": preload("res://assets/textures/paint_normal.jpg"),
		"arm_map": preload("res://assets/textures/paint_arm.jpg"),
		"texture_size": 2.0, "rust_amount": 0.36, "rust_size": 1.6, "metallic_paint": 0.15,
	},
	Surface.CORRUGATED: {
		"normal_map": preload("res://assets/textures/corrugated_normal.jpg"),
		"arm_map": preload("res://assets/textures/corrugated_arm.jpg"),
		"texture_size": 2.0, "rust_amount": 0.37, "rust_size": 2.6, "grime_height": 1.6,
	},
	Surface.BRICK: {
		"albedo_map": preload("res://assets/textures/brick_albedo.jpg"),
		"normal_map": preload("res://assets/textures/brick_normal.jpg"),
		"arm_map": preload("res://assets/textures/brick_arm.jpg"),
		"texture_size": 2.4, "grime_height": 3.0,
	},
	Surface.SHUTTER: {
		"albedo_map": preload("res://assets/textures/shutter_albedo.jpg"),
		"normal_map": preload("res://assets/textures/shutter_normal.jpg"),
		"arm_map": preload("res://assets/textures/shutter_arm.jpg"),
		"texture_size": 2.2, "rust_amount": 0.33, "grime_height": 1.2,
	},
	Surface.ROOF: {
		"albedo_map": preload("res://assets/textures/roof_albedo.jpg"),
		"normal_map": preload("res://assets/textures/roof_normal.jpg"),
		"arm_map": preload("res://assets/textures/roof_arm.jpg"),
		"texture_size": 3.0, "rust_amount": 0.45, "rust_size": 3.5,
	},
}

static var _cache: Dictionary[String, ShaderMaterial] = {}


static func create(surface: Surface, tint: Color, overrides := {}) -> ShaderMaterial:
	var key := "%d %s %s" % [surface, tint, overrides]
	if not _cache.has(key):
		var result := ShaderMaterial.new()
		result.shader = SHADER
		result.set_shader_parameter("rust_map", RUST)
		result.set_shader_parameter("tint", tint)
		var parameters: Dictionary = SURFACES[surface].merged(overrides, true)
		for parameter: String in parameters:
			result.set_shader_parameter(parameter, parameters[parameter])
		_cache[key] = result
	return _cache[key]


static func small_metal(color: Color) -> ShaderMaterial:
	return create(Surface.PAINT, color, {
		"texture_size": 0.5, "rust_size": 0.35, "rust_amount": 0.36, "metallic_paint": 0.3,
	})
