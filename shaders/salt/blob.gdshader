shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// The soft dark patch under each figure on the light setting, where no shadow is drawn.
uniform float k = 0.6;
uniform float core = 0.15;
uniform vec3 c : source_color = vec3(0.10, 0.10, 0.17);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = c;
	ALPHA = k * (1.0 - smoothstep(core, 1.0, d));
}
