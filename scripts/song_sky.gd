extends RefCounted
## Applies song identity once, but keeps the sky tint synchronized to the live cue.

# [silhouette, radius, elevation, stripe count, primary hue, secondary hue]
# Variant zero remains the original Endless sunset.
const HORIZONS := {
	1: [1,0.18,0.24,6.0,0.56,0.11], # orbital planet
	2: [2,0.19,0.21,12.0,0.84,0.12], # disco ball
	3: [3,0.20,0.24,7.0,0.12,0.85], # stage star
	4: [4,0.18,0.23,5.0,0.76,0.50], # magic diamond
	5: [1,0.22,0.18,8.0,0.78,0.35], # mystical orbit
	6: [5,0.20,0.20,5.0,0.03,0.13], # flame crest
	7: [6,0.23,0.26,9.0,0.61,0.75], # storm cloud
	8: [0,0.23,0.15,7.0,0.12,0.05], # brass sunrise
	9: [3,0.22,0.22,5.0,0.91,0.13], # concert star
	10: [7,0.20,0.27,6.0,0.53,0.72], # rocket comet
	11: [8,0.21,0.23,4.0,0.59,0.15], # electric bolt
	12: [9,0.23,0.22,6.0,0.12,0.91], # royal crown
	13: [2,0.17,0.19,9.0,0.01,0.10], # tachometer
	14: [5,0.24,0.16,7.0,0.08,0.01], # fireball
	15: [2,0.22,0.25,16.0,0.14,0.79], # mirror ball
	16: [4,0.22,0.21,10.0,0.12,0.98], # marquee
	17: [10,0.19,0.22,4.0,0.34,0.49], # rescue ring
	18: [11,0.24,0.19,8.0,0.82,0.54], # soundwave
	19: [12,0.20,0.22,5.0,0.04,0.13], # warning triangle
	20: [2,0.25,0.16,8.0,0.04,0.55], # jukebox dial
	21: [3,0.24,0.26,11.0,0.96,0.10], # funk stage
	22: [4,0.26,0.28,12.0,0.16,0.64] # disco prism
}

static func horizon(variant: int) -> Array:
	return HORIZONS.get(variant,[0,0.15,0.19,10.0,0.95,0.14])

static func apply(material: ShaderMaterial, variant: float, previous_variant: float, hue: float, mix_amount: float) -> float:
	if not is_instance_valid(material):
		return previous_variant
	if not is_equal_approx(variant,previous_variant):
		material.set_shader_parameter("sky_variant",variant)
		var profile := horizon(roundi(variant))
		material.set_shader_parameter("hero_shape",float(profile[0]))
		material.set_shader_parameter("hero_radius",float(profile[1]))
		material.set_shader_parameter("hero_elevation",float(profile[2]))
		material.set_shader_parameter("hero_stripes",float(profile[3]))
		material.set_shader_parameter("hero_low",Color.from_hsv(float(profile[4]),0.90,0.98) if variant>0.0 else Color(0.98,0.055,0.40))
		material.set_shader_parameter("hero_high",Color.from_hsv(float(profile[5]),0.85,1.0) if variant>0.0 else Color(1.0,0.86,0.14))
	var safe_hue := fposmod(hue,1.0) if is_finite(hue) else 0.60
	material.set_shader_parameter("song_tint",Color.from_hsv(safe_hue,0.72,0.52))
	material.set_shader_parameter("song_mix",clampf(mix_amount,0.0,1.0))
	return variant
