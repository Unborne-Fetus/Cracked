extends Node3D
## Song-authored, non-interactive roadside story. The figures don't touch
## the rider, alter the road, or persist outside their own lyric.
const Family = preload("res://scripts/war_family_actor.gd")
const Mourner = preload("res://scripts/war_mourner_actor.gd")
const Soldier = preload("res://scripts/war_soldier_actor.gd")
const MODE := 24
const FAMILIES := 35.08
const MOURNING := 39.32
const SOLDIERS := 43.95
const END := 48.26
const ROWS := 3
const ROW_GAP := 103.0
const ROAD_MARGIN := 18.0
const SCALE := 8.2
const AHEAD := 77.0
const WALK_SPEED := 11.3
const MARCH_SPEED := 5.8
const BEAT_SECONDS := 60.0/108.11
# Responses only. The separate shouted call is expressly not a march cue.
const CHORUSES := [
	Vector2(7.92,12.84),Vector2(16.84,20.80),Vector2(25.18,29.36),
	Vector2(52.85,56.55),Vector2(60.44,64.90),
	Vector2(95.34,100.40),Vector2(103.41,109.51),
	Vector2(139.26,144.12),Vector2(151.18,154.46),
	Vector2(184.32,188.64),Vector2(192.14,196.61),
]

enum Scene { NONE = -1, FAMILIES, MOURNING, SOLDIERS, MARCH }

var rigs: Array[Node3D] = []
var actors: Array[Array] = []
var active_scene := Scene.NONE
var active_places: Array[Vector3] = []

static func chorus_at(t: float) -> Vector2:
	for window: Vector2 in CHORUSES:
		if t>=window.x and t<window.y:
			return window
	return Vector2.ZERO

static func scene_at(t: float) -> int:
	if chorus_at(t)!=Vector2.ZERO:
		return Scene.MARCH
	if t>=FAMILIES and t<MOURNING:
		return Scene.FAMILIES
	if t>=MOURNING and t<SOLDIERS:
		return Scene.MOURNING
	if t>=SOLDIERS and t<END:
		return Scene.SOLDIERS
	return Scene.NONE

func _ready() -> void:
	top_level = true
	hide()

func _ensure_scene(which: int) -> void:
	if not rigs.is_empty():
		return
	for i in range(4):
		var rig := Node3D.new()
		rig.name = ["WarFamilies","WarMourners","WarSoldiers","WarChorusMarch"][i]
		rig.hide()
		add_child(rig)
		rigs.append(rig)
		actors.append([])
	# Instantiate on first cue use, then keep the six actors per scene
	# alive only as a hidden pool. No allocations while the models run.
	_add_actors(which)

func _add_actors(which: int) -> void:
	if not actors[which].is_empty():
		return
	for i in range(ROWS*2):
		var actor: Node3D
		match which:
			Scene.FAMILIES: actor = Family.build(i)
			Scene.MOURNING: actor = Mourner.build(i)
			_: actor = Soldier.build(i,which==Scene.MARCH)
		actor.name = "%s_%d" % [actor.name,i]
		rigs[which].add_child(actor)
		actors[which].append(actor)

func update_scene(course: Node3D, score: Dictionary, distance: float, timeline: float) -> void:
	var t := timeline-float(score.get("pre",0))
	var active := scene_at(t) if int(score.get("mode",0))==MODE else Scene.NONE
	if active==Scene.NONE:
		if active_scene!=Scene.NONE and not rigs.is_empty():
			rigs[active_scene].hide()
		active_scene = Scene.NONE
		active_places.clear()
		hide()
		return
	_ensure_scene(active)
	if active != active_scene:
		if active_scene!=Scene.NONE:
			rigs[active_scene].hide()
		_add_actors(active)
		active_scene=active
		rigs[active].show()
	active_places.clear()
	var window := chorus_at(t)
	var scene_start := FAMILIES
	match active:
		Scene.MOURNING: scene_start=MOURNING
		Scene.SOLDIERS: scene_start=SOLDIERS
		Scene.MARCH: scene_start=window.x
	var elapsed := t-scene_start
	var motion := MARCH_SPEED if active==Scene.MARCH else (0.0 if active==Scene.MOURNING else WALK_SPEED)
	var advance := elapsed*motion
	for side_index in range(2):
		var side := -1.0 if side_index==0 else 1.0
		var stagger := 0.0 if active==Scene.MARCH else float(side_index)*34.0
		var row_base := ceili((distance+AHEAD-stagger-advance)/ROW_GAP)
		for row in range(ROWS):
			var slot := side_index*ROWS+row
			var actor: Node3D = actors[active][slot]
			var row_id := row_base+row
			var at := float(row_id)*ROW_GAP+stagger+advance
			if not bool(course.call("has_distance",at)):
				actor.hide()
				continue
			var off := ROAD_MARGIN+float(posmod(row_id+side_index,3))*2.25
			var width: float = course.call("half_width_at",at)
			var frame: Transform3D = course.call("surface_frame",at,side*(width+off))
			var up := Vector3.UP
			var forward := -frame.basis.z
			forward.y=0.0
			if forward.length_squared()<.05:
				forward=Vector3.FORWARD
			forward=forward.normalized()
			var facing := forward.rotated(up,-side*(1.20 if active==Scene.MOURNING else .42))
			var actor_basis := Basis(facing.cross(up).normalized(),up,-facing)
			var size := SCALE+float(posmod(slot,3))*.23
			actor.global_transform=Transform3D(actor_basis.scaled_local(Vector3.ONE*size),frame.origin)
			var phase := fposmod(float(row_id)*.37+float(side_index)*.11,1.0)
			match active:
				Scene.FAMILIES: Family.pose(actor,elapsed,phase)
				Scene.MOURNING: Mourner.pose(actor,elapsed,phase)
				Scene.MARCH: Soldier.march(actor,elapsed/BEAT_SECONDS)
				_: Soldier.pose(actor,elapsed,phase)
			actor.show()
			active_places.append(frame.origin)
	show()
