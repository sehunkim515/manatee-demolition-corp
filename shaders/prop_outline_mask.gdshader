shader_type spatial;

render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 64;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
