shader_type spatial;
render_mode cull_disabled;

uniform vec3 color_base : source_color = vec3(0.10, 0.35, 0.18);
uniform vec3 color_tip : source_color = vec3(0.35, 0.62, 0.30);
instance uniform float height = 2.0;
uniform float sway = 0.25;

void vertex() {
	float h = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
	float seed = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.61;
	VERTEX.x += sin(TIME * 0.9 + seed + h * 2.0) * sway * h * h;
	VERTEX.z += cos(TIME * 0.7 + seed * 1.3 + h * 1.5) * sway * 0.6 * h * h;
	COLOR = vec4(mix(color_base, color_tip, h), 1.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
