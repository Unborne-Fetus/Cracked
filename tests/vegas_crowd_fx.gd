extends SceneTree
const FX = preload("res://scripts/vegas_crowd_fx.gd")
const SongScenery = preload("res://scripts/song_scenery.gd")

class FakeRoute extends Node3D:
	var origin_shift := Vector3.ZERO
	var far := 9000.0
	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < far
	func half_width_at(_at: float) -> float:
		return 55.0
	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY,Vector3(lane,12.0,-at)-origin_shift)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var fx := FX.new()
	var route := FakeRoute.new()
	root.add_child(route)
	root.add_child(fx)
	assert(not fx.visible and fx.batches.size()==2)
	fx.update_scene(route,660.0,22.0,true)
	assert(fx.visible)
	var prior: Array[Vector3] = []
	for side_index in range(2):
		var sign_side := -1.0 if side_index == 0 else 1.0
		var batch: MultiMesh = fx.batches[side_index].multimesh
		var mesh_data: PackedVector3Array = batch.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		assert(mesh_data.size() == (SongScenery._dancer(sign_side)[0].size() - 1) * 6 * 3)
		assert(batch.visible_instance_count == FX.ROW_COUNT*FX.RANKS and batch.visible_instance_count >= 30)
		for i in range(batch.visible_instance_count):
			var local := fx._pose_at(route, fx.cached_rows[i], side_index)
			# All outline vertices, not merely prop centers, stay off the road.
			for p: Vector3 in mesh_data:
				assert((local*p).x*sign_side > route.half_width_at(0.0))
		prior.append(fx._pose_at(route, fx.cached_rows[0], side_index).origin)
		assert(prior[side_index].distance_to(fx._pose_at(route, fx.cached_rows[1], side_index).origin)>9.0)
	route.origin_shift = Vector3(100,20,-500)
	fx.update_scene(route,660.0,22.1,true)
	assert(fx.global_position.is_equal_approx(-route.origin_shift))
	for side_index in range(2):
		var predicted: Vector3 = fx._pose_at(route, fx.cached_rows[0], side_index).origin
		assert(predicted.is_equal_approx(prior[side_index]+fx.global_position))
	fx.update_scene(route,800.0,26.2,true)
	fx.update_scene(route,660.0,22.0,true)
	for side_index in range(2):
		var p: Vector3 = fx._pose_at(route, fx.cached_rows[0], side_index).origin
		assert((p+fx.global_position+route.origin_shift).is_equal_approx(prior[side_index]))
	route.far = 663.0
	fx.update_scene(route,660.0,22.0,true)
	assert(fx.batches[0].multimesh.visible_instance_count < FX.ROW_COUNT*FX.RANKS)
	fx.update_scene(route,660.0,31.0,false)
	assert(not fx.visible and fx.batches[0].multimesh.visible_instance_count == 0)
	assert(fx.find_children("*","CollisionObject3D",true,false).is_empty())
	print("VEGAS CROWD PASS: original Lady dancers, 76 bounded instances, both sides, full mesh clearance, rebase, seek, gating")
	quit()
