extends RefCounted
## Fictional roadside mourners. Their cloth, posture and gestures carry
## the scene; no children, violent detail, or collision geometry.

const DRESSES := [Color("#49374f"),Color("#405060"),Color("#645365"),Color("#424052")]
const SHAWLS := [Color("#867586"),Color("#8c929e"),Color("#a49293"),Color("#857587")]
const SKIN := [Color("#ae8274"),Color("#d1a58b"),Color("#825c55"),Color("#bc9079")]
static var _materials: Dictionary = {}

static func _paint(tint: Color) -> StandardMaterial3D:
	if not _materials.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = .92
		# A little lift keeps the faces and hand gestures readable at dusk.
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = .22
		_materials[tint] = material
	return _materials[tint]

static func _piece(parent: Node3D, mesh: PrimitiveMesh, p: Vector3, tint: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _paint(tint)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.position = p
	parent.add_child(visual)
	return visual

static func _oval(parent: Node3D, p: Vector3, dims: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = .5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var visual := _piece(parent,mesh,p,tint)
	visual.scale = dims
	return visual

static func _cloth(parent: Node3D, p: Vector3, span: float, hem: float, crown: float, depth: float, tint: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = hem
	mesh.top_radius = crown
	mesh.height = span
	mesh.radial_segments = 8
	mesh.rings = 0
	var visual := _piece(parent,mesh,p,tint)
	visual.scale.z = depth
	return visual

static func _link(parent: Node3D, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var direction := b-a
	var visual := _cloth(parent,(a+b)*.5,direction.length()+width*.32,width*.57,width*.46,1.0,tint)
	visual.basis = Basis(Quaternion(Vector3.UP,direction.normalized()))

static func _hand(parent: Node3D, p: Vector3, tint: Color) -> void:
	_oval(parent,p,Vector3(.115,.155,.109),tint)

static func build(variant: int) -> Node3D:
	var index := posmod(variant,4)
	var robe: Color = DRESSES[index]
	var shawl: Color = SHAWLS[index]
	var skin: Color = SKIN[index]
	var actor := Node3D.new()
	actor.name = "Mourner"
	actor.set_meta("variant",index)
	var side := 1.0 if index % 2 == 0 else -1.0
	for x: float in [-.14,.14]:
		_oval(actor,Vector3(x,.09,-.092),Vector3(.19,.17,.36),robe.darkened(.38))
	_cloth(actor,Vector3(0,.60,.03),1.07,.38+index*.019,.20,.73,robe)
	_cloth(actor,Vector3(0,.105,.03),.055,.39+index*.019,.38+index*.019,.73,robe.lightened(.15))
	# Pleats give the hem an irregular but closed silhouette.
	for x: float in [-.22,.16]:
		var pleat := _oval(actor,Vector3(x,.46,-.185),Vector3(.055,.66,.074),robe.darkened(.14))
		pleat.rotation.z = x*.62
	var body := Node3D.new()
	body.name = "Breath"
	actor.add_child(body)
	body.position.y = 1.04
	var bodice := _cloth(body,Vector3(0,.27,.025),.60,.205,.255,.75,robe)
	bodice.rotation.x = -.11
	_oval(body,Vector3(0,.49,.033),Vector3(.67,.25,.42),shawl)
	var drape := _oval(body,Vector3(-side*.185,.30,-.129),Vector3(.25,.59,.15),shawl)
	drape.rotation.z = -side*.24
	_oval(body,Vector3(0,.62,-.055),Vector3(.16,.19,.15),skin.darkened(.10))
	var head := Node3D.new()
	head.name = "Bow"
	body.add_child(head)
	head.position = Vector3(side*.025,.68,-.088)
	_oval(head,Vector3(0,.12,-.01),Vector3(.318,.38,.28),skin)
	if index != 1:
		_oval(head,Vector3(0,.155,.047),Vector3(.402,.42,.322),shawl.darkened(.21))
		_oval(head,Vector3(0,.121,-.101),Vector3(.253,.304,.168),skin)
		_oval(head,Vector3(0,-.034,.083),Vector3(.375,.26,.25),shawl)
	else:
		_oval(head,Vector3(0,.239,.018),Vector3(.363,.145,.316),robe.darkened(.36))
		_oval(head,Vector3(0,.18,.156),Vector3(.235,.22,.16),robe.darkened(.38))
	_oval(head,Vector3(0,.09,-.188),Vector3(.067,.076,.067),skin.lightened(.12))
	for x: float in [-.063,.063]:
		var brow := _oval(head,Vector3(x,.146,-.170),Vector3(.068,.014,.025),skin.darkened(.42))
		brow.rotation.z = -x*1.8
	# Raised sleeve and folded cloth read separately from the face.
	if index % 2 == 0:
		_link(body,Vector3(side*.278,.46,0),Vector3(side*.339,.22,-.19),.212,robe)
		_link(body,Vector3(side*.339,.22,-.19),Vector3(side*.180,.59,-.265),.172,shawl)
		_hand(body,Vector3(side*.161,.618,-.282),skin)
		var linen := _oval(body,Vector3(side*.145,.642,-.310),Vector3(.151,.208,.067),Color("#b9a69e"))
		linen.rotation.z = side*.22
		_link(body,Vector3(-side*.278,.448,0),Vector3(-side*.322,.159,-.119),.190,robe)
		_link(body,Vector3(-side*.322,.159,-.119),Vector3(side*.023,.198,-.296),.155,shawl)
		_hand(body,Vector3(side*.062,.195,-.292),skin)
	else:
		# Clasped hands and close elbows, with another head angle.
		for x: float in [-1.0,1.0]:
			_link(body,Vector3(x*.276,.46,.015),Vector3(x*.325,.159,-.104),.195,robe)
			_link(body,Vector3(x*.325,.159,-.104),Vector3(x*.066,.215,-.269),.153,shawl)
			_hand(body,Vector3(x*.039,.222,-.285),skin)
	actor.scale = Vector3.ONE * (1.0 + float(index-1)*.023)
	pose(actor,0.0,0.0)
	return actor

static func pose(actor: Node3D, time: float, phase: float) -> void:
	var body := actor.get_node("Breath") as Node3D
	var head := body.get_node("Bow") as Node3D
	var index := int(actor.get_meta("variant",0))
	var side := 1.0 if index % 2 == 0 else -1.0
	var breath := sin(time*.95+phase)
	body.position.y = 1.04 + breath*.012
	body.rotation = Vector3(-.10-breath*.024,0.0,side*.027+breath*.018)
	head.rotation = Vector3(-.30+breath*.036,side*.11+sin(time*.55+phase)*.035,side*.105)
