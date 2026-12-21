shader_type spatial;
render_mode unshaded, fog_disabled;

uniform vec3 void_color : source_color = vec3(0.006, 0.008, 0.024);
uniform vec3 aurora_a : source_color = vec3(0.04, 0.28, 0.34);
uniform vec3 aurora_b : source_color = vec3(0.10, 0.44, 0.42);
uniform vec3 nebula_color : source_color = vec3(0.11, 0.04, 0.18);
uniform float aurora_strength = 0.52;
uniform float drift_speed = 0.42;
uniform float star_density = 0.65;

varying vec3 wpos;

vec2 hash22(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.xx + a.yz) * a.zy);
}
float hash12(vec2 p) { return hash22(p).x; }

float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i), b = hash12(i + vec2(1, 0)), c = hash12(i + vec2(0, 1)), d = hash12(i + vec2(1, 1));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += vnoise(p) * a;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p;
		a *= 0.5;
	}
	return s;
}

float star_layer(vec2 p, float scale, float threshold, float size, float t) {
	vec2 q = p * scale;
	vec2 id = floor(q);
	vec2 f = fract(q) - 0.5;
	vec2 rnd = hash22(id);
	if (rnd.x < threshold) return 0.0;
	vec2 pos = (rnd - 0.5) * 0.72;
	float d = length(f - pos);
	float twinkle = 0.55 + 0.45 * sin(t * (1.8 + rnd.y * 3.2) + rnd.x * 43.0);
	float core = smoothstep(size, size * 0.12, d);
	return core * twinkle;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * drift_speed;

	vec2 n_warp = vec2(
		fbm(p * 0.026 + vec2(t * 0.35, -t * 0.12)),
		fbm(p * 0.026 + vec2(9.2 - t * 0.18, t * 0.28))
	);
	float neb = smoothstep(0.46, 0.90, fbm(p * 0.036 + n_warp * 1.25));

	vec2 aq = p * 0.028 + n_warp * 1.45 + vec2(t * 0.55, -t * 0.38);
	float wave = sin((aq.x + aq.y * 0.75) * 2.4 - t * 1.45 + fbm(aq * 1.4) * 3.6);
	float ribbon = pow(smoothstep(0.18, 0.98, 0.5 + 0.5 * wave), 1.65);
	float envelope = smoothstep(0.34, 0.78, fbm(p * 0.020 + vec2(-t * 0.28, t * 0.22) + 14.0));
	float curtain = ribbon * envelope;
	float crest = pow(smoothstep(0.66, 0.99, 0.5 + 0.5 * wave), 2.0) * envelope;

	vec3 col = void_color;
	col += nebula_color * neb * 0.45;
	col += aurora_a * curtain * aurora_strength;
	col += aurora_b * crest * aurora_strength * 0.85;

	float s0 = star_layer(p + vec2(t * 0.08, 0.0), 1.85, mix(0.84, 0.62, star_density), 0.055, TIME * 0.8);
	float s1 = star_layer(p + vec2(37.1, 19.4), 0.95, mix(0.90, 0.76, star_density), 0.065, TIME * 1.3);
	float s2 = star_layer(p + vec2(11.7, 53.2), 0.42, mix(0.94, 0.84, star_density), 0.085, TIME * 1.6);
	col += vec3(0.65, 0.75, 0.95) * s0 * 0.42;
	col += vec3(0.80, 0.92, 1.00) * s1 * 0.82;
	col += vec3(1.00, 0.93, 0.76) * s2 * 1.05;

	ALBEDO = col;
}
