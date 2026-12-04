extends Node3D
## Grounded lightcycle stays attached to the ribbon on every live tick.

const SongModifiers = preload("res://scripts/song_modifiers.gd")
const LevelLoop = preload("res://scripts/level_loop.gd")
const QueenAscent = preload("res://scripts/queen_ascent.gd")
const START_SPEED := 22.0
const MIN_SPEED := 7.0
const RESTART_ACCEL := 12.0
const SLIDE_BASE_ACCEL := 8.0
const SLIDE_DOWNHILL_ACCEL := 100.0
const SLIDE_UPHILL_DRAG := 5.0
const UPHILL_GRADE_DRAG := 32.0
const CLIMB_SPEED_FLOOR := 18.0
const FALL_DEPTH := 30.0
const FALL_SIDE_DISTANCE := 48.0
const AIR_STEER_ACCEL := 13.0
const RUN_DRAG := 1.2
const AIR_DRAG := 0.8
const LANDING_RECOVERY := 0.18
const LANDING_BLEND_TIME := 0.50
const JUMP_IMPULSE := 12.5
const JUMP_SPEED_GAIN := 1.55
const MAX_JUMP_IMPULSE := 45.0
const GRAVITY := 24.0
const LUNAR_GRAVITY := 5.5
const LUNAR_GUIDANCE := 9.0
const CONTACT_PROBE := 3.0
const CURVATURE_GAIN := 1.05
const TAKEOFF_THRESHOLD := 1.5
const MIN_TAKEOFF_SPEED := 38.0
const NORMAL_ACCEL_LIMIT := 32.0
const NATURAL_LIFT_MIN := 0.6
const NATURAL_LIFT_MAX := 2.6
const SLIDE_KEYS: Array[int] = [KEY_SHIFT, KEY_CTRL, KEY_C, KEY_S, KEY_DOWN]
const SOFT_LANDING_SPEED := 9.0
const HARD_LANDING_SCALE := 0.014
const OBSTACLE_RETAIN := 0.30
const RESERVE_MAX := 30.0
const RESERVE_EARN_FRACTION := 0.20
const GATE_REWARD := 4.0
const DIVE_ACCEL := 36.0
const DIVE_MAX_DOWN := 38.0
const PERFECT_IMPACT := 9.0
const DIVE_REWARD_MAX := 8.0
const TRANSFER_MAX := 24.0

var speed := START_SPEED
var score_airborne := false
var distance := 8.0
var lane := 0.0
var lateral_speed := 0.0
var steering_heading := 0.0
var drift_amount := 0.0
var rider_ground_variant := 0
const AIR_IDLE_COUNT := 24
const GROUND_IDLE_COUNT := 6
var rider_ground_clock := 0.0
var rider_ground_idle := 0.0
var rider_inverted := 0.0
var rider_trick_serial := 0
var active_loop := -1
var rewarded_loops: Dictionary = {}
var loop_reward_timer := 0.0
var rider_glider := 0.0
var rider_glider_return := -1.0
var rider_glider_spin := 1.0
var glider_idle_clock := 0.0
var glider_trick_clock := 0.0
var gyro_trick_clock := 0.0
const GLIDER_RETURN_TIME := 1.10
const GLIDER_ENTRY_TIME := 1.20
var rider_glider_entry := -1.0
var rider_glider_gyro := -1.0
const GLIDER_SPIN_TIME := 0.85
var glide_height := 0.0
var clearance_clock := 0.0
var height := 0.0
var vertical_speed := 0.0
var grounded := true
var surface_side := 1
var screen_steer_sign := 1.0
var fallen := false
var fall_grace := 0.0
var rider_course: Node3D
var cycle_fall := 0.0
var cycle_antigrav := 0.0
var loop_flight_guard := false
var rider_clearance := 0.0
var rider_dive := 0.0
var rider_flourish := 0.0
var rider_bank := 0.0
var rider_brace := 0.0
var rider_trick_mix := 0.0
var rider_trick_clock := 0.0
var air_velocity := Vector3.ZERO
var air_basis := Basis.IDENTITY
var lunar_flight := false
var recover_air_roll := false
var air_time := 0.0
var touch_axis := 0.0
var touch_slide := false
var queued_jump := false
var jump_held := false
var is_sliding := false
var uphill := false
var landing_timer := 0.0
var landing_blend := 0.0
var landing_from_basis := Basis.IDENTITY
var hit_timer := 0.0
var hits := 0
var jumps_disabled := false
var clean_gates := 0
var perfect_landings := 0
var dive_landings := 0
var double_jumps := 0
const RiderModel = preload("res://scripts/rider_model.gd")
var rider_model: Node3D
var visual_mount: Node3D
var board_pivot: Node3D
var kickflip_progress := 1.0
const KICKFLIP_TIME := 0.42
var rider_crouch := 0.0
var rider_phase := 0.0
var rider_steer := 0.0
var rider_landing := 0.0
var rider_impact := 0.0
var key_bindings: Dictionary = {}
var pad_bindings: Dictionary = {}
var momentum_reserve := 0.0
var double_jump_available := true
var diving := false
var touch_dive := false
var gate_timer := 0.0
var landing_reward_timer := 0.0
var landing_reward_text := ""
var dive_seconds := 0.0
var avatar: Node3D

func _ready() -> void:
	avatar = Node3D.new()
	add_child(avatar)
	rider_model = RiderModel.new()
	rider_model.name = "BlockRider"
	visual_mount=Node3D.new()
	avatar.add_child(visual_mount)
	visual_mount.add_child(rider_model)
	board_pivot = rider_model.get("board")

func update_rider_sprite(_camera: Camera3D, delta: float = 1.0) -> void:
	if not is_instance_valid(rider_model):
		return
	# Legacy collision scale stays independent of the articulated model.
	rider_model.scale.y = 1.0 / maxf(0.05, avatar.scale.y)
	rider_model.call("pose", rider_crouch, rider_steer, not grounded, kickflip_progress, rider_phase, rider_landing, rider_impact, rider_dive > 0.5, rider_dive, rider_trick_clock, rider_trick_mix, rider_flourish, rider_bank, rider_brace, {"ground_idle":rider_ground_idle,"loop_cycle":on_loop_surface(),"inverted":rider_inverted,"flip_clear":absf(height)>3.0,"ground_variant":rider_ground_variant,"drift":drift_amount,"sideways":clampf(transform.basis.x.y,-1.0,1.0),"glider":rider_glider,"glider_return":rider_glider_return,"glider_entry":rider_glider_entry,"glider_gyro":rider_glider_gyro,"glider_spin":rider_glider_spin,"glider_clock":glider_trick_clock,"gyro_clock":gyro_trick_clock,"speed_factor":clampf(speed/300.0,0.0,1.0),"lightcycle":true,"cycle_distance":distance,"cycle_fall":cycle_fall,"cycle_antigrav":cycle_antigrav,"fp":rider_model.get("first_person_view"),"pose_blend":1.0-exp(-maxf(0.0,delta)*16.0)})
	var pivot:float=rider_model.get("visual_pivot")
	var lift:float=rider_model.get("visual_lift")
	# Correct the inherited bank roll in a separate visual parent.
	# Never feed the correction back into the model's pose crossfade.
	var upright_blend:=smoothstep(0.05,0.90,rider_glider) if not grounded else 0.0
	if rider_glider_return>=0.0:
		upright_blend*=1.0-smoothstep(0.72,1.0,rider_glider_return)
	if rider_glider_entry>=0.0:
		upright_blend*=smoothstep(0.0,0.28,rider_glider_entry)
	var flight_forward:Vector3=Vector3(air_velocity.x,0.0,air_velocity.z)
	if flight_forward.length_squared()<0.01:
		flight_forward=-transform.basis.z
		flight_forward.y=0.0
	if flight_forward.length_squared()<0.01:
		flight_forward=Vector3.FORWARD
	var upright_basis:=Basis.looking_at(flight_forward.normalized(),Vector3.UP)
	var local_correction:=transform.basis.inverse()*upright_basis
	var corrected_basis:=Basis.IDENTITY.slerp(local_correction.orthonormalized(),upright_blend)
	visual_mount.basis=corrected_basis
	var correction:=Vector3.UP*pivot-Basis.from_euler(rider_model.rotation)*Vector3.UP*pivot
	rider_model.position=Vector3(correction.x,(rider_clearance+lift+correction.y)/maxf(0.05,avatar.scale.y),correction.z)

func _update_rider_animation(delta: float) -> void:
	var fall_target:=smoothstep(0.0,22.0,-air_velocity.y)*smoothstep(0.12,0.45,air_time) if not grounded else 0.0
	cycle_fall=lerpf(cycle_fall,fall_target,1.0-exp(-delta*8.0))
	rider_phase = fposmod(rider_phase + delta * (0.75 + clampf(speed / 100.0, 0.0, 1.5)), TAU * 50.0)
	var target := 0.88 if is_sliding else (0.60 if not grounded else 0.12 * smoothstep(30.0, 120.0, speed))
	if diving:
		target = 1.0
	rider_crouch = lerpf(rider_crouch, target, 1.0 - exp(-delta * 13.0))
	rider_steer = lerpf(rider_steer,clampf(steering_heading/0.70+drift_amount*0.65,-1.0,1.0) if grounded else clampf(lateral_speed/25.0,-1.0,1.0),1.0-exp(-delta*10.0))
	rider_landing = move_toward(rider_landing, 0.0, delta * 3.4)
	rider_impact = move_toward(rider_impact, 0.0, delta * 3.8)
	rider_dive = move_toward(rider_dive, 1.0 if diving and not grounded else 0.0, delta * 7.0)
	rider_flourish = move_toward(rider_flourish, maxf(gate_timer, landing_reward_timer * 0.5), delta * 5.0)
	var loop_cycle:=on_loop_surface()
	var hover_target:=maxf(smoothstep(0.40,0.86,absf(transform.basis.x.y)),smoothstep(0.15,0.85,-transform.basis.y.y)) if grounded and not loop_cycle else 0.0
	cycle_antigrav=0.0 if loop_cycle else move_toward(cycle_antigrav,hover_target,delta*3.4)
	var bank_target := clampf(transform.basis.x.y, -1.0, 1.0) if grounded and not loop_cycle else 0.0
	rider_bank = lerpf(rider_bank, bank_target, 1.0-exp(-delta*7.0))
	var brace_target := 1.0 if not grounded and air_time > 0.25 and air_velocity.y < -10.0 else 0.0
	rider_brace = move_toward(rider_brace, brace_target, delta*4.0)
	rider_inverted=0.0 if loop_cycle else move_toward(rider_inverted,smoothstep(0.15,0.85,-transform.basis.y.y) if grounded else 0.0,delta*3.0)
	# No glider, airborne tricks or vehicle handoff in grounded gameplay.
	rider_glider=0.0
	rider_glider_entry=-1.0
	rider_glider_return=-1.0
	rider_glider_gyro=-1.0
	rider_glider_spin=1.0
	glide_height=0.0
	glider_trick_clock=0.0
	gyro_trick_clock=0.0
	rider_trick_mix=0.0
	rider_trick_clock=0.0
	var calm_ground := grounded and not is_sliding and absf(steering_heading)<0.10 and speed<55.0 and rider_inverted<0.1 and rider_impact<0.1 and rider_landing<0.1
	if calm_ground:
		rider_ground_clock += delta
		if rider_ground_clock >= 3.2:
			rider_ground_idle = clampf((rider_ground_clock-3.2)/0.95,0.0,1.0)
			if rider_ground_idle >= 1.0:
				rider_ground_clock = 0.0
				rider_ground_idle = 0.0
				rider_ground_variant = posmod(rider_ground_variant+1,GROUND_IDLE_COUNT)
	else:
		rider_ground_clock = 0.0
		rider_ground_idle = 0.0
	# Sample the actual deck footprint, not only the rider's contact
	# point. Lift the complete visual rig enough to clear crests/banks.
	clearance_clock-=delta
	if not grounded:
		rider_clearance=0.0
	elif clearance_clock<=0.0 and is_instance_valid(rider_course):
		clearance_clock=0.05
		rider_clearance=0.0
		for corner: Vector3 in [Vector3(-0.48,0.04,0.95),Vector3(0.48,0.04,0.95),Vector3(-0.58,0.03,-0.68),Vector3(0.58,0.03,-0.68)]:
			var world_point := transform * corner
			var p: Vector3 = rider_course.call("project_position", world_point, distance)
			if bool(rider_course.call("support_at",p.x,p.y)):
				var clearance: float = rider_course.call("surface_clearance",p.x,p.y,p.z,surface_side)
				rider_clearance = maxf(rider_clearance,0.08-clearance)
		rider_clearance = clampf(rider_clearance,0.0,1.0)

func reset_run(course: Node3D, start_distance: float = 8.0) -> void:
	score_airborne = false
	rider_course = course
	cycle_fall=0.0
	cycle_antigrav=0.0
	loop_flight_guard=false
	fall_grace = 0.0
	rider_glider=0.0
	rider_glider_return=-1.0
	rider_glider_entry=-1.0
	rider_glider_gyro=-1.0
	rider_glider_spin=1.0
	glider_idle_clock=0.0
	glider_trick_clock=0.0
	gyro_trick_clock=0.0
	visual_mount.basis=Basis.IDENTITY
	glide_height=0.0
	clearance_clock=0.0
	rider_clearance = 0.0
	rider_dive = 0.0
	rider_flourish = 0.0
	rider_bank = 0.0
	rider_brace = 0.0
	rider_trick_mix = 0.0
	rider_trick_clock = 0.0
	rider_ground_clock = 0.0
	rider_ground_idle = 0.0
	rider_inverted = 0.0
	rider_trick_serial = 0
	active_loop = -1
	rewarded_loops.clear()
	loop_reward_timer = 0.0
	rider_ground_variant = 0
	drift_amount = 0.0
	steering_heading = 0.0
	rider_model.rotation = Vector3.ZERO
	rider_model.position = Vector3.ZERO
	distance = start_distance
	speed = START_SPEED
	lane = 0.0
	lateral_speed = 0.0
	height = 0.0
	vertical_speed = 0.0
	grounded = true
	surface_side = 1
	screen_steer_sign = 1.0
	fallen = false
	air_velocity = Vector3.ZERO
	air_basis = Basis.IDENTITY
	lunar_flight = false
	recover_air_roll = false
	air_time = 0.0
	touch_axis = 0.0
	touch_slide = false
	queued_jump = false
	jump_held = false
	is_sliding = false
	uphill = false
	landing_timer = 0.0
	landing_blend = 0.0
	landing_from_basis = Basis.IDENTITY
	hit_timer = 0.0
	hits = 0
	clean_gates = 0
	perfect_landings = 0
	dive_landings = 0
	double_jumps = 0
	momentum_reserve = 0.0
	double_jump_available = false
	diving = false
	touch_dive = false
	gate_timer = 0.0
	landing_reward_timer = 0.0
	landing_reward_text = ""
	dive_seconds = 0.0
	avatar.scale = Vector3.ONE
	avatar.position = Vector3.ZERO
	kickflip_progress = 1.0
	rider_crouch = 0.0
	rider_phase = 0.0
	rider_steer = 0.0
	rider_landing = 0.0
	rider_impact = 0.0
	rider_model.scale = Vector3.ONE
	rider_model.call("pose", 0.0, 0.0, false, 1.0,0.0,0.0,0.0,false,0.0,0.0,0.0,0.0,0.0,0.0,{"lightcycle":true})
	sync_pose(course)

func request_jump() -> void:
	# Kept as a no-op for older input/replay callers.
	queued_jump = false

func apply_cosmetic(index: int) -> void:
	if is_instance_valid(rider_model):
		rider_model.call("apply_cosmetic",index)

func key_down(action: String, defaults: Array) -> bool:
	for code in key_bindings.get(action, defaults):
		if Input.is_key_pressed(int(code)):
			return true
	return false

func pad_down(device: int, action: String, defaults: Array) -> bool:
	for code in pad_bindings.get(action, defaults):
		if Input.is_joy_button_pressed(device, int(code)):
			return true
	return false

func _dive_input() -> bool:
	return false

func _double_jump() -> bool:
	double_jump_available = false
	return false

func _banked_slide(grade: float, delta: float) -> void:
	var next_speed := slide_speed_step(speed, grade, delta)
	if next_speed > speed:
		momentum_reserve = minf(RESERVE_MAX, momentum_reserve + (next_speed - speed) * RESERVE_EARN_FRACTION)
	elif grade > 0.025:
		var spend := minf(momentum_reserve, speed - next_speed)
		momentum_reserve -= spend
		next_speed += spend
	speed = next_speed

func _reward_gates(course: Node3D, old_s: float, old_lane: float, old_height: float, new_height: float) -> void:
	var count: int = course.call("collect_clean_gates", old_s, distance, old_lane, lane, old_height, new_height)
	if count > 0:
		clean_gates += count
		gate_timer = 1.0
		if grounded and is_sliding:
			speed += GATE_REWARD * float(count)
		else:
			momentum_reserve = minf(RESERVE_MAX, momentum_reserve + GATE_REWARD * float(count))

func set_first_person(enabled: bool) -> void:
	avatar.visible = true
	rider_model.call("set_first_person",enabled)

func can_slide_on_grade(_grade: float) -> bool:
	return true

static func slide_speed_step(current: float, grade: float, delta: float) -> float:
	if current<MIN_SPEED:
		return move_toward(maxf(0.0,current),MIN_SPEED,RESTART_ACCEL*delta)
	var change := SLIDE_BASE_ACCEL + maxf(-grade, 0.0) * SLIDE_DOWNHILL_ACCEL
	if grade > 0.025:
		change = -SLIDE_UPHILL_DRAG - grade * UPHILL_GRADE_DRAG
	var floor_speed := CLIMB_SPEED_FLOOR if grade > 0.025 else MIN_SPEED
	return maxf(minf(current, floor_speed), current + change * delta)

func step_speed(current: float, grade: float, grounded: bool, slide: bool, delta: float) -> float:
	if grounded and current<MIN_SPEED:
		return move_toward(maxf(0.0,current),MIN_SPEED,RESTART_ACCEL*delta)
	var change := 0.0
	if grounded and slide:
		return slide_speed_step(current, grade, delta)
	elif grounded:
		change = -RUN_DRAG - maxf(grade, 0.0) * 5.0
	else:
		change = -AIR_DRAG
	# No cap; the low-speed walking floor cannot increase a slower value.
	var floor_speed := CLIMB_SPEED_FLOOR if grounded and grade > 0.025 else MIN_SPEED
	return maxf(minf(current, floor_speed), current + change * delta)

func relative_normal_acceleration(course: Node3D, at: float, _across: float, forward_speed: float, _side_speed: float = 0.0) -> float:
	# Only the change in longitudinal pitch can launch the runner.
	# Roll and lateral steering must not create artificial vertical force.
	var frame: Transform3D = course.call("surface_frame", at, _across, surface_side)
	var before: Transform3D = course.call("surface_frame", at - CONTACT_PROBE, _across, surface_side)
	var after: Transform3D = course.call("surface_frame", at + CONTACT_PROBE, _across, surface_side)
	var curvature := (-after.basis.z.y + before.basis.z.y) / (2.0 * CONTACT_PROBE)
	var upright := smoothstep(0.25, 0.90, frame.basis.y.y)
	var kind: String = course.call("section_name", at)
	if bool(course.call("is_extreme_bank", kind)) or kind in ["STACKED ROUTES", "SPLIT ROUTE", "HALFPIPE","LOOP ROUTE"]:
		upright = 0.0
	# A gentle, bounded relative acceleration prevents violent launches at
	# uncapped speeds. Manual jumping still works through the banks.
	return clampf(-GRAVITY - curvature * forward_speed * forward_speed * CURVATURE_GAIN * upright, -NORMAL_ACCEL_LIMIT, NORMAL_ACCEL_LIMIT)

func natural_lift_impulse(normal_accel: float, forward_speed: float) -> float:
	if forward_speed < MIN_TAKEOFF_SPEED or normal_accel <= TAKEOFF_THRESHOLD:
		return 0.0
	return clampf(NATURAL_LIFT_MIN + (normal_accel - TAKEOFF_THRESHOLD) * 0.075, NATURAL_LIFT_MIN, NATURAL_LIFT_MAX)

func is_slide_key(code: int) -> bool:
	return SLIDE_KEYS.has(code)

static func pad_axis(raw: float) -> float:
	return signf(raw) * clampf((absf(raw) - 0.12) / 0.88, 0.0, 1.0)

func _pad_steer() -> float:
	var result := 0.0
	for device in Input.get_connected_joypads():
		var axis := pad_axis(Input.get_joy_axis(device, JOY_AXIS_LEFT_X))
		if pad_down(device, "left", [JOY_BUTTON_DPAD_LEFT]):
			axis = -1.0
		if pad_down(device, "right", [JOY_BUTTON_DPAD_RIGHT]):
			axis = 1.0
		if absf(axis) > absf(result):
			result = axis
	return result

func _pad_jump() -> bool:
	for device in Input.get_connected_joypads():
		if pad_down(device, "jump", [JOY_BUTTON_A]):
			return true
	return false

func _slide_input() -> bool:
	if touch_slide:
		return true
	for device in Input.get_connected_joypads():
		var buttons := [JOY_BUTTON_B,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]
		if pad_down(device,"slide",buttons):
			return true
		if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.3 or Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.3:
			return true
	return key_down("slide", SLIDE_KEYS)

func landing_speed(current: float, impact_speed: float) -> float:
	# Gentle contact with a downhill slope preserves speed; hitting the
	# surface hard costs momentum. No landing grants forward acceleration.
	var loss := clampf((impact_speed - SOFT_LANDING_SPEED) * HARD_LANDING_SCALE, 0.0, 0.52)
	return current * (1.0 - loss)

func landing_result(frame: Transform3D, velocity: Vector3, was_diving: bool, duration: float) -> Dictionary:
	var forward := -frame.basis.z
	var projected := maxf(0.0, velocity.dot(forward))
	var impact := maxf(0.0, -velocity.dot(frame.basis.y))
	var perfect := impact <= PERFECT_IMPACT and projected > 7.0 and velocity.normalized().dot(forward) >= 0.94
	# A downhill tangent already converts falling velocity into along-road
	# speed. Reward only real downward momentum and a reasonably aligned hit.
	var transfer := 0.0
	if forward.y < -0.06 and velocity.y < 0.0 and impact <= 24.0:
		transfer = minf(TRANSFER_MAX, maxf(0.0, projected - speed))
	var result := landing_speed(minf(speed, projected), impact) + transfer
	var dive_bonus := 0.0
	if was_diving and duration >= 0.10 and forward.y < -0.06 and impact <= 18.0 and projected > 7.0:
		dive_bonus = minf(DIVE_REWARD_MAX, -forward.y * 20.0)
	return {"speed": result + dive_bonus, "perfect": perfect, "transfer": transfer, "dive_bonus": dive_bonus}

func _apply_landing_result(frame: Transform3D) -> void:
	var result := landing_result(frame, air_velocity, diving, dive_seconds)
	speed = float(result["speed"])
	if bool(result["perfect"]):
		perfect_landings += 1
		landing_reward_text = "PERFECT LANDING"
		landing_reward_timer = 1.2
		momentum_reserve = minf(RESERVE_MAX, momentum_reserve + 2.0)
	if float(result["transfer"]) > 0.1:
		landing_reward_text = "MOMENTUM TRANSFER"
		landing_reward_timer = 1.2
	if float(result["dive_bonus"]) > 0.1:
		dive_landings += 1
		landing_reward_text = "DIVE LANDING  //  SPEED BONUS"
		landing_reward_timer = 1.2

func jump_impulse_for_speed(current: float) -> float:
	# Square-root scaling rewards speed without making jumps unboundedly tall.
	# The vertical impulse limit does NOT cap forward velocity.
	return minf(MAX_JUMP_IMPULSE, JUMP_IMPULSE + JUMP_SPEED_GAIN * sqrt(maxf(0.0, current - START_SPEED)))

func apply_obstacle_hit() -> void:
	rider_impact = 1.0
	speed *= OBSTACLE_RETAIN
	if not grounded:
		air_velocity *= OBSTACLE_RETAIN
	hits += 1
	hit_timer = 0.85

func landing_fraction() -> float:
	return smoothstep(0.0, 1.0, 1.0 - landing_blend / LANDING_BLEND_TIME)

func _body_support(normal: Vector3, body_basis: Basis, probe: int) -> float:
	# Exact normal support of the torso box and scaled visor ellipsoid.
	var y_scale := avatar.scale.y
	var nx := normal.dot(body_basis.x)
	var ny := normal.dot(body_basis.y)
	var nz := normal.dot(body_basis.z)
	if probe == 0:
		return 0.4 * absf(nx) + 0.625 * y_scale * absf(ny) + 0.4 * absf(nz)
	return 0.37 * sqrt(nx * nx + ny * ny * y_scale * y_scale + nz * nz)

func _body_offset(body_basis: Basis, probe: int) -> Vector3:
	if probe == 0:
		return body_basis.y * (0.64 * avatar.scale.y)
	return body_basis.y * (1.5 * avatar.scale.y) - body_basis.z * 0.15

func sync_pose(course: Node3D) -> void:
	if not grounded:
		return
	# The physical rider and board are attached to the contact frame on
	# the very first grounded tick. Never retain airborne roll on ground.
	var frame: Transform3D = course.call("surface_frame", distance, lane, surface_side)
	transform = Transform3D(frame.basis.rotated(frame.basis.y,-steering_heading*float(surface_side)).orthonormalized(),frame.origin)
	avatar.position = Vector3.ZERO

func _finish_landing(course: Node3D) -> void:
	rider_landing = 1.0
	kickflip_progress = 1.0
	fall_grace = 0.0
	var frame: Transform3D = course.call("surface_frame", distance, lane, surface_side)
	landing_from_basis = air_basis
	# Small differences can still ease the camera, but a sideways or
	# inverted flight must not leave it pointed along the old wall.
	landing_blend = LANDING_BLEND_TIME if air_basis.y.dot(frame.basis.y) > 0.85 else 0.0
	air_basis = frame.basis
	recover_air_roll = false
	lateral_speed = clampf(lateral_speed, -65.0, 65.0)
	steering_heading = clampf(atan2(lateral_speed,maxf(speed,MIN_SPEED)),-0.70,0.70)
	air_velocity = Vector3.ZERO
	height = 0.0
	vertical_speed = 0.0
	air_time = 0.0
	grounded = true
	loop_flight_guard=false
	double_jump_available = true
	diving = false
	landing_timer = LANDING_RECOVERY
	queued_jump = false
	sync_pose(course)

func is_grounded() -> bool:
	return grounded

func _begin_flight(frame: Transform3D, impulse: float, curved_launch: bool = false, trick: bool = false) -> void:
	kickflip_progress = 0.0 if trick else 1.0
	recover_air_roll = curved_launch
	grounded = false
	active_loop = -1
	double_jump_available = true
	diving = false
	dive_seconds = 0.0
	air_time = 0.0
	landing_blend = 0.0
	air_basis = frame.basis.rotated(frame.basis.y,-steering_heading*float(surface_side)).orthonormalized()
	rider_trick_serial += 1
	rider_trick_clock = float(posmod(rider_trick_serial-1,AIR_IDLE_COUNT))*1.15
	rider_trick_mix = 0.0
	avatar.position = Vector3.ZERO
	if impulse > 0.0:
		# Start just outside the actual riding face, not inside its slab.
		position += frame.basis.y * 0.04
	air_velocity = -frame.basis.z*sqrt(maxf(0.0,speed*speed-minf(speed*speed,lateral_speed*lateral_speed))) + frame.basis.x*lateral_speed*float(surface_side) + frame.basis.y*impulse
	vertical_speed = impulse
	queued_jump = false
	is_sliding = false

func _body_sweep(course: Node3D, from_pos: Vector3, to_pos: Vector3, from_s: float, to_s: float) -> Dictionary:
	# Sweep the actual torso and head volumes against both faces. We only
	# intercept contacts where the body leads the feet; ordinary feet-first
	# landings continue to use the existing precise attachment logic.
	var best: Dictionary = {}
	var best_fraction := 2.0
	for probe in range(2):
		var offset := _body_offset(air_basis, probe)
		var old_p: Vector3 = course.call("project_position", from_pos + offset, from_s)
		var new_p: Vector3 = course.call("project_position", to_pos + offset, to_s)
		if str(course.call("section_name",old_p.x))=="LOOP ROUTE" or str(course.call("section_name",new_p.x))=="LOOP ROUTE":
			continue
		for side: int in [1, -1]:
			var old_face: Transform3D = course.call("surface_frame", old_p.x, old_p.y, side)
			var new_face: Transform3D = course.call("surface_frame", new_p.x, new_p.y, side)
			var support := _body_support(new_face.basis.y, air_basis, probe)
			if offset.dot(new_face.basis.y) - support > -0.06:
				continue
			var old_gap: float = course.call("surface_clearance", old_p.x, old_p.y, old_p.z, side)
			old_gap -= _body_support(old_face.basis.y, air_basis, probe)
			var new_gap: float = course.call("surface_clearance", new_p.x, new_p.y, new_p.z, side)
			new_gap -= support
			if old_gap < -0.06 or new_gap > 0.0 or new_gap >= old_gap:
				continue
			var fraction := clampf(old_gap / maxf(old_gap - new_gap, 0.0001), 0.0, 1.0)
			if fraction >= best_fraction:
				continue
			var hit: Vector3 = course.call("project_position", from_pos.lerp(to_pos, fraction) + offset, lerpf(from_s, to_s, fraction))
			if not bool(course.call("support_at", hit.x, hit.y)):
				continue
			# Do not reattach at the edge; head/torso contacts only deflect.
			var face: Transform3D = course.call("surface_frame", hit.x, hit.y, side)
			if str(course.call("section_name",hit.x))=="LOOP ROUTE" or (from_pos.lerp(to_pos,fraction)+offset).distance_to(face.origin)>3.0:
				continue
			best_fraction = fraction
			best = {"fraction": fraction, "normal": face.basis.y, "side": side, "s":hit.x, "lane":hit.y}
	return best

func _advance_flight(delta: float, course: Node3D, steer: float) -> void:
	# A twisting ribbon may move across a straight flight trajectory
	# even when both endpoint normals suggest outward velocity.
	# Limit each collision sweep to short spatial and temporal intervals.
	var steps := clampi(ceili(maxf(delta * 60.0, (air_velocity.length() + GRAVITY * delta) * delta / 1.25)), 1, 96)
	var step := delta / float(steps)
	for i in range(steps):
		if grounded or fallen:
			break
		_flight_step(step, course, steer)

func _stacked_sweep(course: Node3D, from_pos: Vector3, to_pos: Vector3, from_s: float, to_s: float) -> Dictionary:
	var best:Dictionary={}
	var earliest:=2.0
	for deck:int in [-1,1]:
		for probe:int in [-1,0,1]:
			var offset:=Vector3.ZERO if probe<0 else _body_offset(air_basis,probe)
			var a:Vector3=course.call("project_position",from_pos+offset,from_s,deck)
			var b:Vector3=course.call("project_position",to_pos+offset,to_s,deck)
			for side:int in [1,-1]:
				var af:Transform3D=course.call("surface_frame",a.x,a.y,side)
				var bf:Transform3D=course.call("surface_frame",b.x,b.y,side)
				var support_a:=0.0 if probe<0 else _body_support(af.basis.y,air_basis,probe)
				var support_b:=0.0 if probe<0 else _body_support(bf.basis.y,air_basis,probe)
				if probe>=0 and offset.dot(bf.basis.y)-support_b> -0.06:
					continue
				var gap_a:float=(from_pos+offset-af.origin).dot(af.basis.y)-support_a
				var gap_b:float=(to_pos+offset-bf.origin).dot(bf.basis.y)-support_b
				if gap_a< -0.07 or gap_b>0.0 or gap_b>=gap_a:
					continue
				var fraction:=clampf(gap_a/maxf(0.0001,gap_a-gap_b),0.0,1.0)
				if fraction>=earliest:
					continue
				var hit:Vector3=course.call("project_position",from_pos.lerp(to_pos,fraction)+offset,lerpf(from_s,to_s,fraction),deck)
				if str(course.call("section_name",hit.x))!="STACKED ROUTES" or hit.y*float(deck)<=0.0 or not bool(course.call("support_at",hit.x,hit.y)):
					continue
				earliest=fraction
				best={"fraction":fraction,"s":hit.x,"lane":hit.y,"side":side}
	return best

func _recover_floor_contact(course: Node3D, old_pos: Vector3, next_pos: Vector3, old_s: float, predicted_s: float) -> bool:
	if air_time < 0.12:
		return false
	var contact: Vector3 = course.call("project_position", next_pos, predicted_s)
	if not bool(course.call("support_at", contact.x, contact.y)) or str(course.call("section_name",contact.x))=="LOOP ROUTE":
		return false
	var frame: Transform3D = course.call("surface_frame", contact.x, contact.y, 1)
	if next_pos.distance_to(frame.origin)>2.0:
		return false
	# Only upward-facing riding surfaces; retain true wall/ceiling
	# sweeps and head-first protection on inverted sections.
	if frame.basis.y.y < 0.60 or air_velocity.dot(frame.basis.y) > 0.15:
		return false
	var alignment := air_basis.y.dot(frame.basis.y)
	if alignment < -0.55:
		return false
	var gap: float = course.call("surface_clearance", contact.x, contact.y, contact.z, 1)
	var previous: Vector3 = course.call("project_position", old_pos, old_s)
	var previous_gap: float = course.call("surface_clearance", previous.x, previous.y, previous.z, 1)
	# A sideways torso can be the first thing touching the floor. A
	# small persistent overlap or descending crossing must settle rather
	# than requiring an exact new zero crossing on every physics step.
	var reach := 0.18 if alignment > 0.55 else 0.85
	if gap > reach or gap < -0.28 or previous_gap < -0.28 or gap > previous_gap + 0.035:
		return false
	if alignment > 0.55 and previous_gap > 0.0 and gap > 0.0:
		return false
	distance = contact.x
	lane = contact.y
	surface_side = 1
	_apply_landing_result(frame)
	lateral_speed = air_velocity.dot(frame.basis.x)
	_finish_landing(course)
	return true

func _magnetic_face(course: Node3D, at: float, across: float, face: Transform3D) -> bool:
	# The board can reorient to a real sidewall or ceiling on impact.
	# No magnetic snap through an ordinary flat road or an open edge.
	if face.basis.y.y>0.58 or not bool(course.call("support_at",at,across)):
		return false
	var kind: String=course.call("section_name",at)
	if kind=="LOOP ROUTE":
		return false # Only the exact mesh sweep may attach on a loop.
	return bool(course.call("is_extreme_bank",kind)) or kind in ["BANKED TURN","BANKED DESCENT","CAMBER WAVE","STACKED ROUTES","SPLIT ROUTE","LOOP ROUTE"]

func _attach_magnetic_face(course: Node3D, at: float, across: float, side: int, face: Transform3D) -> void:
	distance=at
	lane=float(course.call("wrap_pipe_lane",at,across))
	surface_side=side
	_apply_landing_result(face)
	# Preserve the tangential velocity, but do not fling the rider
	# across the entire wall after the contact snaps the board to it.
	lateral_speed=clampf(air_velocity.dot(face.basis.x)*float(side),-24.0,24.0)
	speed=maxf(MIN_SPEED,speed)
	_finish_landing(course)

func _recover_bank_contact(course: Node3D, old_pos: Vector3, next_pos: Vector3, guess_s: float) -> bool:
	if air_time<0.18:
		return false
	var kind: String=course.call("section_name",guess_s)
	if not bool(course.call("is_extreme_bank",kind)) and kind not in ["BANKED TURN","BANKED DESCENT","CAMBER WAVE","HALFPIPE","CORKSCREW TUNNEL","STACKED ROUTES","SPLIT ROUTE","LOOP ROUTE"]:
		return false
	var contact: Dictionary=course.call("nearby_contact",next_pos,guess_s,surface_side)
	if contact.is_empty() or float(contact["distance"])>1.0:
		return false
	if str(course.call("section_name",float(contact["s"])))=="LOOP ROUTE":
		return false
	var face: Transform3D=contact["frame"]
	var gap:=float(contact["gap"])
	var old_gap: float=(old_pos-face.origin).dot(face.basis.y)
	var alignment:=air_basis.y.dot(face.basis.y)
	var normal_velocity:=air_velocity.dot(face.basis.y)
	# The board has to face the actual riding face. Head-first contact
	# and a deliberate jump away from the bank still use the sweep.
	var magnetic:=_magnetic_face(course,float(contact["s"]),float(contact["lane"]),face)
	if (alignment<0.20 and not magnetic) or gap< -0.10 or old_gap< -0.12 or normal_velocity>1.5:
		return false
	if gap>0.32 or gap>old_gap+0.07:
		return false
	if magnetic:
		_attach_magnetic_face(course,float(contact["s"]),float(contact["lane"]),int(contact["side"]),face)
		return true
	if str(kind)=="LOOP ROUTE" and float(contact["lane"])<0.0 and face.basis.y.y<0.15 and speed<float(course.call("loop_required_speed",float(contact["s"]))):
		return false
	distance=float(contact["s"])
	lane=float(contact["lane"])
	surface_side=int(contact["side"])
	_apply_landing_result(face)
	lateral_speed=air_velocity.dot(face.basis.x)*float(surface_side)
	_finish_landing(course)
	return true

func _check_fall(course: Node3D, point: Vector3, projected: Vector3, delta: float) -> void:
	if loop_flight_guard or bool(course.call("loop_world_near",point,point,65.0)):
		if air_velocity.y>=-0.1 or bool(course.call("loop_world_near",point,point,FALL_DEPTH+6.0)):
			fall_grace=0.0
			return
		# Protect any adjacent real road, even when progress is on the
		# wrong arm. Do not grant protection after falling into the void.
		var nearby_road: Dictionary=course.call("nearest_loop_surface",point,FALL_DEPTH+6.0,true)
		if not nearby_road.is_empty():
			fall_grace=0.0
			return
	var spine: Transform3D=course.call("sample",projected.x)
	if point.y>=spine.origin.y or air_velocity.y>=0.0:
		fall_grace=0.0
		return
	# Airtime is never grounds for defeat. A high jump over a road,
	# or a rider on a bank below its spine, is still a valid run.
	if bool(course.call("fork_gap_recoverable",point,projected)):
		fall_grace = 0.0
		return
	var near: float = course.call("distance_to_rideable_surface",point,projected)
	if near <= FALL_DEPTH:
		fall_grace = 0.0
		return
	var info: Dictionary = course.call("nearest_road_point",point,projected)
	if float(info["distance"]) <= FALL_DEPTH:
		fall_grace = 0.0
		return
	# Horizontal projection error increases during very high jumps.
	# Only sustained downward travel beneath all nearby rideable faces
	# constitutes a fall; height and lateral separation alone never do.
	var floor_y: float = info.get("floor_y",INF)
	if not is_finite(floor_y):
		var reference: Transform3D = course.call("sample",projected.x)
		floor_y = reference.origin.y
	var escaping := point.y<floor_y-FALL_DEPTH and air_velocity.y< -0.1
	if escaping and absf(projected.y)<=float(course.call("half_width_at",projected.x))+3.0:
		# Signed height on a rotated bank is not world elevation. Search
		# both actual faces before confirming a fall near the ribbon.
		var contact: Dictionary=course.call("nearby_contact",point,projected.x,surface_side)
		if not contact.is_empty() and float(contact["distance"])<FALL_DEPTH+5.0:
			escaping=false
	if escaping and bool(course.call("loop_world_near",point,point,FALL_DEPTH+5.0)):
		var real_road: Dictionary=course.call("nearest_loop_surface",point,FALL_DEPTH+5.0)
		if not real_road.is_empty():
			fall_grace=0.0
			return
	fall_grace=fall_grace+delta if escaping else 0.0
	if fall_grace>0.45:
		fallen = true

func _obstacle_rebound(course: Node3D, collision: Dictionary, from_s: float, to_s: float, from_lane: float, to_lane: float, from_height: float, to_height: float) -> void:
	var fraction := maxf(0.0,float(collision["fraction"])-0.001)
	var hazard: Dictionary = collision["hazard"]
	var group: Dictionary = hazard["group"]
	var was_grounded := grounded
	distance = lerpf(from_s,to_s,fraction)
	lane = lerpf(from_lane,to_lane,fraction)
	var frame: Transform3D = course.call("surface_frame",distance,lane,1)
	if was_grounded:
		# Resolve collision on the current surface, never by launching the bike.
		if not bool(course.call("support_at",distance,lane)):
			distance = from_s
			lane = from_lane
		var escape_sign := -1.0 if lane < float(hazard["lane"]) else 1.0
		lateral_speed = escape_sign * minf(14.0, speed * 0.3)
		steering_heading = clampf(atan2(lateral_speed,maxf(speed,MIN_SPEED)),-0.65,0.65)
		speed = maxf(MIN_SPEED,speed * OBSTACLE_RETAIN)
		rider_impact = 1.0
		hit_timer = 0.85
		if not bool(group["used"]):
			group["used"] = true
			hits += 1
		sync_pose(course)
		return
	var incoming := -frame.basis.z * speed + frame.basis.x * lateral_speed if grounded else air_velocity
	var axis := int(collision["axis"])
	var normal := (-frame.basis.z if axis == 0 else frame.basis.x if axis == 1 else frame.basis.y) * float(collision["sign"])
	var contact_height := maxf(0.0,lerpf(from_height,to_height,fraction))
	var contact_position := frame.origin + frame.basis.y * contact_height + normal * 0.12
	# Reflect the inward velocity, cap the reverse rebound, and steer
	# away from the struck object rather than teleporting through it.
	var incoming_normal := incoming.dot(normal)
	var outgoing := incoming - normal * minf(0.0,incoming_normal) * 1.25
	if axis == 0:
		var escape_sign := -1.0 if lane < float(hazard["lane"]) else 1.0
		outgoing = normal * clampf(absf(incoming_normal)*0.20,3.0,12.0) + frame.basis.x * escape_sign * 14.0 + frame.basis.y * 6.0
	elif axis == 1:
		outgoing = outgoing * 0.30 + normal * 8.0 + frame.basis.y * 3.0
	else:
		outgoing = outgoing * 0.30 + normal * 5.0
	grounded = false
	surface_side = 1
	steering_heading = 0.0
	air_basis = frame.basis
	recover_air_roll = true
	air_time = 0.0 if was_grounded else air_time
	air_velocity = outgoing
	speed = maxf(MIN_SPEED,speed * OBSTACLE_RETAIN)
	height = contact_height
	vertical_speed = outgoing.dot(frame.basis.y)
	is_sliding = false
	diving = false
	kickflip_progress = 1.0
	landing_blend = 0.0
	rider_impact = 1.0
	hit_timer = 0.85
	if not bool(group["used"]):
		group["used"] = true
		hits += 1
	transform = Transform3D(air_basis,contact_position)

func _flight_step(delta: float, course: Node3D, steer: float) -> void:
	air_time += delta
	# Launching off a curved wall can leave the rider ninety degrees
	# sideways. Recover roll in free space, not by rotating with the road.
	if (recover_air_roll and air_time > 0.12) or (air_time > 0.40 and air_basis.y.y < 0.45 and air_velocity.y < 0.0):
		var forward := -air_basis.z
		if absf(forward.dot(Vector3.UP)) < 0.95:
			var upright := Basis.looking_at(forward, Vector3.UP)
			air_basis = air_basis.slerp(upright, 1.0 - exp(-delta * 5.0)).orthonormalized()
	var previous_pos := position
	var old_s := distance
	var old_lane := lane
	var old_projection: Vector3 = course.call("project_position", previous_pos, distance)
	var old_height := old_projection.z
	var old_frame: Transform3D = course.call("sample", distance)
	# Flight follows the actual momentum vector and fixed takeoff basis.
	# The road can turn or rotate underneath without carrying the player.
	# Turn the momentum vector instead of adding sideways velocity.
	# Keep speed and vertical velocity unchanged by air steering.
	if absf(steer) > 0.01:
		var turn := -steer*delta*1.30
		air_velocity = air_velocity.rotated(Vector3.UP,turn)
		air_basis = air_basis.rotated(Vector3.UP,turn).orthonormalized()
	var horizontal := Vector3(air_velocity.x, 0.0, air_velocity.z)
	var drag := minf(AIR_DRAG * delta, horizontal.length())
	if horizontal.length_squared() > 0.0001:
		air_velocity -= horizontal.normalized() * drag
	var stream_accel: float = course.call("slipstream_accel", distance, lane, height, surface_side)
	if stream_accel > 0.0:
		air_velocity += -old_frame.basis.z * stream_accel * delta
		speed += stream_accel * delta
	var prev_velocity := air_velocity
	air_velocity.y -= GRAVITY * delta
	if diving:
		dive_seconds += delta
		# A controlled downward plunge, with no forward speed injection.
		air_velocity.y -= minf(DIVE_ACCEL * delta, maxf(0.0, air_velocity.y + DIVE_MAX_DOWN))
	var next_pos := previous_pos + (prev_velocity + air_velocity) * (0.5 * delta)
	# Stream ahead before projecting onto the route. A rebase must shift
	# free-flight positions too, otherwise they would jump by kilometres.
	var old_origin: Vector3 = course.get("origin_shift")
	var predicted_s := maxf(0.0,distance+air_velocity.dot(-old_frame.basis.z)*delta)
	if str(course.call("section_name",distance))=="LOOP ROUTE":
		var loop_tangent: Transform3D = course.call("surface_frame",distance,lane,surface_side)
		var loop_scale: float=course.call("loop_metric",distance,lane)
		predicted_s=maxf(0.0,distance+air_velocity.dot(-loop_tangent.basis.z)*delta/maxf(0.35,loop_scale))
	course.call("stream", maxf(distance, predicted_s), speed)
	var new_origin: Vector3 = course.get("origin_shift")
	var shift := new_origin - old_origin
	previous_pos -= shift
	next_pos -= shift
	position=previous_pos
	# In the loop corridor use only world-space mesh intersections.
	# Do not fall through to any of the approximate projection-based
	# collision, magnetic contact or obstacle recovery paths.
	var physical_loop: bool=course.call("loop_world_near",previous_pos,next_pos,32.0)
	var route_loop: bool=course.call("near_loop",old_s,30.0)
	if physical_loop or route_loop or (loop_flight_guard and bool(course.call("loop_world_near",previous_pos,next_pos,65.0))):
		loop_flight_guard=true
		_resolve_loop_flight(course,previous_pos,next_pos,old_s,predicted_s,delta)
		return
	loop_flight_guard=false
	# Obstacles stop the motion before surface landing can skip past them.
	var obstacle_projection: Vector3 = course.call("project_position",next_pos,predicted_s)
	var obstacle_clear0: float = course.call("surface_clearance",old_projection.x,old_projection.y,old_projection.z,1)
	var obstacle_clear1: float = course.call("surface_clearance",obstacle_projection.x,obstacle_projection.y,obstacle_projection.z,1)
	if (obstacle_clear0 >= -0.15 or obstacle_clear1 >= -0.15) and str(course.call("section_name",old_projection.x))!="LOOP ROUTE" and str(course.call("section_name",obstacle_projection.x))!="LOOP ROUTE":
		var obstacle: Dictionary = course.call("first_obstacle_contact",old_projection.x,obstacle_projection.x,old_projection.y,obstacle_projection.y,obstacle_clear0,obstacle_clear1,1.7)
		if not obstacle.is_empty():
			_obstacle_rebound(course,obstacle,old_projection.x,obstacle_projection.x,old_projection.y,obstacle_projection.y,obstacle_clear0,obstacle_clear1)
			return
	var stacked_contact:bool=str(course.call("section_name",old_projection.x))=="STACKED ROUTES" or str(course.call("section_name",obstacle_projection.x))=="STACKED ROUTES"
	if stacked_contact:
		var deck_hit:=_stacked_sweep(course,previous_pos,next_pos,old_s,predicted_s)
		if not deck_hit.is_empty():
			var hit_s:float=deck_hit["s"]
			var hit_lane:float=deck_hit["lane"]
			var hit_side:int=deck_hit["side"]
			var hit_face:Transform3D=course.call("surface_frame",hit_s,hit_lane,hit_side)
			if hit_face.basis.y.y>0.55 or _magnetic_face(course,hit_s,hit_lane,hit_face):
				_attach_magnetic_face(course,hit_s,hit_lane,hit_side,hit_face)
				return
			# Stop against the actual underside, not a different deck.
			next_pos=previous_pos.lerp(next_pos,float(deck_hit["fraction"]))+hit_face.basis.y*0.10
			air_velocity-=hit_face.basis.y*minf(0.0,air_velocity.dot(hit_face.basis.y))*1.25
	if not stacked_contact and _recover_floor_contact(course,previous_pos,next_pos,old_s,predicted_s):
		return
	if not stacked_contact and absf(obstacle_projection.z)<3.5 and _recover_bank_contact(course,previous_pos,next_pos,predicted_s):
		return
	var body_contact:Dictionary={} if stacked_contact else _body_sweep(course,previous_pos,next_pos,old_s,predicted_s)
	if not body_contact.is_empty():
		var normal: Vector3 = body_contact["normal"]
		# Stop at first impact and gently deflect away from the surface,
		# rather than allowing the feet to tunnel across the slab later.
		next_pos = previous_pos.lerp(next_pos, float(body_contact["fraction"])) + normal * 0.08
		var incoming := air_velocity.dot(normal)
		var hit_s:float=body_contact["s"]
		var hit_lane:float=body_contact["lane"]
		var hit_side:int=body_contact["side"]
		var hit_face:Transform3D=course.call("surface_frame",hit_s,hit_lane,hit_side)
		# A swept torso/head hit is a legitimate contact on a rideable
		# wall or ceiling, even if the airborne rider is upright.
		if _magnetic_face(course,hit_s,hit_lane,hit_face):
			_attach_magnetic_face(course,hit_s,hit_lane,hit_side,hit_face)
			return
		# A torso corner can touch first during a normal landing on a
		# slope. In that case settle the feet onto the same face instead
		# of repeatedly bouncing. Head-first impacts still deflect.
		var contact: Vector3 = course.call("project_position", next_pos, predicted_s)
		var recovery_face: Transform3D=course.call("surface_frame",contact.x,contact.y,int(body_contact["side"]))
		var recovery_contact := recover_air_roll and normal.y > 0.55 and air_basis.y.dot(normal) > -0.15
		if (air_basis.y.dot(normal) > 0.55 or recovery_contact) and bool(course.call("support_at", contact.x, contact.y)) and incoming < 0.0 and str(course.call("section_name",contact.x))!="LOOP ROUTE" and next_pos.distance_to(recovery_face.origin)<2.0:
			distance = contact.x
			lane = contact.y
			surface_side = int(body_contact["side"])
			var landing_frame: Transform3D = course.call("surface_frame", distance, lane, surface_side)
			_apply_landing_result(landing_frame)
			lateral_speed = air_velocity.dot(landing_frame.basis.x) * float(surface_side)
			_finish_landing(course)
			return
		if incoming < 0.0:
			air_velocity -= normal * incoming * 1.2
			speed = landing_speed(speed, -incoming)
		else:
			air_velocity += normal * 0.5
	var projected: Vector3 = course.call("project_position", next_pos, predicted_s)
	distance = projected.x
	lane = projected.y
	height = projected.z
	var new_frame: Transform3D = course.call("sample", distance)
	var limit: float = course.call("half_width_at", distance)
	vertical_speed = air_velocity.dot(new_frame.basis.y)
	# Both faces are rideable. Check for entry from the outside of either
	# face, never teleport across the slab or attach to its interior.
	for side: int in [1, -1]:
		var old_gap: float = course.call("surface_clearance", old_projection.x, old_projection.y, old_height, side)
		var new_gap: float = course.call("surface_clearance", distance, lane, height, side)
		var face: Transform3D = course.call("surface_frame", distance, lane, side)
		# A crossing at the beginning of the step is not a landing if the
		# player has already moved past the edge by the end of that step.
		# Keep both face checks, but require support under the new position.
		if stacked_contact or not body_contact.is_empty() or str(course.call("section_name",old_projection.x))=="LOOP ROUTE" or str(course.call("section_name",distance))=="LOOP ROUTE" or not bool(course.call("support_at", distance, lane)) or old_gap < -0.025 or new_gap > 0.0 or new_gap >= old_gap:
			continue
		# The signed gap is relative to the rotating surface; a positive
		# world-space normal velocity does not rule out a collision.
		var fraction := clampf(old_gap / maxf(old_gap - new_gap, 0.0001), 0.0, 1.0)
		var hit_pos := previous_pos.lerp(next_pos, fraction)
		var hit: Vector3 = course.call("project_position", hit_pos, lerpf(old_s, distance, fraction))
		if not bool(course.call("support_at", hit.x, hit.y)):
			continue
		var landing_frame: Transform3D = course.call("surface_frame", hit.x, hit.y, side)
		if str(course.call("section_name",hit.x))=="LOOP ROUTE" or hit_pos.distance_to(landing_frame.origin)>1.5:
			continue
		if _magnetic_face(course,hit.x,hit.y,landing_frame):
			_attach_magnetic_face(course,hit.x,hit.y,side,landing_frame)
			break
		var recovery_landing := recover_air_roll and landing_frame.basis.y.y > 0.55 and air_basis.y.dot(landing_frame.basis.y) > -0.15 and air_velocity.dot(landing_frame.basis.y) < 0.0
		if air_basis.y.dot(landing_frame.basis.y) < 0.25 and not recovery_landing:
			# The bank swept into the runner sideways or head-first. Keep
			# the whole body outside the contacted face rather than snapping
			# to the other side of the road.
			var normal := landing_frame.basis.y
			var push := 0.08
			for probe in range(2):
				push = maxf(push, _body_support(normal, air_basis, probe) - _body_offset(air_basis, probe).dot(normal) + 0.08)
			next_pos = landing_frame.origin + normal * push
			var incoming := air_velocity.dot(normal)
			air_velocity += normal * maxf(0.5, -incoming * 1.2)
			projected = course.call("project_position", next_pos, hit.x)
			distance = projected.x
			lane = projected.y
			height = projected.z
			break
		distance = hit.x
		lane = hit.y
		surface_side = side
		_apply_landing_result(landing_frame)
		lateral_speed = air_velocity.dot(landing_frame.basis.x) * float(surface_side)
		_finish_landing(course)
		break
	# If a projected crossing misses the actual edge, keep moving freely.
	if not grounded:
		transform = Transform3D(air_basis, next_pos)
		speed = maxf(0.0, speed - AIR_DRAG * delta)
		_check_fall(course,next_pos,Vector3(distance,lane,height),delta)
	if (grounded and surface_side > 0) or (not grounded and (old_height >= 0.0 or height >= 0.0)):
		var old_clear: float = course.call("surface_clearance", old_s, old_lane, old_height, 1)
		var new_clear: float = course.call("surface_clearance", distance, lane, height, 1) if not grounded else 0.0
		_reward_gates(course, old_s, old_lane, old_clear, new_clear)

func tick(delta: float, course: Node3D, modifier: Dictionary = {}, song_time: float = 0.0) -> void:
	if fallen:
		return
	# Ground adhesion is authoritative; legacy replay/input state cannot launch the bike.
	grounded = true
	height = 0.0
	vertical_speed = 0.0
	air_velocity = Vector3.ZERO
	air_time = 0.0
	diving = false
	touch_dive = false
	double_jump_available = false
	queued_jump = false
	jump_held = false
	kickflip_progress = 1.0
	var steer := touch_axis
	if key_down("left", [KEY_A, KEY_LEFT]):
		steer -= 1.0
	if key_down("right", [KEY_D, KEY_RIGHT]):
		steer += 1.0
	steer = clampf(steer + _pad_steer(), -1.0, 1.0)
	var drift_input := float(key_down("drift_right",[KEY_E]))-float(key_down("drift_left",[KEY_Q]))
	drift_amount = move_toward(drift_amount,drift_input if grounded else 0.0,delta*6.5)
	var slide := _slide_input()
	landing_timer = maxf(0.0, landing_timer - delta)
	if grounded:
		landing_blend = maxf(0.0, landing_blend - delta)
	hit_timer = maxf(0.0, hit_timer - delta)
	gate_timer = maxf(0.0, gate_timer - delta)
	loop_reward_timer = maxf(0.0,loop_reward_timer-delta)
	landing_reward_timer = maxf(0.0, landing_reward_timer - delta)
	if grounded:
		var frame: Transform3D = course.call("surface_frame", distance, lane, surface_side)
		var grade := -frame.basis.z.y
		var section: String = course.call("section_name", distance)
		uphill = grade > 0.025
		if section=="LOOP ROUTE" and lane<0.0 and surface_side>0:
			var progress: float = course.call("loop_progress",distance)
			var loop_index: int = course.call("chunk_index_at",distance)
			if progress<0.24:
				active_loop=loop_index
			if progress>=0.78 and active_loop==loop_index and not rewarded_loops.has(loop_index):
				rewarded_loops[loop_index]=true
				speed+=24.0
				momentum_reserve=minf(RESERVE_MAX,momentum_reserve+12.0)
				loop_reward_timer=2.0
				active_loop=-1
		else:
			active_loop=-1
		# At a stall, the board's traction takes priority over wall drift.
		# Start moving along the track before lateral forces can push it off.
		if speed<MIN_SPEED:
			lateral_speed=0.0
			steering_heading=0.0
			drift_amount=0.0
		is_sliding = slide
		if slide:
			_banked_slide(grade, delta)
			speed += float(course.call("recovery_accel", distance, lane, surface_side)) * delta
		else:
			speed = step_speed(speed, grade, true, false, delta)
		speed += float(course.call("slipstream_accel", distance, lane, 0.0, surface_side)) * delta
		var old_s := distance
		var old_lane := lane
		var steering_factor := 0.95 if slide else 1.0
		var base_frame: Transform3D = course.call("sample", distance)
		var screen_right := (-base_frame.basis.z).cross(Vector3.UP).normalized()
		var screen_alignment := (frame.basis.x * float(surface_side)).dot(screen_right)
		# A/D moves in the visible horizontal direction where possible.
		# On a vertical wall retain the last mapping to avoid jitter.
		if absf(screen_alignment) > 0.18:
			screen_steer_sign = signf(screen_alignment)
		# A small gravity-driven drift makes vertical walls meaningfully
		# different from flat ground, while steering can counter it.
		var traction:=smoothstep(MIN_SPEED,MIN_SPEED+10.0,speed)
		var wall_drift: float=-frame.basis.x.y*float(surface_side)*5.0*traction
		# Input changes heading; the board and rider turn with it.
		# At high speed limit lateral travel, not the steering response.
		var max_angle := minf(0.83,asin(clampf(82.0/maxf(speed,MIN_SPEED),0.0,1.0)))
		var control := SongModifiers.steering(modifier,song_time,steer*screen_steer_sign,frame.basis.x.y)
		var modified_steer := clampf(control.x/SongModifiers.STEER_SPEED,-1.0,1.0)
		var desired := modified_steer*max_angle*steering_factor*traction
		var response := 9.0*clampf(control.y/SongModifiers.STEER_RESPONSE,0.30,1.35)
		var ahead := distance + maxf(12.0,speed*0.65)
		var guided_ahead: float = course.call("guided_fork_lane",ahead,lane,lane,steer*screen_steer_sign)
		if absf(guided_ahead-lane) > 0.01:
			var guide_angle := clampf(atan2(guided_ahead-lane,maxf(6.0,speed*0.35)),-max_angle,max_angle)
			if absf(guide_angle) > absf(desired) or guide_angle*desired < 0.0:
				desired = guide_angle
		var initial_heading := steering_heading if absf(drift_amount)>0.01 else asin(clampf(lateral_speed/maxf(speed,MIN_SPEED),-0.95,0.95))
		steering_heading = move_toward(initial_heading,desired,delta*response)
		var drift_velocity := drift_amount*screen_steer_sign*minf(38.0,speed*0.70)*traction
		lateral_speed = clampf(speed*sin(steering_heading)+drift_velocity,-speed*0.90,speed*0.90)+wall_drift
		var forward_speed := sqrt(maxf(0.0,speed*speed-pow(lateral_speed-wall_drift,2.0)))
		var route_metric: float=course.call("loop_metric",distance,lane) if section=="LOOP ROUTE" else 1.0
		var next_s := distance + forward_speed*delta/route_metric
		var next_lane := lane+lateral_speed*delta
		course.call("stream",next_s,speed)
		next_lane=float(course.call("wrap_pipe_lane",next_s,next_lane))
		# The gold-marked inside rail gently catches missed fork entries
		# or an inward carve. It never catches the outer track edge.
		var guided_lane: float = course.call("guided_fork_lane",next_s,lane,next_lane,steer*screen_steer_sign)
		if absf(guided_lane-next_lane) > 0.001:
			next_lane = guided_lane
			lateral_speed = 0.0
			steering_heading = 0.0
		var edge: float = course.call("half_width_at",next_s)
		if not bool(course.call("is_closed_pipe",next_s)):
			var bounded := clampf(next_lane,-edge+0.10,edge-0.10)
			if absf(bounded-next_lane)>0.001:
				lateral_speed = 0.0
				steering_heading = 0.0
			next_lane = bounded
		var obstacle: Dictionary = course.call("first_obstacle_contact",old_s,next_s,old_lane,next_lane,0.0,0.0,0.95 if slide else 1.7) if surface_side > 0 else {}
		if not obstacle.is_empty():
			_obstacle_rebound(course,obstacle,old_s,next_s,old_lane,next_lane,0.0,0.0)
			_update_rider_animation(delta)
			return
		# Never advance to unsupported geometry. Hold the last valid contact
		# if a route seam is encountered; steering can recover on the next tick.
		if bool(course.call("support_at", next_s, next_lane)):
			distance = next_s
			lane = next_lane
			if surface_side > 0:
				_reward_gates(course, old_s, old_lane, 0.0, 0.0)
		else:
			speed = maxf(MIN_SPEED, speed * 0.90)
			lateral_speed = 0.0
			steering_heading = 0.0
		sync_pose(course)
	avatar.scale.y = lerpf(avatar.scale.y, 0.55 if is_sliding else 1.0, minf(delta * 12.0, 1.0))
	_update_rider_animation(delta)

func _loop_flight_contact(course: Node3D, from_pos: Vector3, to_pos: Vector3) -> Dictionary:
	var best: Dictionary={}
	var earliest:=2.0
	# Feet and forward/side extremities of torso/head, not only centers.
	# Sweeps use the same exact surface cells as the visible loop.
	var offsets: Array[Vector3]=[Vector3.ZERO,_body_offset(air_basis,0),_body_offset(air_basis,1)]
	var motion:=to_pos-from_pos
	if motion.length_squared()>0.000001:
		var forward:=motion.normalized()
		for probe in range(2):
			offsets.append(_body_offset(air_basis,probe)+forward*_body_support(forward,air_basis,probe))
	for i in range(offsets.size()):
		var hit: Dictionary=course.call("loop_mesh_sweep",from_pos+offsets[i],to_pos+offsets[i],true)
		if hit.is_empty() or float(hit["fraction"])>=earliest:
			continue
		earliest=float(hit["fraction"])
		best=hit
		best["probe"]=-1 if i==0 else i-1
	return best

func on_loop_surface() -> bool:
	return grounded and is_instance_valid(rider_course) and str(rider_course.call("section_name",distance))=="LOOP ROUTE"

# Exact mesh-only collision corridor. A miss always continues ballistic
# motion; a physical hit is the only way to attach to a different arm.
func _resolve_loop_flight(course: Node3D, previous: Vector3, next: Vector3, old_s: float, predicted_s: float, delta: float) -> void:
	var hit:=_loop_flight_contact(course,previous,next)
	if not hit.is_empty():
		var face: Transform3D=hit["frame"]
		var normal:=face.basis.y
		var at: float=hit["s"]
		var across: float=hit["lane"]
		var side: int=hit["side"]
		var collision_pos:=previous.lerp(next,float(hit["fraction"]))
		var alignment:=air_basis.y.dot(normal)
		var incoming:=air_velocity.dot(normal)
		var attachment: Transform3D=course.call("surface_frame",at,across,side)
		# A supported, wheel-first hit can settle onto the exact same
		# face. Reject mesh/analytic disagreements or reverse-facing hits.
		if int(hit["probe"])<0 and alignment>0.25 and incoming<0.0 and collision_pos.distance_to(attachment.origin)<0.85 and bool(course.call("support_at",at,across)):
			_attach_magnetic_face(course,at,across,side,attachment)
			return
		var push:=0.055
		for probe in range(2):
			push=maxf(push,_body_support(normal,air_basis,probe)-_body_offset(air_basis,probe).dot(normal)+0.055)
		var gap: float=(collision_pos-face.origin).dot(normal)
		# Resolve locally at the swept center, never at another track point.
		next=collision_pos+normal*clampf(push-gap,0.055,2.4)
		air_velocity-=normal*minf(0.0,incoming)*1.12
		fall_grace=0.0
	# Progress can move only by the distance the rider physically travels.
	# Do not use an ambiguous nearby arm to rewind or skip a whole loop.
	var projected: Vector3=course.call("project_position",next,predicted_s)
	var travel_limit:=maxf(0.35,previous.distance_to(next)*2.5+0.15)
	distance=clampf(projected.x,maxf(0.0,old_s-travel_limit),old_s+travel_limit)
	if not bool(course.call("has_distance",distance)):
		distance=old_s
	var frame: Transform3D=course.call("sample",distance)
	var local:=next-frame.origin
	lane=local.dot(frame.basis.x)
	if str(course.call("section_name",distance))=="LOOP ROUTE":
		# Preserve the local lane estimate on the known arm; its position
		# must never be used to move an airborne rider.
		lane=clampf(projected.y,-float(course.call("half_width_at",distance))-20.0,float(course.call("half_width_at",distance))+20.0)
	height=local.dot(frame.basis.y)
	vertical_speed=air_velocity.dot(frame.basis.y)
	transform=Transform3D(air_basis,next)
	speed=maxf(0.0,speed-AIR_DRAG*delta)
	_check_fall(course,next,Vector3(distance,lane,height),delta)

# Lunar flight is world-space. The song still controls progress along the
# route, but altitude, angular attitude and horizontal inertia are independent
# of the surface underneath the bike.
static func lunar_launch_speed(v: float, approach_grade: float, curvature: float) -> float:
	return clampf(5.5+maxf(0.0,v)*0.025+maxf(0.0,approach_grade)*18.0+maxf(0.0,curvature)*26.0,6.0,19.0)

func _begin_lunar_flight(frame: Transform3D, route_velocity: Vector3, impulse: float) -> void:
	lunar_flight = true
	grounded = false
	air_time = 0.0
	landing_blend = 0.0
	height = 0.0
	vertical_speed = impulse
	air_basis = transform.basis.orthonormalized()
	air_velocity = Vector3(route_velocity.x,impulse,route_velocity.z)
	position = frame.origin+Vector3.UP*0.045
	avatar.position = Vector3.ZERO
	is_sliding = false

# Integrate genuine ballistic altitude. Horizontal guidance preserves the
# audio-clock route, while retaining velocity through bends and lane changes.
# Never rotate the airborne rider with the road normal or add ground altitude
# to the trajectory; the road only affects guidance and landing contact.
func _step_lunar_flight(delta: float, old_frame: Transform3D, next_frame: Transform3D) -> bool:
	if delta<=0.0:
		return false
	air_time += delta
	var route_velocity := (next_frame.origin-old_frame.origin)/delta
	route_velocity.y = 0.0
	var correction := next_frame.origin-(position+route_velocity*delta)
	correction.y = 0.0
	correction = correction.limit_length(18.0)
	var desired := route_velocity+correction*LUNAR_GUIDANCE
	var horizontal := Vector3(air_velocity.x,0.0,air_velocity.z)
	horizontal = horizontal.lerp(desired,1.0-exp(-delta*LUNAR_GUIDANCE))
	var previous_y := air_velocity.y
	air_velocity = Vector3(horizontal.x,previous_y-LUNAR_GRAVITY*delta,horizontal.z)
	var next_position := position+Vector3(horizontal.x*delta,(previous_y+air_velocity.y)*0.5*delta,horizontal.z*delta)
	var forward := Vector3(horizontal.x,0.0,horizontal.z)
	if forward.length_squared()>0.01:
		# Upright in world space, with a gentle pitch from the actual trajectory.
		var pitch := clampf(air_velocity.y/maxf(40.0,horizontal.length()),-0.22,0.22)
		forward = (forward.normalized()+Vector3.UP*pitch).normalized()
		var goal := Basis.looking_at(forward,Vector3.UP)
		air_basis = air_basis.slerp(goal,1.0-exp(-delta*3.8)).orthonormalized()
	transform = Transform3D(air_basis,next_position)
	vertical_speed = air_velocity.y
	var clearance := (next_position-next_frame.origin).dot(next_frame.basis.y)
	height = maxf(0.0,clearance)
	# A rising or banked road may meet the rider before the flat-ground
	# ballistic apex/landing time; touchdown uses the actual riding face.
	return clearance<=0.0 and air_time>0.035

func tick_song(delta: float, course: Node3D, target_s: float, fixed_speed: float, modifier: Dictionary = {}, song_time: float = 0.0, maneuverability: float = 1.0, scripted_lift: float = -1.0) -> void:
	speed = fixed_speed
	var section: String = course.call("section_name",distance)
	var fixed_surface := LevelLoop.is_required(section) or QueenAscent.is_section(section)
	var was_scripted := score_airborne
	score_airborne = scripted_lift >= 0.0
	var scripted_contact := was_scripted and not score_airborne
	var inherited_height := height if was_scripted else 0.0
	var lunar := not score_airborne and not fixed_surface and str(modifier.get("steering","")) == "lunar"
	if not lunar and not score_airborne:
		grounded = true
		lunar_flight = false
		height = 0.0
		vertical_speed = 0.0
		air_velocity = Vector3.ZERO
		air_time = 0.0
	if score_airborne:
		grounded = false
		lunar_flight = false
	surface_side = 1
	diving = false
	landing_timer = maxf(0.0,landing_timer-delta)
	landing_blend = maxf(0.0,landing_blend-delta)
	is_sliding = _slide_input() and grounded
	var steer := touch_axis
	if key_down("left", [KEY_A, KEY_LEFT]):
		steer -= 1.0
	if key_down("right", [KEY_D, KEY_RIGHT]):
		steer += 1.0
	steer = clampf(steer + _pad_steer(), -1.0, 1.0)
	var frame: Transform3D = course.call("surface_frame", distance, lane, 1)
	var base: Transform3D = course.call("sample", distance)
	var screen_right := (-base.basis.z).cross(Vector3.UP).normalized()
	var alignment := frame.basis.x.dot(screen_right)
	if fixed_surface:
		# Vertical set-piece cameras use track-right, unlike the ordinary
		# world-horizontal convention which reverses on an inverted loop.
		screen_steer_sign = 1.0
	elif absf(alignment) > 0.18:
		screen_steer_sign = signf(alignment)
	# Airborne steering does not inherit the bank's lateral pull.
	var control: Vector2 = SongModifiers.steering(modifier,song_time,steer*screen_steer_sign,frame.basis.x.y if grounded else 0.0)
	var handling := clampf(maneuverability,1.0,2.0)
	lateral_speed = move_toward(lateral_speed, control.x*handling, delta * control.y*handling)
	steering_heading = atan2(lateral_speed,maxf(fixed_speed,1.0))
	var next_s := maxf(distance, target_s)
	var old_shift: Vector3 = course.get("origin_shift")
	course.call("stream", next_s, fixed_speed)
	var shift_delta: Vector3 = Vector3(course.get("origin_shift"))-old_shift
	# Stream can rebase the entire road; move the free body by the same amount.
	frame.origin -= shift_delta
	position -= shift_delta
	var edge: float = course.call("half_width_at", next_s)
	var next_lane := clampf(lane + lateral_speed * delta, -edge + 1.0, edge - 1.0)
	# Campaign progression is locked to the recording, but the fork's
	# physical support must use the same guided lane as Endless.
	# A rider selecting neither branch naturally takes the right bypass.
	var guide: float = course.call("guided_fork_lane",next_s,lane,next_lane,steer*screen_steer_sign)
	if absf(guide-next_lane)>0.001:
		next_lane = guide
		lateral_speed = 0.0
		steering_heading = 0.0
	next_lane = float(course.call("wrap_pipe_lane",next_s,next_lane))
	if next_lane <= -edge+1.01 or next_lane >= edge-1.01:
		lateral_speed = 0.0
	var old_height := inherited_height if was_scripted else height
	var old_collision_lane := lane
	var collision_lane := next_lane
	var touchdown := scripted_contact
	if score_airborne:
		var airborne_road: Transform3D = course.call("surface_frame",next_s,next_lane,1)
		height = scripted_lift
		vertical_speed = (height-inherited_height)/maxf(delta,.0001) if was_scripted else 0.0
		air_time = (air_time if was_scripted else 0.0)+delta
		air_basis = airborne_road.basis.rotated(airborne_road.basis.y,-steering_heading).orthonormalized()
		air_velocity = -air_basis.z*fixed_speed+air_basis.y*vertical_speed
		transform = Transform3D(air_basis,airborne_road.origin+airborne_road.basis.y*height)
	if lunar and delta>0.0:
		var next_frame: Transform3D = course.call("surface_frame",next_s,next_lane,1)
		if lunar_flight:
			old_collision_lane = clampf(lane+(position-frame.origin).dot(frame.basis.x),-edge,edge)
		var crest := -frame.basis.z.y > 0.02 and -next_frame.basis.z.y <= 0.02
		if grounded and landing_timer<=0.0 and crest and next_s>distance:
			var approach: Transform3D = course.call("surface_frame",maxf(0.0,distance-maxf(8.0,fixed_speed*0.20)),lane,1)
			var grade := maxf(0.0,-approach.basis.z.y)
			var curvature := maxf(0.0,-frame.basis.z.y+next_frame.basis.z.y)*60.0/maxf(1.0,next_s-distance)
			var impulse := lunar_launch_speed(fixed_speed,grade,curvature)
			_begin_lunar_flight(frame,(next_frame.origin-frame.origin)/delta,impulse)
		if lunar_flight:
			touchdown = _step_lunar_flight(delta,frame,next_frame)
			collision_lane = clampf(next_lane+(position-next_frame.origin).dot(next_frame.basis.x),-edge,edge)
			if touchdown:
				height = 0.0
				next_lane = clampf(collision_lane,-edge+1.0,edge-1.0)
	hit_timer = maxf(0.0, hit_timer - delta)
	gate_timer = maxf(0.0, gate_timer - delta)
	var collisions: int = course.call("swept_obstacles", distance, next_s, old_collision_lane, collision_lane, old_height, height, 0.95 if is_sliding else 1.7)
	if collisions > 0:
		hits += collisions
		hit_timer = 0.35
	var passed: int = course.call("collect_clean_gates", distance, next_s, old_collision_lane, collision_lane, old_height, height)
	if passed > 0:
		clean_gates += passed
		gate_timer = 0.8
	distance = next_s
	lane = next_lane
	if touchdown:
		lunar_flight = false
		_finish_landing(course)
		if scripted_contact:
			rider_impact = 1.0
	elif grounded:
		sync_pose(course)
	avatar.position = Vector3.ZERO
	avatar.scale.y = lerpf(avatar.scale.y, 0.55 if is_sliding else 1.0, minf(delta * 12.0, 1.0))
	_update_rider_animation(delta)
