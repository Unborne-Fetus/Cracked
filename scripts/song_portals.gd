extends RefCounted
## Architectural landmarks frame selected cue entrances. They are noncolliding,
## outside the full road width, and never placed on inversion or fork sections.
const Director = preload("res://scripts/song_director.gd")
const Props = preload("res://scripts/song_installations.gd")
const Shapes = preload("res://scripts/song_choreography.gd")

static func silhouette(mode: int) -> Array:
	# Shape-specific profiles: pairs of normalized (x,height) coordinates.
	match mode:
		6: return [[-1,0.15],[-1,0.72],[-0.72,1.03],[0,1.15],[0.72,1.03],[1,0.72],[1,0.15]]
		7: return [[-1,0],[-1,0.85],[-0.7,0.85],[-0.5,1.12],[0.5,1.12],[0.7,0.85],[1,0.85],[1,0]]
		8: return [[-1,0],[-1,0.82],[-0.8,0.82],[-0.8,1.14],[0.8,1.14],[0.8,0.82],[1,0.82],[1,0]]
		9: return [[-1,0.1],[-1,0.9],[-0.48,1.05],[0,1.48],[0.48,1.05],[1,0.9],[1,0.1]]
		10: return [[-1,0.1],[-1.12,0.7],[-0.65,1.22],[0.4,1.3],[1.08,0.95],[1,0.1]]
		11: return [[-1,0],[-1,0.8],[-0.78,1.25],[-0.65,0.98],[0,1.35],[0.65,0.98],[0.78,1.25],[1,0.8],[1,0]]
		12: return [[-1,0.2],[-1.1,0.9],[-0.68,1.18],[-0.3,1.08],[0.15,1.36],[0.6,1.06],[1.1,0.94],[1,0.2]]
		13: return [[-1,0],[-1,0.7],[-0.85,0.7],[-0.85,0.92],[-0.5,0.92],[-0.5,1.15],[0.5,1.15],[0.85,0.92],[1,0.7],[1,0]]
		14: return [[-1,0],[-1,1],[-0.83,1.0],[-0.83,1.22],[0.83,1.22],[0.83,1.0],[1,1.0],[1,0]]
		15: return [[-1,0],[-1,0.68],[-0.86,1.08],[-0.35,1.35],[0.35,1.35],[0.86,1.08],[1,0.68],[1,0]]
		16: return [[-1,0],[-1,0.9],[-0.78,1.21],[-0.6,0.98],[-0.3,1.35],[0.05,1.06],[0.43,1.32],[0.72,0.98],[1,0.9],[1,0]]
		17: return [[-1,0],[-1,0.95],[-0.7,1.27],[-0.42,1.0],[0,1.47],[0.42,1.0],[0.7,1.27],[1,0.95],[1,0]]
		18: return [[-1,0],[-1,0.8],[-0.7,1.0],[-0.25,1.0],[0.25,1.0],[0.7,1.0],[1,0.8],[1,0]]
		19: return [[-1,0],[-1,0.95],[-0.7,0.95],[-0.7,1.2],[-0.38,1.2],[-0.38,0.95],[0.38,0.95],[0.38,1.2],[0.7,1.2],[0.7,0.95],[1,0.95],[1,0]]
		20: return [[-1,0],[-1.05,0.75],[-0.68,1.12],[0,1.35],[0.68,1.12],[1.05,0.75],[1,0]]
		21: return [[-1,0],[-1,0.8],[-0.9,1.15],[-0.35,1.15],[0,1.34],[0.35,1.15],[0.9,1.15],[1,0.8],[1,0]]
		22: return [[-1,0],[-1,0.92],[-0.55,0.92],[-0.28,1.25],[0,0.94],[0.32,1.32],[0.55,0.92],[1,0.92],[1,0]]
		23: return [[-1,0],[-1.08,0.9],[-0.8,1.0],[-0.65,1.23],[0.65,1.23],[0.8,1.0],[1.08,0.9],[1,0]]
		24: return [[-1,0],[-1,0.96],[-0.5,1.2],[0,1.02],[0.5,1.2],[1,0.96],[1,0]]
		25: return [[-1,0],[-1,0.7],[-0.8,0.97],[-0.4,1.12],[0.4,1.12],[0.8,0.97],[1,0.7],[1,0]]
		26: return [[-1,0],[-1,0.86],[-0.72,1.03],[-0.3,1.35],[0,1.02],[0.3,1.35],[0.72,1.03],[1,0.86],[1,0]]
		27: return [[-1,0],[-1,0.86],[-0.72,1.08],[-0.35,1.08],[0,1.32],[0.35,1.08],[0.72,1.08],[1,0.86],[1,0]]
	return []

static func decorate(parent: Node3D, points: Array[Transform3D], mode: int, section: Dictionary, kind: String) -> void:
	if points.size()<2 or not Director.PORTALS.has(mode) or kind in Shapes.COMPLEX_PIECES or kind=="180 BANK" or kind.begins_with("WALL ") or kind.begins_with("INVERTED "):
		return
	if bool(section.get("checkpoint",false)) or not str(section.get("cue_accent","")).is_empty():
		return
	var sub := int(section.get("sub",0))
	var hook := bool(section.get("chorus",false))
	# Different architecture at phrase entrances, recurring hooks and
	# headline attractions. Sparse enough to maintain visibility.
	if sub!=0 and not (hook and sub==2) and not section.has("set_piece"):
		return
	var design: Array = Director.PORTALS[mode]
	var shape := silhouette(mode)
	if shape.is_empty():
		return
	var w := float(design[1])
	var h := float(design[2])
	var sampled := points[clampi(roundi(float(points.size()-1)*0.44),0,points.size()-1)]
	var forward := -sampled.basis.z
	forward.y=0.0
	if forward.length_squared()<0.001:
		forward=Vector3.FORWARD
	var frame := Transform3D(Basis.looking_at(forward.normalized(),Vector3.UP),sampled.origin)
	var a := Color.from_hsv(float(section.get("hue",0.6)),0.67,0.75)
	var b := Color.from_hsv(fposmod(float(section.get("hue",0.6))+0.15,1.0),0.55,0.9)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Props.material())
	# Crossbars over the center remain at least 60 units above the road.
	# Vertical supports stay outside the maximum 78-unit half width.
	for i in range(shape.size()-1):
		var p := _clearance_point(shape[i],w,h)
		var q := _clearance_point(shape[i+1],w,h)
		var perpendicular := Vector3(-(q-p).y,(q-p).x,0).normalized()*2.5
		Props.quad(tool,frame,p-perpendicular,p+perpendicular,q+perpendicular,q-perpendicular,a)
		Props.quad(tool,frame,p-Vector3.FORWARD*4.0,p+Vector3.FORWARD*4.0,q+Vector3.FORWARD*4.0,q-Vector3.FORWARD*4.0,b)
	tool.generate_normals()
	var inst := MeshInstance3D.new()
	inst.name="SongPortal"
	inst.mesh=tool.commit()
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)

# Roof profiles must clear the driving corridor including the 2.5-unit
# beam thickness. Preserve low outer pillars and the authored silhouette.
static func _clearance_point(point: Array, width: float, height: float) -> Vector3:
	var x := float(point[0])*width
	var y := float(point[1])*height
	if absf(x)<90.0 or y>height*0.5:
		y = maxf(y,68.0)
	return Vector3(x,y,0.0)
