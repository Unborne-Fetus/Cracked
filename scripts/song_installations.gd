extends RefCounted
## Solid 3D foreground set dressing. One batched triangle mesh per section;
## no collision, lights, particles, or per-frame per-object work.
const FX = preload("res://shaders/song_installation.gdshader")
# [shape, width, height, depth, hue, secondary hue, distance from road]
const DESIGNS := {
	6: ["planet",32.0,32.0,26.0,0.60,0.13,175.0],
	7: ["columns",17.0,65.0,17.0,0.91,0.12,135.0],
	8: ["spotlight",24.0,62.0,16.0,0.79,0.11,145.0],
	9: ["card",22.0,58.0,3.0,0.78,0.52,152.0],
	10: ["crystal",24.0,74.0,21.0,0.76,0.43,165.0],
	11: ["flame",21.0,70.0,18.0,0.03,0.13,143.0],
	12: ["cloud",38.0,27.0,28.0,0.61,0.72,210.0],
	13: ["tower",22.0,73.0,18.0,0.12,0.47,150.0],
	14: ["amplifier",24.0,64.0,15.0,0.97,0.78,140.0],
	15: ["rocket",18.0,80.0,18.0,0.55,0.96,175.0],
	16: ["coil",23.0,72.0,22.0,0.57,0.13,155.0],
	17: ["crown",32.0,45.0,19.0,0.12,0.84,153.0],
	18: ["motor",30.0,34.0,34.0,0.01,0.10,145.0],
	19: ["keyboard",29.0,37.0,20.0,0.04,0.14,143.0],
	20: ["mirrorball",31.0,31.0,31.0,0.88,0.14,165.0],
	21: ["marquee",31.0,62.0,10.0,0.95,0.13,145.0],
	22: ["monitor",32.0,42.0,8.0,0.38,0.92,147.0],
	23: ["speaker",24.0,82.0,17.0,0.83,0.08,150.0],
	24: ["flag",27.0,65.0,9.0,0.02,0.56,140.0],
	25: ["jukebox",24.0,51.0,14.0,0.10,0.55,140.0],
	26: ["equalizer",31.0,54.0,14.0,0.91,0.13,145.0],
	27: ["parade",32.0,52.0,21.0,0.14,0.66,155.0]
}
static var _material: ShaderMaterial

static func material() -> ShaderMaterial:
	if not is_instance_valid(_material):
		_material = ShaderMaterial.new()
		_material.shader = FX
	return _material

static func clock(time: float, energy: float, accent: float) -> void:
	if is_instance_valid(_material):
		_material.set_shader_parameter("song_clock",maxf(0.0,time))
		_material.set_shader_parameter("phrase_energy",clampf(energy,0.0,1.0))
		_material.set_shader_parameter("phrase_accent",clampf(accent,0.0,1.0))

static func tri(tool: SurfaceTool, frame: Transform3D, a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	for p: Vector3 in [a,b,c]:
		tool.set_color(ink)
		tool.set_uv(Vector2(p.y*0.018,p.x*0.024))
		tool.add_vertex(frame*p)

static func quad(tool: SurfaceTool, frame: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color) -> void:
	tri(tool,frame,a,b,c,ink)
	tri(tool,frame,a,c,d,ink)

static func moved(frame: Transform3D, offset: Vector3) -> Transform3D:
	return Transform3D(frame.basis,frame*offset)

static func box(tool: SurfaceTool, frame: Transform3D, w: float, h: float, d: float, a: Color, b: Color) -> void:
	var p := [Vector3(-w,0,-d),Vector3(w,0,-d),Vector3(w,h,-d),Vector3(-w,h,-d),Vector3(-w,0,d),Vector3(w,0,d),Vector3(w,h,d),Vector3(-w,h,d)]
	for indices: Array in [[0,1,2,3],[4,7,6,5],[0,4,5,1],[3,2,6,7],[0,3,7,4],[1,5,6,2]]:
		quad(tool,frame,p[indices[0]],p[indices[1]],p[indices[2]],p[indices[3]],a if int(indices[0]) in [0,4] else b)

static func crystal(tool: SurfaceTool, frame: Transform3D, w: float, h: float, d: float, a: Color, b: Color, sides: int = 6) -> void:
	for i in range(sides):
		var angle := TAU*float(i)/float(sides)
		var next := TAU*float(i+1)/float(sides)
		var p := Vector3(cos(angle)*w,h*0.43,sin(angle)*d)
		var q := Vector3(cos(next)*w,h*0.43,sin(next)*d)
		tri(tool,frame,Vector3.ZERO,p,q,b if i%2==0 else a)
		tri(tool,frame,Vector3(0,h,0),q,p,a if i%2==0 else b)

static func ring(tool: SurfaceTool, frame: Transform3D, rx: float, ry: float, inner: float, ink: Color, sides: int = 16) -> void:
	for i in range(sides):
		var angle := TAU*float(i)/float(sides)
		var next := TAU*float(i+1)/float(sides)
		var p := Vector3(cos(angle)*rx,sin(angle)*ry,0)
		var q := Vector3(cos(next)*rx,sin(next)*ry,0)
		quad(tool,frame,p,q,q*inner,p*inner,ink)

static func make(tool: SurfaceTool, frame: Transform3D, design: Array, act: int, a: Color, b: Color) -> void:
	var kind := str(design[0])
	var w := float(design[1])
	var h := float(design[2])
	var d := float(design[3])
	match kind:
		"planet","mirrorball":
			crystal(tool,frame,w,h*2.0,d,a,b,10 if kind=="planet" else 12)
			ring(tool,moved(frame,Vector3(0,h,0)),w*1.65,h*0.55,0.88,b)
			if kind=="mirrorball":
				ring(tool,moved(frame,Vector3(0,h*1.3,0)),w,h*0.2,0.88,a)
		"columns":
			for i in range(3):
				var col := moved(frame,Vector3(float(i-1)*w*1.7,0,0))
				box(tool,col,w*0.45,h,d*0.55,a,b)
				box(tool,moved(col,Vector3(0,h,0)),w*0.7,h*0.09,d*0.7,b,a)
		"spotlight":
			box(tool,frame,w,h*0.26,d,a,b)
			for i in range(3):
				var lens := moved(frame,Vector3(float(i-1)*w*0.75,h*0.35,0))
				ring(tool,lens,w*0.42,w*0.42,0.65,b)
			# Filled tapered stage-light housing, not a bright full-screen beam.
			crystal(tool,moved(frame,Vector3(0,h*0.28,-d)),w*0.7,h*0.72,d,a,b,4)
		"card":
			for i in range(3):
				var card := moved(frame,Vector3(float(i-1)*w*0.8,float(i%2)*h*0.12,float(i)*d*2.0))
				card.basis = card.basis.rotated(card.basis.z.normalized(),float(i-1)*0.27)
				box(tool,card,w*0.65,h,d,a.darkened(0.4),b)
				ring(tool,moved(card,Vector3(0,h*0.5,d+0.1)),w*0.42,w*0.63,0.64,b,4)
		"crystal","flame":
			crystal(tool,frame,w,h,d,a,b,5 if kind=="flame" else 6)
			for i in [-1,1]:
				crystal(tool,moved(frame,Vector3(float(i)*w*0.72,0,-d*0.5)),w*0.48,h*0.64,d*0.48,b,a)
		"cloud":
			for i in range(4):
				crystal(tool,moved(frame,Vector3(float(i-2)*w*0.55,float(i%2)*h*0.35,0)),w*0.68,h*1.1,d,a.darkened(0.4),b.darkened(0.48),8)
			for i in range(4):
				var x := float(i-2)*w*0.6
				quad(tool,frame,Vector3(x,-4,0),Vector3(x+2,-4,0),Vector3(x-9,-h,0),Vector3(x-11,-h,0),b.darkened(0.3))
		"tower":
			for i in range(3):
				var tower := moved(frame,Vector3(float(i-1)*w*1.1,0,0))
				box(tool,tower,w*0.46,h*(0.55+float(i)*0.25),d,a,b)
				ring(tool,moved(tower,Vector3(0,h*(0.55+float(i)*0.25),0)),w*0.64,w*0.28,0.7,b)
		"amplifier","speaker","monitor","marquee":
			box(tool,frame,w,h,d,a.darkened(0.48),a)
			var front := moved(frame,Vector3(0,0,d+0.2))
			if kind=="speaker" or kind=="amplifier":
				for y: float in [h*0.27,h*0.70]:
					ring(tool,moved(front,Vector3(0,y,0)),w*0.75,w*0.75,0.72,b)
					ring(tool,moved(front,Vector3(0,y,0.2)),w*0.44,w*0.44,0.58,a)
			elif kind=="monitor":
				var p := [Vector3(-w*0.8,h*0.5,0),Vector3(-w*0.45,h*0.5,0),Vector3(-w*0.22,h*0.80,0),Vector3(0,h*0.16,0),Vector3(w*0.22,h*0.82,0),Vector3(w*0.45,h*0.5,0),Vector3(w*0.8,h*0.5,0)]
				for i in range(p.size()-1):
					quad(tool,front,p[i],p[i+1],p[i+1]+Vector3.UP*2.1,p[i]+Vector3.UP*2.1,b)
			else:
				for i in range(6):
					ring(tool,moved(front,Vector3((float(i)-2.5)*w*0.29,h*0.83,0)),3,3,0.62,b)
				quad(tool,front,Vector3(-w*0.8,h*0.20,0),Vector3(w*0.8,h*0.20,0),Vector3(w*0.8,h*0.65,0),Vector3(-w*0.8,h*0.65,0),b.darkened(0.55))
		"rocket":
			box(tool,frame,w*0.53,h*0.58,d*0.53,a,b)
			crystal(tool,moved(frame,Vector3(0,h*0.54,0)),w*0.6,h*0.5,d*0.6,a,b)
			for i in [-1,1]:
				crystal(tool,moved(frame,Vector3(float(i)*w*0.65,-h*0.2,0)),w*0.32,h*0.45,d*0.48,b,a,4)
		"coil":
			box(tool,frame,w*0.22,h,d*0.25,a,b)
			for i in range(5):
				ring(tool,moved(frame,Vector3(0,h*(0.15+float(i)*0.19),0)),w,w*0.32,0.77,b)
		"crown":
			box(tool,frame,w,h*0.32,d,a,b)
			for i in range(5):
				crystal(tool,moved(frame,Vector3(float(i-2)*w*0.43,h*0.3,0)),w*0.20,h*(0.48+0.14*float(i%2)),d*0.55,b,a,4)
		"motor":
			box(tool,frame,w,h*0.55,d,a,b)
			box(tool,moved(frame,Vector3(0,h*0.55,-d*0.12)),w*0.65,h*0.35,d*0.55,b,a)
			for x: float in [-w*0.65,w*0.65]:
				ring(tool,moved(frame,Vector3(x,h*0.25,d+0.1)),w*0.19,w*0.15,0.60,b)
		"keyboard","equalizer":
			for i in range(7):
				var height := h*(0.32+float((i*3)%5)*0.16) if kind=="equalizer" else h*(0.6 if i%3!=0 else 0.92)
				box(tool,moved(frame,Vector3((float(i)-3.0)*w*0.26,0,0)),w*0.11,height,d,a if i%3==0 else b,a)
		"flag":
			box(tool,frame,w*0.09,h,d*0.12,b,a)
			quad(tool,frame,Vector3(0,h,0),Vector3(w,h*0.90,0),Vector3(w,h*0.46,0),Vector3(0,h*0.52,0),a)
		"jukebox":
			box(tool,frame,w,h*0.68,d,a,b)
			ring(tool,moved(frame,Vector3(0,h*0.65,d)),w,h*0.33,0.66,b)
			for i in range(4):
				var x := (float(i)-1.5)*w*0.36
				quad(tool,frame,Vector3(x,h*0.1,d+0.1),Vector3(x+2,h*0.1,d+0.1),Vector3(x+2,h*0.58,d+0.1),Vector3(x,h*0.58,d+0.1),b)
		"parade":
			for i in range(4):
				var col := moved(frame,Vector3((float(i)-1.5)*w*0.52,0,0))
				box(tool,col,w*0.14,h*0.68,d*0.5,a,b)
				crystal(tool,moved(col,Vector3(0,h*0.68,0)),w*0.24,h*0.45,d*0.55,b,a,5)

static func decorate(parent: Node3D, points: Array[Transform3D], mode: int, section: Dictionary, kind: String) -> void:
	var design: Array = DESIGNS.get(mode,[])
	if design.is_empty() or points.size()<2:
		return
	var act := clampi(int(section.get("stage_act",0)),0,2)
	var hook := bool(section.get("chorus",false))
	var scale := (0.86+float(act)*0.14)*(1.12 if hook else 1.0)*clampf(float(section.get("director_spread",1.0)),0.85,1.26)
	var a := Color.from_hsv(float(design[4]),0.72,0.64)
	var b := Color.from_hsv(float(design[5]),0.69,0.82)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material())
	var complex := kind in ["LOOP ROUTE","CORKSCREW TUNNEL","HALFPIPE","STACKED ROUTES","SPLIT ROUTE","360 BANK","180 BANK"]
	for side: float in [-1.0,1.0]:
		var fraction := 0.24 if side<0.0 else 0.68
		var sample := points[clampi(roundi(float(points.size()-1)*fraction),0,points.size()-1)]
		var forward := -sample.basis.z
		forward.y = 0.0
		if forward.length_squared()<0.001:
			forward=Vector3.FORWARD
		var upright := Basis.looking_at(forward.normalized(),Vector3.UP)
		# Keep the entire installation beyond the maximum road and branch
		# extents, even at the most expansive finale scale.
		var offset := maxf(float(design[6]),90.0+float(design[1])*2.4*scale)
		if complex:
			offset += 125.0
		var elevation := 82.0 if mode in [6,12,15] else -18.0
		var location := sample.origin+upright.x*side*offset+Vector3.UP*elevation
		var frame := Transform3D(upright.scaled(Vector3.ONE*scale),location)
		make(tool,frame,design,act,a,b)
	tool.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name = "SongInstallations"
	instance.mesh = tool.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
