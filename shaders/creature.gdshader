shader_type spatial;
render_mode diffuse_burley;

uniform float wiggle_amp = 0.0;
uniform float wiggle_freq = 4.0;
uniform float wiggle_speed = 6.0;
uniform float wiggle_start = 0.0;
uniform float wiggle_end = 1.0;
instance uniform float phase_offset = 0.0;
instance uniform float wiggle_scale = 1.0;

instance uniform float hue_shift = 0.0;
instance uniform float sat_mult = 1.0;
instance uniform float val_mult = 1.0;
instance uniform float sat_add = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void vertex() {
	float w = smoothstep(wiggle_start, wiggle_end, VERTEX.z);
	float a = TIME * wiggle_speed * mix(1.0, 1.8, clamp(wiggle_scale - 1.0, 0.0, 1.0)) + phase_offset - VERTEX.z * wiggle_freq;
	float dx = sin(a) * wiggle_amp * wiggle_scale * w;
	VERTEX.x += dx;

	float slope = -cos(a) * wiggle_freq * wiggle_amp * wiggle_scale * w;
	NORMAL = normalize(NORMAL - vec3(0.0, 0.0, slope * NORMAL.x));
}

void fragment() {
	vec3 col = COLOR.rgb;
	if (hue_shift != 0.0 || sat_mult != 1.0 || val_mult != 1.0) {
		vec3 hsv = rgb2hsv(col);
		if (hsv.y >= 0.12) {
			hsv = vec3(fract(hsv.x + hue_shift), min(hsv.y * sat_mult + sat_add, 0.95), hsv.z * val_mult);
		} else {
			hsv.z *= val_mult;
		}
		col = hsv2rgb(hsv);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
