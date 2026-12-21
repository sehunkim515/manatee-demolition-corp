shader_type spatial;
render_mode cull_back, diffuse_burley;

uniform float wave_phase = 0.0;
uniform float wave_strength = 0.12;
uniform float wave_start_z = 0.15;
uniform float wave_tip_z = 1.5;
uniform float wave_lag = 1.4;

uniform float tail_side = 0.0;
uniform float tail_lift = 0.0;

void vertex() {
	float t = smoothstep(wave_start_z, wave_tip_z, VERTEX.z);
	float w = t * t;
	float a = wave_phase - (VERTEX.z - wave_start_z) * wave_lag;
	float dy = sin(a) * wave_strength * w;
	VERTEX.y += dy + tail_lift * w;
	VERTEX.x += tail_side * w;

	float span = wave_tip_z - wave_start_z;
	float dt = (VERTEX.z > wave_start_z && VERTEX.z < wave_tip_z) ? 6.0 * t * (1.0 - t) / span : 0.0;
	float dw = 2.0 * t * dt;
	float slope = wave_strength * (dw * sin(a) - w * cos(a) * wave_lag);
	NORMAL = normalize(vec3(NORMAL.x, NORMAL.y, NORMAL.z - slope * NORMAL.y));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
