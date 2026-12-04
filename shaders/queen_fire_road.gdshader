shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float track_time = 0.0;
uniform float cue_fade = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float round_pool = pow(max(0.0, 0.5 + 0.5 * cos(UV.y * 6.28318)), 1.28);
	float swell = 0.91 + 0.09 * sin(track_time * 9.0);
	ALBEDO = tint.rgb * (0.53 + 0.47 * round_pool) * swell;
	ALPHA = tint.a * cue_fade;
}
