shader_type spatial;

uniform float fill_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dry_silt_color : source_color = vec4(0.549, 0.478, 0.396, 1.0);
uniform vec4 wet_water_color : source_color = vec4(0.231, 0.494, 0.631, 1.0);
uniform vec4 foam_color : source_color = vec4(0.85, 0.92, 0.96, 1.0);
uniform float ripple_speed : hint_range(0.1, 3.0) = 0.9;

void fragment() {
	vec2 uv_a = UV * 10.0 + vec2(TIME * ripple_speed * 0.08, TIME * ripple_speed * 0.05);
	vec2 uv_b = UV * 14.0 - vec2(TIME * ripple_speed * 0.06, TIME * ripple_speed * 0.09);
	float ripple = sin(uv_a.x * 6.28) * cos(uv_b.y * 6.28) * 0.5 + 0.5;
	float foam = smoothstep(0.88, 0.98, ripple) * fill_amount;
	vec3 base_col = mix(dry_silt_color.rgb, wet_water_color.rgb, fill_amount);
	ALBEDO = mix(base_col, foam_color.rgb, foam * 0.45);
	ROUGHNESS = mix(0.95, 0.14, fill_amount);
	SPECULAR = mix(0.1, 0.75, fill_amount);
}
