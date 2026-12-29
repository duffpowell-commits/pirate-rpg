shader_type spatial;
render_mode ambient_light_disabled;
// Salt's light on a plain shape: a brushed timber face for pieces that have no carved model yet.
uniform vec3 albedo : source_color = vec3(0.5);
uniform float grain = 1.0;
uniform vec3 sky : source_color = vec3(0.447, 0.525, 0.706);
uniform vec3 ground : source_color = vec3(0.431, 0.373, 0.369);
uniform float hemi = 0.60;
uniform vec3 term : source_color = vec3(1.0, 0.58, 0.455);
uniform vec3 hz : source_color = vec3(0.847, 0.784, 0.729);
uniform float hzm = 0.0;               // open water fades into the sky's edge
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 w = abs(nw);
	vec2 p = w.y > 0.6 ? at.xz : (w.x > w.z ? at.zy : at.xy);
	float strokes = noise(p * vec2(9.0, 1.3)) * 0.6 + noise(p * vec2(31.0, 3.1)) * 0.4;
	float patchy = noise(p * 0.7 + 3.0);
	vec3 c = albedo * (1.0 + grain * (0.34 * (strokes - 0.5) + 0.22 * (patchy - 0.5)));
	float hk = hzm * smoothstep(28.0, 150.0, length(VERTEX));
	ALBEDO = c * (1.0 - hk);
	EMISSION = mix(c * mix(ground, sky, nw.y * 0.5 + 0.5) * hemi, hz, hk);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.18) / 1.18, 0.0, 1.0);
	d = mix(d, floor(d * 4.0 + 0.5) / 4.0, 0.45);
	vec3 warm = mix(vec3(1.0), term, (1.0 - smoothstep(0.0, 0.5, d)) * 0.55);
	DIFFUSE_LIGHT += d * warm * ATTENUATION * LIGHT_COLOR / PI;
}
