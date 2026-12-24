shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 deep_water : source_color = vec4(0.10, 0.24, 0.29, 1.0);
uniform vec4 wave_water : source_color = vec4(0.29, 0.45, 0.45, 1.0);
uniform vec4 amber_water : source_color = vec4(0.89, 0.59, 0.34, 1.0);
uniform vec4 horizon_water : source_color = vec4(0.61, 0.39, 0.31, 1.0);
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME * 0.42;
	// Three deliberately inexpensive, moving wave bands.
	float swell = sin(p.x * 0.92 + p.y * 1.42 + t * 1.3);
	float chop = sin(p.x * 3.35 - p.y * 2.12 - t * 2.1 + swell * 0.7);
	float ripple = sin(p.x * 6.9 + p.y * 3.5 + t * 2.7);
	float crest = smoothstep(0.45, 0.99, swell * 0.58 + chop * 0.28 + ripple * 0.14);
	float waves = 0.46 + 0.23 * swell + 0.11 * chop + 0.055 * ripple;
	vec3 sea = mix(deep_water.rgb, wave_water.rgb, clamp(waves, 0.0, 1.0));
	// Amber reflection in the distance and broken glints on the wave crests.
	float sun_lane = exp(-abs(p.x + p.y * 0.38 + 7.0) * 0.078);
	float glint = crest * sun_lane * (0.45 + 0.22 * sin(p.y * 2.7 + t));
	sea = mix(sea, amber_water.rgb, glint * 0.58);
	sea += crest * vec3(0.025, 0.042, 0.041);
	// Low-contrast wash and soft contact shading where the hull meets the water.
	float hull = length(vec2((p.x + 0.15) / 6.15, p.y / 2.72));
	sea *= 1.0 - (1.0 - smoothstep(0.5, 1.35, hull)) * 0.22;
	float foam = (1.0 - smoothstep(0.035, 0.18, abs(hull - 1.02))) * crest * 0.29;
	sea = mix(sea, vec3(0.51, 0.65, 0.64), foam);
	float haze = smoothstep(24.0, 145.0, length(p));
	ALBEDO = mix(sea, horizon_water.rgb, haze * 0.92);
}
