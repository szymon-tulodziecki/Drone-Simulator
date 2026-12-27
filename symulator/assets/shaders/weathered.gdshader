shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(1.0);
uniform float texture_size = 1.0;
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

vec4 project(sampler2D map, vec3 point, vec3 dx, vec3 dy, vec3 blend) {
	vec4 result = vec4(0.0);
	if (blend.z > 0.0) {
		result += textureGrad(map, point.xy, dx.xy, dy.xy) * blend.z;
	}
	if (blend.y > 0.0) {
		result += textureGrad(map, point.xz, dx.xz, dy.xz) * blend.y;
	}
	if (blend.x > 0.0) {
		vec2 flip = vec2(-1.0, 1.0);
		result += textureGrad(map, point.zy * flip, dx.zy * flip, dy.zy * flip) * blend.x;
	}
	return result;
}

void fragment() {
	vec3 blend = max(weights / dot(weights, vec3(1.0)) - 0.03, 0.0);
	blend /= dot(blend, vec3(1.0));
	vec3 world_dx = dFdx(world_position);
	vec3 world_dy = dFdy(world_position);
	vec3 point = world_position / texture_size;
	vec3 dx = world_dx / texture_size;
	vec3 dy = world_dy / texture_size;
	vec3 color = project(albedo_map, point, dx, dy, blend).rgb * tint.rgb;
	vec3 arm = project(arm_map, point, dx, dy, blend).rgb;
	float roughness = arm.g;

	float spread_size = rust_size * 5.3;
	float spread = project(
		rust_map, world_position / spread_size + 0.37, world_dx / spread_size, world_dy / spread_size, blend
	).a;
	color *= mix(1.0, 0.82 + 0.36 * spread, 0.6);
	float corrosion = 0.0;
	float threshold = 1.25 - rust_amount;
	if (rust_amount > 0.0 && 0.6 + spread * 0.6 > threshold) {
		vec4 rust = project(
			rust_map, world_position / rust_size, world_dx / rust_size, world_dy / rust_size, blend
		);
		corrosion = smoothstep(threshold, threshold + 0.22, rust.a * 0.6 + spread * 0.6);
		color = mix(color, rust.rgb, corrosion);
		roughness = mix(roughness, 0.95, corrosion);
	}

	float height = -world_position.y;
	float grime = grime_height > 0.0 ? 1.0 - smoothstep(0.0, grime_height * (0.5 + spread), height) : 0.0;
	color *= 1.0 - 0.45 * grime;

	ALBEDO = color;
	AO = arm.r;
	ROUGHNESS = roughness;
	METALLIC = metallic_paint * (1.0 - corrosion);
	SPECULAR = 0.35;
	NORMAL_MAP = project(normal_map, point, dx, dy, blend).rgb;
}
