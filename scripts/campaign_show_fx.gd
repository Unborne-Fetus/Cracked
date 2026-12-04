extends Node3D
## Track-space choreography. No collision, trigger, or geometry writes.
const Score = preload("res://scripts/campaign_show_score.gd")
const Props = preload("res://scripts/campaign_props.gd")
const MAX_PARTS := 16
const GAP := 76.0
const AHEAD := 8
var visual := MultiMeshInstance3D.new()
var batch: MultiMesh
var batches: Dictionary = {}
var mat := ShaderMaterial.new()
var parts := 0
var active_name := ""
var active_shape := ""
var active_positions := PackedVector3Array()

func _ready() -> void:
	top_level = true
	mat.shader = preload("res://shaders/campaign_show.gdshader")
	visual.material_override = mat
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.custom_aabb = AABB(Vector3(-14000,-14000,-14000),Vector3(28000,28000,28000))
	add_child(visual)
	hide()

func _batch_for(mode: int, kind: String) -> MultiMesh:
	var key := "%d/%s" % [mode, kind]
	if not batches.has(key):
		var pool := MultiMesh.new()
		pool.transform_format = MultiMesh.TRANSFORM_3D
		pool.use_colors = true
		pool.mesh = Props.mesh_for(mode, kind)
		pool.instance_count = MAX_PARTS
		batches[key] = pool
	return batches[key] as MultiMesh

func reset_view() -> void:
	if batch!=null:
		batch.visible_instance_count=0
	active_positions.clear()
	parts=0
	active_name=""
	active_shape=""
	hide()

func _put(at: Vector3, orient: Basis, dims: Vector3, shade: Color, alpha: float) -> void:
	if parts >= MAX_PARTS or alpha <= .002:
		return
	batch.set_instance_transform(parts,Transform3D(orient.scaled_local(dims),at))
	batch.set_instance_color(parts,Color(shade,clampf(alpha,0.0,1.0)))
	active_positions.append(at)
	parts += 1

func _road(course: Node3D, distance: float, side: float) -> Transform3D:
	var width: float = course.call("half_width_at", distance)
	return course.call("surface_frame",distance,side*width)

func update_scene(course: Node3D, score: Dictionary, distance: float, timeline: float) -> void:
	var mode := int(score.get("mode",0))
	var cue := Score.active(score,timeline)
	if cue.is_empty() or not Props.has_mode(mode):
		if visible:
			reset_view()
		return
	var t := timeline-float(score.get("pre",0.0))-float(cue["at"])
	var span := float(cue["span"])
	var fade := smoothstep(0.0,.46,t)*(1.0-smoothstep(span-.88,span,t))
	var tint := Color.html(str(cue["color"]))
	var factor := float(cue["scale"])
	var kind := str(cue["shape"])
	active_name = str(cue["label"])
	active_shape = kind
	batch = _batch_for(mode,kind)
	if visual.multimesh != batch:
		visual.multimesh = batch
	parts = 0
	active_positions.clear()
	var sides: Array[float] = []
	var preferred := int(cue["side"])
	if preferred <= 0: sides.append(-1.0)
	if preferred >= 0: sides.append(1.0)
	var row := floori(distance/GAP)
	for i in range(AHEAD):
		var world_row := row+i
		var at := float(world_row)*GAP+43.0
		if kind in ["car","laser"]:
			at = distance+65.0+float(i)*62.0
		if at < distance-26.0 or not course.call("has_distance",at):
			continue
		var ahead := at-distance
		var edge_fade := fade*(1.0-smoothstep(425.0,645.0,ahead))
		for side: float in sides:
			var frame := _road(course,at,side)
			var outward := frame.basis.x*side
			var pat := float(posmod(world_row,11))*.613
			var step := sin(pat*3.1)*.5+.5
			var light := lerpf(.52,.84,step)*edge_fade
			var variation := tint.lerp(Color.WHITE,.14+.29*step)
			# The score controls motion while the recording controls the
			# silhouette. Every model keeps its natural proportions.
			var size := clampf(30.0 * factor,18.0,58.0)
			var offset := 34.0 + size * .65
			var lift := size * .51
			var facing := frame.basis * Basis(Vector3.UP,PI+side*.23)
			var opacity := light
			var forward_shift := 0.0
			match kind:
				"gate":
					size = minf(68.0,size * 1.28)
					offset = 46.0 + size * .68
					lift = size * .53
				"tower":
					lift += 12.0 + step * 27.0
				"shard":
					facing *= Basis(Vector3.BACK,side*(.19+.27*step))
				"fountain":
					lift += 13.0 + 34.0*(.5+.5*sin(t*4.6+pat))
				"comet":
					var p := fposmod(t*.75+pat,1.0)
					offset += 55.0*p
					lift += 47.0-24.0*p
					forward_shift = 38.0*p
					opacity *= sin(PI*p)
					facing *= Basis(Vector3.BACK,side*.2)
				"orbit", "disc":
					var spin := t*.65+pat*2.0
					facing *= Basis(Vector3.UP,spin) * Basis(Vector3.FORWARD,side*.32)
					lift += 32.0+12.0*sin(spin)
				"laser":
					facing *= Basis(Vector3.UP,side*-.39)
					lift += 9.0
				"cloud":
					offset += 25.0
					lift += 58.0+11.0*sin(t+pat)
					opacity *= .46
				"wave":
					lift += 12.0+26.0*sin(t*2.9+pat)
					facing *= Basis(Vector3.FORWARD,side*.24)
				"car":
					forward_shift = fposmod(t*14.0+step*14.0,28.0)
					offset = 26.0 + size*.62 + step*15.0
				"spark":
					var p := fposmod(t*1.28+pat,1.0)
					lift += 50.0*p
					offset += 42.0*p
					opacity *= 1.0-p
				"burst":
					var p := fposmod(t*.62+pat*.38,1.0)
					lift += 47.0+58.0*p
					offset += 43.0*p
					opacity *= 1.0-p
			var center := frame.origin+outward*offset+frame.basis.y*lift-frame.basis.z*forward_shift
			_put(center,facing,Vector3(size,size,size*.76),variation,opacity)

	batch.visible_instance_count = parts
	show()
