shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float music_time = 0.0;
uniform float cue_fade = 0.0;
varying vec2 mound_seed;

float hash(float k) {
	return fract(sin(k * 117.571) * 43758.5453);
}

void vertex() {
	mound_seed = INSTANCE_CUSTOM.rg;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float seed = mound_seed.x * 13.0;
	float f = 0.0;
	// Wide shared ember base + five irregular flame tongues. Upper tongues
	// separate gradually and fold, rather than flashing into uniform jets.
	float base = (1.0 - smoothstep(0.54, 0.93, abs(x))) * (1.0 - smoothstep(0.11, 0.32, y));
	for (int i = 0; i < 5; i++) {
		float id = float(i) + seed;
		float center = (float(i) - 2.0) * 0.31 + (hash(id + 2.0) - 0.5) * 0.17;
		float wave = sin(music_time * (8.4 + hash(id + 4.0) * 4.8) + id * 2.4);
		float height = (0.43 + hash(id + 5.0) * 0.46 + wave * 0.09) * (1.0 - abs(center) * 0.40);
		float taper = max(0.0, 1.0 - y / height);
		float bend = y * y * (wave * 0.34 + mound_seed.y * 0.18 - 0.09);
		float width = (0.16 + hash(id + 11.0) * 0.19) * pow(taper, 0.65);
		float tongue = (1.0 - smoothstep(width * 0.26, width + 0.025, abs(x - center - bend))) * smoothstep(0.0, 0.22, taper);
		f = max(f, tongue);
	}
	float edge = max(base * 0.93, f);
	float sparking = 0.0;
	for (int i = 0; i < 4; i++) {
		float id = seed + float(i) * 2.379;
		float tick = music_time * (0.87 + 0.32 * hash(id)) + hash(id + 9.0);
		float age = fract(tick);
		float px = (hash(id + floor(tick) * 0.31 + 4.29) - 0.5) * 1.45 + age * 0.20;
		float py = 0.18 + age * 0.70;
		float d = length(vec2((x - px) * 37.0, (y - py) * 22.0));
		sparking += (1.0 - smoothstep(0.42, 0.98, d)) * sin(age * 3.14159);
	}
	float inner = smoothstep(0.33, 0.88, edge) * (1.0 - smoothstep(0.23, 0.79, y));
	vec3 color = mix(vec3(0.71, 0.075, 0.012), vec3(1.0, 0.28, 0.038), clamp(edge * 1.15, 0.0, 1.0));
	color = mix(color, vec3(1.0, 0.78, 0.26), clamp(inner + sparking, 0.0, 1.0));
	ALBEDO = color;
	ALPHA = clamp(max(edge * 0.88, sparking), 0.0, 1.0) * cue_fade * (1.0 - smoothstep(159.0, 229.0, length(VERTEX)));
	if (ALPHA < 0.012) {
		discard;
	}
}
