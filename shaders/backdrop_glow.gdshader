shader_type spatial;

render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.97, 0.85, 0.35);
uniform int shape = 0;
uniform float phase = 0.0;

void fragment() {
	float a;
	if (shape == 0) {
		float side = 1.0 - abs(UV.x - 0.5) * 2.0;
		a = pow(1.0 - UV.y, 1.6) * smoothstep(0.0, 0.7, side);
		a *= 0.7 + 0.3 * sin(TIME * 0.7 + phase + UV.y * 3.0);
	} else {
		vec2 d = (UV - 0.5) * 2.0;
		a = clamp(1.0 - dot(d, d), 0.0, 1.0);
		a = a * a * (0.8 + 0.2 * sin(TIME * 0.4 + phase + UV.x * 4.0));
	}
	ALBEDO = tint.rgb;
	ALPHA = a * tint.a;
}
