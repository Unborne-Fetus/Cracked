shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
varying vec3 local_normal;
varying vec3 local_pos;
void vertex() {
	local_normal = NORMAL;
	local_pos = VERTEX;
}
void fragment() {
	// Faint stage haze, no opaque cone or flashing screen.
	float rim = pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.0);
	float fade = smoothstep(-0.5,-0.30,local_pos.y) * (1.0-smoothstep(0.40,0.5,local_pos.y));
	ALBEDO = vec3(1.0,0.88,0.65);
	ALPHA = (0.006+0.018*rim)*fade;
}
