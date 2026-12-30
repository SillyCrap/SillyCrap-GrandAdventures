extends RefCounted
## Atlas arrival anchors + authored actually inhabited extensions. No discovery or save writes.
const JADE=preload("res://scripts/world/jade_land.gd")
const LANTERN=preload("res://scripts/world/lantern_land.gd")
const BOG=preload("res://scripts/world/bog_land.gd")
const CITY=preload("res://scripts/world/city_town.gd")
const FORT=preload("res://scripts/world/wind_bell.gd")
const SADDLE=preload("res://scripts/world/saddle_land.gd")
const PASS_TOWN:=[Vector2(-127.,-552.),Vector2(-120.,-543.),Vector2(-104.,-544.),Vector2(-88.,-543.),Vector2(-78.,-556.),Vector2(-74.,-566.),Vector2(-78.,-590.),Vector2(-87.,-605.),Vector2(-126.,-605.),Vector2(-129.,-572.)]
const MONASTERY=preload("res://scripts/frostbite_monastery_plan.gd")
const CAMP=preload("res://scripts/chick_camp_landform.gd")
# These destinations are narrator-only: they do not grant safety from enemy encounters,
# map discoveries, ferry access, mine access, or checkpoints.
const EXTRA_IDS:=["cloud_dock","west_switchback_dock","gloom_wharf","bear_wharf","pirate_docks","jade_mine","cliffworks","honeyvein_lower","ash_adit","old_survey_walk","golden_chasm"]
# Original Canal Street overlook: LanternYard.EDGE is the railing at z=58.6..61.6.
const MANSION=preload("res://scripts/scary_mansion_plan.gd")
const DOCK_LAND=preload("res://scripts/world/dock_land.gd")
const OG_LOOKOUT:=Rect2(-8.0,49.0,17.0,13.0)
const EXTRA_FLOORS:=[
	# Both bobbing islands and the two non-passenger service quays.
	["cloud_dock",Vector3(206.,34.62,-75.),44.,8.],
	["cloud_dock",Vector3(310.,37.31,-65.),55.,8.],
	["bear_wharf",Vector3(19.,195.45,-946.2),18.,5.],
	["bear_wharf",Vector3(115.,204.7,-947.3),18.,5.],
	["gloom_wharf",Vector3(-217.,172.43,-882.),17.,5.],
	["bear_wharf",Vector3(-47.475,192.67,-945.237),12.,4.],
	["west_switchback_dock",Vector3(-188.,84.,-502.5),12.,5.],
	["jade_mine",Vector3(-170.349,159.864,-801.3704),14.,5.],
	["jade_mine",Vector3(-221.42,172.,-903.4),12.,5.],
	["honeyvein_lower",Vector3(-102.,-215.,-123.),15.,6.],
	["cliffworks",Vector3(-194.8002,193.8882,-780.7477),12.,6.],
	["ash_adit",Vector3(-39.35,-195.,-197.),14.,6.],
	["old_survey_walk",Vector3(261.615,-213.442,-191.964),10.,4.],
	["golden_chasm",Vector3(296.625,-196.0345,-329.716),10.,4.],
	["pirate_docks",Vector3(180.,43.70,-337.3),12.,4.],
]

static func town_at(map,at:Vector3,only:="",
		margin:=0.)->String:
	if map==null or not at.is_finite():return ""
	# Prefer the specifically requested sub-destinations before the surrounding town.
	var extra:=_extra_at(map,at,only,margin)
	if not extra.is_empty():return extra
	# A sub-destination inside a broad town must trigger a real salute/reappearance.
	if not only.is_empty() and not _extra_at(map,at,"",0.).is_empty():return ""
	var atlas:String=map.snow_travel_town(at,only,margin)
	if not atlas.is_empty():return atlas
	var p:=Vector2(at.x,at.z)
	if (only.is_empty() or only=="jade_valley") and absf(at.y-JADE.TOWN)<7.+margin and _polygon(p,JADE.WALL,margin):return "jade_valley"
	if (only.is_empty() or only=="lantern_town") and at.y>-3.-margin and at.y<14.+margin and _polygon(p,LANTERN.EDGE,margin):return "lantern_town"
	if (only.is_empty() or only=="honey_bog") and absf(at.y-BOG.FLOOR)<6.+margin and BOG.BOX.grow(margin).has_point(p):return "honey_bog"
	if (only.is_empty() or only=="three_lantern_city") and map._built.has("three_lantern_city") and CITY.in_town(at,margin):return "three_lantern_city"
	if (only.is_empty() or only=="wind_bell") and absf(at.y-FORT.G)<=9.+margin and _polygon(p,SADDLE.CROWN,margin):return "wind_bell"
	if (only.is_empty() or only=="lantern_pass") and at.y>93.-margin and at.y<114.+margin and _polygon(p,PASS_TOWN,margin):return "lantern_pass"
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

static func _extra_at(map,at:Vector3,only:String,margin:float)->String:
	var p:=Vector2(at.x,at.z)
	# Mainland Cloud Dock is a long multi-level wharf, not one circular map pin.
	if (only.is_empty() or only=="cloud_dock") and at.y>=27.-margin and at.y<=41.+margin and _polygon(p,DOCK_LAND.EDGE,margin):return "cloud_dock"
	if (only.is_empty() or only=="original_lookout") and at.y>=-3.-margin and at.y<=6.+margin and OG_LOOKOUT.grow(margin).has_point(p):return "original_lookout"
	# The mansion has vertically stacked floors within one authored estate.
	if (only.is_empty() or only=="haunted_mansion") and MANSION.FOOT.grow(4.+margin).has_point(p) and at.y>=MANSION.CENTER.y-1.-margin and at.y<=MANSION.CENTER.y+MANSION.FLOOR_H*4.5+margin:return "haunted_mansion"
	# Match the actual underground shaft and exchange chamber, rather than
	# treating every point below the mountain as the mine.
	if only.is_empty() or only=="jade_mine":
		var entry:=JadeMine.INSIDE
		var edge:=entry.z-JadeMine.SHAFT
		var in_shaft:=absf(at.x-entry.x)<=5.+margin and at.z<=entry.z+margin and at.z>=edge-margin
		var in_hall:=absf(at.x-entry.x)<=JadeMine.HALL+margin and at.z<=edge+margin and at.z>=edge-2.*JadeMine.HALL-margin
		if absf(at.y-entry.y)<=8.+margin and (in_shaft or in_hall):return "jade_mine"
	var best:=INF
	var found:=""
	for row in EXTRA_FLOORS:
		var id:String=row[0]
		if not only.is_empty() and id!=only:continue
		var score:=_near(at,row[1],row[2],row[3],margin)
		if score<best:best=score;found=id
	# Passenger arrivals can be on a separate floating island/elevation from
	# the original harbor pin. Keep both physical locations eligible.
	for entry in map._sites():
		var id:String=entry.id
		if not id in EXTRA_IDS or (not only.is_empty() and only!=id):continue
		var center:Vector3=map._real_anchors.get(id,entry.at)
		var radius:float=entry.r
		var height:float=entry.h
		var score:=_near(at,center,radius,height,margin)
		if score<best:best=score;found=id
		if map._passenger_arrivals.has(id):
			score=_near(at,map._passenger_arrivals[id],maxf(radius,19.),maxf(height,5.),margin)
			if score<best:best=score;found=id
	return found

static func _near(at:Vector3,center:Vector3,radius:float,height:float,margin:float)->float:
	var dxz:=Vector2(at.x-center.x,at.z-center.z).length()
	var dy:=absf(at.y-center.y)
	if dxz>radius+margin or dy>height+margin:return INF
	return dxz/radius+dy/height*.35
