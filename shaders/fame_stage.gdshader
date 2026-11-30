shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform float fame_brightness;
uniform vec4 base_color : source_color = vec4(1.0);
uniform bool vertex_tint = false;
uniform bool obstacle_grid = false;
varying vec3 local_position;
varying vec3 local_normal;
void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
}
float grid_line(vec2 p) {
	vec2 v = abs(fract(p+0.5)-0.5);
	vec2 aa = max(fwidth(p),vec2(0.001));
	vec2 line = 1.0-smoothstep(vec2(0.025),vec2(0.025)+aa,v);
	return max(line.x,line.y);
}
void fragment() {
	vec3 ink = base_color.rgb;
	if (vertex_tint) {
		ink *= COLOR.rgb;
	}
	if (obstacle_grid) {
		vec3 w = pow(abs(normalize(local_normal)),vec3(5.0));
		w /= max(w.x+w.y+w.z,0.001);
		vec3 p = local_position*0.75;
		float line = grid_line(p.yz)*w.x+grid_line(p.xz)*w.y+grid_line(p.xy)*w.z;
		ink *= mix(0.13,1.0,clamp(line,0.0,1.0));
	}
	// The whole stage brightens together. No beam, abrupt lighting changes,
	// hidden obstacles or position-dependent illumination.
	ALBEDO = ink * clamp(fame_brightness,0.16,1.0);
}
