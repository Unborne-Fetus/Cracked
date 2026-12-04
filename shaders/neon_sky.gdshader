shader_type sky;
uniform float intensity : hint_range(0.0,1.0) = 0.0;
uniform float mountain_scale : hint_range(0.0,1.0) = 0.0;
uniform float mountain_phase = 0.0;
uniform vec4 song_tint : source_color = vec4(0.2,0.35,0.55,1.0);
uniform float song_mix : hint_range(0.0,1.0) = 0.0;
uniform float sky_variant = 0.0;
uniform vec2 vegas_lighting = vec2(0.0);
uniform vec3 vegas_day_night = vec3(0.0);
uniform vec2 vegas_finale = vec2(0.0);
uniform float vegas_bloom : hint_range(0.0,1.0) = 0.0;
uniform float queen_blast_age = -1.0;
uniform vec3 queen_blast_heading = vec3(0.0, 0.0, -1.0);
uniform vec3 queen_heading = vec3(0.0);
uniform bool queen_video_enabled = false;
uniform sampler2D queen_atlas : source_color, filter_linear, repeat_disable;
uniform float queen_cell = 0.0;
uniform float queen_reveal = 0.0;
uniform float hero_shape = 0.0;
uniform float hero_radius = 0.15;
uniform float hero_elevation = 0.19;
uniform float hero_stripes = 10.0;
uniform vec4 hero_low : source_color = vec4(0.98,0.055,0.40,1.0);
uniform vec4 hero_high : source_color = vec4(1.0,0.86,0.14,1.0);
uniform float stage_effect = 0.0;
uniform float stage_act = 0.0;
uniform float stage_peak = 0.0;
uniform float director_light = 0.0;
uniform float director_spread = 1.0;
uniform float song_clock = 0.0;
uniform float world_progress = 0.0;
uniform float audio_energy = 0.0;
uniform float audio_treble = 0.0;
uniform float audio_pitch = 0.5;
uniform float audio_lightning = 0.0;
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
// The atmosphere changes with the authored world, not just the hue.
// Animation is sampled from the song clock so pause/seek remain deterministic.
vec3 world_atmosphere(vec3 d, float az, float y, float variant, float clock, float progress, vec3 tint) {
	float high = smoothstep(0.04,0.35,y);
	float ground = 1.0-smoothstep(0.02,0.40,abs(y));
	float wave = sin(az*4.0+clock*0.24);
	float chapter = smoothstep(0.15,0.85,progress);
	vec3 result = vec3(0.0);
	if (variant == 1.0 || variant == 10.0) {
		float orbit = abs(y-0.36-0.13*sin(az*3.0+clock*0.08));
		result = tint*(1.0-smoothstep(0.008,0.045,orbit))*0.25;
	} else if (variant == 4.0 || variant == 5.0) {
		float ribbon = abs(y-0.35-0.14*sin(az*5.0+clock*0.22)-0.06*sin(az*11.0));
		result = mix(tint,vec3(0.24,0.08,0.42),0.5)*(1.0-smoothstep(0.012,0.075,ribbon))*(0.5+chapter*0.25);
	} else if (variant == 7.0) {
		float cloud = sin(az*7.0+clock*0.045)+sin(az*13.0-y*9.0)+0.6*cos(y*23.0+az*4.0);
		result = mix(vec3(0.018,0.025,0.065),vec3(0.12,0.17,0.30),smoothstep(-0.2,1.3,cloud))*high*(0.65+audio_energy*0.3);
		float rain = abs(fract(az*31.0+y*4.0+clock*0.035)-0.5);
		result += vec3(0.10,0.20,0.35)*(1.0-smoothstep(0.025,0.065,rain))*ground*0.19;
	} else if (variant == 6.0 || variant == 14.0) {
		float ember = smoothstep(0.90,0.99,sin(az*17.0+y*21.0+clock*0.45)*sin(y*18.0-clock*0.33));
		result = vec3(0.52,0.13,0.025)*ground*(0.32+audio_energy*0.28)+vec3(0.75,0.23,0.05)*ember*0.17;
	} else if (variant == 11.0) {
		float wire = abs(y-0.22-0.07*sin(az*19.0));
		result = vec3(0.12,0.26,0.55)*(1.0-smoothstep(0.009,0.035,wire))*(0.45+audio_energy*0.5);
	} else if (variant == 2.0 || variant == 15.0 || variant == 21.0 || variant == 22.0) {
		float beam = pow(max(0.0,cos(az*(variant==22.0?6.0:9.0)+y*5.0+clock*0.17)),18.0);
		result = tint*beam*high*(0.23+audio_energy*0.26);
	} else if (variant == 3.0 || variant == 9.0 || variant == 12.0 || variant == 18.0) {
		float beam = pow(max(0.0,cos(az*5.0-y*4.0+clock*0.13)),12.0);
		result = mix(tint,vec3(0.55,0.31,0.11),0.35)*beam*high*(0.14+chapter*0.38);
	} else if (variant == 8.0 || variant == 13.0 || variant == 16.0 || variant == 17.0 || variant == 19.0 || variant == 20.0) {
		float tower = smoothstep(0.12,0.20,fract(az*(8.0+mod(variant,5.0))))*(1.0-smoothstep(0.75,0.87,fract(az*(8.0+mod(variant,5.0)))));
		float height = 0.07+0.13*(0.5+0.5*sin(floor(az*11.0)*variant));
		result = tint*tower*(1.0-smoothstep(height,height+0.05,y))*ground*(0.25+0.12*wave);
	}
	return result;
}
// Distinct animated sky signatures for every song; continuous low-luminance
// patterns use the recording clock, never rapid full-screen flashes.
vec3 stage_signature(float az,float y,float id,float clock,vec3 tint) {
	if(id<0.5) { return vec3(0.0); }
	float t=clock*0.12;
	float band=0.0;
	float mask=smoothstep(0.02,0.18,y);
	if(id==1.0) { band=1.0-smoothstep(0.012,0.045,abs(y-0.42-0.18*sin(az*2.0+t))); }
	else if(id==2.0) { band=pow(max(0.0,cos(az*7.0+y*3.0+t)),18.0); }
	else if(id==3.0) { band=pow(max(0.0,cos(az*4.0-y*8.0+t)),24.0); }
	else if(id==4.0) { band=1.0-smoothstep(0.025,0.08,abs(abs(fract(az*3.0+t*0.3)-0.5)+abs(fract(y*4.0)-0.5)-0.37)); }
	else if(id==5.0) { band=1.0-smoothstep(0.03,0.09,abs(sin(az*5.0+y*12.0+t))); }
	else if(id==6.0) { band=pow(max(0.0,sin(az*11.0+y*13.0-t)),6.0)*(1.0-smoothstep(0.2,0.7,y)); }
	else if(id==7.0) { band=0.35+0.35*sin(az*8.0+y*9.0+t)+0.25*cos(az*15.0-y*7.0); }
	else if(id==8.0) { band=pow(max(0.0,cos(az*5.0+t*0.5)),8.0)*smoothstep(0.1,0.6,y); }
	else if(id==9.0) { band=pow(max(0.0,cos(az*13.0-y*4.0+t)),14.0)*smoothstep(0.0,0.4,y); }
	else if(id==10.0) { band=1.0-smoothstep(0.006,0.04,abs(y-0.38-0.15*cos(az*2.0+t))); }
	else if(id==11.0) { band=1.0-smoothstep(0.025,0.07,abs(y-0.31-0.06*sin(az*24.0+t*0.5))); }
	else if(id==12.0) { band=1.0-smoothstep(0.012,0.055,abs(y-0.26-0.17*abs(sin(az*5.0)))); }
	else if(id==13.0) { band=pow(max(0.0,cos(az*10.0+y*14.0-t*2.0)),12.0)*(1.0-smoothstep(0.15,0.65,y)); }
	else if(id==14.0) { band=smoothstep(0.60,0.90,sin(az*20.0))*smoothstep(0.12,0.3,y)*(1.0-smoothstep(0.35,0.62,y)); }
	else if(id==15.0) { band=pow(max(0.0,cos(az*9.0+t)),12.0)*pow(max(0.0,cos(y*17.0)),8.0); }
	else if(id==16.0) { band=pow(max(0.0,cos(az*16.0)),18.0)*(1.0-smoothstep(0.12,0.45,y)); }
	else if(id==17.0) { band=1.0-smoothstep(0.015,0.05,abs(y-0.24-0.11*sin(az*6.0)*pow(abs(sin(az*3.0)),6.0))); }
	else if(id==18.0) { band=1.0-smoothstep(0.025,0.065,abs(fract(y*6.0+0.08*sin(az*7.0+t))-0.5)); }
	else if(id==19.0) { band=pow(max(0.0,cos(az*3.0+t)),12.0)*(1.0-smoothstep(0.25,0.7,y)); }
	else if(id==20.0) { band=1.0-smoothstep(0.018,0.07,abs(y-0.19-0.045*sin(az*2.0))); }
	else if(id==21.0) { band=pow(max(0.0,cos(az*8.0+y*8.0+t)),9.0)*pow(max(0.0,sin(az*3.0-t)),2.0); }
	else if(id==22.0) { band=pow(max(0.0,cos(az*4.0+t*0.5)),16.0)*smoothstep(0.12,0.5,y); }
	return tint*clamp(band,0.0,1.0)*mask*(0.09+stage_act*0.13+stage_peak*0.07);
}
// Localized, stylized explosion on the horizon. Draw on the sky pass
// only; gameplay and radiance used by surface lighting are untouched.
vec3 queen_horizon_blast(vec3 color, vec3 d, float t) {
	vec3 heading = queen_blast_heading;
	float forward = dot(d, heading);
	if (forward <= 0.59) {
		return color;
	}
	vec3 right = normalize(cross(heading, vec3(0.0, 1.0, 0.0)));
	// Broader angular footprint, not a brighter fullscreen flash.
	vec2 q = (vec2(dot(d, right), d.y)/forward - vec2(0.0, 0.085))/vec2(1.86, 1.58);
	float dist = length(q);
	float attack = smoothstep(0.0, 0.12, t);
	float heat = attack * (1.0 - smoothstep(0.16, 1.62, t));
	float plume = smoothstep(0.1, 0.84, t) * (1.0 - smoothstep(2.65, 5.15, t));
	float push = 1.0 - exp(-t * 1.22);
	float cap_radius = mix(0.025, 0.241, push);
	vec2 c = vec2(q.x, q.y - 0.17 * push);
	vec2 o = c / vec2(cap_radius, cap_radius*0.72);
	float theta = atan(o.y, o.x);
	float boundary = 0.89 + 0.106*sin(theta*7.0 + t*0.9) + 0.062*cos(theta*13.0 - t*0.6);
	float cloud = 1.0 - smoothstep(boundary*0.79, boundary*1.06, length(o));
	float stem = (1.0 - smoothstep(0.029,0.089,abs(q.x))) * smoothstep(-0.065,0.005,q.y) * (1.0 - smoothstep(0.13,0.23,q.y));
	vec3 dark = vec3(0.18, 0.035, 0.22);
	vec3 ember = vec3(1.0, 0.21, 0.045);
	vec3 gold = vec3(1.0, 0.74, 0.32);
	float rim = clamp(1.10-length(o), 0.0, 1.0);
	float cells = 0.62 + 0.38*sin(o.x*15.0 + sin(o.y*10.0+0.5)*2.0)*cos(o.y*13.0-t);
	vec3 fire = mix(ember,gold,pow(max(0.0,cells*rim),1.6));
	float cloud_light = (0.22 + 0.78 * heat)*(0.72+0.28*cells);
	color = mix(color,mix(dark,fire,cloud_light),plume*0.92*max(cloud,stem*0.88));
	float core = exp(-dist*dist/(0.0028+0.022*push));
	float bloom = exp(-dist*dist*13.0) * (1.0-smoothstep(0.31,0.63,dist));
	color += heat * (gold*core*0.94 + ember*bloom*0.38);
	float ring_r = mix(0.055, 0.53, 1.0-exp(-t*0.88));
	float shock = (1.0-smoothstep(0.006,0.021,abs(dist-ring_r))) * attack * (1.0-smoothstep(0.42,2.05,t));
	float outer = (1.0-smoothstep(0.010,0.026,abs(dist-ring_r*1.25))) * attack * (1.0-smoothstep(0.33,1.26,t));
	color += mix(vec3(0.97,0.33,0.53),gold,heat) * (shock * 0.58 + outer * 0.22);
	return color;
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
	// The campaign uses a different large, world-fixed silhouette for
	// every track. Endless retains its original striped sunset.
	vec3 heading=length(queen_heading)>0.5?queen_heading:vec3(1.0,0.0,0.0);
	vec3 sun_dir=normalize(heading+vec3(0.0,hero_elevation,0.0));
	float radius=hero_radius+power*0.075+audio_energy*0.035;
	float cosdist=dot(d,sun_dir);
	float disc=smoothstep(cos(radius+0.002),cos(radius-0.002),cosdist);
	float h=clamp((y-sun_dir.y+radius)/(2.0*radius),0.0,1.0);
	float stripe=mix(smoothstep(0.30,0.46,fract(h*hero_stripes)),1.0,smoothstep(0.55,0.80,h));
	vec3 sun=mix(hero_low.rgb,hero_high.rgb,h);
	float mask=disc*stripe;
	if(hero_shape>0.5 && cosdist>0.80){
		vec3 side=normalize(cross(sun_dir,vec3(0.0,1.0,0.0)));
		vec3 up=normalize(cross(side,sun_dir));
		vec2 q=vec2(dot(d,side),dot(d,up))/sin(radius);
		float r=length(q);
		float aa=0.025;
		if(hero_shape<1.5){
			float ring=1.0-smoothstep(0.04,0.09,abs(length(vec2(q.x+0.35*q.y,q.y-0.35*q.x)*vec2(0.58,2.6))-1.0));
			mask=max(disc*stripe*0.75,ring*0.85);
		}else if(hero_shape<2.5){
			vec2 tile=abs(fract(q*hero_stripes*0.5)-0.5);
			mask=disc*(0.48+0.52*smoothstep(0.05,0.18,min(tile.x,tile.y)));
		}else if(hero_shape<3.5){
			float star_radius=0.62+0.31*cos(atan(q.y,q.x)*5.0-1.57);
			mask=(1.0-smoothstep(star_radius-aa,star_radius+aa,r))*stripe;
		}else if(hero_shape<4.5){
			float diamond=abs(q.x)+abs(q.y);
			mask=max(1.0-smoothstep(0.04,0.10,abs(diamond-1.0)),0.65*(1.0-smoothstep(0.52,0.58,diamond)));
		}else if(hero_shape<5.5){
			float flame=length(vec2(q.x*(1.0+max(0.0,q.y)),q.y*0.70));
			mask=(1.0-smoothstep(0.76,0.82,flame))*stripe;
		}else if(hero_shape<6.5){
			float cloud=min(length((q-vec2(-0.55,-0.13))*vec2(1.2,1.7)),min(length(q-vec2(0.0,0.26)),length((q-vec2(0.55,-0.10))*vec2(1.2,1.7))));
			mask=(1.0-smoothstep(0.62,0.67,cloud))*0.78;
		}else if(hero_shape<7.5){
			float head=1.0-smoothstep(0.36,0.41,length(q-vec2(0.38,0.30)));
			float tail=(1.0-smoothstep(0.05,0.22,abs(q.y-q.x*0.72)))*smoothstep(-1.15,0.25,q.x)*(1.0-smoothstep(0.18,0.38,q.x));
			mask=max(head,tail);
		}else if(hero_shape<8.5){
			float bolt=abs(q.x-(q.y>0.0?0.22:-0.18)+q.y*0.43);
			mask=(1.0-smoothstep(0.15,0.19,bolt))*(1.0-smoothstep(0.87,0.94,abs(q.y)));
		}else if(hero_shape<9.5){
			float crown_top=0.25+0.55*abs(sin(q.x*5.0+1.57));
			mask=(1.0-smoothstep(0.88,0.93,abs(q.x)))*smoothstep(-0.53,-0.48,q.y)*(1.0-smoothstep(crown_top-aa,crown_top+aa,q.y))*stripe;
		}else if(hero_shape<10.5){
			mask=(1.0-smoothstep(0.78,0.83,r))*smoothstep(0.47,0.52,r);
		}else if(hero_shape<11.5){
			float bar=floor((q.x+1.0)*5.0);
			float bar_height=0.23+0.62*abs(sin(bar*1.27));
			mask=(1.0-smoothstep(0.95,1.0,abs(q.x)))*(1.0-smoothstep(bar_height-aa,bar_height+aa,abs(q.y)))*smoothstep(0.10,0.25,abs(fract((q.x+1.0)*5.0)-0.5));
		}else{
			float tri=max(-q.y,abs(q.x)*1.65+q.y*0.62);
			mask=1.0-smoothstep(0.04,0.09,abs(tri-0.66));
		}
	}
	color+=hero_low.rgb*0.23*pow(max(0.0,cosdist),25.0)*(0.4+power);
	color=mix(color,sun,clamp(mask,0.0,1.0));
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
	color+=star*vec3(0.7,0.80,1.0)*(0.45+power*0.7)*(1.0-clamp(mask,0.0,1.0));
	// A sparse second star layer varies brightness and star size.
	vec3 far_grid = d*105.0;
	float seed = hash31(floor(far_grid)+vec3(9.0,2.0,5.0));
	float bright = (1.0-smoothstep(0.025,0.16,length(fract(far_grid)-0.5)))*step(0.994,seed)*smoothstep(0.13,0.35,y);
	color += bright*vec3(0.78,0.64,1.0)*0.55*(1.0-clamp(mask,0.0,1.0));
	color += sky_objects(d,sky_variant,song_tint.rgb)*(1.0-clamp(mask,0.0,1.0));
	color += world_atmosphere(d,a,y,sky_variant,song_clock,world_progress,song_tint.rgb);
	color += stage_signature(a,y,stage_effect,song_clock,song_tint.rgb) * (0.6+director_light*0.65);
	if (stage_effect > 0.5) {
		float canopy = smoothstep(0.05,0.4,y)*(1.0-smoothstep(0.6,0.95,y));
		color += song_tint.rgb*canopy*director_light*max(0.0,director_spread-0.8)*0.08;
	}
	// Smooth chromatic transitions, not full-screen flashes.
	color=mix(color,color*0.65+song_tint.rgb*0.35,song_mix);
	// Local cloud/bolt illumination, not a full-screen white strobe.
	color += song_tint.rgb * audio_energy * (0.06+audio_treble*0.12) * smoothstep(0.0,0.45,y);
	if (sky_variant == 4.0 || sky_variant == 5.0) {
		float arc = abs(y-(0.28+0.28*audio_pitch+0.08*sin(a*3.0)));
		color += hero_high.rgb * (1.0-smoothstep(0.005,0.045,arc))*0.20*audio_energy;
	}
	if (audio_lightning > 0.0) {
		float bolt = abs(a-0.30-0.08*sin(y*29.0)-0.035*sin(y*71.0));
		float silhouette = (1.0-smoothstep(0.008,0.026,bolt))*smoothstep(0.12,0.22,y)*(1.0-smoothstep(0.63,0.80,y));
		float glow = exp(-bolt*bolt*6.0)*smoothstep(0.0,0.4,y);
		color += vec3(0.40,0.52,0.78)*audio_lightning*(0.16*glow+0.55*silhouette);
	}
	if(!AT_CUBEMAP_PASS && queen_video_enabled && cosdist>0.94){
		vec3 screen_right=normalize(cross(sun_dir,vec3(0.0,1.0,0.0)));
		vec3 screen_up=cross(screen_right,sun_dir);
		vec2 q=vec2(dot(d,screen_right),-dot(d,screen_up))/cosdist;
		vec2 uv=q/vec2(0.30,0.16875)+0.5;
		if(all(greaterThanEqual(uv,vec2(0.0))) && all(lessThanEqual(uv,vec2(1.0)))){
			vec2 cell=vec2(mod(queen_cell,4.0),floor(queen_cell/4.0));
			vec2 inset=vec2(0.5/512.0,0.5/288.0);
			vec4 frame=texture(queen_atlas,(cell+mix(inset,1.0-inset,uv))*0.25);
			float edge=min(min(uv.x,1.0-uv.x),min(uv.y,1.0-uv.y));
			color=mix(color,frame.rgb,frame.a*queen_reveal*smoothstep(0.0,0.035,edge));
		}
	}
	if(!AT_CUBEMAP_PASS && queen_blast_age >= 0.0){
		color = queen_horizon_blast(color,d,queen_blast_age);
	}
	if(!AT_CUBEMAP_PASS && vegas_lighting.x > 0.0){
		float pulse = vegas_lighting.x;
		float rainbow = clamp(vegas_lighting.y/max(0.001,pulse),0.0,1.0);
		float hue_phase = a*2.65 + y*7.2 + song_clock*.38;
		vec3 prism = 0.55+0.45*cos(hue_phase+vec3(0.0,2.0944,4.1888));
		vec3 vegas_ink = mix(vec3(1.0,.49,.15),prism,rainbow);
		float canopy = (0.28+0.72*smoothstep(-0.065,0.19,y))*(1.0-smoothstep(.38,.88,y));
		color += vegas_ink*pulse*(.05+canopy*.44);
	}
	if(!AT_CUBEMAP_PASS && vegas_day_night.x>0.0){
		float weight = vegas_day_night.x;
		float night = vegas_day_night.y;
		float sweep = vegas_day_night.z + a*4.4+y*5.7;
		vec3 sun_strip = mix(vec3(1.0,.42,.13),vec3(1.0,.81,.39),.5+.5*cos(sweep));
		vec3 night_strip = mix(vec3(.25,.025,.66),vec3(.05,.64,.93),.5+.5*sin(sweep));
		vec3 daynight = mix(sun_strip,night_strip,night);
		float horizon_band = .4+.6*(1.0-smoothstep(.24,.86,abs(y-.12)));
		color = mix(color,color*.32+daynight*(.27+.44*horizon_band),weight*.79);
	}
	if (!AT_CUBEMAP_PASS && (vegas_finale.x > 0.0 || vegas_finale.y > 0.0)) {
		float shine = vegas_finale.x;
		float stripe = .49+.51*cos(a*11.0+y*6.0);
		vec3 gold_finish = mix(vec3(1.0,.22,.36),vec3(1.0,.72,.24),stripe);
		vec3 streaked_canopy = gold_finish*(.20+.48*(1.0-smoothstep(.18,.67,abs(y-.15))));
		color = color + shine*streaked_canopy;
		float glare = (.92+.075*smoothstep(-.12,.22,y))*vegas_bloom;
		vec3 hot_white = mix(vec3(1.0,.935,.81),vec3(1.0,.992,.972),smoothstep(-.16,.32,y));
		color = mix(color,hot_white,glare);
		color = mix(color,vec3(.007,.004,.012),vegas_finale.y*.88);
	}
	COLOR=mix(color,vec3(0.001,0.001,0.002),blackout);
}
