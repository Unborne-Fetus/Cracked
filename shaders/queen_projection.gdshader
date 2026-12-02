shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D atlas : source_color, filter_linear;
uniform float frame_index = 0.0;
uniform float reveal = 0.0;
void fragment(){
	vec2 tile=vec2(mod(frame_index,4.0),floor(frame_index/4.0));
	vec2 uv=(UV+tile)/4.0;
	ALBEDO=texture(atlas,uv).rgb;
	ALPHA=smoothstep(0.0,0.12,reveal);
}
