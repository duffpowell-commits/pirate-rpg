shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Title-only finish for the original Quaternius Ship_Large. Its atlas is a
// palette of 32px swatches, not painted UV islands. Classifying by authored
// swatch coordinates avoids confusing warm timber with red cloth or brass
// after mobile texture compression. Keep the original geometry and atlas.
uniform sampler2D atlas : source_color, filter_nearest;
varying vec3 timber_pos;
varying vec3 model_normal;

float swatch(vec2 cell, vec2 id) {
	return 1.0 - step(0.1, length(cell - id));
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float wear_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	timber_pos = VERTEX;
	model_normal = NORMAL;
}

void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	vec2 cell = floor(UV * 32.0);
	vec3 p = timber_pos;
	float dark_wood = swatch(cell, vec2(0.0, 1.0));
	float planking = swatch(cell, vec2(1.0, 1.0));
	float trim = swatch(cell, vec2(1.0, 2.0));
	float deck = swatch(cell, vec2(2.0, 2.0));
	float wood = clamp(dark_wood + planking + trim + deck, 0.0, 1.0);
	float stripe = swatch(cell, vec2(5.0, 0.0));
	float canvas = swatch(cell, vec2(12.0, 0.0));
	float sail = stripe + canvas;
	float rope = swatch(cell, vec2(6.0, 2.0));

	// Muted, sun-bleached walnut and driftwood: intentionally lower the atlas
	// albedo for the existing amber key/fill, without changing scene lighting.
	// Preserve the four timber value groups instead of flattening the silhouette.
	vec3 finish = base * vec3(0.66, 0.64, 0.60);
	finish = mix(finish, vec3(0.205, 0.157, 0.112), dark_wood);
	finish = mix(finish, vec3(0.295, 0.218, 0.151), planking);
	finish = mix(finish, vec3(0.235, 0.180, 0.135), trim);
	finish = mix(finish, vec3(0.330, 0.260, 0.185), deck);
	finish = mix(finish, vec3(0.350, 0.298, 0.203), rope);

	// Long wood fibres run fore-aft, with an irregular grain on the side
	// planks and across the deck. Broad sun-fading, dark cracks and salt
	// traces break up the palette's flat faces at phone scale.
	float top_face = smoothstep(0.28, 0.80, abs(normalize(model_normal).y));
	float across = mix(p.y, p.z, top_face);
	vec2 board = vec2(p.x, across);
	float washed = wear_noise(board * vec2(0.72, 2.8));
	float worn = wear_noise(board * vec2(1.8, 12.0));
	float streak = sin(across * 35.0 + (washed - 0.5) * 4.5 + sin(p.x * 1.7) * 0.55);
	float fibres = sin(across * 71.0 + (worn - 0.5) * 3.0);
	float crack = smoothstep(0.86, 0.99, streak) * smoothstep(0.22, 0.5, worn);
	float salt = smoothstep(0.57, 0.88, washed) * (0.60 + 0.40 * worn);
	float waterline = 1.0 - smoothstep(-0.72, 0.22, p.y);
	vec3 weathered = finish * (0.88 + 0.25 * washed + 0.085 * fibres - 0.19 * crack);
	weathered = mix(weathered, vec3(0.40, 0.338, 0.263), salt * 0.29);
	weathered *= 1.0 - waterline * (0.12 + 0.10 * washed);
	finish = mix(finish, weathered, wood);

	// Keep the same stripes and sail shapes, but make them dyed, weathered
	// canvas rather than bright primary red and clean white. Gentle mottling,
	// woven fibres and lower-edge wear keep the finish hand-worked.
	vec3 cloth = mix(vec3(0.505, 0.444, 0.340), vec3(0.335, 0.183, 0.150), stripe);
	vec2 sail_uv = vec2(p.z, p.y);
	float sunfade = wear_noise(sail_uv * vec2(2.6, 1.35));
	float blotch = wear_noise(sail_uv * vec2(5.0, 3.9));
	float weave = sin(p.y * 47.0) * sin(p.z * 55.0);
	float shabbiness = smoothstep(0.58, 0.88, blotch);
	cloth = mix(cloth, vec3(0.478, 0.411, 0.316), stripe * sunfade * 0.24);
	cloth *= 0.87 + sunfade * 0.19 + weave * 0.028 - shabbiness * 0.085;
	finish = mix(finish, cloth, sail);

	ALBEDO = finish;
	ROUGHNESS = mix(0.83, 0.97, max(wood, sail));
	SPECULAR = mix(0.16, 0.08, max(wood, sail));
}
