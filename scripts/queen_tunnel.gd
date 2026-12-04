extends RefCounted
const Opening = preload("res://scripts/queen_opening.gd")
const Outro = preload("res://scripts/queen_outro.gd")
# Enclosed opaque arch, open at the bottom where the actual riding mesh
# already provides the floor. Top panels gradually peel away along the road.
static func shell_point(frame: Transform3D, side: float, angle: float, remaining: float, at: float) -> Vector3:
	return frame.origin+frame.basis.x*side*((Opening.road_half_width(at)+lerpf(0.15,4.0,Opening.reveal(at)))*pow(maxf(0.0,cos(angle)),0.35))+frame.basis.y*(Opening.roof_height(at)*sin(angle)+1.0)*remaining

static func decorate(parent: Node3D, points: Array[Transform3D], start_s: float, step_length: float, course: Node3D, pre: float, returning: bool = false) -> void:
	if points.size()<2:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	tool.set_material(mat)
	var rows := points.size()-1
	var has_geometry := false
	for i in range(rows):
		var t0 := Opening.local_time(float(course.call("song_time_at",start_s+float(i)*step_length)),float(course.get("song_duration")),pre)
		var t1 := Opening.local_time(float(course.call("song_time_at",start_s+float(i+1)*step_length)),float(course.get("song_duration")),pre)
		var rem0 := Outro.closure(t0) if returning else Opening.tunnel_remaining(t0)
		var rem1 := Outro.closure(t1) if returning else Opening.tunnel_remaining(t1)
		if returning:
			t0 = Outro.opening_equivalent(t0)
			t1 = Outro.opening_equivalent(t1)
		if rem0<=0.001 and rem1<=0.001:
			continue
		has_geometry = true
		var top0 := lerpf(PI*0.5,0.22,Opening.reveal(t0))*rem0
		var top1 := lerpf(PI*0.5,0.22,Opening.reveal(t1))*rem1
		for side: float in [-1.0,1.0]:
			# Seal the floor-to-wall gap using the same width as the road.
			var floor0 := points[i].origin+points[i].basis.x*side*Opening.road_half_width(t0)
			var floor1 := points[i+1].origin+points[i+1].basis.x*side*Opening.road_half_width(t1)
			var wall0 := shell_point(points[i],side,0.0,rem0,t0)
			var wall1 := shell_point(points[i+1],side,0.0,rem1,t1)
			for p: Vector3 in [floor0,wall0,floor1,wall0,wall1,floor1]:
				tool.set_color(Color(0.025,0.035,0.065))
				tool.add_vertex(p)
			for j in range(12):
				var lo := float(j)/12.0
				var hi := float(j+1)/12.0
				var a := shell_point(points[i],side,top0*lo,rem0,t0)
				var b := shell_point(points[i],side,top0*hi,rem0,t0)
				var c := shell_point(points[i+1],side,top1*lo,rem1,t1)
				var d := shell_point(points[i+1],side,top1*hi,rem1,t1)
				var ink := Color(0.045,0.055,0.105) if j%3!=0 else Color(0.09,0.14,0.24)
				if j==11:
					ink=Color(0.20,0.27,0.42)
				for p: Vector3 in [a,b,c,b,d,c]:
					tool.set_color(ink)
					tool.add_vertex(p)
	if not has_geometry:
		return
	var mesh := tool.commit()
	if mesh==null or mesh.get_surface_count()==0:
		return
	var inst := MeshInstance3D.new()
	inst.name="QueenOutroTunnel" if returning else "QueenOpeningTunnel"
	inst.mesh=mesh
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
