extends Node3D
## Anonymous roadside memorials, staged only under the three Undertaker lines.
const MODE := 24
const WINDOWS: Array[Vector2] = [Vector2(71.44,73.83),Vector2(115.75,117.99),Vector2(159.96,163.11)]
const FORMS := 4
const ROWS := 16
const BANDS := 2
const SPACING := 26.0
const MIN_AHEAD := 70.0
const SETBACK := 11.0
const MAX_STONES := ROWS*BANDS*2
var active_positions := PackedVector3Array()
var batches: Array[MultiMesh] = []

const PROFILES := [
	[Vector2(-.85,0),Vector2(.85,0),Vector2(.85,1.49),Vector2(.82,1.83),Vector2(.65,2.18),Vector2(.37,2.41),Vector2(0,2.51),Vector2(-.37,2.41),Vector2(-.65,2.18),Vector2(-.82,1.83),Vector2(-.85,1.49)],
	[Vector2(-1,0),Vector2(1,0),Vector2(1,1.58),Vector2(.67,1.58),Vector2(.67,1.96),Vector2(.35,1.96),Vector2(.35,2.26),Vector2(-.35,2.26),Vector2(-.35,1.96),Vector2(-.67,1.96),Vector2(-.67,1.58),Vector2(-1,1.58)],
	[Vector2(-.91,0),Vector2(.91,0),Vector2(.77,1.39),Vector2(.82,1.74),Vector2(.53,2.13),Vector2(.02,2.21),Vector2(-.22,2.10),Vector2(-.51,2.29),Vector2(-.82,2.06)],
	[Vector2(-.70,0),Vector2(.72,0),Vector2(.61,2.07),Vector2(.42,2.50),Vector2(0,2.86),Vector2(-.46,2.60),Vector2(-.69,2.14)],
]

func _ready() -> void:
	top_level = true
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for form in range(FORMS):
		var inst := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _make_stone(form)
		batch.instance_count = MAX_STONES
		batch.visible_instance_count = 0
		inst.multimesh = batch
		inst.material_override = mat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
		batches.append(batch)
	hide()

func _tri(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ink: Color) -> void:
	mesh.set_color(ink)
	mesh.add_vertex(a)
	mesh.set_color(ink)
	mesh.add_vertex(b)
	mesh.set_color(ink)
	mesh.add_vertex(c)

func _quad(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,ink: Color) -> void:
	_tri(mesh,a,b,c,ink)
	_tri(mesh,a,c,d,ink)

func _slab(mesh: SurfaceTool,poly: PackedVector2Array,depth: float,ink: Color) -> void:
	var faces := Geometry2D.triangulate_polygon(poly)
	for material_side: float in [-1.0,1.0]:
		var z := material_side*depth*.5
		var face_ink := ink if material_side>0.0 else ink.darkened(.32)
		for i in range(0,faces.size(),3):
			var a := poly[faces[i]]
			var b := poly[faces[i+1]]
			var c := poly[faces[i+2]]
			_tri(mesh,Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),Vector3(c.x,c.y,z),face_ink)
	for i in range(poly.size()):
		var a := poly[i]
		var b := poly[(i+1)%poly.size()]
		var low := depth*-.5
		var high := depth*.5
		var edge_ink := ink.lightened(.13) if b.x<a.x else ink.darkened(.25)
		_quad(mesh,Vector3(a.x,a.y,low),Vector3(a.x,a.y,high),Vector3(b.x,b.y,high),Vector3(b.x,b.y,low),edge_ink)

func _make_stone(form: int) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink: Color = [Color("#92a1a9"),Color("#9ca6a1"),Color("#929296"),Color("#b3a89a")][form]
	if form!=2:
		var foot := PackedVector2Array([Vector2(-1.06,0),Vector2(1.06,0),Vector2(.95,.22),Vector2(-.95,.22)])
		_slab(mesh,foot,1.02,ink.darkened(.36))
	_slab(mesh,PackedVector2Array(PROFILES[form]),.48,ink)
	# A dark plain inset and a few chisel marks, but no lettering or names.
	var plate := ink.darkened(.18)
	var z := .246
	_quad(mesh,Vector3(-.43,.7,z),Vector3(.43,.7,z),Vector3(.38,1.53,z),Vector3(-.38,1.53,z),plate)
	for i in range(3):
		var h := .88+float(i)*.16
		var extent := .25+float((i+form)%3)*.035
		_quad(mesh,Vector3(-extent,h,z+.008),Vector3(extent,h,z+.008),Vector3(extent,h+.035,z+.008),Vector3(-extent,h+.035,z+.008),plate.darkened(.14))
	return mesh.commit()

func update_scene(course: Node3D, score: Dictionary, distance: float, timeline: float) -> void:
	var t := timeline-float(score.get("pre",0.0))
	var active := false
	if int(score.get("mode",0))==MODE:
		for window: Vector2 in WINDOWS:
			if t>=window.x and t<window.y:
				active=true
				break
	active_positions.clear()
	if not active:
		hide()
		return
	var counts := PackedInt32Array([0,0,0,0])
	for shoulder in range(2):
		var side := -1.0 if shoulder==0 else 1.0
		for row in range(ROWS):
			for band in range(BANDS):
				var stagger := 10.0*float(band)+4.0*float(shoulder)
				var identifier := ceili((distance+MIN_AHEAD-stagger)/SPACING)+row
				var at := float(identifier)*SPACING+stagger
				if not bool(course.call("has_distance",at)):
					continue
				var width: float = course.call("half_width_at",at)
				var frame: Transform3D = course.call("surface_frame",at,side*width)
				var seed := posmod(identifier*17+37*shoulder+13*band,89)
				var form := posmod(seed+band,FORMS)
				var factor := 1.02+float(seed%19)*.058
				var place := frame.origin+frame.basis.x*side*(SETBACK+float(band)*10.0+float(seed%5)*.84)+frame.basis.y*.06
				var stance := frame.basis.rotated(frame.basis.y,PI*.64*side+float(seed%7-3)*.045)
				stance = stance.rotated(stance.z,float(seed%7-3)*.026)
				var size := Vector3(factor*(.90+float(seed%5)*.09),factor*(.85+float(seed%9)*.058),factor)
				var batch := batches[form]
				batch.set_instance_transform(counts[form],Transform3D(stance.scaled_local(size),place))
				var tone := .76+float(seed%13)*.02
				batch.set_instance_color(counts[form],Color(tone,tone,tone+.02))
				counts[form] += 1
				active_positions.append(place)
	for form in range(FORMS):
		batches[form].visible_instance_count=counts[form]
	visible = not active_positions.is_empty()
