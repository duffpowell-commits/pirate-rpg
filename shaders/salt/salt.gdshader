shader_type spatial;
render_mode ambient_light_disabled;
// Salt & Articles' locked look (Dec 21, 2026): light falls on carved timber and cloth in four soft
// painted steps. No outlines, no plain black shadow. t_nao = normal xy + painted shade in blue.
uniform sampler2D t_col : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D t_nao : filter_linear_mipmap_anisotropic;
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
instance uniform float flash = 0.0;

void fragment() {
	vec4 c = texture(t_col, UV);
	vec3 t = texture(t_nao, UV).rgb;
	vec2 xy = t.xy * 2.0 - 1.0;
	vec3 n = normalize(TANGENT * xy.x + BINORMAL * xy.y + NORMAL * sqrt(max(1.0 - dot(xy, xy), 0.04)));
	float ao = t.b;
	float lamp = (1.0 - c.a) * glow_from_alpha;     // lit windows sit just under full alpha
	c.rgb *= tint;
	NORMAL = n;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float nv = max(dot(n, VIEW), 0.0);
	float side = smoothstep(-0.2, 0.7, dot(nw, normalize(rimd)));
	vec3 e = c.rgb * mix(ground, sky, nw.y * 0.5 + 0.5) * hemi * mix(0.45, 1.0, ao);
	e += rimc * rim * smoothstep(0.45, 0.75, 1.0 - nv) * side * (0.25 + c.rgb) * ao;
	float hk = hzm * smoothstep(hz0, hz1, length(VERTEX));
	ALBEDO = c.rgb * (1.0 - hk);
	EMISSION = mix(e + c.rgb * lamp * emit, hz, hk) + vec3(flash);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.18) / 1.18, 0.0, 1.0);
	d = mix(d, floor(d * 4.0 + 0.5) / 4.0, 0.45);
	vec3 warm = mix(vec3(1.0), term, (1.0 - smoothstep(0.0, 0.5, d)) * 0.55);
	DIFFUSE_LIGHT += d * warm * ATTENUATION * LIGHT_COLOR / PI;
}
