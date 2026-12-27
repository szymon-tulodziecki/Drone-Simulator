shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(1.0);
uniform float texture_size = 1.0;
uniform float normal_strength = 1.0;
uniform float metallic_paint = 0.0;
uniform float rust_amount = 0.0;
uniform float rust_size = 2.0;
uniform float grime_height = 0.0;
uniform sampler2D albedo_map : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world_position;
varying vec3 weights;

void vertex() {
	vec3 normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 facing = abs(normal);
	mat3 to_model = inverse(MODEL_NORMAL_MATRIX);
	TANGENT = normalize(to_model * (vec3(0.0, 0.0, -1.0) * facing.x + vec3(1.0, 0.0, 0.0) * (facing.y + facing.z)));
	BINORMAL = normalize(to_model * (vec3(0.0, 1.0, 0.0) * (facing.x + facing.z) + vec3(0.0, 0.0, -1.0) * facing.y));
	weights = pow(facing, vec3(6.0));
	weights /= dot(weights, vec3(1.0));
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * vec3(1.0, -1.0, 1.0);
}

vec4 project(sampler2D map, vec3 point, vec3 blend) {
	return texture(map, point.xy) * blend.z
		+ texture(map, point.xz) * blend.y
		+ texture(map, point.zy * vec2(-1.0, 1.0)) * blend.x;
}

void fragment() {
	vec3 blend = weights / dot(weights, vec3(1.0));
	vec3 point = world_position / texture_size;
	vec3 color = project(albedo_map, point, blend).rgb * tint.rgb;
	vec3 arm = project(arm_map, point, blend).rgb;
	float roughness = arm.g;

	vec4 rust = project(rust_map, world_position / rust_size, blend);
	float spread = project(rust_map, world_position / (rust_size * 5.3) + 0.37, blend).a;
	float threshold = 1.25 - rust_amount;
	float corrosion = smoothstep(threshold, threshold + 0.22, rust.a * 0.6 + spread * 0.6) * step(0.001, rust_amount);
	color *= mix(1.0, 0.82 + 0.36 * spread, 0.6);
	color = mix(color, rust.rgb, corrosion);
	roughness = mix(roughness, 0.95, corrosion);

	float height = -world_position.y;
	float grime = grime_height > 0.0 ? 1.0 - smoothstep(0.0, grime_height * (0.5 + spread), height) : 0.0;
	color *= 1.0 - 0.45 * grime;

	ALBEDO = color;
	AO = arm.r;
	ROUGHNESS = roughness;
	METALLIC = metallic_paint * (1.0 - corrosion);
	SPECULAR = 0.35;
	NORMAL_MAP = project(normal_map, point, blend).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
}
