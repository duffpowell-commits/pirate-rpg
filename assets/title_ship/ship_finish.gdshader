shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Original pack palette/UVs, with a subtle material finish in model space.
// No texture redraw, no additional meshes and no screen-space expensive effects.
uniform sampler2D atlas : source_color, filter_nearest;
varying vec3 timber_pos;

void vertex() {
	timber_pos = VERTEX;
}

void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	vec3 p = timber_pos;
	float brown = smoothstep(0.10, 0.24, (base.r - base.g) / max(base.r, 0.01))
		* smoothstep(0.06, 0.18, (base.g - base.b) / max(base.g, 0.01));
	float grain = sin(p.y * 47.0 + sin(p.x * 4.2 + p.z * 3.0) * 1.8)
		* sin(p.x * 1.7 + p.z * 5.2 + sin(p.y * 6.0));
	float plank = smoothstep(0.91, 1.0, sin(p.y * 19.5 + sin(p.x * 2.0) * 0.14));
	float deck_grain = 0.5 * sin(p.z * 49.0 + sin(p.x * 3.2) * 1.7);
	float timber = 1.0 + brown * (0.07 * grain + 0.035 * deck_grain - 0.09 * plank);
	// Let cloth stripes remain the originals; a subtle woven finish is visible on the sails.
	float red = smoothstep(0.20, 0.55, (base.r - base.g) / max(base.r, 0.01))
		* (1.0 - smoothstep(0.06, 0.22, abs(base.g - base.b)));
	float linen = smoothstep(0.35, 0.60, min(base.r, min(base.g, base.b)));
	float cloth = smoothstep(2.6, 3.3, p.y) * clamp(red + linen, 0.0, 1.0);
	float weave = sin(p.y * 53.0) * sin((p.x + p.z) * 45.0);
	float patina = 0.88 + 0.12 * smoothstep(-0.9, 2.0, p.y);
	ALBEDO = base * vec3(1.10, 1.02, 0.91) * timber * patina * (1.0 + cloth * 0.035 * weave);
	ROUGHNESS = mix(0.70, 0.92, max(brown, cloth));
	SPECULAR = 0.27;
}
