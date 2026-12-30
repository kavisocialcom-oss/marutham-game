shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float wind_strength : hint_range(0.0, 0.5) = 0.10;
uniform float wind_speed : hint_range(0.1, 6.0) = 1.8;
uniform bool invert_uv_y = true;

void vertex() {
	float height_weight = invert_uv_y ? (1.0 - UV.y) : UV.y;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * wind_speed + world_pos.x * 0.7 + world_pos.z * 0.5);
	VERTEX.x += wave * wind_strength * height_weight;
	VERTEX.z += cos(TIME * wind_speed * 0.8 + world_pos.x) * (wind_strength * 0.5) * height_weight;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV) * tint;
	ALBEDO = tex.rgb;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.82;
}
