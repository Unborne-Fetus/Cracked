extends Node
## Original procedural soundtrack, controller feedback and speed streaks.

var music_enabled := true
var song_mode := false
var adaptive_music := true
var trails_enabled := true
var vibration_enabled := true
var speed := 0.0
var paused := false
var audio: AudioStreamPlayer
var intensity_audio: AudioStreamPlayer
var browser_music_configured := false
var previous_music_enabled := true
var previous_adaptive_music := true
var browser_speed_clock := 0.0
const MUSIC_PATH := "res://audio/generated/soundtrack.ogg"
var trail: MeshInstance3D
var trail_mesh := ImmediateMesh.new()
var trail_material := StandardMaterial3D.new()
var trail_points: Array[Dictionary] = []
var trail_clock := 0.0
const TRAIL_LIFETIME := 0.65
const TRAIL_LIMIT := 72
const BURST_COUNT := 48
const BURST_TIME := 0.85
var burst: MultiMeshInstance3D
var burst_mat: StandardMaterial3D
var burst_ring: MeshInstance3D
var burst_ring_mat: StandardMaterial3D
var burst_age := 0.0
var burst_origin := Vector3.ZERO
var burst_velocity: Array[Vector3] = []
var burst_spin: Array[Vector3] = []

# Shared by drawing and headless regression checks.
static func streak_intensity(v: float) -> float:
	return smoothstep(15.0, 110.0, v)

static func soundtrack_gain(enabled: bool, adaptive: bool, v: float) -> float:
	if not enabled:
		return 0.0
	return lerpf(0.34, 0.62, smoothstep(20.0, 180.0, v)) if adaptive else 0.42

func make_trails() -> void:
	trail = MeshInstance3D.new()
	trail.name = "RiderSpeedTrail"
	trail.mesh = trail_mesh
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail_material.vertex_color_use_as_albedo = true
	trail_material.albedo_color = Color.WHITE
	add_child(trail)
	trail.visible = trails_enabled

func clear_trail() -> void:
	trail_points.clear()
	trail_mesh.clear_surfaces()
	trail_clock = 0.0

func set_trails_enabled(value: bool) -> void:
	trails_enabled = value
	clear_trail()
	if is_instance_valid(trail):
		trail.visible = value

# Store absolute positions; render relative to the current floating origin.
func sample_trail(pose: Transform3D, shift: Vector3, v: float, delta: float, white_flash: bool = false) -> void:
	if not trails_enabled or not is_instance_valid(trail):
		return
	trail_clock += maxf(0.0, delta)
	var amount := maxf(0.88, streak_intensity(v)) if white_flash else streak_intensity(v)
	var point := pose.origin + shift
	if not trail_points.is_empty():
		var last: Vector3 = trail_points[-1]["p"]
		if last.distance_to(point) > maxf(30.0, v * maxf(delta, 0.016) * 3.0 + 5.0):
			clear_trail()
	while not trail_points.is_empty() and (trail_clock - float(trail_points[0]["t"]) > TRAIL_LIFETIME or trail_points.size() >= TRAIL_LIMIT):
		trail_points.pop_front()
	if amount > 0.002:
		if trail_points.is_empty() or (trail_points[-1]["p"] as Vector3).distance_to(point) > 0.10:
			trail_points.append({"p": point, "t": trail_clock, "x": pose.basis.x.normalized(), "y": pose.basis.y.normalized(), "a": amount, "white": white_flash})
	trail_mesh.clear_surfaces()
	if trail_points.size() < 2:
		return
	trail.position = pose.origin
	# Two intersecting, tapered ribbons stay visible from any camera angle.
	# Alpha and width decay towards the tail; ordinary world depth occludes it.
	for axis_key in ["x", "y"]:
		trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, trail_material)
		for sample in trail_points:
			var age := clampf((trail_clock - float(sample["t"])) / TRAIL_LIFETIME, 0.0, 1.0)
			var strength := float(sample["a"])
			var fade := (1.0 - age) * (1.0 - age)
			var width := (0.10 + 0.34 * strength) * (0.15 + 0.85 * fade)
			var offset: Vector3 = sample[axis_key] * width
			var local: Vector3 = sample["p"] - point
			var tint := Color(0.22, 0.94, 1.0, fade * (0.20 + 0.72 * strength))
			if bool(sample["white"]):
				tint = Color(1.0, 1.0, 1.0, fade)
			trail_mesh.surface_set_color(tint)
			trail_mesh.surface_add_vertex(local - offset)
			trail_mesh.surface_set_color(tint)
			trail_mesh.surface_add_vertex(local + offset)
		trail_mesh.surface_end()

func reset_run() -> void:
	clear_explosion()
	speed = 0.0
	paused = false
	browser_speed_clock = 0.0
	clear_trail()

func set_paused(value: bool) -> void:
	paused = value
	# Only pause transitions change transport. Death/restart never seek.
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.velocityMusic?.setPaused(" + ("true" if value else "false") + ")", true)
	elif is_instance_valid(audio) and audio.stream_paused != value:
		audio.stream_paused = value
		if is_instance_valid(intensity_audio): intensity_audio.stream_paused=value

func set_song_mode(value: bool) -> void:
	song_mode = value
	configure_music()
	if is_instance_valid(audio):
		audio.volume_db = -80.0 if value else linear_to_db(maxf(0.0001, soundtrack_gain(music_enabled, adaptive_music, speed)))
	if is_instance_valid(intensity_audio):
		intensity_audio.volume_db = -80.0

func configure_music() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.velocityMusic?.configure(" + ("true" if music_enabled and not song_mode else "false") + "," + ("true" if adaptive_music else "false") + "," + str(speed) + ")", true)
		browser_music_configured = true
	previous_music_enabled = music_enabled
	previous_adaptive_music = adaptive_music

func activate_audio() -> void:
	if song_mode:
		return
	if DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("web"):
		if not browser_music_configured or music_enabled != previous_music_enabled or adaptive_music != previous_adaptive_music:
			configure_music()
		# The HTML page also listens for real browser gestures. Once
		# playback starts, this is a no-op for every subsequent input.
		if music_enabled:
			JavaScriptBridge.eval("window.velocityMusic?.start()", true)
		return
	if not music_enabled or is_instance_valid(audio):
		return
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var clip := load(MUSIC_PATH) as AudioStreamOggVorbis
	if clip == null:
		return
	clip.loop = true
	clip.loop_offset = 0.0
	audio = AudioStreamPlayer.new()
	audio.stream = clip
	audio.volume_db = linear_to_db(maxf(0.0001, soundtrack_gain(music_enabled, adaptive_music, speed)))
	audio.stream_paused = paused
	add_child(audio)
	var layer_path: String="res://audio/generated/soundtrack_intensity.ogg"
	if ResourceLoader.exists(layer_path):
		var layer:=load(layer_path) as AudioStreamOggVorbis
		if layer!=null:
			layer.loop=true
			intensity_audio=AudioStreamPlayer.new()
			intensity_audio.stream=layer
			intensity_audio.volume_db=-80.0
			add_child(intensity_audio)
			intensity_audio.play()
			intensity_audio.stream_paused=paused
	audio.play()

func update_run(v: float, hit: bool, landing: bool) -> void:
	speed = v
	if vibration_enabled and (hit or landing):
		for id_value in Input.get_connected_joypads():
			Input.start_joy_vibration(id_value, 0.35 if hit else 0.10, 0.72 if hit else 0.22, 0.20 if hit else 0.07)

func _process(delta: float) -> void:
	_update_explosion(delta)
	if music_enabled != previous_music_enabled or adaptive_music != previous_adaptive_music:
		configure_music()
	if OS.has_feature("web") and browser_music_configured and adaptive_music and music_enabled and not song_mode:
		browser_speed_clock -= delta
		if browser_speed_clock <= 0.0:
			browser_speed_clock = 0.15
			JavaScriptBridge.eval("window.velocityMusic?.setSpeed(" + str(speed) + ")", true)
	if is_instance_valid(audio):
		var gain := soundtrack_gain(music_enabled and not song_mode, adaptive_music, speed)
		var target_db := linear_to_db(maxf(0.0001, gain))
		audio.volume_db = lerpf(audio.volume_db, target_db, 1.0 - exp(-delta * 3.0))
		if is_instance_valid(intensity_audio):
			var layer_gain:=gain*(smoothstep(35.0,170.0,speed) if adaptive_music else 0.55)
			intensity_audio.volume_db=lerpf(intensity_audio.volume_db,linear_to_db(maxf(0.0001,layer_gain)),1.0-exp(-delta*3.0))

# A stylized neon vehicle-only burst: no damage depiction, no physics bodies.
func explode(pose: Transform3D, impact_speed: float) -> void:
	clear_explosion()
	clear_trail()
	burst_origin = pose.origin+pose.basis.y*1.2
	burst_age = 0.0
	burst_mat = StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst_mat.albedo_color = Color(1.0,1.0,1.0,1.0)
	var cube := BoxMesh.new()
	cube.size = Vector3(0.38,0.38,0.38)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = cube
	mm.instance_count = BURST_COUNT
	burst = MultiMeshInstance3D.new()
	burst.multimesh = mm
	burst.material_override = burst_mat
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.custom_aabb = AABB(Vector3(-120,-120,-120),Vector3(240,240,240))
	add_child(burst)
	burst.position = burst_origin
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(BURST_COUNT):
		var direction := Vector3(rng.randf_range(-1.0,1.0),rng.randf_range(-0.5,1.0),rng.randf_range(-1.0,1.0)).normalized()
		burst_velocity.append(direction*rng.randf_range(9.0,32.0)-pose.basis.z*minf(impact_speed*0.08,18.0))
		burst_spin.append(Vector3(rng.randf_range(-8.0,8.0),rng.randf_range(-8.0,8.0),rng.randf_range(-8.0,8.0)))
		mm.set_instance_color(i,[Color(0.2,0.92,1.0),Color.WHITE,Color(1.0,0.25,0.7)][i%3])
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.88
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 8
	burst_ring_mat = StandardMaterial3D.new()
	burst_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst_ring_mat.albedo_color = Color(0.25,0.88,1.0,0.8)
	burst_ring = MeshInstance3D.new()
	burst_ring.mesh = ring_mesh
	burst_ring.material_override = burst_ring_mat
	burst_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst_ring)
	burst_ring.transform = Transform3D(pose.basis,burst_origin)
	_update_explosion(0.0)

func _update_explosion(delta: float) -> void:
	if not is_instance_valid(burst):
		return
	burst_age += delta
	if burst_age >= BURST_TIME:
		clear_explosion()
		return
	var progress := burst_age/BURST_TIME
	var fade := 1.0-smoothstep(0.35,1.0,progress)
	burst_mat.albedo_color.a = fade
	for i in range(BURST_COUNT):
		var offset := burst_velocity[i]*burst_age+Vector3.DOWN*8.0*burst_age*burst_age
		var basis := Basis.from_euler(burst_spin[i]*burst_age).scaled(Vector3.ONE*lerpf(1.8,0.2,progress))
		burst.multimesh.set_instance_transform(i,Transform3D(basis,offset))
	if is_instance_valid(burst_ring):
		burst_ring.scale = Vector3.ONE*lerpf(1.2,19.0,progress)
		burst_ring_mat.albedo_color.a = 0.7*fade

func clear_explosion() -> void:
	if is_instance_valid(burst):
		burst.hide()
		burst.queue_free()
	if is_instance_valid(burst_ring):
		burst_ring.hide()
		burst_ring.queue_free()
	burst = null
	burst_ring = null
	burst_velocity.clear()
	burst_spin.clear()
