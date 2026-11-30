extends Node3D
## Deterministic song-only gameplay modifiers; physics progression stays on the audio clock.
const SongChart = preload("res://scripts/song_cue_chart.gd")
const AudioProfile = preload("res://scripts/song_audio_profile.gd")
const PROFILES := {
	6: {"name":"LOW GRAVITY", "hint":"Gentle lunar hops over crests; reduced traction.", "steering":"lunar"},
	7: {"name":"DANCE FLOOR", "hint":"A gentle rhythmic side-to-side pull.", "steering":"sway"},
	8: {"name":"SPOTLIGHT", "hint":"Ride through the marked spotlight.", "hazard":"spotlight"},
	9: {"name":"MAGIC TRICK", "hint":"Gate openings follow a center-left-right pattern.", "steering":"magic"},
	10: {"name":"ENCHANTMENT", "hint":"Purple warning: steering reverses briefly.", "steering":"mirror"},
	11: {"name":"HOT FOOT", "hint":"Avoid glowing heated patches.", "hazard":"heat"},
	12: {"name":"RAIN SLICK", "hint":"Release steering early; wet roads retain lateral momentum.", "steering":"rain"},
	13: {"name":"UPHILL GROOVE", "hint":"Banked slopes pull you sideways; countersteer.", "steering":"slope"},
	14: {"name":"AMPLIFIER", "hint":"Avoid the marked soundwave lane.", "hazard":"wave"},
	15: {"name":"COMET CHASE", "hint":"Watch the comet's marked crossing point.", "hazard":"comet"},
	16: {"name":"LIGHTNING", "hint":"Avoid the warned lightning strike.", "hazard":"lightning"},
	17: {"name":"ROYAL MEDLEY", "hint":"Alternate between familiar hazards and steering effects.", "steering":"medley", "hazard":"medley"},
	18: {"name":"HEARTBEAT", "hint":"Steering response pulses rhythmically.", "steering":"pulse"},
	19: {"name":"FIREBALL SHOWER", "hint":"Dodge the marked falling fireballs.", "hazard":"meteor"},
	20: {"name":"DISCO RHYTHM", "hint":"Three-step gate pattern: left, center, right.", "steering":"disco"},
	21: {"name":"MARQUEE SLALOM", "hint":"Alternate between the outside lanes; center gates provide recovery.", "steering":"marquee"},
	22: {"name":"LIFELINE", "hint":"Follow green safe-zone markers; they count as navigation targets.", "hazard":"spotlight"},
	23: {"name":"BASS PUSH", "hint":"A predictable side-to-side bass pulse pushes you across the road.", "steering":"bass"},
	24: {"name":"CALL AND RESPONSE", "hint":"Read the announced lane pattern; sharp changes follow musical cues.", "steering":"call_response"}
}
var profile: Dictionary = {}
var marker: MeshInstance3D
var projectile: MeshInstance3D
var rain: MultiMeshInstance3D
var marker_mat: StandardMaterial3D
var projectile_mat: StandardMaterial3D
var current_status := ""
var cue_bolt: MeshInstance3D
var cue_bolt_mat: StandardMaterial3D

static func for_mode(mode: int) -> Dictionary:
	var result: Dictionary = PROFILES.get(mode, {}).duplicate()
	if not result.is_empty():
		result["mode"] = mode
	return result

static func musical_pulse(p: Dictionary, time: float, beats: float, fallback_seconds: float) -> float:
	var audio_time := maxf(0.0,time-float(p.get("pre_roll",0.0)))
	return sin(TAU*AudioProfile.beat_cycles(int(p.get("mode",-1)),audio_time,beats,fallback_seconds))

static func steering_kind(p: Dictionary, time: float) -> String:
	var kind := str(p.get("steering", ""))
	if kind == "medley":
		var cycle := posmod(int(time / 14.0), 4)
		return ["", "sway", "rain", "pulse"][cycle]
	return kind

static func steering(p: Dictionary, time: float, input: float, bank: float) -> Vector2:
	var target := input * 34.0
	var response := 145.0
	match steering_kind(p,time):
		"lunar":
			response = 100.0
			target -= bank * 2.0
		"sway":
			target += musical_pulse(p,time,8.0,3.6) * 5.5
		"mirror":
			if fposmod(time, 18.0) >= 14.0:
				target = -target
		"rain":
			response = 47.0
		"slope":
			target -= bank * 15.0
		"pulse":
			response = 105.0 + 80.0 * (0.5 + 0.5*musical_pulse(p,time,5.0,1.7))
		"bass":
			target += musical_pulse(p,time,8.0,2.8)*9.0
	return Vector2(clampf(target,-39.0,39.0), response)

static func status(p: Dictionary, time: float) -> String:
	var kind := steering_kind(p,time)
	if kind == "mirror":
		var phase := fposmod(time,18.0)
		if phase >= 14.0:
			return "MIRRORED STEERING"
		if phase >= 11.0:
			return "MIRROR IN %d" % ceili(14.0-phase)
	if str(p.get("steering","")) == "medley":
		var remaining := 14.0-fposmod(time,14.0)
		if remaining <= 2.0:
			var next_kind := steering_kind(p,time+remaining+0.01)
			return "NEXT: " + ("NORMAL" if next_kind.is_empty() else next_kind.to_upper())
		return "MEDLEY: " + ("NORMAL" if kind.is_empty() else kind.to_upper())
	return str(p.get("name",""))

func _ready() -> void:
	marker = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.12
	marker.mesh = disc
	marker_mat = _material(Color(1.0,0.32,0.08,0.42), true)
	marker.material_override = marker_mat
	add_child(marker)
	projectile = MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 1.0
	orb.height = 2.0
	projectile.mesh = orb
	projectile_mat = _material(Color(1.0,0.34,0.05), false)
	projectile.material_override = projectile_mat
	add_child(projectile)
	rain = MultiMeshInstance3D.new()
	var streak := BoxMesh.new()
	streak.size = Vector3(0.12,3.4,0.12)
	streak.material = _material(Color(0.40,0.75,1.0,0.45),true)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = streak
	mm.instance_count = 64
	rain.multimesh = mm
	add_child(rain)
	cue_bolt = MeshInstance3D.new()
	var bolt_mesh := ImmediateMesh.new()
	bolt_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var points := [Vector3(0,150,0),Vector3(-10,115,2),Vector3(6,83,-1),Vector3(-8,50,3),Vector3(4,24,-2),Vector3(0,0,0)]
	for i in range(points.size()-1):
		bolt_mesh.surface_add_vertex(points[i])
		bolt_mesh.surface_add_vertex(points[i+1])
		bolt_mesh.surface_add_vertex(points[i]+Vector3(1.0,0,0))
		bolt_mesh.surface_add_vertex(points[i+1]+Vector3(1.0,0,0))
	bolt_mesh.surface_end()
	cue_bolt.mesh = bolt_mesh
	cue_bolt_mat = _material(Color(0.55,0.82,1.0),false)
	cue_bolt.material_override = cue_bolt_mat
	add_child(cue_bolt)
	reset({})

func _material(ink: Color, transparent: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = ink
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func reset(p: Dictionary) -> void:
	profile = p
	current_status = ""
	if is_instance_valid(marker):
		marker.hide()
		projectile.hide()
		rain.hide()
		cue_bolt.hide()

# Hazard events occupy reserved chunks with no navigation gates. The warning,
# hit test and visuals use the same deterministic course coordinate.
func update(course: Node3D, old_s: float, new_s: float, old_lane: float, new_lane: float, time: float, speed: float, score: bool = true) -> int:
	if profile.is_empty():
		return 0
	current_status = status(profile,time)
	_update_rain(course,new_s,time)
	_update_cue_accent(course,new_s,time)
	marker.hide()
	projectile.hide()
	var hits := 0
	var nearest: Dictionary = {}
	for i in range(int(course.call("chunk_index_at",old_s)), int(course.call("chunk_index_at",new_s + speed*4.0))+1):
		var event: Dictionary = course.call("song_hazard_event",i)
		if event.is_empty():
			continue
		var at := float(event["s"])
		var center := float(event["lane"])
		var radius := float(event["radius"])
		var kind := str(event["kind"])
		if score and old_s < at and new_s >= at:
			var x := lerpf(old_lane,new_lane,clampf((at-old_s)/maxf(0.001,new_s-old_s),0.0,1.0))
			var inside := absf(x-center) <= radius
			if (kind == "spotlight" and not inside) or (kind != "spotlight" and inside):
				hits += 1
		if at >= new_s and (nearest.is_empty() or at < float(nearest["s"])):
			nearest = event
	if not nearest.is_empty():
		_draw_event(course,nearest,new_s,speed)
	return hits

func _draw_event(course: Node3D, event: Dictionary, distance: float, speed: float) -> void:
	var at := float(event["s"])
	var left := (at-distance)/maxf(speed,1.0)
	if left > 4.0 or not bool(course.call("has_distance",at)):
		return
	var kind := str(event["kind"])
	var radius := float(event["radius"])
	var frame: Transform3D = course.call("surface_frame",at,float(event["lane"]),1)
	var ink := Color(1.0,0.30,0.08,0.52)
	if kind == "spotlight":
		ink = Color(0.25,1.0,0.50,0.55)
	elif kind == "lightning" or kind == "comet":
		ink = Color(0.35,0.75,1.0,0.55)
	elif kind == "wave":
		ink = Color(0.95,0.35,1.0,0.55)
	marker_mat.albedo_color = ink
	marker.transform = Transform3D(frame.basis.scaled(Vector3(radius,1.0,10.0)),frame.origin + frame.basis.y*0.18)
	marker.show()
	projectile_mat.albedo_color = Color(ink.r,ink.g,ink.b,1.0)
	var pos := frame.origin
	var size := Vector3(radius*0.65,radius*0.65,radius*0.65)
	match kind:
		"meteor":
			# Falling fireball arrives at its warned landing point.
			pos += frame.basis.y * (radius*0.65 + left*left*10.0)
		"lightning":
			if left > 0.65:
				current_status = "LIGHTNING AHEAD"
				return
			size = Vector3(1.7,60.0,1.7)
			pos += frame.basis.y*60.0
		"spotlight":
			current_status = "FOLLOW THE GREEN SPOTLIGHT"
			return
		"comet":
			pos += frame.basis.x * sin(left*1.2)*45.0 + frame.basis.y*(5.0+left*9.0)
		"wave":
			size = Vector3(radius,2.0,4.0)
			pos += frame.basis.y*2.0
		"heat":
			current_status = "HEATED PATCH AHEAD"
			return
	projectile.transform = Transform3D(frame.basis.scaled(size),pos)
	projectile.show()
	current_status = kind.to_upper() + " AHEAD"

func _update_rain(course: Node3D, distance: float, time: float) -> void:
	rain.visible = steering_kind(profile,time) == "rain"
	if not rain.visible:
		return
	var frame: Transform3D = course.call("sample",distance)
	for i in range(rain.multimesh.instance_count):
		var x := fposmod(float(i)*23.71,140.0)-70.0
		var z := fposmod(float(i)*41.17,160.0)-115.0
		var y := fposmod(float(i)*13.71-time*34.0,75.0)
		var pos := frame.origin + frame.basis.x*x + frame.basis.z*z + Vector3.UP*y
		rain.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))

# Musical lightning is also visible during the introductory route or a roll,
# where it deliberately carries no collision penalty. No full-screen strobe.
func _update_cue_accent(course: Node3D, distance: float, time: float) -> void:
	cue_bolt.hide()
	var cues: Array = course.get("song_cues")
	var accent := SongChart.accent_near(cues,time)
	if str(accent.get("accent","")) != "lightning":
		return
	var offset := time-float(accent["time"])
	var frame: Transform3D = course.call("sample",distance+80.0)
	var side := -1.0 if int(float(accent["time"]))%2==0 else 1.0
	cue_bolt.position = frame.origin + frame.basis.x*side*100.0
	cue_bolt_mat.albedo_color = Color(0.55,0.82,1.0).lerp(Color(0.15,0.24,0.40),smoothstep(0.0,0.65,offset))
	cue_bolt.show()
