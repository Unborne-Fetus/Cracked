extends SceneTree
const Roulette = preload("res://scripts/vegas_roulette_fx.gd")

class FlatVegas extends Node3D:
	var origin_shift := Vector3.ZERO

	func has_distance(at: float) -> bool:
		return at >= 0.0 and at < 29000.0

	func half_width_at(_at: float) -> float:
		return 58.0

	func surface_frame(at: float, lane: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY,Vector3(lane,0.0,-at)-origin_shift)

	func song_time_at(at: float) -> float:
		return at / 295.0

	func song_distance_at(t: float) -> float:
		return t * 295.0

func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var road := FlatVegas.new()
	var fx := Roulette.new()
	root.add_child(road)
	root.add_child(fx)
	await process_frame
	var first := Roulette.BEGIN
	fx.update_scene(road, road.song_distance_at(first-.05+2.0), first-.05, true)
	if not _expect(not fx.is_visible_in_tree(),"the opening gate prevents early roulette"):
		return
	fx.update_scene(road, road.song_distance_at(first+.40+2.0), first+.40,true)
	if not _expect(fx.visible and not fx.win_glow.visible and fx.wheel.global_basis.y.is_equal_approx(Vector3.UP),"upright and spinning without a premature red glow"):
		return
	if not _expect(fx.wheel.global_position.x - Roulette.WHEEL_RADIUS - 4.4 > road.half_width_at(0.0) and fx.wheel.global_basis.z.z > 0.0,"giant wheel clears lane and faces approaching rider"):
		return
	var first_angle := fx.rotor.rotation.z
	var first_ball := fx.ball.position
	fx.update_scene(road, road.song_distance_at(first+.77+2.0), first+.77,true)
	if not _expect(not is_equal_approx(fx.rotor.rotation.z,first_angle) and not fx.ball.position.is_equal_approx(first_ball),"rotor and ball both move on clock"):
		return
	var drop := Roulette.DROP+.48
	fx.update_scene(road, road.song_distance_at(drop+2.0),drop,true)
	var drop_radius := Vector2(fx.ball.position.x,fx.ball.position.y).length()
	if not _expect(drop_radius < Roulette.WHEEL_RADIUS-1.9 and drop_radius > Roulette.WHEEL_RADIUS-9.8,"ball visibly moves from outer ring to pocket"):
		return
	var finish := Roulette.LANDED+.2
	fx.update_scene(road,road.song_distance_at(finish+2.0),finish,true)
	var after := fx.wheel.global_position
	var ball_angle := atan2(fx.ball.position.y,fx.ball.position.x)
	var pocket_center := fx.rotor.rotation.z+Roulette.STEP*(Roulette.RED_WIN+.5)
	if not _expect(is_zero_approx(angle_difference(ball_angle,pocket_center)) and fx.win_glow.visible and fx.winner_rim.visible and fx._pocket_color(Roulette.RED_WIN) == fx.red,"white ball settles in outlined red pocket"):
		return
	fx.update_scene(road,road.song_distance_at(finish+2.3),finish+.30,true)
	if not _expect(fx.wheel.global_position.is_equal_approx(after),"reveal is anchored to a fixed point"):
		return
	road.origin_shift = Vector3(12.0,6.0,-900.0)
	fx.update_scene(road,road.song_distance_at(first+.40+2.0),first+.40,true)
	if not _expect(is_equal_approx(fx.rotor.rotation.z,first_angle) and fx.ball.position.is_equal_approx(first_ball),"rewind reconstructs identical rotor and ball"):
		return
	fx.update_scene(road,road.song_distance_at(finish+2.0),finish,true)
	if not _expect((fx.wheel.global_position+road.origin_shift).is_equal_approx(after),"world rebase preserves fixed reveal placement"):
		return
	fx.update_scene(road,road.song_distance_at(Roulette.END+2.0),Roulette.END,true)
	if not _expect(not fx.visible and not fx.win_glow.visible and fx.find_children("*","CollisionObject3D",true,false).is_empty(),"hide at ending, no colliders"):
		return
	print("VEGAS ROULETTE PASS: upright roadside sign, rolling ball, red finish, fixed reveal, seeks and rebase passed")
	quit()

func _expect(ok: bool, reason: String) -> bool:
	if not ok:
		push_error("Vegas roulette regression: " + reason)
		quit(1)
	return ok
