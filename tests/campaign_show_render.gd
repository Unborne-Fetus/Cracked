extends SceneTree
const FX = preload("res://scripts/campaign_show_fx.gd")

class Track extends Node3D:
	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < 900.0
	func half_width_at(_at: float) -> float:
		return 43.0
	func surface_frame(at: float, across: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY,Vector3(across,0.0,-at))

func _initialize() -> void:
	call_deferred("_run")

func _frame() -> Image:
	for i in range(4):
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _run() -> void:
	var track := Track.new()
	var fx := FX.new()
	var camera := Camera3D.new()
	root.add_child(track)
	root.add_child(fx)
	root.add_child(camera)
	camera.position = Vector3(0.0,18.0,0.0)
	camera.look_at(Vector3(0.0,34.0,-145.0))
	camera.make_current()
	var baseline: Image = await _frame()
	if baseline == null or baseline.is_empty():
		printerr("CAMPAIGN RENDER FAIL: no Compatibility framebuffer")
		quit(1)
		return
	for piece: String in ["gate","fountain","comet","road","laser","burst"]:
		var score := {"mode":6,"pre":0.0,"cues":[{"at":0.0,"span":5.0,"shape":piece,"label":piece,"side":0,"scale":1.5,"color":"#ff7538"}]}
		fx.update_scene(track,score,0.0,2.15)
		var frame: Image = await _frame()
		if frame == null or frame.is_empty():
			printerr("CAMPAIGN RENDER FAIL: no framebuffer for ", piece)
			quit(1)
			return
		var changed := 0
		for y in range(8,frame.get_height()-8,4):
			for x in range(8,frame.get_width()-8,4):
				var c := frame.get_pixel(x,y)
				var b := baseline.get_pixel(x,y)
				changed += int(maxf(absf(c.r-b.r),maxf(absf(c.g-b.g),absf(c.b-b.b)))>0.04)
		if changed<5:
			printerr("CAMPAIGN RENDER FAIL: ", piece, " produced ",changed," visible samples")
			quit(1)
			return
		print("CAMPAIGN RENDER ",piece,": ",changed," visible samples")
	print("CAMPAIGN RENDER PASS: actual Compatibility readback for six show families")
	quit()
