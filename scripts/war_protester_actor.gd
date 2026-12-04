extends RefCounted
## Peaceful, stylized roadside demonstrator. Local -Z faces the reader.
const COATS := [Color("#81554f"), Color("#537675"), Color("#877346"), Color("#535d73")]
const SKIN := [Color("#b48465"), Color("#825440"), Color("#d5a584"), Color("#a77559")]
const PAPER := [Color("#c8b79d"), Color("#dfc7a3"), Color("#cdbda9"), Color("#bdbca7")]
const INK := Color("#374043")
const MESSAGES := ["", "PEACE", "A BETTER\nWAY", "LET US\nLIVE"]
static var _paint: Dictionary = {}
static var _cube := BoxMesh.new()
static var _sphere := SphereMesh.new()

static func _material(tint: Color) -> StandardMaterial3D:
	if not _paint.has(tint):
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_paint[tint] = m
	return _paint[tint]

static func _piece(parent: Node3D, point: Vector3, size: Vector3, color: Color, round_shape: bool = false) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = _sphere if round_shape else _cube
	shape.position = point
	shape.scale = size
	shape.material_override = _material(color)
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shape)
	return shape

static func _bone(part: Node3D, a: Vector3, b: Vector3, width: float) -> void:
	var offset := b-a
	part.position = (a+b)*.5
	part.basis = Basis(Quaternion(Vector3.UP,offset.normalized())).scaled_local(Vector3(width,offset.length()+.03,width))

static func _mark(sign: Node3D, a: Vector2, b: Vector2, stroke: float) -> void:
	var d := b-a
	var p := (a+b)*.5
	var line := _piece(sign,Vector3(p.x,p.y,-.043),Vector3(stroke,d.length()+.007,.012),INK)
	line.rotation.z = -atan2(d.x,d.y)

static func build(variant: int) -> Node3D:
	_sphere.radial_segments = 8
	_sphere.rings = 4
	var design := posmod(variant,4)
	var actor := Node3D.new()
	actor.name = "PeacefulProtester"
	var coat: Color = COATS[design]
	var skin: Color = SKIN[design]
	var boots := Color("#333a41")
	var figure := Node3D.new()
	actor.add_child(figure)
	_piece(figure,Vector3(0,1.19,0),Vector3(.52,.60,.32),coat)
	_piece(figure,Vector3(0,1.50,0),Vector3(.35,.12,.32),coat.lightened(.17))
	_piece(figure,Vector3(0,1.69,-.036),Vector3(.31,.37,.30),skin,true)
	_piece(figure,Vector3(0,1.79,.02),Vector3(.32,.23,.31),[boots,Color("#69483b"),coat.darkened(.22),boots][design],true)
	_piece(figure,Vector3(0,1.66,-.186),Vector3(.066,.080,.064),skin.lightened(.12),true)
	for side: float in [-1.0,1.0]:
		_piece(actor,Vector3(side*.147,.53,.018*side),Vector3(.19,.85,.23),coat.darkened(.23))
		_piece(actor,Vector3(side*.147,.10,-.055+.03*side),Vector3(.21,.20,.34),boots)
	var placard := Node3D.new()
	placard.name = "Placard"
	figure.add_child(placard)
	var width := .85 if design==0 else 1.02
	var high := .63 if design==2 else .56
	var w := Vector3(width,high,.072)
	_piece(placard,Vector3.ZERO,w,PAPER[design])
	_piece(placard,Vector3(0,-high*.5+.025,-.041),Vector3(width*.94,.016,.012),INK.lightened(.25))
	_piece(placard,Vector3(.03,-.37,.005),Vector3(.050,.69,.050),Color("#816958"))
	if design==0:
		for k in range(16):
			_mark(placard,Vector2.from_angle(TAU*k/16.0)*.198,Vector2.from_angle(TAU*(k+1)/16.0)*.198,.018)
		_mark(placard,Vector2(0,.2),Vector2(0,-.2),.020)
		_mark(placard,Vector2.ZERO,Vector2(-.14,-.14),.019)
		_mark(placard,Vector2.ZERO,Vector2(.14,-.14),.019)
	else:
		var label := Label3D.new()
		label.text = MESSAGES[design]
		label.font_size = 64
		label.pixel_size = .00225 if design!=1 else .0036
		label.outline_size = 0
		label.modulate = INK
		label.position.z = -.045
		label.rotation.y = PI
		placard.add_child(label)
	var arms: Array[Array] = []
	for side: float in [-1.0,1.0]:
		var sleeve := _piece(figure,Vector3.ZERO,Vector3.ONE,coat)
		var wrist := _piece(figure,Vector3.ZERO,Vector3.ONE,coat.darkened(.09))
		var palm := _piece(figure,Vector3.ZERO,Vector3(.105,.124,.101),skin,true)
		arms.append([side,sleeve,wrist,palm])
	actor.set_meta(&"demonstrator",figure)
	actor.set_meta(&"placard",placard)
	actor.set_meta(&"arms",arms)
	actor.set_meta(&"raised",design%2==0)
	pose(actor,0.0,float(design)*.19)
	return actor

static func pose(actor: Node3D,time: float,phase: float) -> void:
	var figure: Node3D = actor.get_meta(&"demonstrator")
	var placard: Node3D = actor.get_meta(&"placard")
	var raised: bool = actor.get_meta(&"raised")
	var beat := time*2.4+phase*TAU
	figure.rotation = Vector3(.014*cos(beat),.065*sin(beat*.73),.032*sin(beat))
	var reach := .065*sin(beat+.45)
	placard.position = Vector3(.033*cos(beat),2.12+reach if raised else 1.43+reach*.54,-.26 if raised else -.40)
	placard.rotation = Vector3(.065*cos(beat),.045*sin(beat),.069*sin(beat+1.1))
	for arm: Array in actor.get_meta(&"arms"):
		var side: float = arm[0]
		var shoulder := Vector3(side*.255,1.40,-.005)
		var palm := placard.transform*Vector3(side*.19,-.24,.018) if raised else placard.transform*Vector3(side*.31,-.14,.01)
		var elbow := shoulder.lerp(palm,.50)+Vector3(side*.135,-.10,.04)
		_bone(arm[1],shoulder,elbow,.143)
		_bone(arm[2],elbow,palm,.112)
		arm[3].position = palm
