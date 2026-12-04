extends Node3D
## Peaceful closing tableaux remain on the shoulders while the last
## chorus formation can still march separately, nearer the road.
const Protester = preload("res://scripts/war_protester_actor.gd")
const MODE := 24
const BEGIN := 176.31
const PAIRS := 4
const SPACING := 100.0
const MARGIN := 43.0
var actors: Array[Node3D] = []
var active_positions := PackedVector3Array()

func _ready() -> void:
	top_level = true
	hide()

func _build() -> void:
	for i in range(PAIRS*2):
		var actor := Protester.build(i)
		actor.name="PeaceDemonstrator_%d"%i
		add_child(actor)
		actors.append(actor)

func update_scene(course: Node3D, score: Dictionary, distance: float, timeline: float) -> void:
	var t := timeline-float(score.get("pre",0.0))
	active_positions.clear()
	if int(score.get("mode",0))!=MODE or t<BEGIN or t>float(score.get("duration",0.0))+.03:
		hide()
		return
	if actors.is_empty():
		_build()
	for i in range(PAIRS*2):
		var flank := 0 if i<PAIRS else 1
		var side := -1.0 if flank==0 else 1.0
		var row := posmod(i,PAIRS)
		var stagger := flank*37.0
		var anchor := ceilf((distance+83.0-stagger)/SPACING)*SPACING+float(row)*SPACING+stagger
		var actor := actors[i]
		if not bool(course.call("has_distance",anchor)):
			actor.hide()
			continue
		var margin := MARGIN+float(posmod(i,3))*4.0
		var width: float = course.call("half_width_at",anchor)
		var frame: Transform3D = course.call("surface_frame",anchor,side*(width+margin))
		# Angle signs toward the rider's approach, not away down the road.
		var forward := (frame.basis.z-frame.basis.x*side*.58)
		forward.y=0.0
		if forward.length_squared()<.05:
			forward=Vector3.BACK
		forward=forward.normalized()
		var basis := Basis(forward.cross(Vector3.UP),Vector3.UP,-forward).orthonormalized()
		var size := 8.6+float(posmod(i+row,3))*.55
		actor.global_transform=Transform3D(basis.scaled_local(Vector3.ONE*size),frame.origin)
		Protester.pose(actor,t-BEGIN,float(i)*.137)
		actor.show()
		active_positions.append(frame.origin)
	show()
