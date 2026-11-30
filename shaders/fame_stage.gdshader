shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform vec3 fame_light_a;
global uniform vec3 fame_light_b;
global uniform vec3 fame_light_c;
global uniform float fame_light_radius;
uniform vec4 base_color : source_color = vec4(1.0);
uniform bool vertex_tint = false;
uniform bool obstacle_grid = false;
varying vec3 world_position;
varying vec3 local_position;
varying vec3 local_normal;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_position = VERTEX;
	local_normal = NORMAL;
}
float segment_distance(vec3 p, vec3 a, vec3 b) {
	vec3 ab = b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/max(dot(ab,ab),0.001),0.0,1.0));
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
		ink *= mix(0.16,1.0,clamp(line,0.0,1.0));
	}
	// Broad, feathered beam footprint follows road curvature rather than
	// revealing a straight strip of empty space when the track bends.
	float d = min(segment_distance(world_position,fame_light_a,fame_light_b),
		segment_distance(world_position,fame_light_b,fame_light_c));
	float lit = 1.0-smoothstep(fame_light_radius*0.70,fame_light_radius,d);
	vec3 warm = mix(ink,vec3(max(max(ink.r,ink.g),ink.b))*vec3(1.0,0.92,0.72),0.54);
	ALBEDO = warm * mix(0.003,1.0,lit);
}
