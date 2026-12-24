extends RefCounted
## Atlas arrival anchors + authored actually inhabited extensions. No discovery or save writes.
const JADE=preload("res://scripts/world/jade_land.gd")
const LANTERN=preload("res://scripts/world/lantern_land.gd")
const BOG=preload("res://scripts/world/bog_land.gd")
const CITY=preload("res://scripts/snow_city_plan.gd")
const FORT=preload("res://scripts/wind_bell_fortress.gd")
const MONASTERY=preload("res://scripts/frostbite_monastery_plan.gd")
const CAMP=preload("res://scripts/chick_camp_landform.gd")

static func town_at(map,at:Vector3,only:="",
		margin:=0.)->String:
	if map==null or not at.is_finite():return ""
	var atlas:String=map.snow_travel_town(at,only,margin)
	if not atlas.is_empty():return atlas
	var p:=Vector2(at.x,at.z)
	if (only.is_empty() or only=="jade_valley") and absf(at.y-JADE.TOWN)<7.+margin and _polygon(p,JADE.WALL,margin):return "jade_valley"
	if (only.is_empty() or only=="lantern_town") and at.y>-3.-margin and at.y<14.+margin and _polygon(p,LANTERN.EDGE,margin):return "lantern_town"
	if (only.is_empty() or only=="honey_bog") and absf(at.y-BOG.FLOOR)<6.+margin and BOG.BOX.grow(margin).has_point(p):return "honey_bog"
	if (only.is_empty() or only=="three_lantern_city") and map._built.has("three_lantern_city") and CITY.BOUNDS.grow(margin).has_point(p):
		for i in CITY.PLAZAS.size():
			if CITY.PLAZAS[i].grow(margin).has_point(p) and absf(at.y-CITY.LEVELS[i])<=5.+margin:return "three_lantern_city"
		var lane:=CITY.nearest(p)
		if lane.x<=8.+margin and absf(at.y-lane.y)<=5.+margin:return "three_lantern_city"
	if (only.is_empty() or only=="wind_bell") and absf(at.y-FORT.CENTER.y)<=11.+margin:
		var local:=p-Vector2(FORT.CENTER.x,FORT.CENTER.z)
		if Rect2(-10.,-18.,52.,37.).grow(margin).has_point(local):return "wind_bell"
	if (only.is_empty() or only=="monastery") and absf(at.y-MONASTERY.Y)<=6.+margin and MONASTERY.CAMPUS.grow(margin).has_point(p):return "monastery"
	if (only.is_empty() or only=="chick_camp") and map._built.has("chick_camp") and absf(at.y-CAMP.ORIGIN.y)<=7.+margin and CAMP.PAD.grow(margin).has_point(p):return "chick_camp"
	# The crossing has a real lower floor distinct from its bell tower map pin.
	if (only.is_empty() or only=="chasm_settlements") and map._built.has("chasm_settlements") and map._lower_bridge!=Vector3.ZERO:
		var bridge:Vector3=map._lower_bridge
		if absf(at.x-bridge.x)<=7.+margin and absf(at.z-bridge.z)<=10.+margin and absf(at.y-bridge.y)<=3.+margin:return "chasm_settlements"
	return ""

static func _polygon(p:Vector2,points:Array,margin:float)->bool:
	var poly:=PackedVector2Array(points)
	if Geometry2D.is_point_in_polygon(p,poly):return true
	if margin<=0.:return false
	for i in poly.size():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,poly[i],poly[(i+1)%poly.size()]))<=margin:return true
	return false
