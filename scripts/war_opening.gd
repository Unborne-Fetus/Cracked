extends RefCounted
## Original opening for the bundled Edwin Starr recording. Each side
## answers the other: early downbeats lean left, replies bank right.
const MODE := 24
const DRUM_STRAIGHT := "WAR DRUMROLL STRAIGHT"
const LEDGE_LANDING := "WAR LOWER DECK"
const RELEASE := 4.88
const FIRST_CALL := 4.94
const SLAM_DIVE := 5.86
const FIRST_HUH := 6.02
const DROP_HEIGHT := 50.0
const START := 6.85
const END := 22.60
const CALLS := [7.10,15.45]
const ANSWERS := [11.82,20.35]
const LEAD := .22
const HOLD := 1.28

static func reserve_drum_straight(sections: Array[Dictionary], pre: float) -> void:
	var lip := pre+RELEASE
	var revised: Array[Dictionary] = []
	var marked := false
	for section: Dictionary in sections:
		var start := float(section["start"])
		var finish := float(section["end"])
		if start-pre>=START-.001 or bool(section.get("checkpoint",false)):
			revised.append(section)
			continue
		section["kind"] = DRUM_STRAIGHT
		section["set_piece"] = "DRUMROLL STRAIGHT"
		if start<lip and finish>lip:
			var lower := section.duplicate(true)
			section["end"]=lip
			lower["start"]=lip
			lower["kind"]=LEDGE_LANDING
			lower["set_piece"]="LOWER DECK"
			revised.append(section)
			revised.append(lower)
			marked=true
		elif start>=lip and not marked:
			section["kind"]=LEDGE_LANDING
			section["set_piece"]="LOWER DECK"
			revised.append(section)
			marked=true
		else:
			revised.append(section)
	sections.assign(revised)

static func is_flat(kind: String) -> bool:
	return kind==DRUM_STRAIGHT or kind==LEDGE_LANDING

# The bike travels straight off the lip at the upper deck's altitude.
# The road has already dropped beneath it; there is no upward launch.
static func suspension(t: float) -> float:
	if t < RELEASE or t >= FIRST_HUH:
		return -1.0
	var fall := clampf((t-SLAM_DIVE)/(FIRST_HUH-SLAM_DIVE),0.0,1.0)
	return DROP_HEIGHT*(1.0-fall*fall)

static func ledge_face(frame: Transform3D, half: float) -> ArrayMesh:
	# A visible vertical edge, deliberately not a drivable surface.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.set_material(mat)
	for i in range(12):
		var left := lerpf(-half,half,float(i)/12.0)
		var right := lerpf(-half,half,float(i+1)/12.0)
		for h: Vector2 in [Vector2(0.0,DROP_HEIGHT-1.2),Vector2(DROP_HEIGHT-1.2,DROP_HEIGHT)]:
			var top := Color("#db723f") if h.x>0.0 else (Color("#3d3239") if i%2==0 else Color("#312a33"))
			var low := top.darkened(.46 if h.x<=0.0 else .08)
			for point: Vector2 in [Vector2(left,h.x),Vector2(right,h.x),Vector2(left,h.y),Vector2(left,h.y),Vector2(right,h.x),Vector2(right,h.y)]:
				mesh.set_color(top if point.y==h.y else low)
				mesh.add_vertex(frame.origin+frame.basis.x*point.x+Vector3.UP*point.y)
	return mesh.commit()

static func _accent(t: float, peak: float) -> float:
	return smoothstep(peak-LEAD,peak+.17,t)*(1.0-smoothstep(peak+.29,peak+HOLD,t))

static func lights(t: float) -> Vector2:
	if t<START or t>=END:
		return Vector2.ZERO
	var left := 0.0
	var right := 0.0
	for call_time: float in CALLS:
		left=maxf(left,_accent(t,call_time))
	for answer_time: float in ANSWERS:
		right=maxf(right,_accent(t,answer_time))
	return Vector2(left,right)

static func _frame(base: Basis,t: float) -> Basis:
	var pulses := lights(t)
	var turn := pulses.x-pulses.y
	var heading := base.rotated(Vector3.UP, .42*turn)
	var grade := -.13*pulses.x+.17*pulses.y
	return heading.rotated(heading.x,grade).rotated(-heading.z,-.28*turn).orthonormalized()

static func points(base: Basis, start: float, step: float, count: int, time_at: Callable, pre: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var origin := Vector3.ZERO
	for i in range(count+1):
		var at := float(time_at.call(start+float(i)*step))-pre
		result.append(Transform3D(_frame(base,at),origin))
		if i<count:
			var mid := float(time_at.call(start+(float(i)+.5)*step))-pre
			origin += -_frame(base,mid).z*step
	return result
