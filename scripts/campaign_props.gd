extends RefCounted
## Two handmade roadside models per recording. All geometry is batched and decorative.
const FIRST := 6
const LAST := 27
const QUEEN := 15
const EDGE := 101.0
const PALETTES := {
	6: ["#b6e8fc", "#5194ff"], 7: ["#f2ac83", "#cb447e"], 8: ["#f5e5bb", "#fe5e93"],
	9: ["#ffe07d", "#e658ff"], 10: ["#a7fbd2", "#8d54d8"], 11: ["#ffd781", "#f44636"],
	12: ["#d5ecff", "#638ee5"], 13: ["#ffd171", "#e59751"], 14: ["#ee89ef", "#b44bf4"],
	16: ["#e6f6ff", "#5f8aea"], 17: ["#ffdc86", "#fa8656"], 18: ["#fff39a", "#f42959"],
	19: ["#ffe984", "#ff773a"], 20: ["#9cfaff", "#de4fff"], 21: ["#fff1a4", "#49d399"],
	22: ["#e8ffb6", "#65e67f"], 23: ["#ffe0f8", "#b864f9"], 24: ["#ffeec2", "#8ecd9c"],
	25: ["#ffeab8", "#f87043"], 26: ["#ffd6bd", "#f34b88"], 27: ["#fffcc0", "#5ce6ea"],
}
const MOTIF_ID := {
	"gate": 0, "tower": 1, "fountain": 2, "comet": 3, "orbit": 4, "laser": 5, "cloud": 6,
	"wave": 7, "road": 8, "car": 9, "spark": 10, "disc": 11, "burst": 12, "shard": 13,
}
static var _models: Dictionary = {}
static var _paint: StandardMaterial3D

class Builder:
	var surface := SurfaceTool.new()
	var ink: Color
	var trim: Color
	var dark: Color
	var base := Vector3.ZERO
	var rotation := Basis.IDENTITY

	func _init(colors: Array) -> void:
		ink = Color.html(colors[0])
		trim = Color.html(colors[1])
		dark = trim.darkened(0.49)
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	func piece(mesh: PrimitiveMesh, midpoint: Vector3, dims: Vector3, color: Color, orient: Basis = Basis.IDENTITY) -> void:
		var source := mesh.get_mesh_arrays()
		var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		for index: int in indices:
			var point := midpoint + orient * (vertices[index] * dims)
			surface.set_color(color)
			surface.set_normal((rotation * (orient * (normals[index] / dims))).normalized())
			surface.add_vertex(base + rotation * point)

	func box(at: Vector3, dims: Vector3, color: Color, orient: Basis = Basis.IDENTITY) -> void:
		var m := BoxMesh.new()
		m.size = Vector3.ONE
		piece(m, at, dims, color, orient)

	func ball(at: Vector3, dims: Vector3, color: Color) -> void:
		var m := SphereMesh.new()
		m.radial_segments = 10
		m.rings = 5
		m.radius = 0.5
		m.height = 1.0
		piece(m, at, dims, color)

	func roundy(at: Vector3, dims: Vector3, color: Color, top: float = 0.5, sides: int = 14, orient: Basis = Basis.IDENTITY) -> void:
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = 0.5
		m.height = 1.0
		m.radial_segments = sides
		m.rings = 0
		piece(m, at, dims, color, orient)

	func disc(at: Vector3, radius: float, depth: float, color: Color, edges: int = 14) -> void:
		roundy(at, Vector3(radius * 2.0, depth, radius * 2.0), color, 0.5, edges, Basis(Vector3.RIGHT, PI * 0.5))

	func ring(at: Vector3, dims: Vector3, color: Color, orient: Basis = Basis(Vector3.RIGHT, PI * .5)) -> void:
		var m := TorusMesh.new()
		m.inner_radius = 0.40
		m.outer_radius = 0.50
		m.rings = 14
		m.ring_segments = 6
		piece(m, at, dims, color, orient)

	func link(a: Vector3, b: Vector3, width: float, color: Color) -> void:
		var diff := b - a
		box((a + b) * 0.5, Vector3(width, diff.length(), width), color, Basis(Quaternion(Vector3.UP, diff.normalized())))

	func links(points: Array, width: float, color: Color) -> void:
		for i in range(points.size() - 1):
			link(points[i], points[i + 1], width, color)

	func sbox(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, turn: float = 0.0) -> void:
		box(Vector3(x, y, z), Vector3(w, h, d), color, Basis(Vector3.BACK, turn))

	func pylon(inset: float, bands: int) -> void:
		link(Vector3(-inset, -.46, .05), Vector3(-.055, .43, .05), .035, dark)
		link(Vector3(inset, -.46, .05), Vector3(.055, .43, .05), .035, dark)
		for n in range(bands):
			var t := float(n) / float(bands)
			var w := lerpf(inset, .06, t)
			var y := lerpf(-.44, .43, t)
			sbox(0.0, y, .05, w * 2.0, .033, .045, trim)
			if n % 2 == 0:
				sbox(0.0, y, -.019, w * 2.1, .026, .026, ink)

	func ribbon(path: Array, width: float, color: Color) -> void:
		links(path, width * 0.46, color)
		var companion: Array = []
		for p: Vector3 in path:
			companion.append(p - Vector3(0.0, width * .63, 0.018))
		links(companion, width * 0.25, trim)

	func sun(radius: float, rays: int, center: Vector3) -> void:
		disc(center, radius, .072, trim)
		for i in range(rays):
			var spin := TAU * float(i) / float(rays)
			var ray := Vector3(cos(spin), sin(spin), 0.0)
			link(center + ray * (radius + .016), center + ray * radius * (1.62 if i%2==0 else 1.39), .028, ink)

static func has_mode(mode: int) -> bool:
	return PALETTES.has(mode)

static func mesh_for(mode: int, cue_shape: String = "", variant: int = 0) -> Mesh:
	if not has_mode(mode):
		return null
	var key := mode * 2 + posmod(int(MOTIF_ID.get(cue_shape, 0)) + variant, 2)
	if not _models.has(key):
		var b := Builder.new(PALETTES[mode])
		_author(b, mode, key % 2)
		if _paint == null:
			_paint = StandardMaterial3D.new()
			_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_paint.vertex_color_use_as_albedo = true
		b.surface.set_material(_paint)
		_models[key] = b.surface.commit()
	return _models[key] as Mesh

static func decorate(parent: Node3D, points: Array[Transform3D], mode: int, index: int) -> void:
	if points.size() < 2 or not has_mode(mode):
		return
	for form in range(2):
		var gpu := MultiMesh.new()
		gpu.transform_format = MultiMesh.TRANSFORM_3D
		gpu.mesh = mesh_for(mode, "", form)
		gpu.instance_count = 2
		for side_index in range(2):
			var side := -1.0 if side_index == 0 else 1.0
			var fraction := fposmod(.21 + form * .42 + side_index * .17 + (index % 4) * .086, .82) + .08
			var frame := points[clampi(roundi(fraction * (points.size()-1)), 0, points.size()-1)]
			var distance := EDGE + 20.0 * form + side_index * 11.0
			var scale := Vector3(38.0 + 6.0 * form, 47.0 + 11.0 * form, 25.0 + 5.0 * form)
			frame.origin += frame.basis.x * (side * distance) + frame.basis.y * (scale.y * .49 - 3.0)
			frame.basis = (frame.basis * Basis(Vector3.UP, PI + side * (.22 + .14 * form))).scaled_local(scale)
			gpu.set_instance_transform(side_index, frame)
		var prop := MultiMeshInstance3D.new()
		prop.name = "TracksideCharacter_%d" % form
		prop.multimesh = gpu
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(prop)

static func _author(b: Builder, mode: int, form: int) -> void:
	match mode:
		6: _starman(b, form)
		7: _lady(b, form)
		8: _fame(b, form)
		9: _party(b, form)
		10: _spell(b, form)
		11: _burning(b, form)
		12: _rain(b, form)
		13: _soul(b, form)
		14: _nite(b, form)
		16: _thunder(b, form)
		17: _king(b, form)
		18: _kickstart(b, form)
		19: _fireballs(b, form)
		20: _music(b, form)
		21: _vegas(b, form)
		22: _alive(b, form)
		23: _noize(b, form)
		24: _war(b, form)
		25: _classic(b, form)
		26: _bomb(b, form)
		27: _ymca(b, form)

static func _starman(b: Builder, form: int) -> void:
	if form == 0: # Three-legged deep-space receiving dish.
		for x: float in [-.22, .22]:
			b.link(Vector3(x, -.48, 0), Vector3(0, -.12, 0), .048, b.trim)
		b.disc(Vector3(0, .13, 0), .36, .09, b.ink)
		b.ring(Vector3(0, .13, -.054), Vector3(.72, 1.0, .72), b.trim)
		b.link(Vector3(-.19, .01, -.07), Vector3(0, .17, -.28), .031, b.dark)
		b.link(Vector3(.19, .01, -.07), Vector3(0, .17, -.28), .031, b.dark)
		b.ball(Vector3(0, .17, -.28), Vector3(.09, .11, .09), b.ink)
	else: # Satellite with divided solar wings.
		b.box(Vector3.ZERO, Vector3(.25, .32, .32), b.ink)
		b.ring(Vector3(0, .06, -.19), Vector3(.28, .7, .28), b.trim)
		for x: float in [-.35, .35]:
			b.sbox(x, .02, 0, .28, .37, .048, b.trim)
			for y: float in [-.09, .03, .15]:
				b.sbox(x, y, -.033, .25, .024, .024, b.ink)

static func _lady(b: Builder, form: int) -> void:
	if form == 0: # Art-deco hand fan.
		for i in range(9):
			var a := .36 + .308 * i
			var v := Vector3(cos(a), sin(a), 0)
			b.link(Vector3(0,-.34,0), Vector3(0,-.34,0) + v * .78, .061, b.ink if i % 2 == 0 else b.trim)
		b.disc(Vector3(0, -.34, -.05), .105, .125, b.dark)
	else: # Folded gown silhouette and beaded collar on a runway stand.
		b.roundy(Vector3(0, -.16, 0), Vector3(.72, .62, .45), b.trim, .13, 10)
		b.roundy(Vector3(0, .24, 0), Vector3(.23, .25, .25), b.ink, .51, 8)
		b.ring(Vector3(0,.36,0), Vector3(.32,.55,.24), b.ink, Basis.IDENTITY)
		b.box(Vector3(0,-.484,0), Vector3(.66,.03,.55), b.dark)

static func _fame(b: Builder, form: int) -> void:
	if form == 0: # Film camera with two magazine reels and studio tripod.
		b.sbox(0,.08,0,.53,.32,.45,b.trim)
		b.disc(Vector3(-.17,.35,0),.14,.16,b.ink)
		b.disc(Vector3(.15,.35,0),.11,.16,b.ink)
		b.roundy(Vector3(0,.08,-.29), Vector3(.31,.22,.31),b.dark,.35,10,Basis(Vector3.RIGHT,PI*.5))
		for x: float in [-.27,.27]:
			b.link(Vector3(0,-.10,0),Vector3(x,-.49,.13),.044,b.ink)
	else: # Giant film clap slate with hinged striped lid.
		b.sbox(0,-.05,0,.80,.57,.10,b.dark)
		b.sbox(0,.22,-.022,.80,.12,.15,b.ink)
		b.sbox(-.04,.33,0,.81,.11,.12,b.trim,.36)
		for i in range(5):
			b.sbox(-.34 + .17*i,.23,-.107,.060,.115,.026,b.dark,-.55)
		for y: float in [-.10,-.26]:
			b.sbox(0,y,-.065,.66,.023,.025,b.ink)

static func _party(b: Builder, form: int) -> void:
	if form == 0: # Oversize magician's hat with hovering wand.
		b.roundy(Vector3(0,-.23,0),Vector3(.90,.09,.75),b.dark)
		b.roundy(Vector3(0,-.025,0),Vector3(.60,.38,.53),b.trim,.46)
		b.roundy(Vector3(0,-.14,0),Vector3(.62,.09,.55),b.ink)
		b.link(Vector3(-.33,.38,-.15),Vector3(.41,.16,.12),.047,b.dark)
		b.link(Vector3(-.33,.38,-.15),Vector3(-.19,.338,-.099),.061,b.ink)
	else: # Floating playing cards in a flared flourish.
		for i in range(3):
			var t := float(i) - 1.0
			b.sbox(t*.26,.05,-t*.062,.32,.60,.045,b.ink,t*-.43)
			b.sbox(t*.26,.05,-t*.062-.04,.08,.10,.04,b.trim,PI*.25+t*-.43)
			b.sbox(t*.26,.18,-t*.062-.04,.044,.044,.04,b.trim,PI*.25+t*-.43)

static func _spell(b: Builder, form: int) -> void:
	if form == 0: # Armillary crystal in a stepped occult shrine.
		for i in range(3): b.sbox(0,-.46+i*.08,0,.73-i*.15,.07,.59-i*.13,b.dark)
		b.roundy(Vector3(0,.04,0),Vector3(.30,.51,.30),b.ink,0.0,4)
		b.ring(Vector3(0,.04,0),Vector3(.66,1.0,.66),b.trim,Basis(Vector3.FORWARD,.42)*Basis(Vector3.RIGHT,PI*.5))
	else: # Crescent moon, carved from a chain of tapering facets.
		for i in range(10):
			var angle := .58 + i*.555
			var r := Vector3(-cos(angle)*.34,sin(angle)*.34,0)
			var w := .065 + .115 * sin(PI * float(i) / 9.0)
			b.ball(r,Vector3(w,w*1.32,.16),b.ink)
		b.sbox(.14,-.11,-.065,.12,.12,.05,b.trim,PI*.25)
		b.sbox(.28,.22,-.065,.09,.09,.05,b.trim,PI*.25)

static func _burning(b: Builder, form: int) -> void:
	if form == 0: # Split caldera with an exposed incandescent vent.
		b.roundy(Vector3(0,-.31,0),Vector3(.87,.38,.74),b.dark,.32,8)
		b.roundy(Vector3(0,-.10,0),Vector3(.58,.19,.53),b.trim,.35,8)
		b.roundy(Vector3(0,-.017,0),Vector3(.38,.032,.34),b.ink,.50,8)
		for x: float in [-.12,.08,.17]:
			b.roundy(Vector3(x,.14,0),Vector3(.14,.36,.16),b.ink if x < 0 else b.trim,0.0,5,Basis(Vector3.BACK,x))
	else: # Tall heart made from rounded lobes and a tapered base.
		b.ball(Vector3(-.16,.17,0),Vector3(.46,.46,.31),b.trim)
		b.ball(Vector3(.16,.17,0),Vector3(.46,.46,.31),b.trim)
		b.roundy(Vector3(0,-.08,0),Vector3(.65,.48,.31),b.trim,0.0,8,Basis(Vector3.RIGHT,PI))
		b.ribbon([Vector3(-.33,.23,-.17),Vector3(-.16,.04,-.20),Vector3(-.05,.19,-.22),Vector3(.14,-.01,-.18),Vector3(.31,.22,-.14)],.087,b.ink)

static func _rain(b: Builder, form: int) -> void:
	if form == 0: # Open umbrella with spokes and crooked handle.
		b.roundy(Vector3(0,.21,0),Vector3(.95,.28,.79),b.trim,.05,9)
		for i in range(7):
			var a := TAU*i/7.0
			b.link(Vector3(0,.34,0),Vector3(cos(a)*.46,.08,sin(a)*.37),.022,b.ink)
		b.links([Vector3(0,.17,0),Vector3(0,-.35,0),Vector3(.09,-.46,0),Vector3(.18,-.38,0)],.047,b.ink)
	else: # Raincoated dancing silhouette with spread boots.
		b.roundy(Vector3(0,-.025,0),Vector3(.49,.53,.31),b.trim,.28,8)
		b.ball(Vector3(0,.34,0),Vector3(.28,.29,.28),b.ink)
		for side: float in [-1,1]:
			b.link(Vector3(side*.13,.11,0),Vector3(side*.41,.22,-.10),.084,b.trim)
			b.link(Vector3(side*.10,-.20,0),Vector3(side*.26,-.44,.02),.100,b.dark)
		for x: float in [-.38,.38]:
			b.link(Vector3(x,.49,0),Vector3(x-.07,.36,.02),.030,b.ink)

static func _soul(b: Builder, form: int) -> void:
	if form == 0: # Stacked brass trumpets tilted up toward the skyline.
		for i in range(3):
			var y := -.30 + .29*i
			var orient := Basis(Vector3.BACK,-.87)
			b.roundy(Vector3(.22,y,.04),Vector3(.25,.31,.25),b.ink,.17,12,orient)
			b.link(Vector3(-.31,y-.24,0),Vector3(.22,y,.04),.065,b.trim)
			b.link(Vector3(-.31,y-.24,0),Vector3(-.29,y-.09,-.08),.058,b.dark)
	else: # Grand stair with glowing ascending arrow.
		for i in range(5):
			b.sbox(-.36+i*.175,-.48+(.06+.1*i)*.5,0,.18,.06+.1*i,.46,b.trim)
		b.ribbon([Vector3(-.42,-.03,-.25),Vector3(-.13,.05,-.25),Vector3(.25,.39,-.25)],.105,b.ink)
		b.links([Vector3(.05,.39,-.25),Vector3(.26,.40,-.25),Vector3(.27,.19,-.25)],.056,b.ink)

static func _nite(b: Builder, form: int) -> void:
	if form == 0: # Upright concert guitar with beveled solid body.
		b.ball(Vector3(-.10,-.23,0),Vector3(.62,.54,.23),b.trim)
		b.ball(Vector3(.17,-.10,0),Vector3(.33,.39,.22),b.trim)
		b.link(Vector3(-.03,-.22,-.13),Vector3(.29,.43,-.08),.11,b.ink)
		b.sbox(.30,.41,.02,.17,.18,.12,b.dark,-.43)
		b.sbox(-.08,-.24,-.13,.22,.09,.05,b.ink)
	else: # Bass drum kit with separate cymbals and mallets.
		b.disc(Vector3(0,-.18,0),.285,.34,b.trim,18)
		b.disc(Vector3(0,-.18,-.183),.19,.035,b.ink)
		for x: float in [-.32,.32]:
			b.link(Vector3(x,-.43,.06),Vector3(x,.27,.06),.047,b.ink)
			b.roundy(Vector3(x,.30,.06),Vector3(.36,.05,.29),b.ink,.50,12,Basis(Vector3.BACK,x))
		b.disc(Vector3(0,.15,.13),.18,.26,b.dark)

static func _thunder(b: Builder, form: int) -> void:
	if form == 0: # Angular transmission pylon, not a solid tower.
		b.pylon(.32,8)
		for y: float in [.15,.32]:
			b.sbox(0,y,0,.90,.045,.09,b.trim)
			for x: float in [-.38,.38]:
				b.sbox(x,y-.075,0,.09,.14,.10,b.ink)
	else: # Freestanding crooked lightning with a second broken arc.
		var bolt := [Vector3(.22,.48,0),Vector3(-.18,.08,-.02),Vector3(.08,.10,-.04),Vector3(-.27,-.46,-.06)]
		b.ribbon(bolt,.135,b.ink)
		b.links([Vector3(.44,.28,.07),Vector3(.22,.01,.08),Vector3(.37,-.01,.07),Vector3(.19,-.24,.06)],.052,b.trim)

static func _king(b: Builder, form: int) -> void:
	if form == 0: # Stacked wide crown, prongs, and raised jewel.
		b.roundy(Vector3(0,-.29,0),Vector3(.81,.22,.62),b.trim,.50,12)
		for i in range(5):
			var x := (float(i)-2.0)*.18
			var h := .48 - .28*absf(x)
			b.roundy(Vector3(x,-.06+h*.27,0),Vector3(.16,h,.29),b.ink,0.0,3)
		b.sbox(0,-.20,-.34,.15,.15,.045,b.ink,PI*.25)
	else: # Glitter microphone on ceremonial stand.
		b.roundy(Vector3(0,-.435,0),Vector3(.64,.11,.42),b.dark)
		b.link(Vector3(-.12,-.42,0),Vector3(.055,.31,0),.088,b.trim)
		b.ball(Vector3(.076,.34,0),Vector3(.28,.30,.29),b.ink)
		for i in range(3):
			b.roundy(Vector3(.076,.26+.08*i,0),Vector3(.283,.022,.28),b.dark,.5,12)

static func _kickstart(b: Builder, form: int) -> void:
	if form == 0: # Side-on racing motorcycle, with engine, seat, and forks.
		for x: float in [-.31,.31]:
			b.disc(Vector3(x,-.24,0),.18,.25,b.dark)
			b.disc(Vector3(x,-.24,-.133),.109,.035,b.ink,10)
		b.links([Vector3(-.31,-.24,0),Vector3(-.12,.05,0),Vector3(.22,.06,0),Vector3(.31,-.24,0)],.078,b.trim)
		b.sbox(-.14,.106,0,.39,.087,.23,b.dark)
		b.sbox(.065,.015,0,.22,.22,.26,b.ink)
		b.link(Vector3(.31,-.24,0),Vector3(.21,.215,0),.048,b.ink)
	else: # Full-face race helmet with smoked wraparound visor.
		b.ball(Vector3(0,.045,0),Vector3(.71,.72,.64),b.trim)
		b.sbox(0,.08,-.279,.62,.20,.16,b.dark)
		b.sbox(0,-.098,-.303,.58,.095,.10,b.ink)
		b.sbox(0,.087,-.368,.52,.045,.018,b.ink)

static func _fireballs(b: Builder, form: int) -> void:
	if form == 0: # A grand piano with unmistakable raised asymmetric lid.
		b.sbox(0,-.08,0,.80,.19,.66,b.dark)
		b.sbox(-.075,.16,.02,.72,.065,.65,b.trim,.34)
		b.link(Vector3(.25,-.04,.18),Vector3(-.04,.14,.18),.043,b.ink)
		for i in range(9):
			b.sbox(-.34 + .085*i,-.031,-.355,.073,.055,.17,b.ink)
		for x: float in [-.29,.29]: b.link(Vector3(x,-.17,0),Vector3(x,-.45,0),.068,b.trim)
	else: # Angular comet with separated molten droplets.
		b.ball(Vector3(-.20,-.15,0),Vector3(.52,.51,.38),b.ink)
		for i in range(5):
			var offset := float(i)*.085
			b.link(Vector3(-.16+offset,-.16,0.01*i),Vector3(.44-offset*.44,.34-offset*.64,-.01*i),.071,b.trim)
		b.ball(Vector3(.31,.24,-.24),Vector3(.11,.105,.08),b.ink)

static func _music(b: Builder, form: int) -> void:
	if form == 0: # Twin moving DJ platters in an open-backed console.
		b.sbox(0,-.08,0,.94,.28,.48,b.dark)
		for x: float in [-.25,.25]:
			b.ring(Vector3(x,.082,0),Vector3(.36,1.0,.36),b.ink,Basis.IDENTITY)
			b.roundy(Vector3(x,.09,0),Vector3(.135,.04,.14),b.trim)
			b.link(Vector3(x+.14,.098,.13),Vector3(x+.045,.098,.01),.045,b.ink)
		b.sbox(0,-.34,0,.18,.28,.23,b.trim)
	else: # Faceted hanging disco ball inside its tilted dance rig.
		b.ball(Vector3(0,.03,0),Vector3(.61,.61,.61),b.ink)
		for y: float in [-.15,.03,.21]:
			b.ring(Vector3(0,y,0),Vector3(.61,1.0,.61),b.trim,Basis.IDENTITY)
		b.ring(Vector3(0,.04,0),Vector3(.84,1.0,.84),b.ink,Basis(Vector3.FORWARD,.58)*Basis(Vector3.RIGHT,PI*.5))

static func _vegas(b: Builder, form: int) -> void:
	if form == 0: # Tilted roulette wheel with individually modeled wedges.
		b.disc(Vector3.ZERO,.455,.20,b.dark,18)
		b.ring(Vector3(0,0,-.09),Vector3(.90,1.0,.90),b.ink)
		for i in range(14):
			var a := TAU*i/14.0
			var r := Vector3(sin(a),cos(a),0)
			b.link(r*.15-Vector3(0,0,.108),r*.404-Vector3(0,0,.108),.065,b.trim if i%2==0 else b.ink)
		b.ball(Vector3(.24,.28,-.13),Vector3(.086,.085,.087),b.ink)
	else: # Deco slot machine with pull lever and segmented reel windows.
		b.sbox(0,-.04,0,.60,.81,.47,b.dark)
		b.sbox(0,.40,0,.72,.16,.40,b.ink)
		for x: float in [-.18,0,.18]:
			b.sbox(x,.13,-.246,.14,.22,.04,b.ink)
			b.sbox(x,.13,-.283,.07,.068,.04,b.trim,PI*.25)
		b.link(Vector3(.30,-.14,0),Vector3(.46,.17,0),.048,b.trim)
		b.ball(Vector3(.46,.19,0),Vector3(.12,.12,.12),b.ink)

static func _alive(b: Builder, form: int) -> void:
	if form == 0: # EKG cabinet with readable raised pulse line.
		b.sbox(0,0,0,.82,.59,.29,b.dark)
		b.sbox(0,.02,-.16,.74,.45,.035,b.trim)
		b.links([Vector3(-.34,.02,-.191),Vector3(-.20,.02,-.191),Vector3(-.11,.13,-.191),Vector3(-.04,-.10,-.191),Vector3(.06,.22,-.191),Vector3(.15,.02,-.191),Vector3(.34,.02,-.191)],.041,b.ink)
	else: # Sprouting fronds breaking through a cracked seed case.
		b.roundy(Vector3(0,-.34,0),Vector3(.53,.28,.40),b.dark,.46,7)
		b.links([Vector3(0,-.26,0),Vector3(-.06,.03,0),Vector3(.05,.30,0)],.06,b.trim)
		for side: float in [-1,1]:
			b.link(Vector3(0,.02,0),Vector3(side*.32,.30,0),.053,b.trim)
			b.sbox(side*.23,.25,0,.27,.115,.14,b.ink,side*.62)

static func _noize(b: Builder, form: int) -> void:
	if form == 0: # Stacked loudspeakers, exposed cones at three scales.
		b.sbox(0,0,0,.62,.92,.46,b.dark)
		for i in range(3):
			var y := -.25+.27*i
			var r := .222-.037*i
			b.disc(Vector3(0,y,-.24),r,.08,b.trim)
			b.disc(Vector3(0,y,-.29),r*.65,.04,b.ink)
			b.disc(Vector3(0,y,-.32),r*.26,.029,b.dark)
	else: # Two big bullhorns crossing in opposite directions.
		for side: float in [-1,1]:
			var orient := Basis(Vector3.BACK,side*.96)
			b.roundy(Vector3(side*.17,side*.18,0.0),Vector3(.48,.53,.49),b.trim,.095,13,orient)
			b.link(Vector3(side*.07,side*.06,0),Vector3(side*.10,side*.29,.10),.071,b.ink)

static func _war(b: Builder, form: int) -> void:
	if form == 0: # Broken chain links symbolize restraint breaking.
		b.ring(Vector3(-.15,.19,.03),Vector3(.41,.75,.58),b.ink,Basis(Vector3.FORWARD,.65)*Basis(Vector3.RIGHT,PI*.5))
		b.ring(Vector3(.22,-.21,0),Vector3(.39,.75,.58),b.trim,Basis(Vector3.FORWARD,-.71)*Basis(Vector3.RIGHT,PI*.5))
		for i in range(3): b.sbox(-.28+.21*i,.01,-.1,.09,.06,.08,b.dark,.51*i)
	else: # Peace symbol held up on a split scaffold.
		b.ring(Vector3(0,.04,-.12),Vector3(.78,1.0,.78),b.ink)
		b.link(Vector3(0,-.30,-.14),Vector3(0,.38,-.14),.059,b.trim)
		b.link(Vector3(0,.015,-.14),Vector3(-.28,-.23,-.14),.056,b.ink)
		b.link(Vector3(0,.015,-.14),Vector3(.28,-.23,-.14),.056,b.ink)
		for x: float in [-.27,.27]:
			b.link(Vector3(x,-.27,0),Vector3(x,-.46,.16),.046,b.dark)

static func _classic(b: Builder, form: int) -> void:
	if form == 0: # Street jukebox with stepped chromed arched face and kickplate.
		b.sbox(0,-.15,0,.65,.66,.41,b.dark)
		b.disc(Vector3(0,.20,0),.326,.41,b.dark,17)
		b.ring(Vector3(0,.20,-.225),Vector3(.55,1.0,.55),b.ink)
		b.sbox(0,.03,-.254,.42,.20,.07,b.trim)
		for x: float in [-.24,.24]: b.sbox(x,-.24,-.232,.07,.51,.055,b.ink)
	else: # Record player carrying a portrait-size 45 and articulated tonearm.
		b.sbox(0,-.25,0,.85,.31,.52,b.trim)
		b.disc(Vector3(-.09,.10,-.026),.325,.10,b.dark,20)
		b.ring(Vector3(-.09,.10,-.082),Vector3(.51,1.0,.51),b.ink)
		b.disc(Vector3(-.09,.10,-.09),.104,.028,b.trim)
		b.links([Vector3(.33,-.13,-.07),Vector3(.28,.33,-.09),Vector3(.105,.29,-.11)],.059,b.ink)

static func _bomb(b: Builder, form: int) -> void:
	if form == 0: # Oversized atomizer bottle with a hand bulb and curved tube.
		b.roundy(Vector3(-.12,-.10,0),Vector3(.51,.56,.38),b.trim,.38,8)
		b.roundy(Vector3(-.12,.24,0),Vector3(.26,.153,.21),b.ink)
		b.links([Vector3(-.10,.30,0),Vector3(.23,.37,0),Vector3(.34,.22,0)],.069,b.ink)
		b.ball(Vector3(.34,.16,0),Vector3(.27,.20,.25),b.dark)
		b.sbox(-.12,-.10,-.214,.23,.165,.033,b.ink)
	else: # Paired lipstick silhouette and decorative powder compact.
		b.roundy(Vector3(-.16,-.19,0),Vector3(.26,.35,.24),b.dark,.48,8)
		b.roundy(Vector3(-.16,.15,0),Vector3(.24,.38,.22),b.trim,.32,9)
		b.disc(Vector3(.19,-.04,0),.212,.17,b.ink)
		b.ring(Vector3(.19,-.04,-.096),Vector3(.34,1.0,.34),b.trim)

static func _ymca(b: Builder, form: int) -> void:
	if form == 0: # Community gym basketball goal and court rec fixture.
		b.link(Vector3(0,-.49,.15),Vector3(0,.37,.15),.068,b.trim)
		b.sbox(0,.32,.06,.63,.29,.12,b.ink)
		b.sbox(0,.29,-.015,.24,.15,.034,b.dark)
		b.ring(Vector3(0,.17,-.162),Vector3(.32,.48,.33),b.trim,Basis.IDENTITY)
		for x: float in [-.10,.10]:
			b.link(Vector3(x,.17,-.26),Vector3(x*.43,.02,-.176),.021,b.ink)
	else: # Aerobics silhouette with raised Y-shape arms.
		b.ball(Vector3(0,.17,0),Vector3(.21,.23,.19),b.ink)
		b.roundy(Vector3(0,-.09,0),Vector3(.31,.31,.20),b.trim,.46,8)
		for side: float in [-1,1]:
			b.links([Vector3(side*.12,.02,0),Vector3(side*.25,.21,0),Vector3(side*.41,.43,.04)],.082,b.ink)
			b.link(Vector3(side*.09,-.23,0),Vector3(side*.26,-.46,0),.105,b.trim)
