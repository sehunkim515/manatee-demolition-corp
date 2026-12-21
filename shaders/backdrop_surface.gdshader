shader_type spatial;

render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec4 tint : source_color = vec4(0.75, 0.92, 1.0, 0.5);
uniform float swell = 0.6;
uniform float speed = 0.5;

varying float h;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	h = sin(w.x * 0.35 + TIME * speed) * 0.5 + sin(w.z * 0.5 - TIME * speed * 1.3) * 0.35
		+ sin((w.x + w.z) * 0.9 + TIME * speed * 2.1) * 0.15;
	VERTEX.y += h * swell;
}

void fragment() {
	float edge = smoothstep(0.0, 0.25, UV.y) * smoothstep(0.0, 0.15, min(UV.x, 1.0 - UV.x));
	ALBEDO = tint.rgb * (0.85 + 0.25 * h);
	ALPHA = tint.a * edge;
}
