extends SceneTree
const Game = preload("res://scripts/game.gd")
const Wheel = preload("res://scripts/war_wheel.gd")
const Stones = preload("res://scripts/war_memorial_fx.gd")
const Wisps = preload("res://scripts/war_wisp_fx.gd")
const Protest = preload("res://scripts/war_protest_fx.gd")
const Verse = preload("res://scripts/war_verse.gd")

func _initialize() -> void:
	call_deferred("_audit")

func _seek(game: Node3D,pre: float,t: float) -> void:
	game.run_time=pre+t
	game.runner.distance=game.course.song_distance_at(game.run_time)
	game.course.stream(game.runner.distance,game.course.song_velocity_at(game.run_time))
	game._update_campaign_show()

func _audit() -> void:
	var game := Game.new()
	root.add_child(game)
	game.mode=Wheel.MODE
	game._restart()
	game.set_process(false)
	game.set_physics_process(false)
	var score: Dictionary=game.course.song_cues[0]["campaign_show"]
	var pre := float(score["pre"])
	for window: Vector2 in Stones.WINDOWS:
		_seek(game,pre,window.x-.02)
		assert(not game.war_memorial.visible)
		_seek(game,pre,window.x+.21)
		assert(game.war_memorial.visible and game.war_memorial.active_positions.size()>=32)
		assert(not game.campaign_fx.visible)
		_seek(game,pre,window.y+.02)
		assert(not game.war_memorial.visible)
	assert(game.war_memorial.find_children("*","CollisionObject3D",true,false).is_empty())

	_seek(game,pre,(Wheel.START+Wheel.END)*.5)
	var middle: float=game.runner.distance
	var section := {}
	for span: Dictionary in game.course.song_sections:
		if span["kind"]==Wheel.KIND:
			section=span
	assert(not section.is_empty() and absf(float(section["start"])-pre-Wheel.START)<.01)
	var idx: int=game.course.chunk_index_at(middle)
	var chunk: Node3D=game.course.chunks[idx]["node"]
	var wheel: MeshInstance3D=chunk.get_node("WarSpokedWheel")
	assert(wheel.mesh.get_surface_count()==1 and wheel.mesh.get_aabb().size.y>80.0)
	assert(wheel.find_children("*","CollisionObject3D",true,false).is_empty())
	await physics_frame
	await process_frame
	var inverted := false
	for frac: float in [.05,.26,.5,.74,.95]:
		var t := lerpf(Wheel.START,Wheel.END,frac)
		var pos: float=game.course.song_distance_at(pre+t)
		for lane: float in [-27,0,27]:
			var frame: Transform3D=game.course.surface_frame(pos,lane,1)
			inverted=inverted or frame.basis.y.y<-.65
			var ray:=PhysicsRayQueryParameters3D.create(frame.origin+frame.basis.y*4.0,frame.origin-frame.basis.y*4.0,1)
			ray.hit_back_faces=true
			var hit:=game.get_world_3d().direct_space_state.intersect_ray(ray)
			assert(not hit.is_empty() and (hit.position as Vector3).distance_to(frame.origin)<.85)
	assert(inverted)
	_seek(game,pre,Wisps.BEGIN-.01)
	assert(not game.war_wisps.visible)
	_seek(game,pre,Wisps.BEGIN+.49)
	assert(game.war_wisps.visible and game.war_wisps.active_positions.size()>=4)
	assert(not game.campaign_fx.visible and game.war_wisps.find_children("*","CollisionObject3D",true,false).is_empty())
	_seek(game,pre,Wisps.END+.01)
	assert(not game.war_wisps.visible)

	_seek(game,pre,Protest.BEGIN-.03)
	assert(not game.war_protests.visible)
	for t: float in [Protest.BEGIN+.03,181.0,185.0,191.0,200.5]:
		_seek(game,pre,t)
		assert(game.war_protests.visible and game.war_protests.active_positions.size()>=6)
		assert((game.war_verse.active_scene==Verse.Scene.MARCH)==(Verse.chorus_at(t)!=Vector2.ZERO))
	assert(game.war_protests.find_children("*","CollisionObject3D",true,false).is_empty())
	game.song_level.complete=true
	game.run_finished=true
	_seek(game,pre,float(score["duration"]))
	assert(game.war_protests.visible)
	game.war_protests.update_scene(game.course,{"mode":21,"duration":201.064},game.runner.distance,180.0)
	assert(not game.war_protests.visible)
	game.free()
	print("WAR LATE SHOW PASS: three gravestone cues, physical spoked loop, rising wisps, and continuous protests with a separate march")
	quit()
