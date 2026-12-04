extends RefCounted
## Fictional, noninteractive silhouette for the War roadside vignette.
static var _skin := {}
static var _box := BoxMesh.new()
static var _round := SphereMesh.new()


static func _ink(color: Color) -> StandardMaterial3D:
	if not _skin.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		_skin[color] = mat
	return _skin[color]


static func _piece(parent: Node3D, at: Vector3, size: Vector3, color: Color, rounded: bool = false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _round if rounded else _box
	part.material_override = _ink(color)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.scale = size
	part.position = at
	parent.add_child(part)
	return part


static func _bone(child: Node3D, a: Vector3, b: Vector3, thickness: float) -> void:
	var length := b-a
	child.position = a.lerp(b,.5)
	child.basis = Basis(Quaternion(Vector3.UP,length.normalized())).scaled_local(Vector3(thickness,length.length()+.045,thickness))


static func build(variant: int, marching: bool = false) -> Node3D:
	_round.radial_segments=8
	_round.rings=4
	var actor := Node3D.new()
	actor.name="SoldierSilhouette"
	var uniform := [Color("#596353"),Color("#4f605c"),Color("#73775c")][posmod(variant,3)] as Color
	var jacket := uniform.lightened(.16)
	var boots := Color("#303a3a")
	var skin := [Color("#ba987d"),Color("#856a5a"),Color("#b3a284")][posmod(variant,3)] as Color
	var hold_side := 1.0 if variant%2==0 else -1.0
	var chest := Node3D.new()
	actor.add_child(chest)
	_piece(chest,Vector3(0,.20,0),Vector3(.59,.56,.35),jacket)
	_piece(chest,Vector3(0,-.06,.02),Vector3(.47,.20,.34),uniform)
	_piece(chest,Vector3(0,.025,-.045),Vector3(.505,.09,.35),boots)
	_piece(chest,Vector3(0,.24,.20),Vector3(.41,.42,.16),uniform.darkened(.23))
	_piece(chest,Vector3(.095,.22,-.185),Vector3(.1,.40,.024),uniform.darkened(.23)).rotation.z=.31
	_piece(chest,Vector3(0,.52,0),Vector3(.16,.14,.15),skin)
	_piece(chest,Vector3(0,.67,-.02),Vector3(.30,.35,.30),skin,true)
	_piece(chest,Vector3(0,.79,-.005),Vector3(.43,.28,.45),uniform.darkened(.20),true)
	_piece(chest,Vector3(0,.744,-.045),Vector3(.44,.065,.43),uniform.lightened(.05))
	var arms: Array[Node3D] = []
	if marching:
		for side: float in [-1.0,1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side*.295,.40,0)
			chest.add_child(pivot)
			_piece(pivot,Vector3(side*.028,-.15,0),Vector3(.161,.34,.155),jacket)
			_piece(pivot,Vector3(side*.037,-.36,-.07),Vector3(.13,.25,.13),uniform).rotation.x=.38
			_piece(pivot,Vector3(side*.039,-.475,-.12),Vector3(.123,.14,.13),skin,true)
			arms.append(pivot)
	else:
		# The raised hand touches the helmet; the other arm carries a deliberately
		# simplified solid stage prop, with no functional details or animation.
		var cap_hand := Vector3(hold_side*.188,.83,-.038)
		var cap_elbow := Vector3(hold_side*.415,.51,-.11)
		var shoulder := Vector3(hold_side*.27,.38,0)
		var upper := _piece(chest,Vector3.ZERO,Vector3.ONE,jacket)
		var lower := _piece(chest,Vector3.ZERO,Vector3.ONE,uniform)
		_bone(upper,shoulder,cap_elbow,.145)
		_bone(lower,cap_elbow,cap_hand,.108)
		_piece(chest,cap_hand,Vector3(.125,.14,.135),skin,true)
		var prop_hand := Vector3(-hold_side*.37,-.015,-.17)
		var prop_elbow := Vector3(-hold_side*.49,.12,.045)
		upper = _piece(chest,Vector3.ZERO,Vector3.ONE,jacket)
		lower = _piece(chest,Vector3.ZERO,Vector3.ONE,uniform)
		_bone(upper,Vector3(-hold_side*.27,.38,0),prop_elbow,.145)
		_bone(lower,prop_elbow,prop_hand,.111)
		var prop := Node3D.new()
		prop.position=prop_hand
		prop.rotation=Vector3(-.34,hold_side*.09,hold_side*.33)
		chest.add_child(prop)
		_piece(prop,Vector3(0,0,-.02),Vector3(.105,.10,.57),boots)
		_piece(prop,Vector3(0,-.045,.29),Vector3(.13,.17,.24),uniform.darkened(.29))
		_piece(chest,prop_hand,Vector3(.122,.15,.135),skin,true)
	var legs: Array[Array] = []
	for side: float in [-1.0,1.0]:
		var thigh := _piece(actor,Vector3.ZERO,Vector3.ONE,uniform)
		var shin := _piece(actor,Vector3.ZERO,Vector3.ONE,uniform.darkened(.11))
		var shoe := _piece(actor,Vector3.ZERO,Vector3(.168,.14,.31),boots)
		legs.append([side,thigh,shin,shoe])
	actor.set_meta(&"soldier_chest",chest)
	actor.set_meta(&"soldier_legs",legs)
	actor.set_meta(&"march_arms",arms)
	pose(actor,0.0,float(variant)*.24)
	return actor


static func pose(actor: Node3D,time: float,phase: float) -> void:
	var chest: Node3D = actor.get_meta(&"soldier_chest")
	var gait := time*11.7+phase*TAU
	var bounce := .035+.035*cos(gait*2.0)
	chest.position = Vector3(.018*sin(gait),1.02+bounce,-.055)
	chest.rotation = Vector3(-.27+.035*cos(gait*2.0),.048*sin(gait),-.047*cos(gait))
	var legs: Array = actor.get_meta(&"soldier_legs")
	for leg: Array in legs:
		var side := float(leg[0])
		var p := gait+(PI if side>0.0 else 0.0)
		var travel := cos(p)
		var lift := maxf(0.0,sin(p))
		var hip := Vector3(side*.14,.97+bounce,-.035)
		var heel := Vector3(side*(.15+.022*lift),.085+.31*lift,.36*travel)
		var knee := hip.lerp(heel,.51)+Vector3(side*.016,.067*lift,-.11-.15*lift)
		_bone(leg[1],hip,knee,.187)
		_bone(leg[2],knee,heel,.132)
		var shoe: Node3D = leg[3]
		shoe.position=heel-Vector3(0,.012,.063)
		shoe.rotation.x = -.38*lift+.14*travel


static func march(actor: Node3D, beat_count: float) -> void:
	# One alternating planted foot per beat; spacing and poses derive
	# from the recording clock rather than a wall-clock timer.
	var gait := beat_count*PI
	var pulse := sin(gait)
	var chest: Node3D = actor.get_meta(&"soldier_chest")
	chest.position = Vector3(0,1.025+.022*absf(pulse),0)
	chest.rotation = Vector3(-.035,.045*pulse,0)
	var arms: Array = actor.get_meta(&"march_arms")
	for i in range(arms.size()):
		arms[i].rotation.x = pulse*(.49 if i==0 else -.49)
	var legs: Array = actor.get_meta(&"soldier_legs")
	for leg: Array in legs:
		var side := float(leg[0])
		var a := gait+(PI if side>0.0 else 0.0)
		var lift := maxf(0.0,sin(a))
		var hip := Vector3(side*.14,.98,0)
		var foot := Vector3(side*.145,.085+.19*lift,.35*cos(a))
		var knee := hip.lerp(foot,.53)+Vector3(0,.07*lift,-.10-.10*lift)
		_bone(leg[1],hip,knee,.187)
		_bone(leg[2],knee,foot,.132)
		var shoe: Node3D = leg[3]
		shoe.position=foot-Vector3(0,.012,.055)
		shoe.rotation.x=-.23*lift
