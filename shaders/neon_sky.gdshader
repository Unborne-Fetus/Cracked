shader_type sky;
uniform float intensity : hint_range(0.0,1.0) = 0.0;
uniform float mountain_scale : hint_range(0.0,1.0) = 0.0;
uniform float mountain_phase = 0.0;
uniform vec4 song_tint : source_color = vec4(0.2,0.35,0.55,1.0);
uniform float song_mix : hint_range(0.0,1.0) = 0.0;
uniform float sky_variant = 0.0;
uniform float blackout : hint_range(0.0,1.0) = 0.0;
float hash31(vec3 p) {
	p=fract(p*0.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
// Distant, world-fixed celestial silhouettes. A few analytic shapes are
// cheaper than background geometry, and never intersect the road.
vec3 sky_objects(vec3 d, float variant, vec3 tint) {
	vec3 result = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float n = float(i);
		float k = variant * 1.71 + n * 6.37;
		float az = n * 1.570796 + 0.72 + 0.19 * sin(k);
		float elev = 0.34 + 0.40 * fract(sin(k + 2.2) * 437.585);
		vec3 center = normalize(vec3(cos(az)*cos(elev),sin(elev),sin(az)*cos(elev)));
		vec3 right = normalize(cross(center,vec3(0.0,1.0,0.0)));
		vec3 up = normalize(cross(right,center));
		float facing = smoothstep(0.90,0.97,dot(d,center));
		float radius = 0.035 + 0.058 * fract(sin(k + 9.0) * 631.127);
		vec2 uv = vec2(dot(d,right),dot(d,up)) / radius;
		float r = length(uv);
		float shape = mod(variant + n * 2.0,5.0);
		float mask = 0.0;
		if (shape < 1.0) {
			// Crescent moon, lit rim.
			mask = (1.0-smoothstep(0.92,1.0,r))*smoothstep(0.72,0.85,length(uv-vec2(0.42,0.12)));
		} else if (shape < 2.0) {
			// Ringed planet with tilted orbital ring.
			vec2 q = vec2(uv.x+uv.y*0.48,uv.y-uv.x*0.48);
			float ring = 1.0-smoothstep(0.035,0.095,abs(length(q*vec2(0.60,2.8))-1.0));
			mask = max((1.0-smoothstep(0.90,1.0,r))*(0.40+0.28*clamp(uv.y+0.5,0.0,1.0)),ring*0.72);
		} else if (shape < 3.0) {
			// Distant diamond signal with concentric outlines.
			float diamond = abs(uv.x)+abs(uv.y);
			mask = max(1.0-smoothstep(0.025,0.085,abs(diamond-1.0)),0.50*(1.0-smoothstep(0.025,0.09,abs(diamond-0.54))));
		} else if (shape < 4.0) {
			// Comet with tapered tail.
			float head = 1.0-smoothstep(0.23,0.37,length(uv-vec2(0.38,-0.30)));
			float tail = (1.0-smoothstep(0.025,0.20,abs(uv.y+uv.x*0.70)))*smoothstep(-1.55,0.0,uv.x)*(1.0-smoothstep(0.25,0.42,uv.x));
			mask = max(head,tail*0.5);
		} else {
			// Twin orbits, with offset moon.
			mask = max(1.0-smoothstep(0.025,0.075,abs(r-0.80)),0.75*(1.0-smoothstep(0.025,0.08,abs(length(uv*vec2(0.72,1.65))-0.93))));
			mask = max(mask,1.0-smoothstep(0.10,0.17,length(uv-vec2(0.65,0.52))));
		}
		vec3 ink = mix(vec3(0.38,0.53,0.82),tint*1.3,0.56);
		result += ink * mask * facing * 0.36;
	}
	return result;
}
void sky(){
	vec3 d=normalize(EYEDIR);
	float y=d.y;
	float a=atan(d.z,d.x);
	float power= intensity;
	vec3 horizon=mix(vec3(0.14,0.025,0.20),vec3(0.42,0.025,0.32),power);
	vec3 color=mix(horizon,vec3(0.005,0.008,0.045),smoothstep(0.0,0.65,y));
	if(y<0.0){
		color=mix(horizon*0.45,vec3(0.003,0.004,0.021),smoothstep(0.0,0.65,-y));
	}
	// Large striped synthwave sunset, yellow at its crown, magenta at base.
	vec3 sun_dir=normalize(vec3(1.0,0.19,0.0));
	float radius=0.15+power*0.075;
	float cosdist=dot(d,sun_dir);
	float disc= smoothstep(cos(radius+0.002),cos(radius-0.002),cosdist);
	float h=clamp((y-sun_dir.y+radius)/(2.0*radius),0.0,1.0);
	float stripe=mix(smoothstep(0.30,0.46,fract(h*10.0)),1.0,smoothstep(0.55,0.80,h));
	vec3 sun=mix(vec3(0.98,0.055,0.40),vec3(1.0,0.86,0.14),h);
	color+=vec3(0.25,0.045,0.14)*pow(max(0.0,cosdist),25.0)*(0.4+power);
	color=mix(color,sun,disc*stripe);
	// Infinite retro perspective grid below the horizon, no geometry cost.
	if(y< -0.026){
		vec2 p=d.xz/max(0.028,-y)*2.2;
		vec2 q=abs(fract(p)-0.5);
		float line=1.0-smoothstep(0.018,0.048,min(q.x,q.y));
		float fade=smoothstep(0.028,0.17,-y)*(1.0-smoothstep(0.80,1.0,-y));
		color+=vec3(0.22,0.035,0.47)*line*fade*(0.45+power*0.95);
	}
	vec3 grid=d*190.0;
	vec3 cell=floor(grid);
	float star=(1.0-smoothstep(0.06,0.24,length(fract(grid)-0.5)))*step(0.983,hash31(cell))*smoothstep(0.05,0.22,y);
	color+=star*vec3(0.7,0.80,1.0)*(0.45+power*0.7)*(1.0-disc);
	// A sparse second star layer varies brightness and star size.
	vec3 far_grid = d*105.0;
	float seed = hash31(floor(far_grid)+vec3(9.0,2.0,5.0));
	float bright = (1.0-smoothstep(0.025,0.16,length(fract(far_grid)-0.5)))*step(0.994,seed)*smoothstep(0.13,0.35,y);
	color += bright*vec3(0.78,0.64,1.0)*0.55*(1.0-disc);
	color += sky_objects(d,sky_variant,song_tint.rgb)*(1.0-disc);
	// Smooth chromatic transitions, not full-screen flashes.
	color=mix(color,color*0.65+song_tint.rgb*0.35,song_mix);
	COLOR=mix(color,vec3(0.001,0.001,0.002),blackout);
}
