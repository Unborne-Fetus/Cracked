extends SceneTree
const FX = preload("res://scripts/queen_light_fx.gd")
const Show = preload("res://scripts/queen_show.gd")

class CourseStub extends Node3D:
	var shift := Vector3.ZERO
	func has_distance(_at: float) -> bool:
		return true
	func half_width_at(_at: float) -> float:
		return 25.0
	func surface_frame(at: float, across: float) -> Transform3D:
		return Transform3D(Basis.IDENTITY,Vector3(across,0,-at)-shift)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var course := CourseStub.new()
	var rider := Node3D.new()
	var limb := MeshInstance3D.new()
	var existing := StandardMaterial3D.new()
	limb.material_overlay = existing
	rider.add_child(limb)
	var fx := FX.new()
	root.add_child(course)
	root.add_child(rider)
	root.add_child(fx)
	var t := Show.THIRD_LIGHT + 0.4
	assert(not fx.visible and limb.material_overlay == existing)
	fx.update_scene(course,rider,500.0,t,true)
	assert(fx.visible and limb.material_overlay == fx.glow_material)
	assert(fx.beam_anchors.size()==2 and fx.ribbon.get_surface_count()==8)
	var initial := fx.beam_anchors.duplicate()
	assert(initial[0].x < -course.half_width_at(500.0))
	assert(initial[1].x > course.half_width_at(500.0))
	fx.update_scene(course,rider,556.0,t+0.4,true)
	for i in range(2):
		assert(fx.beam_anchors[i]-initial[i]==Vector3(0,0,-56.0), "Streaks match actual rider travel")
	course.shift=Vector3(-20.0,7.0,-90.0)
	fx.update_scene(course,rider,500.0,t,true)
	for i in range(2):
		assert(fx.beam_anchors[i]+course.shift==initial[i], "Fixed spacing after a rebase and seek")
	fx.update_scene(course,rider,500.0,t,false)
	assert(not fx.visible and limb.material_overlay == existing and fx.beam_anchors.is_empty())
	assert(fx.find_children("*","CollisionObject3D",true,false).is_empty())
	print("QUEEN LIGHT FX PASS: white glow, paired rider-paced streaks, rebase, and cosmetic restoration")
	quit()
