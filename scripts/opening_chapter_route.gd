extends RefCounted
## Opening chapter's source-backed lowland geography. No terrain edits:
## surveyed source route, provisional combat corridor until a native producer
## verifies real clearance against current world. Never make the hidden home a pin.
const AMBUSH_ID := "opening_lowland_approach"
# Scoped source terrain/storefront survey: public Jade Gate Street.
# This geographic candidate is NOT a certificate. Actual assembled-world
# preflight is mandatory on each fresh/load-selected world.
const AMBUSH_BOUNDS := Rect2(-134.0,-59.2,17.8,4.8)
const AMBUSH_ELEVATION := Vector2(-33.,-29.5)
const CHECKPOINT_BUFFER := 23.
const TOWN_ID := "jade_valley"
# Actual JadeLand wall footprint; the paved HoneycombSquare is inside.
const TOWN_BOUNDS := Rect2(-140.7,-133.7,41.4,90.2)
const TOWN_HEIGHT := -31.55
# The first MarketStreet source point, just after Jade Gate Street, not the
# market square. The Queen waits here before the snow fight clears and can
# physically come to P1 along the real gate road after the fight.
const QUEEN_ANCHOR := Vector3(-119.4,-31.55,-61.3)
const QUEEN_GATE_JUNCTION := Vector3(-119.2,-31.55,-58.5)
const QUEEN_GATE_ROAD := Rect2(-139.0,-62.5,37.4,10.)
const QUEEN_GATE_RADIUS := 5.
const MARKET_WAYPOINT := Vector3(-119.4,-31.55,-90.0)
const MAYOR_ANCHOR := Vector3(-117.4,-31.55,-101.6)
const CAVE_APPROACH := Vector3(-175.5,-30.6,-130.6)
const CAVE_MOUTH := Vector3(-181.,-30.10,-134.25)
const CAVE_OVERLOOK := Vector3(-181.,-49.45,-182.)
# Exact BeeCavePassage.ROUTE source samples, not atlas markers.
const ESCORT_TO_MAYOR := [QUEEN_ANCHOR, Vector3(-118.8,-31.55,-70.), Vector3(-119.5,-31.55,-80.),MARKET_WAYPOINT, Vector3(-116.6,-31.55,-95.6), MAYOR_ANCHOR]
# Existing walked market/West Gate route, BogLand.EAST, cave source.
const ESCORT_TO_CAVE := [MAYOR_ANCHOR,Vector3(-116.6,-31.55,-95.6),MARKET_WAYPOINT,
	Vector3(-119.5,-31.55,-80.),Vector3(-118.8,-31.55,-70.),Vector3(-119.2,-31.55,-58.5),
	Vector3(-130.,-31.55,-57.8),Vector3(-139.5,-31.55,-57.5),Vector3(-143.6,-31.9,-58.4),
	Vector3(-147.,-31.9,-60.3),Vector3(-152.,-31.9,-60.),Vector3(-149.8,-31.9,-72.),
	Vector3(-149.5,-31.9,-88.),Vector3(-150.5,-31.9,-101.),Vector3(-152.5,-31.9,-113.),
	Vector3(-159.5,-31.8,-124.),Vector3(-168.,-31.5,-128.4),CAVE_APPROACH,CAVE_MOUTH,
	Vector3(-181.,-30.09,-138.),Vector3(-181.,-31.75,-142.15),Vector3(-180.7,-34.3,-147.2),
	Vector3(-176.4,-38.1,-155.),Vector3(-177.6,-42.3,-162.8),Vector3(-182.6,-46.1,-169.6),
	Vector3(-181.6,-49.45,-176.5),CAVE_OVERLOOK]
const ESCORT_WEST_GATE_INDEX := 9
const ESCORT_MOUTH_INDEX := 18
const CAVE_TRACE := [Vector3(-181.,-30.10,-134.25),
	Vector3(-181.,-31.75,-142.15),Vector3(-176.4,-38.1,-155.),
	Vector3(-182.6,-46.1,-169.6),Vector3(-181.,-49.45,-182.)]

static func near(at: Vector3, center: Vector3, radius: float, height: float) -> bool:
	return at.is_finite() and absf(at.y-center.y)<=height and Vector2(at.x-center.x,at.z-center.z).length()<=radius

static func town(at: Vector3, margin := 0.) -> bool:
	return at.is_finite() and absf(at.y-TOWN_HEIGHT)<4. and TOWN_BOUNDS.grow(margin).has_point(Vector2(at.x,at.z))

## Physical gate street and its first short branch into the city. Only this
## grounded entrance district qualifies, not all Jade terrain or the market.
static func queen_gate(at:Vector3)->bool:
	return town(at) and (QUEEN_GATE_ROAD.has_point(Vector2(at.x,at.z)) or near(at,QUEEN_ANCHOR,5.,2.5))

# A bounded road centerline approach, never a random position through houses.
static func queen_gate_approach(at:Vector3)->Vector3:
	var x:=clampf(at.x,-136.5,-104.)
	# Interpolate the surveyed GateStreet centerline, stopping a little
	# short of P1 so an actual cinematic two-shot has space.
	var z:float=lerpf(-58.,-58.3,clampf((x+130.)/11.,0.,1.)) if x<=-119. else lerpf(-58.3,-57.8,clampf((x+119.)/10.,0.,1.))
	return Vector3(x,TOWN_HEIGHT,z)

static func ambush(at: Vector3, margin := 0.) -> bool:
	return at.is_finite() and at.y>=AMBUSH_ELEVATION.x and at.y<=AMBUSH_ELEVATION.y and AMBUSH_BOUNDS.grow(margin).has_point(Vector2(at.x,at.z))

static func away_from_checkpoints(at: Vector3, level) -> bool:
	if not is_instance_valid(level):return false
	for fire in level.campfires:
		if is_instance_valid(fire) and fire.global_position.distance_to(at)<CHECKPOINT_BUFFER:return false
	return true

