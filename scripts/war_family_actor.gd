extends RefCounted
## Small, non-graphic roadside tableaux for War's first verse.
## Local forward is -Z. The carrier and the held child never separate.

static func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

static func _part(parent: Node3D, mesh: PrimitiveMesh, mat: Material, at: Vector3, dims: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	part.scale = dims
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

static func _joint(parent: Node3D, at: Vector3, name_in: String) -> Node3D:
	var joint := Node3D.new()
	joint.name = name_in
	joint.position = at
	parent.add_child(joint)
	return joint

static func _stone(parent: Node3D, mat: Material, at: Vector3, dims: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = .5
	mesh.height = 1.0
	mesh.radial_segments = 7
	mesh.rings = 3
	return _part(parent,mesh,mat,at,dims)

static func _sleeve(parent: Node3D, mat: Material, a: Vector3, b: Vector3, width: float, taper: float = .78) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 0
	mesh.top_radius = width * .5
	mesh.bottom_radius = width * .5 * taper
	mesh.height = a.distance_to(b)
	var limb := _part(parent,mesh,mat,(a+b)*.5)
	limb.quaternion = Quaternion(Vector3.UP,(a-b).normalized())
	return limb

static func build(variant: int) -> Node3D:
	var actor := Node3D.new()
	actor.name = "CarrierWithBaby" if posmod(variant,2)==0 else "CarrierWithChild"
	var rig := _joint(actor,Vector3.ZERO,"RunningRig")
	var torso := _joint(rig,Vector3(0,.96,0),"Torso")
	var cloth_color: Color = [Color("#364557"),Color("#874f42"),Color("#58616d"),Color("#746144")][posmod(variant,4)]
	var coat := _material(cloth_color)
	var inside := _material(cloth_color.darkened(.26))
	var seam := _material(cloth_color.lightened(.16))
	var boots := _material(Color("#30262b"))
	var trousers := _material(Color("#423d48"))
	var skin_color: Color = [Color("#bd835d"),Color("#895b47"),Color("#d09f7d"),Color("#ad714c")][posmod(variant,4)]
	var skin := _material(skin_color)
	var child_skin := _material(skin_color.lightened(.09))
	var hair := _material(Color("#34282b"))
	var blanket := _material(Color("#bb9762") if posmod(variant,2)==0 else Color("#984b46"))
	var band := _material(Color("#dfba87") if posmod(variant,2)==0 else Color("#b78565"))
	var hood := _material(Color("#a88156") if posmod(variant,3)==0 else cloth_color.darkened(.14))

	for x: float in [-.12,.12]:
		var postfix := "L" if x<0 else "R"
		var leg := _joint(rig,Vector3(x,.92,0),"Thigh"+postfix)
		_sleeve(leg,trousers,Vector3.ZERO,Vector3(0,-.44,.015),.21,.72)
		var shin := _joint(leg,Vector3(0,-.435,.015),"Knee")
		_sleeve(shin,inside,Vector3.ZERO,Vector3(0,-.36,0),.153,.72)
		_stone(shin,boots,Vector3(0,-.375,-.057),Vector3(.17,.18,.32))

	_stone(torso,coat,Vector3(0,.37,0),Vector3(.66,.74,.39))
	_stone(torso,seam,Vector3(0,.65,-.025),Vector3(.55,.29,.35))
	var tail := _joint(torso,Vector3(0,.15,.09),"CoatTail")
	_sleeve(tail,inside,Vector3(0,.04,0),Vector3(0,-.62,.18),.45,1.29)
	_sleeve(tail,coat,Vector3(-.14,-.06,.08),Vector3(-.19,-.55,.15),.29,1.07)
	_sleeve(tail,coat,Vector3(.14,-.06,.08),Vector3(.19,-.56,.18),.29,1.07)
	_stone(torso,hood,Vector3(0,.89,.028),Vector3(.38,.42,.38))
	_stone(torso,skin,Vector3(0,.875,-.112),Vector3(.277,.31,.26))
	_stone(torso,hair,Vector3(0,1.018,-.077),Vector3(.274,.11,.21))
	_stone(torso,skin,Vector3(.006,.862,-.25),Vector3(.072,.085,.069))

	var cradle := _joint(torso,Vector3(-.02,.43,-.34),"CradledChild")
	cradle.rotation.z = .25 if posmod(variant,2)==0 else .43
	if posmod(variant,2)==0:
		_stone(cradle,blanket,Vector3(-.045,-.029,0),Vector3(.64,.35,.33))
		_stone(cradle,band,Vector3(-.096,-.007,-.075),Vector3(.23,.32,.25)).rotation.z = -.61
		_stone(cradle,blanket,Vector3(.23,.065,-.003),Vector3(.29,.28,.28))
		_stone(cradle,child_skin,Vector3(.273,.068,-.116),Vector3(.19,.18,.16))
	else:
		_stone(cradle,blanket,Vector3(-.045,.015,0),Vector3(.55,.3,.27))
		_stone(cradle,child_skin,Vector3(.302,.055,-.024),Vector3(.258,.258,.245))
		_stone(cradle,hair,Vector3(.336,.123,.016),Vector3(.23,.18,.23))
		_sleeve(cradle,band,Vector3(.085,.1,-.063),Vector3(-.17,.127,-.047),.135)
		for z: float in [-.072,.092]:
			var knee := Vector3(-.39,-.04,z)
			var foot := Vector3(-.49,-.18,z+.022)
			_sleeve(cradle,trousers,Vector3(-.21,-.014,z),knee,.146,.90)
			_sleeve(cradle,trousers,knee,foot,.132)
			_stone(cradle,boots,foot+Vector3(-.032,0,-.017),Vector3(.157,.126,.168))
	# Two bent arms bracket the child, with visible hands underneath.
	for side: float in [-1.0,1.0]:
		var shoulder := Vector3(side*.27,.58,.003)
		var elbow := Vector3(side*.33,.29,-.22)
		var wrist := Vector3(side*.18,.326,-.45)
		_sleeve(torso,coat,shoulder,elbow,.22)
		_sleeve(torso,seam,elbow,wrist,.177)
		_stone(torso,skin,wrist+Vector3(-side*.047,.005,-.025),Vector3(.145,.1,.135))
	return actor

static func pose(actor: Node3D, time: float, phase: float) -> void:
	var rig := actor.get_node("RunningRig") as Node3D
	var torso := rig.get_node("Torso") as Node3D
	var tail := torso.get_node("CoatTail") as Node3D
	var gait := time*TAU*1.78+phase
	rig.position.y = .056*pow(absf(sin(gait)),1.8)
	torso.rotation = Vector3(-.20-.025*cos(gait*2.0),.065*sin(gait),.049*cos(gait))
	tail.rotation = Vector3(.26+.13*sin(gait*2.0+.4),.055*cos(gait),.105*sin(gait))
	for i in range(2):
		var leg := rig.get_node("ThighL" if i==0 else "ThighR") as Node3D
		var knee := leg.get_node("Knee") as Node3D
		var step := sin(gait+PI*float(i))
		leg.rotation.x = .68*step
		knee.rotation.x = -.14-.77*maxf(-step,0.0)
