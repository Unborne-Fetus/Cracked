shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform float song_clock = 0.0;
uniform float phrase_energy = 0.4;
uniform float phrase_accent = 0.0;
varying vec4 face_color;
void vertex() {
	face_color = COLOR;
}
void fragment() {
	// A slow, localized luminous sweep, not a strobe. UV is authored
	// independently for each scenic facet; no simulation clock.
	float sweep = 0.5 + 0.5*sin(UV.x*6.283185 + UV.y*2.0 - song_clock*0.85);
	float glow = 0.19 + 0.25*phrase_energy + 0.18*sweep + 0.17*phrase_accent;
	ALBEDO = face_color.rgb * (0.58 + 0.22*sweep);
	EMISSION = face_color.rgb * glow;
}
