shader_type spatial;

render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 64;

uniform vec4 glow_color : source_color = vec4(0.55, 0.92, 1.0, 1.0);
uniform float width = 0.06;
uniform float strength_min = 0.35;
uniform float strength_max = 0.75;
uniform float pulse_speed = 3.0;
instance uniform vec3 center_world = vec3(0.0);

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 d = w - center_world;
	float len = length(d);
	w += (len > 0.0001 ? d / len : vec3(0.0, 1.0, 0.0)) * width;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float p = 0.5 + 0.5 * sin(TIME * pulse_speed);
	ALBEDO = glow_color.rgb;
	ALPHA = mix(strength_min, strength_max, p);
}
