extends RefCounted
## Distinct built environments. Each is authored for the song, not selected
## from generic genre scenery. One batched decorative mesh per road chunk.
## [world name, motif, accent hue, secondary hue, scale, side distance, elevation]
const WORLDS := {
	6: ["Lunar Observatory","orbit",0.59,0.13,1.35,230.0,115.0],
	7: ["Velvet Ballroom","ballroom",0.92,0.12,0.96,145.0,25.0],
	8: ["Broadway After Dark","theater",0.79,0.11,1.10,160.0,15.0],
	9: ["Impossible Theater","cards",0.78,0.52,1.15,195.0,50.0],
	10: ["Enchanted Labyrinth","spell",0.76,0.43,1.20,205.0,70.0],
	11: ["Ember Canyon","flame",0.03,0.13,1.06,160.0,20.0],
	12: ["Skyborne Tempest","cloud",0.60,0.82,1.40,240.0,125.0],
	13: ["Brass Skyline","brass",0.12,0.47,1.15,165.0,40.0],
	14: ["Stadium of Sound","amps",0.97,0.78,1.0,165.0,18.0],
	15: ["Rocket Express","rocket",0.55,0.96,1.30,245.0,105.0],
	16: ["High Voltage Grid","pylon",0.57,0.13,1.22,170.0,25.0],
	17: ["Crown Palace","palace",0.12,0.84,1.05,160.0,15.0],
	18: ["Midnight Motorway","motor",0.01,0.10,1.0,155.0,5.0],
	19: ["Burning Piano Hall","keys",0.04,0.14,0.90,155.0,15.0],
	20: ["Infinite Disco","disco",0.88,0.14,1.1,175.0,30.0],
	21: ["Neon Strip","marquee",0.95,0.13,1.0,150.0,15.0],
	22: ["Pulse City","pulse",0.38,0.92,1.05,175.0,15.0],
	23: ["Feedback Factory","speaker",0.83,0.08,1.15,185.0,20.0],
	24: ["Call and Response Arena","banners",0.02,0.56,1.02,160.0,30.0],
	25: ["Roadside Jukebox","jukebox",0.10,0.55,0.85,145.0,8.0],
	26: ["Funk Avenue","funk",0.91,0.13,1.03,160.0,20.0],
	27: ["Disco Parade","parade",0.14,0.66,1.1,175.0,25.0]
}

static func profile(mode: int) -> Array:
	return WORLDS.get(mode,[])

static func _line(mesh: SurfaceTool, a: Vector3, b: Vector3, ink: Color) -> void:
	mesh.set_color(ink)
	mesh.add_vertex(a)
	mesh.set_color(ink)
	mesh.add_vertex(b)

static func _path(mesh: SurfaceTool, frame: Transform3D, pts: Array, ink: Color, closed: bool = false) -> void:
	for i in range(pts.size()-1):
		_line(mesh,frame*Vector3(pts[i]),frame*Vector3(pts[i+1]),ink)
	if closed and pts.size()>2:
		_line(mesh,frame*Vector3(pts[-1]),frame*Vector3(pts[0]),ink)

static func _ring(mesh: SurfaceTool, frame: Transform3D, rx: float, ry: float, ink: Color, depth: float = 0.0, tilt: float = 0.0) -> void:
	var points: Array = []
	for i in range(33):
		var a := TAU*float(i)/32.0
		points.append(Vector3(cos(a)*rx,sin(a)*ry,depth).rotated(Vector3.UP,tilt))
	_path(mesh,frame,points,ink)

static func _box(mesh: SurfaceTool, frame: Transform3D, w: float, h: float, d: float, ink: Color) -> void:
	for z: float in [-d,d]:
		_path(mesh,frame,[Vector3(-w,0,z),Vector3(w,0,z),Vector3(w,h,z),Vector3(-w,h,z)],ink,true)
	for x: float in [-w,w]:
		for y: float in [0.0,h]:
			_line(mesh,frame*Vector3(x,y,-d),frame*Vector3(x,y,d),ink)

static func _at(frame: Transform3D, offset: Vector3) -> Transform3D:
	return Transform3D(frame.basis,frame*offset)

static func _motif(mesh: SurfaceTool, frame: Transform3D, kind: String, a: Color, b: Color, chapter: float) -> void:
	match kind:
		"orbit":
			for tilt: float in [-0.9,0.0,0.9]:
				_ring(mesh,frame,65.0,23.0,a,0.0,tilt+chapter*0.4)
			_ring(mesh,frame,24.0,24.0,b)
		"ballroom":
			for x: float in [-48.0,0.0,48.0]:
				_box(mesh,_at(frame,Vector3(x,0,0)),13.0,82.0,13.0,a)
			_ring(mesh,_at(frame,Vector3(0,91,0)),70.0,18.0,b)
		"theater":
			_box(mesh,frame,65,82,35,a)
			for x: float in [-45.0,0.0,45.0]:
				_path(mesh,frame,[Vector3(x-14,0,0),Vector3(x,82,0),Vector3(x+14,0,0)],b)
		"cards":
			for i in range(3):
				var f := _at(frame,Vector3(float(i-1)*37.0,20.0+chapter*35.0,float(i)*28.0))
				f.basis = f.basis.rotated(f.basis.z.normalized(),float(i-1)*0.32)
				_box(mesh,f,20,58,2,a)
				_path(mesh,f,[Vector3(0,12,2),Vector3(13,29,2),Vector3(0,46,2),Vector3(-13,29,2)],b,true)
		"spell":
			for i in range(5):
				var f := _at(frame,Vector3(0,float(i)*17.0,float(i)*16.0))
				_ring(mesh,f,25.0+float(i)*6.0,12.0+float(i)*5.0,a,0.0,float(i)*0.5)
			_path(mesh,frame,[Vector3(0,0,0),Vector3(0,110,65)],b)
		"flame":
			for i in range(5):
				var x := float(i-2)*27.0
				_path(mesh,frame,[Vector3(x-15,0,0),Vector3(x-22,35,10),Vector3(x+8,92+float(i%2)*25,0),Vector3(x+24,32,-10),Vector3(x+15,0,0)],a,true)
				_path(mesh,frame,[Vector3(x-7,0,0),Vector3(x+5,42,0),Vector3(x+9,0,0)],b)
		"cloud":
			for i in range(5):
				_ring(mesh,_at(frame,Vector3(float(i-2)*29.0,20.0+float(i%2)*24.0,0)),40.0,25.0,a,0.0,0.25)
			for i in range(9):
				var x := float(i-4)*15.0
				_path(mesh,frame,[Vector3(x,0,0),Vector3(x-16,-68,-10)],b)
		"brass":
			for i in range(4):
				var f := _at(frame,Vector3(float(i-2)*40.0,0,float(i)*12.0))
				_box(mesh,f,15,40+float(i)*22,14,a)
				_ring(mesh,_at(f,Vector3(0,45+float(i)*22,0)),24,12,b)
		"amps":
			for i in range(3):
				var f := _at(frame,Vector3(float(i-1)*45.0,0,0))
				_box(mesh,f,21,82,18,a)
				_ring(mesh,_at(f,Vector3(0,27,18)),15,15,b)
				_ring(mesh,_at(f,Vector3(0,60,18)),15,15,b)
		"rocket":
			_path(mesh,frame,[Vector3(-21,0,0),Vector3(-21,63,0),Vector3(0,112,0),Vector3(21,63,0),Vector3(21,0,0)],a,true)
			_ring(mesh,_at(frame,Vector3(0,63,0)),13,13,b)
			for x: float in [-15.0,0.0,15.0]:
				_path(mesh,frame,[Vector3(x,0,0),Vector3(x-10,-40,5),Vector3(x+10,-40,5),Vector3(x,0,0)],b)
		"pylon":
			_path(mesh,frame,[Vector3(-35,0,0),Vector3(-8,114,0),Vector3(8,114,0),Vector3(35,0,0)],a,true)
			for y: float in [25.0,55.0,85.0]:
				_path(mesh,frame,[Vector3(-49,y,0),Vector3(49,y,0)],b)
				_path(mesh,frame,[Vector3(-23,y,0),Vector3(19,y+22,0),Vector3(23,y,0),Vector3(-19,y+22,0)],a)
		"palace":
			_box(mesh,frame,64,54,26,a)
			for x: float in [-45.0,0.0,45.0]:
				_box(mesh,_at(frame,Vector3(x,54,0)),12,29,15,b)
				_path(mesh,frame,[Vector3(x-17,83,0),Vector3(x,109,0),Vector3(x+17,83,0)],a)
		"motor":
			for i in range(4):
				var f := _at(frame,Vector3(0,float(i)*15.0,float(i)*22.0))
				_path(mesh,f,[Vector3(-57,0,0),Vector3(-20,38,0),Vector3(20,38,0),Vector3(57,0,0)],a)
				_path(mesh,f,[Vector3(-40,6,0),Vector3(40,6,0)],b)
		"keys":
			for i in range(8):
				var f := _at(frame,Vector3(float(i-4)*16.0,0,0))
				_box(mesh,f,7.0,25.0+float(i%3)*15.0,27.0,a if i%3==0 else b)
		"disco":
			for y: float in [-36.0,-18.0,0.0,18.0,36.0]:
				var radius := sqrt(maxf(0.0,45.0*45.0-y*y))
				_ring(mesh,_at(frame,Vector3(0,y+65,0)),radius,9.0,a)
			for tilt: float in [-0.8,0.0,0.8]:
				_ring(mesh,_at(frame,Vector3(0,65,0)),45,45,b,0.0,tilt)
		"marquee":
			_box(mesh,frame,65,78,12,a)
			_box(mesh,_at(frame,Vector3(0,8,14)),53,61,2,b)
			for i in range(7):
				var x := float(i-3)*16.0
				_ring(mesh,_at(frame,Vector3(x,91,10)),5,5,b)
		"pulse":
			_box(mesh,frame,65,52,8,a)
			_path(mesh,frame,[Vector3(-61,26,10),Vector3(-35,26,10),Vector3(-19,41,10),Vector3(-3,4,10),Vector3(14,47,10),Vector3(28,26,10),Vector3(61,26,10)],b)
		"speaker":
			_box(mesh,frame,53,110,28,a)
			for y: float in [28.0,79.0]:
				_ring(mesh,_at(frame,Vector3(0,y,29)),24,24,b)
				_ring(mesh,_at(frame,Vector3(0,y,30)),12,12,a)
		"banners":
			for i in range(3):
				var x := float(i-1)*46.0
				_path(mesh,frame,[Vector3(x,0,0),Vector3(x,100,0),Vector3(x+30,90,0),Vector3(x,64,0)],a if i%2==0 else b)
		"jukebox":
			_box(mesh,frame,43,48,22,a)
			_ring(mesh,_at(frame,Vector3(0,48,0)),43,39,b)
			for x: float in [-26.0,-13.0,0.0,13.0,26.0]:
				_path(mesh,frame,[Vector3(x,8,23),Vector3(x,43,23)],a)
		"funk":
			for i in range(6):
				var f := _at(frame,Vector3(float(i-3)*21.0,0,float(i%2)*18.0))
				_box(mesh,f,8,20+float((i*7)%5)*17,12,a if i%2==0 else b)
			_path(mesh,frame,[Vector3(-70,95,0),Vector3(-35,112,0),Vector3(0,95,0),Vector3(35,112,0),Vector3(70,95,0)],b)
		"parade":
			for i in range(4):
				var x := float(i)*33.0-49.5
				_box(mesh,_at(frame,Vector3(x,0,0)),10,45,10,a)
				_ring(mesh,_at(frame,Vector3(x,66,0)),19,19,b)
			_path(mesh,frame,[Vector3(-65,92,0),Vector3(65,92,0)],a)

static func decorate(parent: Node3D, points: Array[Transform3D], mode: int, section: Dictionary, duration: float) -> void:
	var world := profile(mode)
	if points.size()<2 or world.is_empty():
		return
	var chapter := clampf(float(section.get("start",0.0))/maxf(duration,0.01),0.0,1.0)
	var hue := float(section.get("hue",world[2]))
	var hook := bool(section.get("chorus",false))
	var stage_scale := clampf(float(section.get("stage_scale",1.0)),0.4,1.55)
	var stage_act := int(section.get("stage_act",0))
	var stage_peak := clampf(float(section.get("stage_peak",0.0)),0.0,1.0)
	var energy := clampf((0.82 if hook else 0.48)*stage_scale+chapter*0.12,0.2,0.95)
	var a := Color.from_hsv(fposmod(float(world[2])+wrapf(hue-float(world[2]),-0.5,0.5)*0.22,1.0),0.73,energy)
	var b := Color.from_hsv(float(world[3]),0.68,0.95 if hook else 0.70)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_LINES)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mesh.set_material(mat)
	# Keep world landmarks beyond even loop branches; use upright world frames
	# rather than banking the scenery with the track.
	for side: float in [-1.0,1.0]:
		var fraction := 0.30 if side<0.0 else 0.72
		var sample_frame := points[clampi(roundi(float(points.size()-1)*fraction),0,points.size()-1)]
		var forward := -sample_frame.basis.z
		forward.y = 0.0
		if forward.length_squared()<0.001:
			forward = Vector3.FORWARD
		var upright := Basis.looking_at(forward.normalized(),Vector3.UP)
		var scale := float(world[4])*(1.22 if hook else 1.0)*lerpf(0.82,1.20,clampf(stage_scale/1.5,0.0,1.0))
		var location := sample_frame.origin+upright.x*side*(scale*94.0+float(world[5]))+Vector3.UP*(float(world[6])+stage_peak*stage_act*12.0)
		var frame := Transform3D(upright.scaled(Vector3.ONE*scale),location)
		_motif(mesh,frame,str(world[1]),a,b,chapter)
		# Later acts expand the actual world: distant matching monuments,
		# not a flat recolor. Keep the second layer farther from the road.
		if stage_act>=1:
			var distant := _at(frame,Vector3(side*110.0,25.0,-75.0))
			_motif(mesh,distant,str(world[1]),b,a,chapter)
		if stage_act==2 and hook:
			var final_frame := _at(frame,Vector3(side*210.0,68.0,-135.0))
			_motif(mesh,final_frame,str(world[1]),a,b,chapter)
	var instance := MeshInstance3D.new()
	instance.name = "SongWorld"
	instance.mesh = mesh.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
