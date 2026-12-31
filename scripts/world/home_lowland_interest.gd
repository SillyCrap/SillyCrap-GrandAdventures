extends RefCounted
## Conservative native ordinary hidden-home startup only. Original Stump
## Wood is surrounded by terrain and walls; the real crack begins at
## (-233,-47) and emerges at (-203,-36). Start staged detail well before it,
## force exact native completion before leaving the screened woodland.
const FINE:=preload("res://scripts/visual/how_fine.gd")
const START_STAGE:=Rect2(-315.,-48.,51.,79.)
const FORCE_STAGE:=Rect2(-335.,-64.,90.,117.)
static func inside(at:Vector3,force:=false)->bool:
	return at.is_finite() and at.y>=-43. and at.y<=-12. and (FORCE_STAGE if force else START_STAGE).has_point(Vector2(at.x,at.z))
static func may_defer(interest:Dictionary,options:Dictionary)->bool:
	if not FINE.lite or not FINE.plain_materials() or FINE.handheld!=1:return false
	if options.get("runtime_admission",false):return false
	if not interest.get("fresh_local",false) and not interest.get("ordinary_continue",false):return false
	var points=interest.get("points",[])
	if not points is Array and not points is PackedVector3Array:return false
	if points.is_empty():return false
	for at in points:
		if not at is Vector3 or not inside(at):return false
	return true
