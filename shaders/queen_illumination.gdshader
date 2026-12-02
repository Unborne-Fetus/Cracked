shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene_color : hint_screen_texture, filter_nearest;
uniform vec4 light_levels = vec4(1.0);
uniform float ambient_level = 1.0;

void fragment() {
	// Invisible off-camera spotlights. Broad overlapping light pools
	// affect the rendered world rather than drawing lamp geometry.
	float x = SCREEN_UV.x;
	vec4 centers = vec4(0.14, 0.38, 0.62, 0.86);
	vec4 delta = (vec4(x) - centers) / 0.27;
	vec4 weights = exp(-delta * delta);
	float illumination = dot(weights, clamp(light_levels, vec4(0.0), vec4(1.0))) / max(dot(weights, vec4(1.0)), 0.0001);
	vec3 scene = texture(scene_color, SCREEN_UV).rgb;
	COLOR = vec4(scene * illumination * ambient_level, 1.0);
}
