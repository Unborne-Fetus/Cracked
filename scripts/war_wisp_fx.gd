extends Node3D
## Brief rising shoulder filaments on the master-locked War cue.
const BEGIN := 134.30
const END := 136.24
const ROWS := 6
const SEGMENTS := 9
const SPACING := 41.0
const MARGIN := 21.0
const MAX_INSTANCES := ROWS*2*SEGMENTS

var active_positions := PackedVector3Array()
var _pool := MultiMesh.new()

func _ready() -> void:
	top_level = true
	var stroke := SphereMesh.new()
	stroke.radial_segments = 5
	stroke.rings = 2
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stroke.material = ink
	_pool.transform_format = MultiMesh.TRANSFORM_3D
	_pool.use_colors = true
	_pool.mesh = stroke
	_pool.instance_count = MAX_INSTANCES
	_pool.visible_instance_count = 0
	var render := MultiMeshInstance3D.new()
	render.name = "RisingFilaments"
	render.multimesh = _pool
	render.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(render)
	hide()

static func _point(base: Vector3, across: Vector3, along: Vector3, age: float, u: float, phase: float, side: float) -> Vector3:
	var curl := sin(u*TAU*.87+phase+age*1.7)-sin(phase+age*1.7)
	var y := .44+age*(20.2+2.7*cos(phase))+u*(8.5+6.3*age)
	return base + across*side*(u*(1.75+age*1.6)+curl*(.8+.5*u)) + along*(sin(u*4.6+phase)*1.3*u+age*1.8) + Vector3.UP*y

func update_scene(course: Node3D, score: Dictionary, distance: float, timeline: float) -> void:
	active_positions.clear()
	var t := timeline-float(score.get("pre",0.0))
	if int(score.get("mode",0))!=24 or t<BEGIN or t>=END or not is_instance_valid(course):
		_pool.visible_instance_count = 0
		hide()
		return
	var count := 0
	var first := floori((distance+31.0)/SPACING)
	var fade_out := 1.0-smoothstep(END-.42, END, t)
	for row in range(ROWS):
		var index := first+row
		for side: float in [-1.0,1.0]:
			var id := index*2+(1 if side>0 else 0)
			var phase := float(posmod(id*73,127))*.049
			var age := t-BEGIN-float(posmod(id*43,19))*.019
			var at := float(index)*SPACING+11.0+side*4.0
			if age<0.0 or not bool(course.call("has_distance",at)):
				continue
			var width: float = course.call("half_width_at",at)
			var frame: Transform3D = course.call("surface_frame",at,side*width)
			var base := frame.origin + frame.basis.x*side*(MARGIN+float(posmod(id*7,9))*.76)
			var a := _point(base,frame.basis.x,-frame.basis.z,age,0.0,phase,side)
			active_positions.append(a)
			var intensity := smoothstep(0.0,.28,age)*fade_out
			for segment in range(SEGMENTS):
				var u := float(segment+1)/float(SEGMENTS)
				var b := _point(base,frame.basis.x,-frame.basis.z,age,u,phase,side)
				var line := b-a
				var orientation := Basis(Quaternion(Vector3.UP,line.normalized()))
				var thickness := lerpf(2.32,.34,pow(u,.65))
				_pool.set_instance_transform(count,Transform3D(orientation.scaled_local(Vector3(thickness,line.length()*1.45,thickness)),(a+b)*.5))
				var tint := Color("#6bb0b4").lerp(Color("#b3b8c4"),u*.79)
				tint.a = intensity*lerpf(.76,.16,u)
				_pool.set_instance_color(count,tint)
				count += 1
				a = b
	_pool.visible_instance_count = count
	visible = count>0
