extends RefCounted
## Shared road-space footprint for both warning visuals and swept collisions.
const RIDER_RADIUS := 0.55
const MAX_HALF_LENGTH := 32.0

static func half_length(kind: String) -> float:
	match kind:
		"comet": return 24.0
		"meteor": return 17.0
		"lightning": return 12.0
		"wave": return 8.0
		"heat": return 28.0
		"spotlight": return 10.0
	return 12.0

static func rectangular(kind: String) -> bool:
	return kind in ["wave","spotlight"]

static func swept_hit(event: Dictionary, from_s: float, to_s: float, from_lane: float, to_lane: float) -> bool:
	if to_s <= from_s:
		return false
	var center := float(event["s"])
	var lane := float(event["lane"])
	var radius := maxf(0.01,float(event["radius"]))
	var kind := str(event["kind"])
	if kind == "spotlight":
		if from_s >= center or to_s < center:
			return false
		var crossing := lerpf(from_lane,to_lane,(center-from_s)/(to_s-from_s))
		return absf(crossing-lane)+RIDER_RADIUS > radius
	var length := half_length(kind)
	var a := Vector2((from_lane-lane)/(radius+RIDER_RADIUS),(from_s-center)/(length+RIDER_RADIUS))
	var b := Vector2((to_lane-lane)/(radius+RIDER_RADIUS),(to_s-center)/(length+RIDER_RADIUS))
	var v := b-a
	if rectangular(kind):
		# Slab intersection includes grazing corners and large physics steps.
		var enter := 0.0
		var exit := 1.0
		for axis in range(2):
			if absf(v[axis]) < 0.000001:
				if absf(a[axis]) > 1.0:
					return false
				continue
			var t0 := (-1.0-a[axis])/v[axis]
			var t1 := (1.0-a[axis])/v[axis]
			enter = maxf(enter,minf(t0,t1))
			exit = minf(exit,maxf(t0,t1))
			if enter > exit:
				return false
		return true
	# Closest point on a swept segment in normalized ellipse coordinates.
	var t := clampf(-a.dot(v)/maxf(v.length_squared(),0.0000001),0.0,1.0)
	return (a+v*t).length_squared() <= 1.0
