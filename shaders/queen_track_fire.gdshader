shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float track_time = 0.0;
uniform float cue_fade = 0.0;
varying vec2 row_and_side;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	row_and_side = INSTANCE_CUSTOM.rg;
}

void fragment() {
	float y = 1.0 - UV.y;
	float side = row_and_side.y * 2.0 - 1.0;
	float lane_phase = row_and_side.x * 6.28318;
	// Common accent for both sides. Low amplitude keeps the scene readable.
	float swell = 0.88 + 0.12 * sin(track_time * 9.0);
	float sway = side * 0.17 * y * y;
	float x = UV.x - 0.5 - sway;
	float jet_width = mix(0.064, 0.19, pow(y, 0.7));
	float falloff = (1.0 - smoothstep(0.40, 1.0, y / swell));
	float core = (1.0 - smoothstep(0.028, jet_width, abs(x))) * falloff;
	float wisps = 0.66 + 0.34 * sin(x * 73.0 + y * 18.0 - track_time * 30.0 + lane_phase);
	float sparks = 0.0;
	// Fixed-cost procedural streaks, tightly rooted and lightly arcing outward.
	for (int i = 0; i < 9; i++) {
		float id = float(i) + lane_phase;
		float speed = mix(1.10, 1.66, hash(id + 1.9));
		float phase = track_time * speed + hash(id + 3.2);
		float age = fract(phase);
		float k = id + floor(phase) * 0.779;
		float spark_y = age * mix(0.72, 0.99, hash(k + 7.9)) * swell;
		float spark_x = mix(-0.22, 0.22, hash(k + 2.31)) * age + 0.015 * sin(k * 6.0);
		float d = length(vec2((x - spark_x) * 31.0, (y - spark_y) * 16.0));
		sparks += (1.0 - smoothstep(0.12, 0.72, d)) * (1.0 - age * 0.83);
	}
	float hot_base = (1.0 - smoothstep(0.0, 0.21, y)) * (1.0 - smoothstep(0.0, 0.15, abs(x)));
	float haze = (1.0 - smoothstep(0.09, 0.44, abs(x))) * smoothstep(0.09, 0.45, y) * (1.0 - smoothstep(0.44, 0.97, y));
	ALBEDO = vec3(1.0, 0.27, 0.028) * core * wisps * 0.59
		+ vec3(1.0, 0.82, 0.32) * sparks * 0.81
		+ vec3(1.0, 0.81, 0.49) * hot_base * 0.61
		+ vec3(0.10, 0.27, 0.58) * haze * 0.15;
	ALPHA = cue_fade;
}
