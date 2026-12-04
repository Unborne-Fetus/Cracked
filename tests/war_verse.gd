extends SceneTree
const Game = preload("res://scripts/game.gd")
const Scene = preload("res://scripts/war_verse.gd")

func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var game := Game.new()
	root.add_child(game)
	game.mode=Scene.MODE
	game._restart()
	game.set_process(false)
	game.set_physics_process(false)
	var score: Dictionary=game.course.song_cues[0]["campaign_show"]
	var pre := float(score["pre"])
	var effect: Node3D=game.war_verse
	for t: float in [5.14,6.06,7.60,13.57,22.10,57.48,91.81,101.52,145.44,180.39,190.00]:
		assert(Scene.scene_at(t)!=Scene.Scene.MARCH,"march leaked onto a shouted call")
	for chorus: Vector2 in Scene.CHORUSES:
		assert(Scene.scene_at(chorus.x)==Scene.Scene.MARCH)
		assert(Scene.scene_at(chorus.y)!=Scene.Scene.MARCH)
	for cue: Vector2 in [Vector2(8.35,Scene.Scene.MARCH),Vector2(35.4,Scene.Scene.FAMILIES),Vector2(39.8,Scene.Scene.MOURNING),Vector2(44.30,Scene.Scene.SOLDIERS),Vector2(49.0,Scene.Scene.NONE),Vector2(95.9,Scene.Scene.MARCH)]:
		var t := cue.x
		var at: float=game.course.song_distance_at(pre+t)
		game.run_time=pre+t
		game.runner.distance=at
		game.course.stream(at,game.course.song_velocity_at(pre+t))
		game._update_campaign_show()
		var kind:=int(cue.y)
		assert(effect.active_scene==kind and effect.visible==(kind!=Scene.Scene.NONE))
		if kind==Scene.Scene.NONE:
			continue
		assert(effect.active_places.size()==Scene.ROWS*2)
		assert(not game.campaign_fx.visible)
		for rig: Node3D in effect.rigs:
			assert(rig.visible==(rig==effect.rigs[kind]))
		var models: Array=effect.actors[kind]
		var x: Vector3=effect.active_places[0]
		effect.update_scene(game.course,score,at,pre+t+.08)
		assert((effect.active_places[0].distance_to(x)>.45)==(kind!=Scene.Scene.MOURNING))
		for actor: Node3D in models:
			assert(actor.find_children("*","MeshInstance3D",true,false).size()<39)
			assert(actor.find_children("*","CollisionObject3D",true,false).is_empty())
		if kind==Scene.Scene.FAMILIES:
			assert(str(models[0].name).contains("Baby") and str(models[1].name).contains("Child"))
		if kind==Scene.Scene.MOURNING:
			for actor: Node3D in models:
				assert(str(actor.name).begins_with("Mourner"))
		if kind==Scene.Scene.MARCH:
			var leg0: Node3D = models[0].get_meta(&"soldier_legs")[0][3]
			var leg1: Node3D = models[1].get_meta(&"soldier_legs")[0][3]
			assert(leg0.position.is_equal_approx(leg1.position))
			var before := leg0.position.z
			effect.update_scene(game.course,score,at,pre+t+Scene.BEAT_SECONDS+.08)
			assert(is_equal_approx(leg0.position.z+.055,-(before+.055)))
	effect.update_scene(game.course,{"mode":21},game.runner.distance,Scene.FAMILIES+.2)
	assert(not effect.visible and effect.active_places.is_empty())
	game.free()
	print("WAR VERSE PASS: distinct roadside story actors, moving/still cues, unison march and no marching during calls")
	quit()
