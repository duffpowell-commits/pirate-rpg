shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Open water that goes on for ever: the waves live in the world, the sheet just follows the boat.
// scripts/salt/open_sea.gd works out the same heights, so hulls ride what you see.
uniform vec3 deep : source_color = vec3(0.2, 0.27, 0.37);
uniform vec3 midc : source_color = vec3(0.31, 0.42, 0.5);
uniform vec3 lite : source_color = vec3(0.56, 0.65, 0.69);
uniform vec3 foam : source_color = vec3(0.92, 0.87, 0.82);
uniform vec3 hz : source_color = vec3(0.85, 0.78, 0.73);
uniform float clock = 0.0;
uniform vec4 hull = vec4(0.0, 0.0, 0.0, 1.0);        // where the boat is (x, z), and the way it points
uniform float way = 0.0;                             // how fast it is going, 0 to 1
uniform float girth = 1.0;
uniform vec4 below = vec4(0.0);                      // something pale under the surface: where, how wide, how near the top
varying vec3 at;
varying float lift;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float swell(vec2 p) {
	return 0.17 * sin(p.x * 0.35 + p.y * 0.18 + clock * 0.9) + 0.12 * sin(p.y * 0.47 - p.x * 0.22 + clock * 1.1) + 0.05 * sin(p.x * 0.8 + p.y * 0.6 - clock * 1.4);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lift = swell(at.xz);
	VERTEX.y += lift;
}

void fragment() {
	float d = length(at - CAMERA_POSITION_WORLD);
	vec2 p = at.xz;
	float broad = noise(p * vec2(0.13, 0.36) + vec2(clock * 0.05, clock * 0.13));
	float cut = noise(p * vec2(0.42, 1.75) + vec2(-clock * 0.10, clock * 0.34) + broad * 1.6);
	float chop = noise(p * vec2(1.5, 5.2) + vec2(clock * 0.2, clock * 0.9));
	float near = 1.0 - smoothstep(16.0, 60.0, d);
	float t = lift * 0.95 + broad * 0.34 + cut * 0.44 + (chop - 0.5) * 0.24 * near;
	vec3 c = mix(deep, midc, smoothstep(0.24, 0.29, t) * 0.55 + smoothstep(0.42, 0.46, t) * 0.45);
	c = mix(c, lite, smoothstep(0.62, 0.655, t) * 0.62);
	float line = abs(fract(t * 7.0) - 0.5) * 2.0;                     // the chisel's grooves
	c = mix(c, lite, 0.15 * smoothstep(0.84, 0.95, line) * near);
	float ghost = below.w * (1.0 - smoothstep(0.15, 1.0, length((p - below.xy) + (cut - 0.5) * 1.6) / max(below.z, 0.01)));
	c = mix(c, foam, ghost * 0.62);
	float cap = smoothstep(0.80, 0.83, t + 0.10 * noise(p * vec2(1.6, 4.4)));
	// Foam round the hull and the two arms of the wake.
	vec2 q = p - hull.xy;
	vec2 along = vec2(dot(q, hull.zw), dot(q, vec2(hull.w, -hull.z))) / girth;
	float ragged = noise(p * 2.3 + clock * 0.7) * 0.5 + noise(p * 5.3 - clock) * 0.3;
	float ring = length(along / vec2(3.75, 1.42));
	cap = max(cap, (1.0 - smoothstep(0.98, 1.16, ring + ragged * 0.22)) * (0.35 + 0.65 * way));
	float back = -along.x - 1.6;
	float arm = abs(abs(along.y) - 1.0 - back * 0.30);
	cap = max(cap, way * step(0.0, back) * (1.0 - smoothstep(0.40, 0.62, arm + ragged * 0.55 + back * 0.022)) * (1.0 - smoothstep(4.0, 17.0, back)));
	cap = max(cap, way * 0.7 * step(0.0, back) * (1.0 - smoothstep(0.5, 0.95, abs(along.y) + ragged * 0.9)) * (1.0 - smoothstep(1.0, 9.0, back)));
	c = mix(c, foam, clamp(cap, 0.0, 1.0));
	ALBEDO = mix(c, hz, smoothstep(26.0, 112.0, d));
}
