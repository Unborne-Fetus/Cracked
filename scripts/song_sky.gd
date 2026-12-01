extends RefCounted
## Applies song identity once, but keeps the sky tint synchronized to the live cue.

static func apply(material: ShaderMaterial, variant: float, previous_variant: float, hue: float, mix_amount: float) -> float:
	if not is_instance_valid(material):
		return previous_variant
	if not is_equal_approx(variant,previous_variant):
		material.set_shader_parameter("sky_variant",variant)
	var safe_hue := fposmod(hue,1.0) if is_finite(hue) else 0.60
	material.set_shader_parameter("song_tint",Color.from_hsv(safe_hue,0.72,0.52))
	material.set_shader_parameter("song_mix",clampf(mix_amount,0.0,1.0))
	return variant
