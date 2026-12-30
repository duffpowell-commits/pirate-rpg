shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Gun smoke, spray and splinters: solid lumps with a lit side and a dark side, like the carved sky.
varying vec3 out_dir;

void vertex() {
	out_dir = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float sun = dot(normalize(out_dir), normalize(vec3(-0.45, 0.8, 0.35)));
	vec3 tone = mix(vec3(0.50, 0.52, 0.63), vec3(0.80, 0.80, 0.84), smoothstep(-0.12, 0.02, sun));
	ALBEDO = COLOR.rgb * mix(tone, vec3(1.0), smoothstep(0.46, 0.58, sun));
}
