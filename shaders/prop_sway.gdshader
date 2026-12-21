shader_type spatial;

uniform vec3 albedo : source_color = vec3(0.3, 0.6, 0.3);
uniform float height = 1.0;
uniform float sway = 0.12;
uniform float speed = 0.8;

void vertex() {
	float h = clamp(VERTEX.y / height, 0.0, 1.0);
	float seed = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.61;
	float t = TIME * speed + seed;
	VERTEX.x += sin(t + h * 1.8) * sway * h * h;
	VERTEX.z += cos(t * 0.8 + seed * 1.3 + h * 1.4) * sway * 0.6 * h * h;
}

void fragment() {
	ALBEDO = albedo;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
