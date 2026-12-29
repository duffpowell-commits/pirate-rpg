shader_type spatial;
render_mode unshaded, ambient_light_disabled, shadows_disabled, fog_disabled;
// The light setting of salt.gdshader: the same painted steps, with the sun worked out here, so no
// light or shadow pass runs. For the browser and older phones.
uniform sampler2D t_col : source_color, filter_linear_mipmap;
uniform sampler2D t_nao : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 sky : source_color = vec3(0.447, 0.525, 0.706);
uniform vec3 ground : source_color = vec3(0.431, 0.373, 0.369);
uniform float hemi = 0.60;
uniform vec3 rimc : source_color = vec3(0.902, 0.929, 0.957);
uniform float rim = 0.85;
uniform vec3 rimd = vec3(0.55, -0.65, -0.45);
uniform vec3 term : source_color = vec3(1.0, 0.58, 0.455);
uniform float emit = 1.5;
uniform float glow_from_alpha = 0.0;
uniform vec3 hz : source_color = vec3(0.6, 0.7, 0.8);
uniform float hz0 = 8.0;
uniform float hz1 = 60.0;
uniform float hzm = 0.0;
global uniform vec3 salt_sun;                      // where the scene's sun is (scripts/salt/weather.gd)
global uniform vec4 salt_sun_tint : source_color;  // its colour times its strength
instance uniform float flash = 0.0;

vec3 lift(vec3 x) {
	return pow(max(x, vec3(0.0)), vec3(0.4545));
}

void fragment() {
	vec4 c = texture(t_col, UV);
	vec3 t = texture(t_nao, UV).rgb;
	vec2 xy = t.xy * 2.0 - 1.0;
	vec3 n = normalize(TANGENT * xy.x + BINORMAL * xy.y + NORMAL * sqrt(max(1.0 - dot(xy, xy), 0.04)));
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float ao = t.b;
	float lamp = (1.0 - c.a) * glow_from_alpha;     // lit windows sit just under full alpha
	c.rgb *= tint;
	float nv = max(dot(n, VIEW), 0.0);
	float hk = hzm * smoothstep(hz0, hz1, length(VERTEX));
	float side = smoothstep(-0.2, 0.7, dot(nw, normalize(rimd)));
	vec3 e = c.rgb * mix(ground, sky, nw.y * 0.5 + 0.5) * hemi * mix(0.45, 1.0, ao);
	e += rimc * rim * smoothstep(0.45, 0.75, 1.0 - nv) * side * (0.25 + c.rgb) * ao;
	e += c.rgb * lamp * emit;
	float d = clamp((dot(nw, normalize(salt_sun)) + 0.18) / 1.18, 0.0, 1.0);
	d = mix(d, floor(d * 4.0 + 0.5) / 4.0, 0.45);
	vec3 l = c.rgb * (1.0 - lamp) * d * mix(vec3(1.0), term, (1.0 - smoothstep(0.0, 0.5, d)) * 0.55) * salt_sun_tint.rgb * 0.3183 * mix(0.35, 1.0, ao);
	ALBEDO = pow(lift(mix(e, hz, hk)) + lift(l * pow(1.0 - hk, 2.6)), vec3(2.2)) + vec3(flash);
}
