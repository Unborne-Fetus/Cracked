extends SceneTree
const Props = preload("res://scripts/campaign_props.gd")
const FX = preload("res://scripts/campaign_show_fx.gd")

func _initialize() -> void:
	call_deferred("_audit")

func _audit() -> void:
	var shapes: Dictionary = {}
	var peak_triangles := 0
	for mode in range(6,28):
		if mode in [Props.QUEEN, Props.VEGAS]:
			if Props.has_mode(mode) or Props.mesh_for(mode) != null:
				quit(1)
				return
			continue
		for form in range(1 if mode==Props.WAR else 2):
			var mesh := Props.mesh_for(mode,"",form)
			if mesh == null or mesh.get_surface_count() != 1:
				push_error("Missing song geometry %s/%s" % [mode,form])
				quit(1)
				return
			var surface := mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
			var signature := hash(vertices)
			peak_triangles = maxi(peak_triangles, vertices.size() / 3)
			if vertices.size() < 100 or vertices.size() > 12000 or shapes.has(signature):
				push_error("Duplicate or unreasonable song geometry %s/%s" % [mode,form])
				quit(1)
				return
			shapes[signature] = true
	var fx := FX.new()
	root.add_child(fx)
	await process_frame
	if fx._batch_for(6,"gate").mesh == fx._batch_for(7,"gate").mesh or fx._batch_for(6,"gate").mesh == fx._batch_for(6,"tower").mesh:
		push_error("Timed effects share generic models")
		quit(1)
		return
	var holder := Node3D.new()
	root.add_child(holder)
	var route: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D(Basis.IDENTITY,Vector3(0,0,-192))]
	for chunk_index in range(8):
		Props.decorate(holder,route,Props.VEGAS,chunk_index)
	assert(holder.get_child_count() == 0, "Vegas uses hand-timed props only")
	assert(Props.mesh_for(Props.WAR,"gate")==Props.mesh_for(Props.WAR,"tower"))
	Props.decorate(holder,route,Props.WAR,0)
	assert(holder.get_child_count()==1,"No incidental War peace-sign model")
	holder.get_child(0).free()
	Props.decorate(holder,route,6,0)
	if holder.get_child_count() != 2 or not holder.find_children("*","CollisionObject3D",true,false).is_empty():
		push_error("Static scenic draw-call/collision budget exceeded")
		quit(1)
		return
	print("CAMPAIGN PROPS PASS: 39 geometrically distinct static/timed models; no automatic Queen or Vegas props, no colliders. Peak %d triangles per mesh." % peak_triangles)
	quit()
