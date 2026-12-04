extends RefCounted
## Recorded phrase windows own real road frames, width and collision.
const FORMS := ["climb","dive","crests","sweep","slalom","bowl","chute","tunnel","switchback"]
const PREFIX := "COMPOSED "
const TUNNEL := "COMPOSED TUNNEL"
const STANDARD_WIDTH := 60.0
const MIN_TUNNEL := 15.0
const MIN_CHUTE := 22.0

static func is_kind(kind: String) -> bool:
	return kind.begins_with(PREFIX)

static func validate(rows: Variant, duration: float) -> bool:
	if not rows is Array or rows.size()!=3:
		return false
	var previous := 0.0
	var forms := {}
	for row: Variant in rows:
		if not row is Dictionary:
			return false
		var a: Variant = row.get("start",null)
		var b: Variant = row.get("end",null)
		var strength: Variant = row.get("strength",null)
		var side: Variant = row.get("side",null)
		var label: Variant = row.get("label",null)
		for v: Variant in [a,b,strength,side]:
			if not (v is int or v is float) or not is_finite(float(v)):
				return false
		if float(a)<previous or float(b)-float(a)<4.999 or float(b)-float(a)>18.001 or float(b)>duration or float(strength)<.7 or float(strength)>1.4 or absf(float(side))!=1.0 or not row.get("form","") in FORMS or not label is String or label.is_empty() or label.length()>70:
			return false
		for fraction: float in [.25,.50,.75]:
			var checkpoint := duration*fraction
			if float(a)<checkpoint+3.0 and float(b)>checkpoint-3.0:
				return false
		forms[row["form"]]=true
		previous = float(b)
	return forms.size()==3

static func _fragment(raw: Dictionary, start: float, finish: float) -> Dictionary:
	var v := raw.duplicate()
	v["start"]=start
	v["end"]=finish
	if start > float(raw["start"])+.0001:
		v["checkpoint"]=false
		v["cue_accent"]=""
		v.erase("lifeline")
	if finish-start < 2.7:
		# A tiny remnant must not stretch a complete bank or loop into
		# a fraction of a second at campaign speeds.
		v["kind"]="WIDE BASIN"
		v.erase("set_piece")
	else:
		if start > float(raw["start"])+.0001 or finish < float(raw["end"])-.0001:
			if str(v["kind"]) in ["LOOP ROUTE","180 BANK","360 BANK","GAP CROSSING","STACKED ROUTES","CORKSCREW TUNNEL","HALFPIPE"]:
				v["kind"]="WIDE BASIN"
				v.erase("set_piece")
	return v

static func _place(sections: Array[Dictionary], row: Dictionary, a: float, b: float) -> void:
	var result: Array[Dictionary] = []
	var installed := false
	for old: Dictionary in sections:
		var left := float(old["start"])
		var right := float(old["end"])
		if right <= a+.0001 or left >= b-.0001:
			result.append(old)
			continue
		if left < a-.0001:
			result.append(_fragment(old,left,a))
		if not installed:
			var section := old.duplicate(true)
			section.merge({"start":a,"end":b,"kind":PREFIX+str(row["form"]).to_upper(),"label":str(row["label"]),"set_piece":str(row["label"]),"campaign_ride":row.duplicate(true),"cue_accent":"","checkpoint":false},true)
			section.erase("lifeline")
			result.append(section)
			installed=true
		if right > b+.0001:
			result.append(_fragment(old,b,right))
	if installed:
		sections.assign(result)

static func compose(sections: Array[Dictionary], score: Dictionary, duration: float, pre: float, intro: float) -> void:
	var rides: Variant = score.get("rides")
	if not validate(rides,duration-pre):
		return
	for row: Dictionary in rides:
		var a := float(row["start"])+pre
		var b := float(row["end"])+pre
		if a < intro+.4:
			continue
		var blocked := false
		for section: Dictionary in sections:
			var at := float(section["start"])
			if at >= a-.0001 and at < b-.0001 and bool(section.get("checkpoint",false)):
				blocked=true
				break
		if not blocked:
			_place(sections,row,a,b)

static func envelope(u: float) -> float:
	return smoothstep(0.0,.25,u)*(1.0-smoothstep(.75,1.0,u))

static func width(kind: String,u: float) -> float:
	if kind == TUNNEL:
		return lerpf(STANDARD_WIDTH,MIN_TUNNEL,envelope(u))
	if kind == "COMPOSED CHUTE":
		return lerpf(STANDARD_WIDTH,MIN_CHUTE,envelope(u))
	if kind == "COMPOSED BOWL":
		return lerpf(STANDARD_WIDTH,75.0,envelope(u))
	return STANDARD_WIDTH

static func profile(kind: String,u: float) -> Vector3:
	# (pitch, heading deflection, bank) in radians. Every curve tends
	# to the neutral track tangent at both seams.
	var e := envelope(u)
	match kind:
		"COMPOSED CLIMB":
			return Vector3(.79*pow(sin(PI*u),1.55),.12*sin(TAU*u)*e,-.11*sin(TAU*u)*e)
		"COMPOSED DIVE":
			return Vector3(-.72*pow(sin(PI*u),1.35)+.15*sin(TAU*2.0*u)*e,.19*sin(TAU*u)*e,.14*sin(TAU*u)*e)
		"COMPOSED CRESTS":
			return Vector3(.37*sin(TAU*2.0*u)*e,.17*sin(TAU*u)*e,-.25*sin(TAU*2.0*u)*e)
		"COMPOSED SWEEP":
			return Vector3(.12*sin(TAU*u)*e,1.07*pow(sin(PI*u),1.7),-.49*e)
		"COMPOSED SLALOM":
			return Vector3(.12*sin(TAU*2.0*u)*e,.68*sin(TAU*2.0*u)*e,-.34*sin(TAU*2.0*u)*e)
		"COMPOSED BOWL":
			return Vector3(-.64*sin(TAU*u)*e,.68*pow(sin(PI*u),2.0),-.49*e)
		"COMPOSED CHUTE":
			return Vector3(-.44*pow(sin(PI*u),1.5),-.19*sin(TAU*u)*e,.16*sin(TAU*u)*e)
		TUNNEL:
			return Vector3(.08*sin(TAU*u)*e,.28*sin(TAU*u)*e,-.13*sin(TAU*u)*e)
		"COMPOSED SWITCHBACK":
			return Vector3(.17*sin(TAU*u)*e,1.25*sin(TAU*u)*e,-.46*sin(TAU*u)*e)
	return Vector3.ZERO

static func frame(kind: String, u: float, base: Basis, strength: float, side: float) -> Basis:
	var motion := profile(kind,u)*strength
	var turn := clampf(motion.y*side,-1.22,1.22)
	var basis := base.rotated(Vector3.UP,turn)
	basis = basis.rotated(basis.x,clampf(motion.x,-1.03,1.03))
	return basis.rotated(-basis.z,motion.z*side).orthonormalized()

static func points(kind: String, base: Basis, step: float, count: int, ride: Dictionary) -> Array[Transform3D]:
	var power := float(ride.get("strength",1.0))
	var side := float(ride.get("side",1.0))
	var result: Array[Transform3D] = []
	var origin := Vector3.ZERO
	for i in range(count+1):
		result.append(Transform3D(frame(kind,float(i)/count,base,power,side),origin))
		if i<count:
			origin += -frame(kind,(float(i)+.5)/count,base,power,side).z*step
	return result

static func tunnel_shell(points_in: Array[Transform3D], tint: Color) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.set_material(material)
	const ROWS := 48
	const ARCH := 12
	for i in range(ROWS):
		var u := float(i)/ROWS
		var v := float(i+1)/ROWS
		if envelope((u+v)*.5) < .06:
			continue
		var a := points_in[roundi(u*float(points_in.size()-1))]
		var b := points_in[roundi(v*float(points_in.size()-1))]
		for j in range(ARCH):
			var theta := lerpf(0.0,PI,float(j)/ARCH)
			var eta := lerpf(0.0,PI,float(j+1)/ARCH)
			var p := _shell_point(a,u,theta)
			var q := _shell_point(a,u,eta)
			var r := _shell_point(b,v,theta)
			var s := _shell_point(b,v,eta)
			var ink := Color("#11192b").lerp(tint,.10) if j%3!=0 else Color("#23334b").lerp(tint,.23)
			if i%7==0:
				ink=ink.lightened(.22)
			for point: Vector3 in [p,q,r,q,s,r]:
				mesh.set_color(ink)
				mesh.add_vertex(point)
	return mesh.commit()

static func _shell_point(at: Transform3D,u: float,angle: float) -> Vector3:
	return at.origin+at.basis.x*cos(angle)*(width(TUNNEL,u)+.12)+at.basis.y*(20.0+21.0*(1.0-envelope(u)))*sin(angle)
