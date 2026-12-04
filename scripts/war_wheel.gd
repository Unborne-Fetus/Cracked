extends RefCounted
## Stylized wheelchair wheel: a tire ring, inset hand rim, radial
## spokes and hubs. The established mandatory loop remains the road.
const MODE := 24
const KIND := "WAR SPOKED WHEEL LOOP"
const START := 122.71
const END := 125.96
const TIRE := Color("#29333f")
const SIDEWALL := Color("#697b8e")
const ALLOY := Color("#b9d2da")
const HUB := Color("#566979")

static func compose(sections: Array[Dictionary],pre: float) -> void:
	var a := pre+START
	var b := pre+END
	if sections.is_empty() or b>=float(sections[-1]["end"]):
		return
	var revised: Array[Dictionary] = []
	var installed := false
	for span: Dictionary in sections:
		var left := float(span["start"])
		var right := float(span["end"])
		if right <= a or left >= b:
			revised.append(span)
			continue
		if bool(span.get("checkpoint",false)) or span.has("campaign_ride"):
			return
		if left<a-.0001:
			var lead := span.duplicate(true)
			lead["end"]=a
			lead["kind"]="WIDE BASIN"
			revised.append(lead)
		if not installed:
			var loop := span.duplicate(true)
			loop.merge({"start":a,"end":b,"kind":KIND,"label":"Spoked wheel loop","set_piece":"SPOKED WHEEL LOOP","cue_accent":"","checkpoint":false},true)
			revised.append(loop)
			installed=true
		if right>b+.0001:
			var tail := span.duplicate(true)
			tail.merge({"start":b,"kind":"WIDE BASIN","checkpoint":false,"cue_accent":""},true)
			revised.append(tail)
	if installed:
		sections.assign(revised)

static func make_frame(points: Array[Transform3D], road_half: float) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.set_material(material)
	var forward := -points[0].basis.z
	var side_axis := points[0].basis.x
	var highest := 0.0
	var top_forward := 0.0
	for frame: Transform3D in points:
		if frame.origin.y>highest:
			highest=frame.origin.y
			top_forward=frame.origin.dot(forward)
	var radius := maxf(20.0,highest*.50)
	for side: float in [-1.0,1.0]:
		# Slightly yaw outward so the silhouette is visible on approach,
		# keeping every ornamental vertex beyond the playable shoulders.
		var plane := forward.rotated(Vector3.UP,side*.15)
		var axle := plane.cross(Vector3.UP)*side
		var center := forward*top_forward+Vector3.UP*radius+side_axis*side*(road_half+18.0+radius*.18)
		_ring(mesh,center,plane,radius,.10*radius,TIRE)
		_ring(mesh,center+axle*radius*.018,plane,radius*.95,.026*radius,SIDEWALL)
		_ring(mesh,center+axle*radius*.10,plane,radius*.81,.026*radius,ALLOY)
		for i in range(20):
			var a := TAU*float(i)/20.0
			var outer := (plane*cos(a)+Vector3.UP*sin(a))*radius*.91
			var inside_a := a+(.38 if i%2==0 else -.38)
			var inner := (plane*cos(inside_a)+Vector3.UP*sin(inside_a))*radius*.10
			var stroke := (outer-inner).cross(axle).normalized()*radius*.004
			var c := ALLOY if i%2==0 else SIDEWALL
			_quad(mesh,center+inner-stroke,center+inner+stroke,center+outer-stroke,center+outer+stroke,c)
		_ring(mesh,center+axle*radius*.03,plane,radius*.13,radius*.105,HUB)
		_ring(mesh,center+axle*radius*.055,plane,radius*.067,radius*.064,ALLOY)
	return mesh.commit()

static func _ring(mesh: SurfaceTool, center: Vector3, plane: Vector3, radius: float, width: float, c: Color) -> void:
	for j in range(80):
		var angle := TAU*float(j)/80.0
		var after := TAU*float(j+1)/80.0
		var a := plane*cos(angle)+Vector3.UP*sin(angle)
		var b := plane*cos(after)+Vector3.UP*sin(after)
		_quad(mesh,center+a*(radius-width),center+b*(radius-width),center+a*radius,center+b*radius,c)

static func _quad(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	for v: Vector3 in [a,b,c,b,d,c]:
		mesh.set_color(col)
		mesh.add_vertex(v)
