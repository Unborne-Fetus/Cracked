shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The effect is localized geometry, not a full-frame exposure change.
void fragment() {
	vec3 facing = abs(normalize(NORMAL));
	float inset = 0.58 + 0.42 * pow(clamp(dot(facing, vec3(0.31,0.23,0.69)),0.0,1.0),1.6);
	ALBEDO = mix(COLOR.rgb,vec3(1.0),0.13) * inset;
	ALPHA = COLOR.a;
}
