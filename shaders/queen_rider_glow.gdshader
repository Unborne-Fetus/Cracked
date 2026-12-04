shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform float weight : hint_range(0.0, 1.0) = 0.0;
void vertex() {
	VERTEX += NORMAL * 0.042;
}
void fragment() {
	float edge = pow(1.0 - max(dot(normalize(NORMAL),normalize(VIEW)),0.0), 2.0);
	ALBEDO = vec3(1.0);
	ALPHA = weight * (0.36 + 0.55 * edge);
}
