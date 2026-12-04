extends Node3D
## A purely scenic, clock-authored pair of oversized Vegas machines.
const BEGIN := 52.8
const END := 57.2
const LAST_STOP := 55.25
const PLACEMENT_TIME := 57.85
const LEAD := 18.0
const EDGE_CLEARANCE := 57.0
const REEL_SPACING := 13.8
const REEL_HEIGHT := 48.0
const REEL_FRONT := 12.15
const REEL_DIGIT_GAP := 9.4
const STOP_TIMES := [54.43, 54.84, LAST_STOP]
const GOLD := Color("#ffe281")
const SCARLET := Color("#ff7979")
const PAPER := Color("#fff4d5")
const MUTED := Color("#9387b2")

var machines: Array[Node3D] = []
var reels: Array[Array] = []
var marquee: Array[Label3D] = []
var results: Array[Label3D] = []
var lamp_materials: Array[StandardMaterial3D] = []
var visual_anchor := 0.0
var trim := StandardMaterial3D.new()
var dark := StandardMaterial3D.new()
var black := StandardMaterial3D.new()

func _ready() -> void:
	top_level = true
	_initialize_paint(trim,Color("#dca459"))
	_initialize_paint(dark,Color("#352742"))
	_initialize_paint(black,Color("#0d0c22"))
	for side_index in range(2):
		_create_machine(side_index)
	reset_view()

func _initialize_paint(material: StandardMaterial3D,tint: Color) -> void:
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint

func _paint(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	_initialize_paint(material,tint)
	return material

func _place(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, material: Material) -> void:
	var prop := MeshInstance3D.new()
	prop.mesh = mesh
	prop.material_override = material
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.position = at
	parent.add_child(prop)

func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_place(parent,mesh,at,material)

func _label(parent: Node3D, text: String, at: Vector3, size: float, tint: Color) -> Label3D:
	var sign := Label3D.new()
	sign.font_size = 88
	sign.pixel_size = size / 88.0
	sign.outline_size = 8
	sign.outline_modulate = Color("#171025")
	sign.modulate = tint
	sign.text = text
	sign.position = at
	parent.add_child(sign)
	return sign

func _create_machine(side_index: int) -> void:
	var sign_side := -1.0 if side_index == 0 else 1.0
	var neon := _paint(Color("#a86ae5") if side_index == 0 else Color("#61d2c8"))
	var lamp := _paint(Color("#6e5979"))
	lamp_materials.append(lamp)
	var shell := Node3D.new()
	shell.name = "VegasLeftMachine" if side_index == 0 else "VegasRightMachine"
	add_child(shell)
	machines.append(shell)
	_box(shell,Vector3(0.0,4.0,0.0),Vector3(66.0,8.0,32.0),dark)
	_box(shell,Vector3(0.0,38.0,-2.0),Vector3(61.0,63.0,25.0),dark)
	_box(shell,Vector3(0.0,48.0,9.0),Vector3(56.0,34.0,5.0),trim)
	_box(shell,Vector3(0.0,24.0,9.0),Vector3(46.0,17.0,6.4),black)
	_box(shell,Vector3(0.0,20.0,13.0),Vector3(38.0,1.1,1.5),neon)
	_box(shell,Vector3(0.0,75.0,1.0),Vector3(57.0,22.0,21.0),trim)
	_box(shell,Vector3(0.0,75.0,12.0),Vector3(51.0,16.0,2.0),black)
	_box(shell,Vector3(0.0,87.0,1.0),Vector3(48.0,3.0,18.0),neon)
	for side in [-1.0,1.0]:
		_box(shell,Vector3(side*28.9,48.0,11.6),Vector3(1.4,32.0,1.6),neon)
		_box(shell,Vector3(side*25.7,75.0,13.0),Vector3(1.4,18.0,1.2),lamp)
	_box(shell,Vector3(sign_side*34.0,35.0,0.0),Vector3(3.9,26.0,4.0),trim)
	var knob := SphereMesh.new()
	knob.radius = 4.7
	knob.height = 9.4
	knob.radial_segments = 12
	knob.rings = 6
	_place(shell,knob,Vector3(sign_side*34.0,50.0,0.0),lamp)
	marquee.append(_label(shell,"VEGAS",Vector3(0.0,75.0,13.4),12.6,GOLD))
	results.append(_label(shell,"ROLLING",Vector3(0.0,25.8,12.4),7.25,MUTED))
	var side_reels: Array = []
	for j in range(3):
		var x := (float(j)-1.0)*REEL_SPACING
		_box(shell,Vector3(x,REEL_HEIGHT,11.8),Vector3(12.6,29.1,0.50),black)
		var display: Array[Label3D] = []
		for row in range(3):
			var delta := float(row-1)*REEL_DIGIT_GAP
			display.append(_label(shell,"0",Vector3(x,REEL_HEIGHT+delta,REEL_FRONT),14.6 if row == 1 else 7.0,PAPER if row == 1 else MUTED))
		side_reels.append(display)
	reels.append(side_reels)

func reset_view() -> void:
	hide()

func update_scene(course: Node3D, distance: float, t: float, active: bool, left_wins: bool) -> void:
	if not active or not is_instance_valid(course) or t < BEGIN or t >= END:
		reset_view()
		return
	# Invert the rider's recording-distance integral to recover pre-roll, so
	# the pair are world-anchored through starts, rebases and replay seeking.
	var timeline: float = course.call("song_time_at",distance)
	var intro := snappedf(timeline-t,0.001)
	visual_anchor = float(course.call("song_distance_at",PLACEMENT_TIME+intro))+LEAD
	if not bool(course.call("has_distance",visual_anchor)):
		reset_view()
		return
	var half: float = course.call("half_width_at",visual_anchor)
	for side_index in range(2):
		var side := -1.0 if side_index==0 else 1.0
		var frame: Transform3D = course.call("surface_frame",visual_anchor,half*side)
		frame.origin += frame.basis.x*side*EDGE_CLEARANCE + frame.basis.y*0.55
		# Toe in slightly, but continue to face the rider's approach (-Z).
		frame.basis = frame.basis.rotated(frame.basis.y,-side*0.16)
		machines[side_index].global_transform = frame
		var wins := left_wins == (side_index == 0)
		_set_reels(side_index,t,wins)
	show()

static func _digit_pose(t: float,side: int,reel: int,result: int) -> Vector3:
	var until := float(STOP_TIMES[reel])
	if t >= until:
		return Vector3(float(result),0.0,1.0)
	var u := clampf((t-BEGIN)/(until-BEGIN),0.0,1.0)
	var turns := (42.0+float(reel)*7.0+float(side)*5.0)*(1.0-pow(1.0-u,1.60))
	var advance := floori(turns)
	return Vector3(float(posmod(advance*(1 if reel==1 else 3)+2*side+reel,10)),turns-float(advance),0.0)

func _set_reels(side: int,t: float,wins: bool) -> void:
	var result := 7 if wins else 6
	var settled := t >= LAST_STOP
	var color := GOLD if wins else SCARLET
	var status := ("JACKPOT" if wins else "BUST") if settled else "ROLLING"
	if results[side].text != status:
		results[side].text = status
	results[side].modulate = color if settled else MUTED
	marquee[side].modulate = color if settled else GOLD
	lamp_materials[side].albedo_color = color if settled else Color("#6e5979")
	for j in range(3):
		var pose := _digit_pose(t,side,j,result)
		var stopped := pose.z>0.5
		var display: Array = reels[side][j]
		for row in range(3):
			var sign := display[row] as Label3D
			var digit := str(posmod(int(pose.x)+row-1,10))
			if sign.text != digit:
				sign.text = digit
			sign.position.y = REEL_HEIGHT + float(row-1)*REEL_DIGIT_GAP - pose.y*3.3
			sign.modulate = (color if stopped else PAPER) if row==1 else MUTED
