shader_type spatial;

uniform vec3 sand_light : source_color = vec3(0.88, 0.78, 0.60);
uniform vec3 sand_mid : source_color = vec3(0.78, 0.67, 0.50);
uniform vec3 sand_dark : source_color = vec3(0.64, 0.54, 0.40);
uniform float ripple_strength = 0.35;
uniform float ripple_scale = 0.8;
uniform vec3 caustic_color : source_color = vec3(1.0, 0.97, 0.86);
uniform float caustic_strength = 0.6;
uniform float caustic_scale = 0.32;
uniform float caustic_speed = 0.35;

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

float sand_height(vec2 p) {
	vec2 w = vec2(fbm(p * 0.07), fbm(p * 0.07 + 17.3)) * 9.0;
	vec2 q = p + w;
	float dir_a = (fbm(p * 0.03 + 5.0) - 0.5) * 1.6;
	vec2 dir = vec2(cos(dir_a), sin(dir_a));
	float ph = dot(q, dir) * ripple_scale * 6.2832;
	float ripple = sin(ph + sin(ph * 0.5) * 0.6);
	float calm = smoothstep(0.35, 0.7, fbm(p * 0.05 + 40.0));
	return ripple * calm * 0.5 + fbm(p * 0.6) * 0.35;
}

float gnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 ga = hash22(i) * 2.0 - 1.0, gb = hash22(i + vec2(1, 0)) * 2.0 - 1.0;
	vec2 gc = hash22(i + vec2(0, 1)) * 2.0 - 1.0, gd = hash22(i + vec2(1, 1)) * 2.0 - 1.0;
	float va = dot(ga, f), vb = dot(gb, f - vec2(1, 0)), vc = dot(gc, f - vec2(0, 1)), vd = dot(gd, f - vec2(1, 1));
	return mix(mix(va, vb, u.x), mix(vc, vd, u.x), u.y) * 1.8;
}

float caustic(vec2 p, float t) {
	vec2 warp = vec2(gnoise(p * 0.5 + vec2(t * 0.3, 0.0)), gnoise(p * 0.5 + vec2(4.7, -t * 0.25)));
	vec2 q = p + warp * 0.9;
	float r1 = clamp(1.0 - abs(gnoise(q + vec2(t * 0.45, t * 0.2))), 0.0, 1.0);
	float r2 = clamp(1.0 - abs(gnoise(q * 1.3 + vec2(-t * 0.3, t * 0.4) + 11.0)), 0.0, 1.0);
	return pow(r1 * r2, 7.0);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;

	float patch = fbm(p * 0.045);
	float mid = fbm(p * 0.35 + 3.0);
	vec3 col = mix(sand_dark, sand_mid, smoothstep(0.25, 0.6, patch));
	col = mix(col, sand_light, smoothstep(0.45, 0.8, mid) * 0.6);
	float grain = hash12(floor(p * 40.0)) - 0.5;
	col *= 1.0 + grain * 0.05;

	float e = 0.06;
	float h0 = sand_height(p);
	float hx = sand_height(p + vec2(e, 0.0));
	float hz = sand_height(p + vec2(0.0, e));
	vec3 n = normalize(vec3(-(hx - h0) / e * ripple_strength * 0.05, 1.0, -(hz - h0) / e * ripple_strength * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	col *= 1.0 + (h0 - 0.4) * 0.06;

	float t = TIME * caustic_speed;
	vec2 cp = p * caustic_scale;
	float aa = 1.0 - smoothstep(0.08, 0.3, fwidth(cp.x) + fwidth(cp.y));
	vec3 c = vec3(caustic(cp + vec2(0.01, 0.0), t), caustic(cp, t), caustic(cp - vec2(0.01, 0.0), t));
	float breathe = 0.35 + 0.65 * smoothstep(0.3, 0.7, fbm(p * 0.03 + vec2(t * 0.25, -t * 0.18)));

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.08;
	EMISSION = col * caustic_color * c * caustic_strength * breathe * aa;
}
