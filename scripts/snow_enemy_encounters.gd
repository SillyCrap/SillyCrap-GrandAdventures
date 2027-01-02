extends Node3D
## Entry-triggered local encounters. Shared pack per zone; health per seat.
## A full clear alone writes campaign state; the travel ledger handles rearm.
const ENEMY := preload("res://scripts/snow_enemy.gd")
const LOWLAND := preload("res://scripts/lowland_snow_road.gd")
const STREAM_SEATS:=preload("res://scripts/world/lan_stream_seats.gd")
# Stable campaign region IDs; multiple optional authored snow-road windows
# are independently checked against current terrain, supports, structures and
# checkpoints. Only ONE stretch per region is selected for a clear cycle.
# Keep the public towns, city bounds, harbor spur, Spires bridges, farm decks,
# mansion and lake climbs out of this list.
const STRETCHES := {
	"snow_east_approach": [
		{"key":"summit_south_slope","bounds":Rect2(8.8,-212.7,15.,15.),"center":Vector2(16.3,-205.2),"axis":Vector2(28.,-48.),"jitter":Vector2(-1.,1.)},
		{"key":"summit_upper_turn","bounds":Rect2(83.,-275.,16.,16.),"center":Vector2(90.,-267.),"axis":Vector2(56.,-70.),"jitter":Vector2(1.,-1.5)},
		{"key":"city_north_approach","bounds":Rect2(97.,-286.,15.,15.),"center":Vector2(104.5,-278.3),"axis":Vector2(60.,-28.),"jitter":Vector2(-2.,2.)}
	],
	"snow_upper_east_approach": [
		{"key":"upper_east_footpath","bounds":Rect2(136.1091,-678.,16.,20.),"center":Vector2(144.1091,-668.),"axis":Vector2(-18.,-55.),"jitter":Vector2(-2.,2.)},
		{"key":"upper_east_mid_climb","bounds":Rect2(132.1818,-690.,16.,20.),"center":Vector2(140.1818,-680.),"axis":Vector2(-18.,-55.),"jitter":Vector2(-2.,2.)},
		{"key":"upper_east_switchback","bounds":Rect2(128.2545,-702.,16.,20.),"center":Vector2(136.2545,-692.),"axis":Vector2(-18.,-55.),"jitter":Vector2(-2.,2.)}
	],
	"snow_west_approach": [
		{"key":"lantern_west_bend","bounds":Rect2(-137.,-451.,15.,14.),"center":Vector2(-129.5,-444.9),"axis":Vector2(-50.,-34.),"jitter":Vector2(0.,1.5)},
		{"key":"west_ridge_approach","bounds":Rect2(-152.9286,-480.5,13.,17.),"center":Vector2(-146.4286,-472.),"axis":Vector2(-18.,-56.),"jitter":Vector2(-2.,1.)}
	],
	"snow_spires_approach": [
		# Keep this original lower-ridge trail pocket between Gomez's checkpoint
		# catchment and Rider–Waite's newer scenic approach. The former
		# 21m rectangle overlapped both protected road margins.
		{"key":"spires_lower_ridge","bounds":Rect2(-53.6,-574.5,14.3,8.7),"center":Vector2(-46.45,-570.5071),"axis":Vector2(42.,-6.),"jitter":Vector2(-.35,.35)}
	],
	# Verified on the actual baked route floor. The explicit keys alone
	# may cross the coarse lake-wide development boundary, never other
	# sanctuary polygons. Full runtime structure/terrain preflight remains.
	"snow_high_ridge_approach": [
		{"key":"ridge_south_east","bounds":Rect2(112.4713,-715.7592,14.25736,9.518458),"center":Vector2(119.6,-711.),"axis":Vector2(-62.,-30.),"jitter":Vector2.ZERO,"narrow_stagger":true},
		{"key":"ridge_south_turn","bounds":Rect2(100.0713,-721.7592,14.25736,9.518458),"center":Vector2(107.2,-717.),"axis":Vector2(-62.,-30.),"jitter":Vector2.ZERO,"narrow_stagger":true}
	],
	"snow_manor_road_approach": [
		{"key":"ridge_manor_public_bend","bounds":Rect2(46.86103,-738.903,14.27795,5.005874),"center":Vector2(54.,-736.4),"axis":Vector2(-80.,-7.),"jitter":Vector2.ZERO,"narrow_stagger":true}
	],
	"snow_mine_approach": [
		{"key":"mine_public_lower","bounds":Rect2(-110.8303,-743.4575,14.46051,6.314954),"center":Vector2(-103.6,-740.3),"axis":Vector2(-16.,-3.),"jitter":Vector2.ZERO,"narrow_stagger":true},
		{"key":"mine_public_middle","bounds":Rect2(-127.6237,-750.6876,14.44735,6.175172),"center":Vector2(-120.4,-747.6),"axis":Vector2(-17.,-3.),"jitter":Vector2.ZERO,"narrow_stagger":true},
		{"key":"mine_public_upper","bounds":Rect2(-146.2641,-757.7916,14.12817,9.983188),"center":Vector2(-139.2,-752.8),"axis":Vector2(-13.,-7.),"jitter":Vector2.ZERO,"narrow_stagger":true},
		{"key":"mine_public_turn","bounds":Rect2(-158.3974,-770.892,11.59471,13.38391),"center":Vector2(-152.6,-764.2),"axis":Vector2(-7.,-9.),"jitter":Vector2.ZERO,"narrow_stagger":true}

	]
}
# Conservative authored site envelopes (world X/Z). Runtime checks cover
# actual solid props/ground/checkpoints on top of these. The upper east road
# is outside Alf's farm plot/deck spur; the ridge excludes the dock footprint.
const SAFE_EXCLUSIONS := [
	Rect2(-430.,-122.,245.,226.), # StumpHome wood/yard + ivy mouth approach (stump_wood.gd BOX, stump_home.gd MOUTH)
	Rect2(-385.,-540.,224.,230.), # Bee-latis bowl/city ring (sculpt_bowl.py MID/HERE); whole playable island and approaches
	Rect2(-270.,-392.,95.,176.), # Bee-latis keeper stair/cave from bee_latis_path.gd ORIGIN/CREST
	Rect2(-96.,-492.,249.,199.), # Snow City / monk forest
	Rect2(-193.,-519.,49.,36.), # mid harbor
	Rect2(-208.,-691.,98.,163.), # pit coliseum
	Rect2(-80.,-670.,44.,94.), Rect2(-36.,-670.,23.,107.), # mansion approach (its foot, by the road, is at x -31)
	Rect2(-60.,-749.,104.,96.), # mansion grounds
	Rect2(118.,-640.,94.,86.), # Boots & Pants
	Rect2(173.,-662.,57.,57.), # Alf farm proper
	Rect2(132.,-643.,44.,35.), # farm deck spur
	Rect2(-177.,-937.,366.,222.), # lake / high bridges: exact certified public trail pockets exempt below
	Rect2(-26.,-951.,52.,52.), # Bear Peak ring, summit pad and town
	Rect2(-100.,-783.,36.,30.), # Frostbite campus
	Rect2(-68.,-886.,29.,22.), # covered market passage
	Rect2(-109.,-445.,52.,54.), # where Lantern Pass used to be: the way into the monks' forest
	Rect2(-138.,-610.,78.,130.), # Lantern Pass and Wind-Bell Fortress (world/saddle_land.gd)
]
const LAKE_WIDE_EXCLUSION:=Rect2(-177.,-937.,366.,222.)
const LAKE_PUBLIC_KEYS:=["ridge_south_east","ridge_south_turn","ridge_manor_public_bend","mine_public_lower","mine_public_middle","mine_public_upper","mine_public_turn"]
const EXIT_MARGIN := 1.0
# Spawn/roll boundaries stay narrow. An already active pack gets a bounded
# fighting shoulder so a normal backstep, roll or knockback cannot erase it.
const COMBAT_MARGIN := 34.0
const COMBAT_TARGET_RADIUS := 60.0
# Physical combat eligibility is deliberately different from attempt lifetime.
# Keep live pack identity and injuries through safe detours, brief unavailable
# support, jumps, menus, and long backsteps. Never use the camera distance.
const RESIDENCY_RELEASE_RADIUS := 96.0
const RESIDENCY_GRACE := 1.25
const RESIDENCY_HEIGHT := 44.0
const LOCAL_PACK_BUDGET_RADIUS := 24.0
const CHECKPOINT_BUFFER := 15.0
const HIT_INTERVAL := 1.0
const MAX_PACK_SIZE := 5
const MAX_GENERALS := 3
const ATTACK_BREATH := .38
const MAX_PREFLIGHT_TRIES := 3
const PREFLIGHT_RETRY_SECONDS := 2.0
const MAX_ENTRY_SPEED := 55.0 # exceeds any authored normal ram/scoot
var main: Node3D
var high: Node3D
var zones: Dictionary = {}
var available_stretches: Dictionary = {}
var previous: Dictionary = {}
var clock := 0.0
var rng := RandomNumberGenerator.new()
var entry_rng := RandomNumberGenerator.new()
var power_rng:=RandomNumberGenerator.new()
# Test fixtures may explicitly enable this independent roll; genuine Main always uses it.
var qa_power_chance:=-1.
var power_offered_at:=-10.
var _qa_force_chance := false
const PREFLIGHT_LEAD_XZ:=90.
const PREFLIGHT_LEAD_Y:=55.
# Height is the actual world elevation, not the drawn map's UV.
const LOW_CHANCE := .35
const SUMMIT_CHANCE := .70
const SUMMIT_ELEVATION := 180.0

static func encounter_chance(elevation: float) -> float:
	return lerpf(LOW_CHANCE,SUMMIT_CHANCE,clampf(elevation/SUMMIT_ELEVATION,0.,1.))

func _roll_entry(id: String, elevation: float) -> bool:
	var group: Dictionary = zones[id]
	group.entry_rolls += 1
	group.last_chance=encounter_chance(elevation)
	group.last_roll=entry_rng.randf()
	return _qa_force_chance or float(group.last_roll)<float(group.last_chance)

func setup(main_: Node3D, qa_seed: int = -1, qa_force_chance := false) -> Node3D:
	main = main_
	high = main.level.high
	name = "SnowEnemyEncounters"
	add_to_group("snow_enemy_encounter_director")
	if qa_seed < 0:
		rng.randomize()
		entry_rng.randomize()
		power_rng.randomize()
	else:
		rng.seed = qa_seed
		entry_rng.seed = qa_seed + 1000003
		power_rng.seed=qa_seed+2000003
	# Deterministic fixture-only opt-in to exercise actual combat on every
	# scripted test entry. Never force odds in a real Main adventure.
	_qa_force_chance = qa_seed>=0 and qa_force_chance and (main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd")
	available_stretches = STRETCHES.duplicate(true)
	var lowland := LOWLAND.actual_windows(main)
	if not lowland.is_empty(): available_stretches[LOWLAND.KEY] = lowland
	var camper:=LOWLAND.actual_camper_windows(main)
	if not camper.is_empty():available_stretches[LOWLAND.CAMP_KEY]=camper
	for id in available_stretches:
		zones[id] = {"occupants": {}, "residents": {}, "pack": [], "retreating": [], "health": {}, "hit_after": {}, "attack_after": {}, "active": false, "max_players": 0,
			"stretch": {}, "last_stretch": "", "selection_started": false, "selection_order": [], "pending_rearm": false,
			"selection_tries":0,"retry_at":0.0,"interest_at":0.0,"selection_rolls":0,"entry_rolls":0,"last_chance":0.0,"last_roll":-1.0,"diagnostic":"awaiting_first_play"}
	return self

func _exit_tree()->void:
	for id in zones:_clear_group_injury_feedback(id)
	ENEMY.prefetch_for(self,false)


static func point_near_window(data:Dictionary,at:Vector3,height:float)->bool:
	return at.is_finite() and is_finite(height) and absf(at.y-height)<=PREFLIGHT_LEAD_Y and data.bounds.grow(PREFLIGHT_LEAD_XZ).has_point(Vector2(at.x,at.z))

func _near_candidates(id:String,seats:Dictionary)->Array:
	var valid:Array=[]
	for data in available_stretches[id]:
		var center:Vector2=data.center
		var base:float=main.level.terrain.ground_y(center.x,center.y) if LOWLAND.is_window(data) else high.land_face_y(center.x,center.y)
		for seat in seats.values():
			if point_near_window(data,seat.at,base):
				valid.append(data);break
	return valid

static func approach_distance(data:Dictionary,seats:Dictionary)->float:
	var best:=INF
	var box:Rect2=data.bounds
	for seat in seats.values():
		if not seat.get("eligible",false):continue
		var at:Vector3=seat.at
		var p:=Vector2(at.x,at.z)
		best=minf(best,p.distance_to(p.clamp(box.position,box.end)))
	return best

func _forget_selection(group:Dictionary)->void:
	group.stretch={}
	group.selection_order=[]
	group.selection_started=false
	group.selection_tries=0
	group.retry_at=0.
	group.interest_at=clock
	group.diagnostic="awaiting_route_approach"

func _lazy_snow_host():
	var owner=main.get("world_stream_host") if "world_stream_host" in main else null
	if is_instance_valid(owner) and owner.has_method("lazy_snow_support") and owner.lazy_snow_support():return owner
	return null

func _native_window_ready(id:String,data:Dictionary)->bool:
	var owner=_lazy_snow_host()
	if owner==null:return true # ordinary world retains original validation
	# Selected rows may already contain jitter. Always request the exact
	# original authored envelope, not a second shift or guessed radius.
	for authored in available_stretches[id]:
		if authored.key==data.key:
			return owner.snow_window_ready(authored,LOWLAND.is_window(authored))
	return false

func _production_local_preflight()->bool:
	return _lazy_snow_host()!=null or main.get_script()!=null and main.get_script().resource_path=="res://scripts/main.gd" and not main.get("_spawn_region_interest").is_empty()

func _playing() -> bool:
	return main.state == 1 and not main.guest and (main.net == null or main.net.mode == 0 or (main.net.mode == 1 and main.net.has_method("snow_actor_ready")))

func _seat(p: Node3D) -> int:
	if not is_instance_valid(p): return 0
	for seat in main.players:
		if seat.pet == p and not seat.leaving and (not seat.remote or (main.net and main.net.mode == 1)):
			return seat.slot
	return 0

func is_local_player(p: Node3D) -> bool:
	if not _playing() or _seat(p) == 0: return false
	var slot := _seat(p)
	if not _remote_ready(slot): return false
	return p.controlled and not p.menu_input_blocked and p.can_return_to_checkpoint() \
		and (not main.has_method("menu_for") or not main.menu_for(slot))

# Remote avatars are the authoritative host-side controlled bodies. Guests
# must have fresh unblocked input; clients never run the director.
func _remote_ready(slot: int) -> bool:
	for seat in main.players:
		if seat.slot == slot and seat.remote:
			return is_instance_valid(main.net) and main.net.snow_remote_ready(slot)
	return true


func _enemy_seen_by_remote(actor:Node3D, source:Node3D) -> bool:
	var slot := _seat(source)
	for seat in main.players:
		if seat.slot == slot and seat.remote:
			return is_instance_valid(main.net) and main.net.snow_actor_ready(slot, actor)
	return true


# Runtime pursuit still requires certified source ground, a clear capsule and
# all existing protected town/checkpoint exclusions. The broader active
# shoulder never becomes an independent spawn location.
func _combat_bounds(id:String) -> Rect2:
	var group:Dictionary=zones[id]
	var box:Rect2=group.stretch.bounds
	return box.grow(COMBAT_MARGIN if group.active else -.35)

func _tactical_bounds(id:String)->Rect2:
	return zones[id].stretch.bounds

func _target_radius(_id:String)->float:
	return COMBAT_TARGET_RADIUS

# Ordinary mountain terrain uses short native local steering. Opening
# chapter overrides the heading using its already authored street network.
func pursuit_direction(_actor:Node3D,_target:Node3D,direct:Vector3)->Vector3:
	return direct

func _combat_point_safe(id:String,at:Vector3) -> bool:
	var data:Dictionary=zones[id].stretch
	var uv:=Vector2(at.x,at.z)
	if not _combat_bounds(id).has_point(uv) or not _away_from_checkpoint(at):return false
	for excluded in SAFE_EXCLUSIONS:
		if excluded==LAKE_WIDE_EXCLUSION and data.get("key","") in LAKE_PUBLIC_KEYS:continue
		if excluded.has_point(uv):return false
	if LOWLAND.is_window(data):
		# The modest pass and camper ranges are real snowy corridors, not
		# permission to chase through the tent or into the mild Jade Valley.
		var corridor:Rect2=LOWLAND.CAMP_CORRIDOR if data.get("surface","")=="lowland_camper" else LOWLAND.CORRIDOR
		if not corridor.has_point(uv) or uv.distance_to(Vector2(-44.,-13.5))<5.3 or LOWLAND.OPENING.has_point(uv) or LOWLAND.JADE_TOWN.has_point(uv):return false
	return true

func _physically_present(p: Node3D, id: String, was_inside: bool) -> bool:
	if not is_instance_valid(p) or p.roster_dormant or p.puppet: return false
	var at := p.global_position
	var data: Dictionary = zones[id].stretch
	if data.is_empty(): return false
	var bounds: Rect2 = data.bounds
	if was_inside: bounds = bounds.grow(EXIT_MARGIN)
	var shoulder:bool=zones[id].active and not bounds.has_point(Vector2(at.x,at.z))
	if shoulder:
		if not _combat_point_safe(id,at):return false
		# Outside the authored window take no guessed floor. Existing
		# combatants can leap over the shoulder, but roofs/voids cannot
		# become combat residency or admit a fresh seat.
		var floor_hit:=_ground(at,30. if was_inside else 4.,false)
		if floor_hit.is_empty():return false
		var h:=at.y-float(floor_hit.position.y)
		return h>=-5. and h<=28. if was_inside else absf(h)<=3.5
	if not bounds.has_point(Vector2(at.x,at.z)): return false
	# Reject upper floors, exposed voids, and checkpoint buffers. A menu,
	# ragdoll, temporary freeze or hit does not itself count as exiting.
	if not _away_from_checkpoint(at): return false
	if was_inside:
		# Entry requires nearby actual ground, but occupancy must survive
		# ordinary high jumps, double jumps, glides and pauses in this same
		# horizontal zone. Otherwise jumping would heal/reset a pack.
		# A true vertical warp well away from this terrain still exits.
		if LOWLAND.is_window(data):
			var y := _lowland_y(at)
			return is_finite(y) and at.y-y>=-5.0 and at.y-y<=28.0
		if high.has_method("land_face_y"):
			var relative := at.y-float(high.land_face_y(at.x,at.z))
			return relative>=-5.0 and relative<=28.0
		var support := _ground(at,30.0,false)
		if not support.is_empty():
			var relative := at.y-float(support.position.y)
			return relative>=-5.0 and relative<=28.0
		# Unbaked fixture/ground with a momentary obstructed ray: retain
		# horizontal occupancy rather than silently healing under a player.
		return true
	var hit := _ground(at,4.0,false)
	return not hit.is_empty() and absf(at.y-hit.position.y)<=3.5

## No camera, input-readiness, raycast or safe-zone requirement in residency.
## They are all still mandatory at the actual damage/attack entry points.
func _lifetime_actor(p:Node3D)->bool:
	if not is_instance_valid(p) or p.roster_dormant or p.puppet or not p.global_position.is_finite():return false
	if ("death_active" in p and p.death_active) or ("fainted" in p and p.fainted) or ("bubble_visit" in p and p.bubble_visit):return false
	for key in ["dungeon_visual_lease","niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review","dev_encounter_practice","dolphin_ride","jade_cart_ride","jade_incline_ride"]:
		if p.has_meta(key):return false
	if p.has_method("_wonderland_test_visit") and is_instance_valid(p._wonderland_test_visit()):return false
	return true

func _residency_radius(_id:String)->float:
	return RESIDENCY_RELEASE_RADIUS

func _lifetime_near(id:String,at:Vector3)->bool:
	var group:Dictionary=zones[id]
	var radius:=_residency_radius(id)
	# Anchor to actual living enemies and the original encounter, not to
	# an animated camera, stream chunk, last attack or newly chosen route.
	for a in group.pack:
		if not is_instance_valid(a) or a.life<=0:continue
		var delta:Vector3=at-a.global_position
		if absf(delta.y)<=RESIDENCY_HEIGHT and Vector2(delta.x,delta.z).length_squared()<=radius*radius:return true
	return false

func _watch_checkpoint(p:Node3D)->void:
	if p.has_signal("respawned"):
		var cb:=_checkpoint_returned.bind(p)
		if not p.is_connected("respawned",cb):p.connect("respawned",cb)

func _checkpoint_returned(p:Node3D)->void:
	var slot:=_seat(p)
	if slot<=0:return
	for id in zones:
		var group:Dictionary=zones[id]
		if not group.active:continue
		var residents:Dictionary=group.get("residents",{})
		if not residents.has(slot) and not group.health.has(slot):continue
		_clear_slot_injury_feedback(id,slot,p)
		group.health.erase(slot);group.hit_after.erase(slot)
		if group.has("attack_after"):group.attack_after.erase(slot)
		residents.erase(slot);group.residents=residents
		group.occupants.erase(slot)

## Maintain attempt lifetime per authoritative seat. Only actual encounter
## occupants enroll; a distant spectator/remote puppet cannot pin a pack.
## Menu/frozen/unready inputs do not heal. Death/checkpoint or a departing
## seat does clear that seat; the remaining party retains the pack.
func _update_residents(id:String,current:Dictionary,before:Dictionary)->bool:
	var group:Dictionary=zones[id]
	var old:Dictionary=group.get("residents",{})
	var live:Dictionary={}
	for slot in current:
		var row:Dictionary=current[slot]
		var p:Node3D=row.pet
		if not row.get("lifetime",false):continue
		var entry:Dictionary=old.get(slot,{})
		var same:bool=not entry.is_empty() and entry.get("seat")==row.get("seat")
		var enrolled:bool=group.occupants.has(slot) or same or (before.get(slot)==p and group.health.has(slot))
		if not enrolled:continue
		if not same and not entry.is_empty(): # seat reused after departure
			_clear_slot_injury_feedback(id,slot,entry.get("pet"))
			group.health.erase(slot);group.hit_after.erase(slot)
			if group.has("attack_after"):group.attack_after.erase(slot)
		var near:=_lifetime_near(id,row.at)
		var seen:=clock if near or group.occupants.has(slot) else float(entry.get("seen",-INF))
		if seen<clock-RESIDENCY_GRACE:continue
		live[slot]={"pet":p,"seat":row.get("seat"),"seen":seen}
	for slot in group.health.keys():
		if live.has(slot):continue
		_clear_slot_injury_feedback(id,slot,old.get(slot,{}).get("pet",before.get(slot)))
		group.health.erase(slot);group.hit_after.erase(slot)
		if group.has("attack_after"):group.attack_after.erase(slot)
	group.residents=live
	return not live.is_empty()

func _physics_process(dt: float) -> void:
	if not is_instance_valid(main) or not is_instance_valid(high): return
	if not _playing():
		Game.snow_observe_travel(main, -1.0) # invalidate an interrupted journey
		# No invisible local host-only attacks on an online guest.
		for id in zones:
			_reset_attempt(id)
			zones[id].occupants.clear()
		previous.clear()
		ENEMY.prefetch_for(self,false)
		return
	clock += dt
	Game.snow_observe_travel(main, dt)
	var current := {}
	var lazy_host=_lazy_snow_host()
	for seat in main.players:
		if seat.leaving or (seat.remote and (main.net == null or main.net.mode != 1)) or not is_instance_valid(seat.pet): continue
		if lazy_host!=null and STREAM_SEATS.actor(main,seat)==null:continue
		if seat.remote and main.net.has_method("quest_remote_owner") and not main.net.quest_remote_owner(seat.slot,seat.pet):continue
		var p: Node3D = seat.pet
		_watch_checkpoint(p)
		current[seat.slot] = {"pet": p, "seat":seat, "at": p.global_position,
			"eligible": is_local_player(p), "lifetime":_lifetime_actor(p)}
	var warm_near := false
	for id in zones:
		var group: Dictionary = zones[id]
		if id in [LOWLAND.KEY,LOWLAND.CAMP_KEY] and not LOWLAND.story_allows(Game.get("opening_chapter")):
			if group.active: _reset_attempt(id)
			group.occupants.clear()
			group.diagnostic = "opening_story_reserved"
			continue
		if not Game.snow_zone_ready(id) and not group.active:
			# Loading a cleared save into an existing title/world instance
			# must also defer selection until the regional ledger rearms.
			group.pending_rearm = true
		if Game.snow_zone_ready(id):
			# Approach-directed selection rather than a random distant window.
			# Keep a roll/active attempt sticky throughout this visit; after
			# the whole party leaves the region, choose on the next approach.
			if _production_local_preflight() and not group.pending_rearm and not group.active and group.occupants.is_empty() and not group.stretch.is_empty() and clock>=float(group.interest_at):
				group.interest_at=clock+.5
				var nearby:=_near_candidates(id,current)
				if nearby.is_empty():
					_forget_selection(group)
				elif group.selection_rolls==group.entry_rolls and approach_distance(group.stretch,current)>25. and nearby.any(func(window):return approach_distance(window,current)<12.):
					_forget_selection(group)
			# A clear reselects only after the travel ledger rearms AND the
			# previous stretch is physically empty. An incomplete reset
			# retains the current stretch, independent of the seat roster.
			if group.pending_rearm and not _occupied_stretch(group.stretch):
				group.stretch = {}
				group.selection_started = false
				group.selection_order = []
				group.selection_tries = 0
				group.retry_at = 0.0
				group.diagnostic = "rearmed_waiting_preflight"
				group.pending_rearm = false
			if group.stretch.is_empty() and not group.pending_rearm:
				if _production_local_preflight():
					if clock<float(group.interest_at):continue
					group.interest_at=clock+.25
					var nearby:=_near_candidates(id,current)
					if nearby.is_empty():
						# No costly preflight or exhausted retry budget while
						# the physical region is far away/unconstructed.
						group.selection_started=false;group.selection_tries=0;group.selection_order=[];group.retry_at=0.
						group.diagnostic="awaiting_route_approach"
					else:
						# A partial subset biases jitter selection and consumes
						# retry/RNG budget while absent colliders could hide
						# obstacles. Request every nearby original envelope.
						var native_ready:=true
						for candidate in nearby:
							if not _native_window_ready(id,candidate):native_ready=false
						if not native_ready:
							group.diagnostic="awaiting_native_window"
							continue
						var grounded:Array=[]
						for candidate in nearby:
							var uv:Vector2=candidate.center
							if not _surface_near(Vector3(uv.x,0.,uv.y)).is_empty():grounded.append(candidate)
						if grounded.is_empty():
							group.diagnostic="awaiting_native_road"
						else:_select_stretch(id,grounded,current)
				else:_select_stretch(id)
		if group.stretch.is_empty(): continue
		var approach:Rect2=group.stretch.bounds.grow(65.)
		for seat in current.values():
			var at:Vector3=seat.at
			if approach.has_point(Vector2(at.x,at.z)) and (not group.stretch.has("base_y") or absf(at.y-float(group.stretch.base_y))<55.):warm_near=true
		var before: Dictionary = group.occupants
		var occupants := {}
		var entry: Node3D = null
		for slot in current:
			var p: Node3D = current[slot].pet
			if not current[slot].lifetime or not _physically_present(p,id,before.has(slot) or group.get("residents",{}).has(slot)):continue
			occupants[slot] = p
			if before.has(slot): continue
			# New/replaced/loaded/teleported seats are never a boundary crossing.
			if not previous.has(slot): continue
			var prior: Dictionary = previous[slot]
			if not is_instance_valid(prior.pet) or prior.pet != p or not prior.eligible \
					or not current[slot].eligible or dt<=0.0 or dt>.15 \
					or prior.at.distance_to(p.global_position)>MAX_ENTRY_SPEED*dt+.12:
				continue
			# If multiple seats enter on the same sample, deterministic lowest seat.
			if entry == null or slot < _seat(entry): entry = p
		group.occupants = occupants
		if group.active:
			# Combat authorization is narrow; the *encounter's lifetime* is
			# deliberately generous. Losing a single support ray, crossing
			# a safety edge, or taking a long dodge never heals or respawns.
			if not _update_residents(id,current,before):
				_retreat_attempt(id)
				continue
			_scale_pack(id)
			_tick_contest(id)
			for slot in occupants:
				if not group.health.has(slot): group.health[slot] = 3
		elif occupants.is_empty():continue
		# Rearming while another player is still inside never spawns under them.
		elif before.is_empty() and entry != null and Game.snow_zone_ready(id) and not group.pending_rearm:
			# Once per genuine fresh traversal. A missed roll never rerolls
			# under someone walking, fighting, jumping or pausing inside.
			if _pack_budget_full(id):
				group.diagnostic="local_pack_budget_full"
			elif not _native_window_ready(id,group.stretch):
				# Never roll from an incomplete native window. There is no
				# mid-zone late spawn if a future visit has lost support.
				group.diagnostic="awaiting_native_window"
			elif _roll_entry(id,entry.global_position.y):
				_spawn(id, entry)
			else:
				group.diagnostic="entry_chance_skipped"
	ENEMY.prefetch_for(self,warm_near or zones.values().any(func(g):return g.active))
	previous = current

## The rare contest is a new temporary local berry, never a world
## collectible. Pick from supported walkable positions, not player feet.
func _offer_contest(id:String,group:Dictionary)->void:
	group.power_decided=true
	var chance:=qa_power_chance if qa_power_chance>=0. else (0. if _qa_force_chance else .42)
	if clock-power_offered_at<14. or power_rng.randf()>=chance:return
	var contenders:Array=group.pack.filter(func(a):return is_instance_valid(a) and a.life>0 and a.emerge_left<=0. and not a.is_stomp_stunned())
	if contenders.is_empty():return
	var a:Node3D=contenders[power_rng.randi_range(0,contenders.size()-1)]
	var target:=closest_target(id,a.global_position)
	if target==null:return
	var data:Dictionary=group.stretch
	var bounds:Rect2=data.bounds
	var toward:Vector3=(target.global_position-a.global_position).slide(Vector3.UP).normalized()
	if toward.length_squared()<.1:return
	var side:=toward.cross(Vector3.UP)
	var kind:="honey" if a.commander or power_rng.randf()<.35 else "gloves"
	for offset in [side*2.25+toward*1.15,-side*2.25+toward*1.15,toward*2.85+side*1.4,toward*2.85-side*1.4]:
		var probe:Vector3=a.global_position+offset
		if not bounds.grow(-.65).has_point(Vector2(probe.x,probe.z)) or not _away_from_checkpoint(probe):continue
		var ground:=_ground(probe,1.5)
		if ground.is_empty():continue
		var spot:Vector3=ground.position
		if absf(spot.y-a.global_position.y)>.65 or not _supported_path(a.global_position,spot) or not _empty(spot,a.commander,[a.get_rid()]):continue
		var close:=false
		for p in group.occupants.values():
			if is_instance_valid(p) and p.global_position.distance_to(spot)<1.65:close=true
		if close:continue
		a.offer_power(kind,spot)
		power_offered_at=clock
		return
func _berry_contact(body:Node3D,at:Vector3)->bool:
	if body.global_position.distance_to(at)>1.15:return false
	var col:CollisionShape3D
	for c in body.get_children():
		if c is CollisionShape3D and not c.disabled:col=c;break
	if col==null:return false
	var point:=at+Vector3.UP*.30
	var q:=col.global_transform.affine_inverse()*point
	var touches:=false
	if col.shape is BoxShape3D:
		var half:Vector3=col.shape.size*.5
		touches=q.distance_squared_to(q.clamp(-half,half))<=.42*.42
	elif col.shape is CapsuleShape3D:
		var cap:=col.shape as CapsuleShape3D
		var span:=maxf(0.,cap.height*.5-cap.radius)
		touches=q.distance_squared_to(Vector3(0.,clampf(q.y,-span,span),0.))<=pow(cap.radius+.42,2.)
	if not touches:return false
	var ray:=PhysicsRayQueryParameters3D.create(body.global_position+Vector3.UP*.35,point,1,[body.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func _tick_contest(id:String)->void:
	var group:Dictionary=zones[id]
	if not group.get("power_decided",true) and clock>=float(group.get("power_due",INF)):_offer_contest(id,group)
	for actor in group.pack:
		if not is_instance_valid(actor) or actor.life<=0 or actor.contest_kind=="":continue
		var at:Vector3=actor.contest_at
		var kind:String=actor.contest_kind
		# Same-tick ties favor a physically eligible player, in seat order.
		var slots:Array=group.occupants.keys();slots.sort()
		for slot in slots:
			var player:Node3D=group.occupants[slot]
			if not is_local_player(player) or not _enemy_seen_by_remote(actor,player) or not _physically_present(player,id,true) or player.has_node("SpicyJui") or player.power==kind or not _berry_contact(player,at):continue
			actor.clear_contest()
			player.chew(true)
			Powers.grant(player,kind,main)
			return
		if actor.emerge_left<=0. and actor.burrow_left<=0. and not actor.is_stomp_stunned() and actor.clock>=actor.contest_interrupted_until and actor.clock>=actor.stagger_until and actor.windup_until<=0. and not actor._roll_live() and not actor._staff_live() and _berry_contact(actor,at):
			actor._grant_enemy_power(kind)
			return
## Existing glove action (one legal timed jab) can interrupt a snow enemy,
## never an arbitrary generic get_hit or guest RPC.
func accept_player_glove(actor:Node3D,player:Pet,dir:Vector3)->bool:
	if player.power!="gloves" or player.power_t<float(player.get_meta("snow_glove_ready",0.)):return false
	if absf(actor.global_position.y-player.global_position.y)>.75:return false
	player._snow_ram_begin("glove")
	if not accept_player_ram(actor,player,dir,1.3,player.snow_ram_epoch):return false
	player.set_meta("snow_glove_ready",player.power_t+.55)
	return true

# Neighboring encounters are independent: permit two active packs near
# the same road, and additional packs for distant split/LAN seats. A
# small shared cap prevents the entire mountain waking simultaneously.
func _pack_budget_full(id:String)->bool:
	var data:Dictionary=zones[id].stretch
	if data.is_empty():return false
	var region:Rect2=data.bounds
	var total:=0
	var local:=0
	for other in zones:
		if other==id or not zones[other].active or zones[other].stretch.is_empty():continue
		total+=1
		if region.grow(LOCAL_PACK_BUDGET_RADIUS).intersects(zones[other].stretch.bounds):local+=1
	return local>=2 or total>=mini(6,2*_roster_count())


func pack_for(id: String) -> Array:
	return zones[id].pack if zones.has(id) else []

func remaining_hits(id: String, slot: int) -> int:
	return int(zones[id].health.get(slot, 3)) if zones.has(id) else 3

func _injury_source(id: String) -> StringName:
	return StringName("snow:"+id)

func _clear_slot_injury_feedback(id: String, slot: int, prior: Variant=null) -> void:
	if is_instance_valid(prior) and prior.has_method("clear_injury_health"):prior.clear_injury_health(_injury_source(id))
	if is_instance_valid(main) and main.has_method("player"):
		var seat=main.player(slot)
		if seat!=null and is_instance_valid(seat.pet) and seat.pet!=prior and seat.pet.has_method("clear_injury_health"):
			seat.pet.clear_injury_health(_injury_source(id))

func _clear_group_injury_feedback(id: String) -> void:
	if not zones.has(id):return
	var group: Dictionary=zones[id]
	for slot in group.health.keys():
		_clear_slot_injury_feedback(id,int(slot),group.occupants.get(slot))

func _clear_retreats(group: Dictionary) -> void:
	for actor in group.get("retreating",[]):
		if is_instance_valid(actor):
			actor.hide()
			actor.queue_free()
	group.retreating = []

func _reset_attempt(id: String) -> void:
	_end_attempt(id,false)

func _retreat_attempt(id: String) -> void:
	_end_attempt(id,true)

func _end_attempt(id: String, bury: bool) -> void:
	var group: Dictionary = zones[id]
	_clear_retreats(group)
	for actor in group.pack:
		if not is_instance_valid(actor): continue
		# A genuine kill just before a safe-zone exit still completes its
		# grounded defeat splat; only surviving members retreat/bury.
		if bury and actor.life<=0:
			actor.retire_after_defeat=true
			continue
		# Only on an actual exit from ordinary trail play, and only on a
		# known safe surface. A teardown/story transition remains immediate.
		var ground: Dictionary = _ground(actor.global_position, 3.5, false) if bury and actor.life > 0 else {}
		if not ground.is_empty():
			actor.begin_retreat(float(ground.position.y))
			group.retreating.append(actor)
		else:
			actor.hide()
			actor.set_physics_process(false)
			actor.set_deferred("collision_layer", 0)
			actor.queue_free()
	group.pack = []
	group.active = false
	group.max_players = 0
	_clear_group_injury_feedback(id)
	group.health.clear()
	group.residents={}
	group.hit_after.clear()
	if group.has("attack_after"):group.attack_after.clear()
	if not group.stretch.is_empty() and not group.pending_rearm:group.diagnostic="selected_waiting_for_entry"

## Soft camera focus is read-only. Real membership is the director ledger,
## never inferred from proximity on authority. Guest copies are explicitly
## host-fed visual interest; no camera decision can enroll or damage a seat.
func camera_threat_for(actor:Node3D,p:Node3D,guest:bool)->bool:
	if guest:return main.guest and actor.network_replica and actor.combat_camera_member and actor.get_parent()==self
	var id:String=actor.zone_id
	return _belongs(actor,id) and is_local_player(p) and zones[id].occupants.get(_seat(p))==p and _enemy_seen_by_remote(actor,p)

func _belongs(actor: Node3D, id: String) -> bool:
	return zones.has(id) and zones[id].active and is_instance_valid(actor) and actor in zones[id].pack and actor.life > 0

func actor_defeated(actor: Node3D) -> void:
	var id: String = actor.zone_id
	if not zones.has(id) or not zones[id].active or not actor in zones[id].pack: return
	for enemy in zones[id].pack:
		if is_instance_valid(enemy) and enemy.life > 0: return
	# All authored members must have been genuinely defeated, never vanished
	# because of a cliff or a reset. Actors remain tracked through their fall.
	for enemy in zones[id].pack:
		if not is_instance_valid(enemy): return
	zones[id].active = false
	zones[id].pending_rearm = true
	_clear_group_injury_feedback(id)
	zones[id].health.clear()
	zones[id].residents={}
	zones[id].hit_after.clear()
	if zones[id].has("attack_after"):zones[id].attack_after.clear()
	Game.snow_zone_cleared(id)
	# Let the authentic defeat animation finish before recycling nodes.
	for enemy in zones[id].pack: enemy.retire_after_defeat = true
	zones[id].pack = []

func _roster_count() -> int:
	var count := 0
	for seat in main.players:
		if not seat.leaving and (not seat.remote or (main.net and main.net.mode == 1)) and is_instance_valid(seat.pet) and seat.pet.controlled and not seat.pet.roster_dormant:
			count += 1
	return clampi(count,1,5)

func _scale_pack(id: String) -> void:
	var group: Dictionary = zones[id]
	var n := _roster_count()
	if n <= int(group.max_players): return
	group.max_players = n
	for actor in group.pack:
		if is_instance_valid(actor) and actor.life > 0:
			actor.set_roster_size(n)

## Unlike a ram, range and line of fire come from the seed's swept contact.
func accept_player_seed(actor:Node3D,shot:Node) -> bool:
	if not is_instance_valid(shot) or shot.get_script()!=preload("res://scripts/spicy_jui.gd"):return false
	var id:String=actor.zone_id
	var source:Node3D=shot.pet
	if shot.main!=main or not _belongs(actor,id) or not is_local_player(source):return false
	if not _enemy_seen_by_remote(actor,source) or zones[id].occupants.get(_seat(source))!=source:return false
	if not _physically_present(source,id,true) or not shot.claim(actor,self):return false
	_scale_pack(id)
	if not actor.take_seed(source,shot.direction):return false
	if actor.life<=0:actor_defeated(actor)
	return true


func accept_player_ram(actor: Node3D, source: Node3D, direction: Vector3, force: float, epoch: int) -> bool:
	var id: String = actor.zone_id
	if epoch <= 0 or force < 0.9 or not _belongs(actor,id) or actor.emerge_left > 0.0 or not is_local_player(source): return false
	if not _enemy_seen_by_remote(actor,source) or not zones[id].occupants.has(_seat(source)): return false
	if not _physically_present(source,id,true): return false
	var delta := actor.global_position - source.global_position
	if absf(delta.y) > 1.6 or delta.length() > 3.0: return false
	var flat := delta.slide(Vector3.UP)
	if flat.length() > 0.15 and direction.slide(Vector3.UP).normalized().dot(flat.normalized()) < 0.25: return false
	if not clear_strike(actor,source): return false
	_scale_pack(id)
	if not actor.take_ram(source, direction, epoch): return false
	if actor.life <= 0: actor_defeated(actor)
	return true

## Same host/seat/visibility admission as rams, but no life, hit ledger
## or campaign clear mutation. Guests send inputs only; this reads the
## authoritative host Pet's actual solved collision, not a guest RPC.
func accept_player_stomp(actor:Node3D,source:CharacterBody3D,slide:int,contact:int,previous_feet:Vector3,approach_y:float) -> bool:
	var id:String=actor.zone_id
	if not _belongs(actor,id) or actor.network_replica or actor.emerge_left>0. or actor.burrow_left>0. or not is_local_player(source):return false
	if not _enemy_seen_by_remote(actor,source) or not zones[id].occupants.has(_seat(source)) or not _physically_present(source,id,true):return false
	if not actor.is_player_top_contact(source,slide,contact,previous_feet,approach_y):return false
	return actor.take_stomp()

## Host-only per-seat attack lane. A committed attack has its full
## anticipation, impact and a readable escape beat. Other attackers can
## pursue/turn but cannot begin another windup against that same seat.
## This is not a global pack lock: different co-op seats may be attacked.
func claim_attack_window(actor:Node3D,target:Node3D,duration:float) -> bool:
	var id:String=actor.zone_id
	if not _belongs(actor,id) or actor.network_replica or actor.emerge_left>0. or actor.burrow_left>0. or actor.is_stomp_stunned() or actor.is_evading() or actor.clock<actor.evade_recover_until or actor.defense_recovering() or not is_local_player(target):return false
	var slot:=_seat(target)
	var group:Dictionary=zones[id]
	if not group.occupants.has(slot) or not _physically_present(target,id,true) or not _enemy_seen_by_remote(actor,target):return false
	if not group.has("attack_after"):group.attack_after={}
	if clock<float(group.attack_after.get(slot,0.)):return false
	# A teammate may leave/re-enter while an old committed animation
	# remains in flight. Never admit a second overlapping attack then.
	for other in group.pack:
		if other==actor or not is_instance_valid(other) or other.life<=0 or other.target!=target:continue
		if other.windup_until>0. or other._roll_live() or other._staff_live() or other.punch_live():return false
	group.attack_after[slot]=clock+duration+ATTACK_BREATH
	return true

func accept_enemy_strike(actor: Node3D, target: Node3D, direction: Vector3, force: float) -> bool:
	var id: String = actor.zone_id
	if not _belongs(actor,id) or actor.emerge_left > 0.0 or actor.burrow_left>0. or actor.is_stomp_stunned() or actor.is_evading() or actor.clock<actor.evade_recover_until or actor.defense_recovering() or not is_local_player(target): return false
	var slot := _seat(target)
	var group: Dictionary = zones[id]
	if not _enemy_seen_by_remote(actor,target) or not group.occupants.has(slot) or not _physically_present(target,id,true): return false
	if target.global_position.distance_to(actor.global_position) > (2.5 if actor.punch_live() else actor.reach + .15) or not clear_strike(actor,target): return false
	if clock < float(group.hit_after.get(slot,0.0)): return false
	var left := int(group.health.get(slot,3))
	if left <= 0: return false
	if target.has_method("defend_enemy_contact") and target.defend_enemy_contact(actor):
		group.hit_after[slot] = clock + .12
		# Share the opportunity with existing participants only. Never move
		# a player into the zone or debit health for an assist prompt.
		for partner in group.occupants.values():
			if partner!=target and is_instance_valid(partner) and partner.has_method("assist_cue") and actor.assist_open(partner):
				partner.moves.partner_opening=weakref(actor)
		return true
	left -= 1
	group.health[slot] = left
	if target.has_method("set_injury_health"):target.set_injury_health(left,_injury_source(id))
	group.hit_after[slot] = clock + HIT_INTERVAL
	if left == 0:
		# This is the same controlled, per-seat checkpoint recovery as a
		# fatal fall. Pet.faint() is for removing departing players, not death.
		# A genuine committed General staff sweep is the heavy kit;
		# medium Pom-Eye roll/scratch keep ordinary full ragdoll.
		var heavy:bool=((actor.commander and actor._staff_live()) or actor.punch_live()) and force>=1.0
		if target.has_method("die"):target.die(direction.normalized()*force,heavy,id)
		else:target.respawn()
	else:
		target.knocked(direction.normalized()*force,actor.punch_live())
	return true

func can_body_check(source: Node3D) -> bool:
	if not is_local_player(source): return false
	for id in zones:
		if zones[id].active and zones[id].occupants.has(_seat(source)) and _physically_present(source,id,true): return true
	var opening := main.get_node_or_null("OpeningStoryAmbush")
	if is_instance_valid(opening) and opening != self and opening.has_method("can_body_check") and opening.can_body_check(source): return true
	return false

## Enemy perception sees the hero's already visible physical attack
## state, facing and travel velocity. Never inspect raw input or guest
## prediction; only current authoritative eligible occupants.
func visible_threat(actor:Node3D) -> Dictionary:
	var id:String=actor.zone_id
	if not _belongs(actor,id) or actor.network_replica:return {}
	var best:Dictionary={}
	var distance:=5.0
	for seat in zones[id].occupants:
		var p:Node3D=zones[id].occupants[seat]
		if not is_local_player(p) or not _physically_present(p,id,true) or not _enemy_seen_by_remote(actor,p):continue
		if not p is CharacterBody3D or not p.has_method("_snow_ram_begin"):continue
		var delta:Vector3=actor.global_position-p.global_position
		var flat:=delta.slide(Vector3.UP)
		var gap:=flat.length()
		if gap<1.35 or gap>=distance or absf(delta.y)>.55:continue
		var face:Vector3=p.facing.slide(Vector3.UP).normalized()
		if face.dot(flat.normalized())<.66:continue
		var winding:bool=p.winding
		var bottle:bool=p.snow_ram_kind=="bottle" and p._casey_arc>=0.
		var committed:bool=(p.snow_ram_kind=="charge" and p.charging>0.) or (p.snow_ram_kind=="butt" and p.butt>0.) or (p.snow_ram_kind=="scoot" and p.scooting) or (p.snow_ram_kind=="glide" and p.glide>0.) or (p.snow_ram_kind=="slug_check" and p.power_t<p._snow_slug_ram_until)
		var moving:Vector3=p.velocity.slide(Vector3.UP)
		if not winding and not bottle and (not committed or moving.dot(flat.normalized())<2.0):continue
		# A visual pawing windup leads into the next real ram epoch;
		# do not dodge both the telegraph and its committed continuation.
		var epoch:int=p.snow_ram_epoch+(1 if winding else 0)
		if epoch<=0:continue
		distance=gap
		best={"player":p,"epoch":epoch,"toward":-flat.normalized()}
	return best

## Entire dodge path, not just its endpoint. All intermediate capsule
## placements must pass the same actual terrain, boundary and solid checks
## as standard pursuit. Never teleport, phase through a friend or cross a
## protected area. Pick one short direction, not a homing flee path.
func safe_evasion(actor:Node3D,direction:Vector3,travel:float) -> bool:
	var data:Dictionary=zones[actor.zone_id].stretch
	if data.is_empty():return false
	var at:=actor.global_position
	# Keep a deliberate dodge on the surveyed road. Combat can spill onto
	# the wider shoulder, where a defender may still evade back onto the road.
	var road: Rect2 = data.bounds
	var end := at + direction.normalized() * travel
	if not road.has_point(Vector2(end.x, end.z)): return false
	var steps:=maxi(1,ceili(travel/.36))
	var previous_y:=at.y
	for i in range(1,steps+1):
		var ahead:=at+direction.normalized()*travel*float(i)/steps
		if not _combat_point_safe(actor.zone_id,ahead):return false
		var hit:=_ground(ahead,1.0)
		if hit.is_empty() or absf(float(hit.position.y)-previous_y)>.40 or not _empty(hit.position,actor.commander,[actor.get_rid()]):return false
		previous_y=float(hit.position.y)
	# One enemy evasion at a time around a single threatened hero. Other
	# members may attack or reposition; no synchronized endless retreat.
	for other in zones[actor.zone_id].pack:
		if other!=actor and is_instance_valid(other) and other.life>0 and other.is_evading() and other.global_position.distance_to(at)<5.0:return false
	return true

func closest_target(id: String, at: Vector3) -> Node3D:
	var best: Node3D = null
	var distance := _target_radius(id)
	if not zones.has(id) or not zones[id].active: return null
	for slot in zones[id].occupants:
		var p: Node3D = zones[id].occupants[slot]
		if not is_local_player(p): continue
		var d := p.global_position.distance_to(at)
		if d < distance:
			best = p
			distance = d
	return best

func _away_from_checkpoint(at: Vector3) -> bool:
	# Registered town catchments are safe even when the nearest checkpoint
	# sits outside that catchment. Consult actual current atlas anchors.
	var chart = main.get("exploration_map")
	if is_instance_valid(chart) and chart.has_method("snow_travel_town") and not chart.snow_travel_town(at).is_empty():return false
	for fire in main.level.campfires:
		if is_instance_valid(fire) and fire.global_position.distance_to(at) < CHECKPOINT_BUFFER: return false
	return true

func _exclude_actors() -> Array[RID]:
	var out: Array[RID] = []
	for seat in main.players:
		if is_instance_valid(seat.pet) and seat.pet is CollisionObject3D: out.append(seat.pet.get_rid())
	for id in zones:
		for actor in zones[id].pack:
			if is_instance_valid(actor): out.append(actor.get_rid())
	return out

func _ground(at: Vector3, max_rise := 2.0, walkable := true) -> Dictionary:
	var exclusions:=_exclude_actors()
	# Jinx is a real moving body on layer one. Floor rays must not see its
	# own capsule instead of the original terrain (especially paw probes).
	# Exclude only the current service-owned actor from terrain rays; ordinary
	# physical body collision, hit receipts and all static support checks stay.
	var jinx_service=main.get_node_or_null("JinxEncounterService") if is_instance_valid(main) else null
	if is_instance_valid(jinx_service) and jinx_service.get_script()!=null and jinx_service.get_script().resource_path=="res://scripts/world/jinx_encounter_service.gd":
		var jinx=jinx_service.actor
		if is_instance_valid(jinx) and jinx is CollisionObject3D and jinx.get_script()!=null and jinx.get_script().resource_path=="res://scripts/world/jinx_encounter.gd" and jinx.get_parent()==jinx_service:
			exclusions.append(jinx.get_rid())
	var q := PhysicsRayQueryParameters3D.create(at+Vector3.UP*max_rise,at-Vector3.UP*max_rise,1,exclusions)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return {}
	# Both unbaked and actual baked world structure: high/Ground or
	# high/Land/Ground. Never generic "land" group, a roof or bridge.
	if _using_lowland(at):
		var owner := _lowland_owner(at)
		if not is_instance_valid(owner) or hit.collider!=owner:
			if not _streamed_floor(LOWLAND.provider(main,at),hit):return {}
	elif hit.collider != high.get_node_or_null("Ground") and hit.collider != high.get_node_or_null("Land/Ground") and not hit.collider in _rebuilt_floors():
		if not _streamed_floor(high.get_node_or_null("Land"),hit):return {}
	if walkable and hit.normal.y < 0.84: return {}
	return hit

# Two Falls Camp and Three Lantern City stand in the high mountain on ground of their own.
func _rebuilt_floors() -> Array: return [_falls_floor(), high.get_node_or_null("Three Lantern City/CityLand/Ground")]

func _falls_floor() -> Node:
	var falls = main.level.get("falls") if is_instance_valid(main) and is_instance_valid(main.get("level")) else null
	return falls.get_node_or_null("FallsLand/Ground") if is_instance_valid(falls) else null

# Exact current original source cell owner; never accepts a generic land
# group or arbitrary overlapping layer as the snow road's physical floor.
static func _streamed_floor(land:Node3D,hit:Dictionary)->bool:
	if not is_instance_valid(land) or not land.has_meta("cell_stream"):return false
	var rt:Node3D=land.get_meta("cell_stream")
	return is_instance_valid(rt) and rt.owns_ready_floor(hit.collider,hit.position)

func _using_lowland(at: Vector3) -> bool:
	return (available_stretches.has(LOWLAND.KEY) or available_stretches.has(LOWLAND.CAMP_KEY)) and LOWLAND.near(at)

func _lowland_owner(at: Vector3) -> Node3D:
	return LOWLAND.ground_owner(main,at)

func _lowland_y(at: Vector3) -> float:
	return LOWLAND.nominal_y(main,at)

func _lowland_snowy(at: Vector3) -> bool:
	return LOWLAND.snowy(main,at)

func _surface_near(at: Vector3) -> Dictionary:
	var p := at
	if _using_lowland(at):
		p.y = _lowland_y(at)
		return _ground(p,2.8) if is_finite(p.y) else {}
	if high.has_method("land_face_y"): p.y = high.land_face_y(at.x,at.z)
	return _ground(p,2.8)

func _empty(at: Vector3, commander := false, exclude: Array[RID] = []) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.44 if commander else 0.42
	shape.height = 1.9 if commander else 1.25
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, at+Vector3.UP*(shape.height*.5+.14))
	q.collision_mask = 1
	q.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func safe_movement(actor: Node3D, aim: Vector3) -> bool:
	var at := actor.global_position
	var id: String = actor.zone_id
	var data: Dictionary = zones[id].stretch
	if data.is_empty(): return false
	var ahead := at + aim.normalized()*.70
	if not _combat_point_safe(id,ahead):return false
	var hit := _ground(ahead,1.0)
	if hit.is_empty() or absf(hit.position.y-at.y) > .68: return false
	return _empty(hit.position, actor.commander, [actor.get_rid()])

# Attacks may approach their own eligible target closely; actual body
# move_and_slide still resolves the player's collision. Only the predictive
# capsule test excludes that one target, never walls or others.
# Noncommitted pressure stays on surveyed road, or steps back toward it
# from an already occupied safe shoulder. Native support/empty/town and
# checkpoint safety remain exactly the normal movement checks.
func safe_tactical_movement(actor:Node3D,aim:Vector3)->bool:
	if not _belongs(actor,actor.zone_id) or aim.length_squared()<.01:return false
	var data:Dictionary=zones[actor.zone_id].stretch
	if data.is_empty():return false
	var road:Rect2=_tactical_bounds(actor.zone_id)
	var at:=Vector2(actor.global_position.x,actor.global_position.z)
	var ahead3:Vector3=actor.global_position+aim.normalized()*.70
	var ahead:=Vector2(ahead3.x,ahead3.z)
	if road.has_point(at):
		if not road.has_point(ahead):return false
	else:
		var old_distance:=at.distance_to(at.clamp(road.position,road.end))
		var new_distance:=ahead.distance_to(ahead.clamp(road.position,road.end))
		if new_distance>old_distance+.02:return false
	return safe_movement(actor,aim)

func safe_combat_advance(actor:Node3D, aim:Vector3, target:Node3D) -> bool:
	var data:Dictionary=zones[actor.zone_id].stretch
	if data.is_empty() or not is_instance_valid(target) or not is_local_player(target):return false
	if not zones[actor.zone_id].occupants.has(_seat(target)):return false
	var at:=actor.global_position
	var ahead:=at+aim.normalized()*.38
	if not _combat_point_safe(actor.zone_id,ahead):return false
	var hit:=_ground(ahead,1.0)
	if hit.is_empty() or absf(hit.position.y-at.y)>.68:return false
	return _empty(hit.position,actor.commander,[actor.get_rid(),target.get_rid()])

func clear_strike(actor: Node3D, target: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.6,target.global_position+Vector3.UP*.6,1,[actor.get_rid(),target.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _supported_path(origin: Vector3, destination: Vector3) -> bool:
	var prior := origin
	var count := maxi(1, ceili(origin.distance_to(destination)/.9))
	for j in range(1,count+1):
		var at := origin.lerp(destination,float(j)/count)
		var hit := _surface_near(at)
		if hit.is_empty() or absf(hit.position.y-prior.y) > .78: return false
		prior = hit.position
	return true

## Test/diagnostic observation only. Gameplay has no visible encounter marker
## and Main uses its own random seed; the regional clear IDs remain unchanged.
func selected_stretch(id: String) -> Dictionary:
	return zones[id].stretch.duplicate(true) if zones.has(id) else {}

func _shuffle(list: Array) -> void:
	for i in range(list.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var hold: Variant = list[i]
		list[i] = list[j]
		list[j] = hold

func _occupied_stretch(data: Dictionary) -> bool:
	if data.is_empty(): return false
	var bounds: Rect2 = data.bounds.grow(EXIT_MARGIN)
	var lazy_host=_lazy_snow_host()
	for seat in main.players:
		if seat.leaving or (seat.remote and (main.net == null or main.net.mode != 1)) or not is_instance_valid(seat.pet): continue
		if lazy_host!=null and STREAM_SEATS.actor(main,seat)==null:continue
		var p: Node3D = seat.pet
		if p.roster_dormant or p.puppet: continue
		var at := p.global_position
		if not bounds.has_point(Vector2(at.x,at.z)): continue
		# Never choose under a present jumping player or one in a menu.
		if LOWLAND.is_window(data):
			var y := _lowland_y(at)
			if not is_finite(y) or at.y-y < -5.0 or at.y-y > 28.0: continue
		elif high.has_method("land_face_y"):
			var dy := at.y-float(high.land_face_y(at.x,at.z))
			if dy < -5.0 or dy > 28.0: continue
		return true
	return false

func _select_stretch(id: String, candidates:Array=[],seats:Dictionary={}) -> void:
	var group: Dictionary = zones[id]
	if group.selection_order.is_empty() and group.stretch.is_empty() and group.selection_started:
		# A streamed/just-registered world may not expose its physics floor
		# on the first active frame. Give support registration a bounded retry
		# with a quiet interval; never reroll a valid occupied candidate.
		if group.selection_tries>=MAX_PREFLIGHT_TRIES or clock<group.retry_at:return
		group.selection_started=false
	if not group.selection_started:
		group.selection_started = true
		group.selection_tries += 1
		group.diagnostic = "checking_support"
		var valid: Array = []
		for data in (available_stretches[id] if candidates.is_empty() else candidates):
			# Randomize the trigger window itself, within this surveyed
			# road band. Verify the shifted window like any base layout.
			var shifted: Dictionary = data.duplicate(true)
			var shift: Vector2 = data.axis.normalized()*rng.randf_range(data.jitter.x,data.jitter.y)
			shifted.center = data.center+shift
			shifted.bounds = Rect2(data.bounds.position+shift,data.bounds.size)
			if _stretch_supported(shifted): valid.append(shifted)
			if _stretch_supported(data): valid.append(data)
		_shuffle(valid)
		# When rearmed, choose a different road band if one exists.
		# Never force a reroll each frame just because a player is there.
		if seats.is_empty():
			if valid.any(func(data):return data.key!=group.last_stretch):
				valid=valid.filter(func(data):return data.key!=group.last_stretch)
		else:
			# Random jitter/tie order is retained, but don't send the player
			# to a window they never cross just to avoid the last window.
			valid.sort_custom(func(a,b):return approach_distance(a,seats)<approach_distance(b,seats))
		group.selection_order = valid
		if valid.is_empty():
			group.retry_at=clock+PREFLIGHT_RETRY_SECONDS
			group.diagnostic="no_supported_road_retry" if group.selection_tries<MAX_PREFLIGHT_TRIES else "no_supported_road"
			if group.selection_tries==MAX_PREFLIGHT_TRIES:
				push_warning("Snow encounter "+id+": no safe authored road window after bounded preflight; no spawn. See encounter_status().")
			return
	group.diagnostic="waiting_for_empty_window"
	for data in group.selection_order:
		if _occupied_stretch(data): continue
		group.stretch = data.duplicate(true)
		group.last_stretch = data.key
		group.selection_rolls=group.entry_rolls
		group.selection_order = []
		group.diagnostic = "selected_waiting_for_entry"
		return

## Read-only per-region reasons; never registers a zone or bypasses guards.
func encounter_status() -> Dictionary:
	var report := {}
	for id in zones:
		var group:Dictionary=zones[id]
		var reason:String=group.diagnostic
		if not _playing():reason="offline_local_play_only"
		elif group.active:reason="active"
		elif group.pending_rearm:reason="cleared_travel_cooldown"
		report[id]={"reason":reason,"selected":group.last_stretch if not group.stretch.is_empty() else "","attempts":group.selection_tries,"occupants":group.occupants.size(),"pack":group.pack.size(),"entry_rolls":group.entry_rolls,"last_chance":group.last_chance,"last_roll":group.last_roll}
	return report

func _axis_edge(data: Dictionary, sign_: float) -> Vector2:
	var axis: Vector2 = data.axis.normalized()*sign_
	var bounds: Rect2 = data.bounds.grow(-.25)
	var c: Vector2 = data.center
	var distances: Array[float] = []
	if absf(axis.x)>0.001:
		distances.append(((bounds.end.x if axis.x>0.0 else bounds.position.x)-c.x)/axis.x)
	if absf(axis.y)>0.001:
		distances.append(((bounds.end.y if axis.y>0.0 else bounds.position.y)-c.y)/axis.y)
	return c+axis*float(distances.min())

func _ordered_fixed_anchors(data: Dictionary, entrant: Vector2) -> Array:
	var c: Vector2 = data.center
	var axis: Vector2 = data.axis.normalized()
	var sign_ := 1.0 if (entrant-c).dot(axis)<0.0 else -1.0
	var anchors: Array = []
	for offset in [0.,3.,-3.,6.,-6.,9.,-9.,12.,-12.]:
		anchors.append(c+axis*float(offset))
	anchors.sort_custom(func(a:Vector2,b:Vector2):
		var da:=absf(a.distance_to(entrant)-7.5)
		var db:=absf(b.distance_to(entrant)-7.5)
		return a.dot(axis)*sign_>b.dot(axis)*sign_ if is_equal_approx(da,db) else da<db)
	return anchors

static func pack_size(data:Dictionary)->int:
	return clampi(int(data.get("pack_count",3)),1,MAX_PACK_SIZE)

static func pack_commander(data:Dictionary,index:int)->bool:
	return index>=pack_size(data)-clampi(int(data.get("general_count",1 if pack_size(data)>1 else 0)),0,mini(MAX_GENERALS,pack_size(data)-1))

## Location sets the maximum tier; actual ground elevation sets the
## difficulty within it. Explicit one-eye camper pocket and scripted
## story preflight retain their authored composition.
static func general_limit(id:String,elevation:float)->int:
	var route_cap:=1
	if id in ["snow_west_approach","snow_spires_approach"]:route_cap=2
	elif id in ["snow_upper_east_approach","snow_high_ridge_approach","snow_manor_road_approach","snow_mine_approach"]:route_cap=3
	var height_cap:=1 if elevation<65. else 2 if elevation<125. else 3
	return mini(route_cap,height_cap)

static func encounter_layouts(data:Dictionary,id:String,elevation:float,roll:float)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if data.has("pack_count"):
		result.append(data.duplicate(true))
		return result
	var limit:=general_limit(id,elevation)
	# Chance remains one separate roll per entry. Once selected, a single
	# formation draw allows lighter patrols at every elevation.
	var desired:=limit
	if limit>1 and roll<.22:desired=1
	elif limit==3 and roll<.52:desired=2
	for generals in range(desired,0,-1):
		var layout:=data.duplicate(true)
		layout.general_count=generals
		layout.pack_count=generals+2
		result.append(layout)
		# Constrained snow shoulders may fit one eye plus the same generals.
		if generals>1:
			var compact:=layout.duplicate(true)
			compact.pack_count=generals+1
			result.append(compact)
	return result

func _formation(data: Dictionary, entrant: Vector3, center: Vector2, angular_offset: float, preflight := false, bystanders: Array[Vector3] = []) -> Array[Vector3]:
	var axis: Vector2 = data.axis.normalized()
	var c: Vector2 = data.center
	var sign_ := 1.0 if (Vector2(entrant.x,entrant.z)-c).dot(axis)<0.0 else -1.0
	axis=axis.rotated(angular_offset)
	var side:=Vector2(-axis.y,axis.x)
	var count:=pack_size(data)
	var samples: Array = [center-side*1.5,center+side*1.5,center+axis*sign_*1.8]
	# A narrow actual snow shoulder cannot support a side-by-side
	# formation. Stagger the same 2+1 group along the validated road;
	# all three still pass native support, snow and body-clearance checks.
	if data.get("narrow_stagger",false):
		samples=[center-axis*sign_*2.15-side*.2,center+side*.2,center+axis*sign_*2.15-side*.2]
	if count>3:
		if data.get("narrow_stagger",false):
			samples=[]
			for i in count:
				samples.append(center+axis*sign_*(float(i)-float(count-1)*.5)*1.65+side*(.18 if i%2==0 else -.18))
		else:
			samples=[center-side*1.5,center+side*1.5,center+axis*sign_*1.8,center-axis*sign_*1.8,center]
	if count==2:samples=[center-axis*sign_*1.2,center+axis*sign_*1.2]
	elif count==1:samples=[center]
	var locations: Array[Vector3] = []
	var exclude: Array[RID] = []
	if preflight:exclude = _exclude_actors()
	for i in count:
		var sample: Vector2 = samples[i]
		if not data.bounds.grow(-.5).has_point(sample): break
		var hit := _surface_near(Vector3(sample.x,entrant.y,sample.y))
		if hit.is_empty(): break
		var grounded: Vector3 = hit.position
		if LOWLAND.is_window(data) and not _lowland_snowy(grounded): break
		if not _away_from_checkpoint(grounded) or not _empty(grounded,pack_commander(data,i),exclude): break
		if locations.any(func(at):return at.distance_to(grounded)<1.35):break
		var distance:=entrant.distance_to(grounded)
		if distance<3.6 or distance>12.0 or not _supported_path(grounded,entrant): break
		if not preflight:
			var room:=true
			for seat in main.players:
				if is_instance_valid(seat.pet) and seat.pet.global_position.distance_to(grounded)<3.6:
					room=false;break
			if room:
				for at in bystanders:
					if at.distance_to(grounded)<2.2:room=false;break
			if not room:break
		locations.append(grounded+Vector3.UP*.025)
	return locations

func _stretch_supported(data: Dictionary) -> bool:
	var bounds: Rect2 = data.bounds
	if LOWLAND.is_window(data) and not LOWLAND.authored_safe(data):return false
	for excluded in SAFE_EXCLUSIONS:
		if excluded==LAKE_WIDE_EXCLUSION and data.key in LAKE_PUBLIC_KEYS:continue
		if bounds.grow(EXIT_MARGIN).intersects(excluded):return false
	return _survey_stretch_supported(data)

func _survey_stretch_supported(data: Dictionary) -> bool:
	# The lowland road also needs two contiguous, clear escape lanes.
	if LOWLAND.is_window(data) and not _lowland_escape_lanes(data):return false
	# Validate actual centerline from either direction plus a complete
	# accessible pack for both approaches. No nominal atlas centers.
	var a:=_axis_edge(data,-1.)
	var b:=_axis_edge(data,1.)
	var axis:Vector2=data.axis.normalized()
	# The line from outside into each boundary must also be approachable.
	for uv in [a-axis*1.5,b+axis*1.5]:
		var approach_hit:=_surface_near(Vector3(uv.x,0.0,uv.y))
		if approach_hit.is_empty() or not _empty(approach_hit.position,false,_exclude_actors()):return false
	var count:=maxi(2,ceili(a.distance_to(b)/2.0))
	var prior:=Vector3.INF
	var ends: Array[Vector3] = []
	var exclude:=_exclude_actors()
	for i in range(count+1):
		var uv:=a.lerp(b,float(i)/count)
		var hit:=_surface_near(Vector3(uv.x,0.,uv.y))
		if hit.is_empty():return false
		var ground:Vector3=hit.position
		if not _away_from_checkpoint(ground) or not _empty(ground,false,exclude):return false
		if prior.is_finite() and absf(ground.y-prior.y)>.78*2.2:return false
		if i==0 or i==count:ends.append(ground+Vector3.UP*.025)
		prior=ground
	for entry in ends:
		var found:=false
		for center in _ordered_fixed_anchors(data,Vector2(entry.x,entry.z)):
			if _formation(data,entry,center,0.0,true).size()==pack_size(data):
				found=true;break
		if not found:return false
	return true

func _lowland_escape_lanes(data: Dictionary) -> bool:
	var axis: Vector2 = data.axis.normalized()
	var side := axis.orthogonal()
	var a := _axis_edge(data,-1.)
	var b := _axis_edge(data,1.)
	var count := maxi(2,ceili(a.distance_to(b)/.65))
	for off in data.get("lane_offsets",[-1.45,1.45]):
		var y := INF
		for i in range(count+1):
			var q := a.lerp(b,float(i)/count)+side*float(off)
			var hit := _surface_near(Vector3(q.x,0.,q.y))
			if hit.is_empty() or not _away_from_checkpoint(hit.position) or not _empty(hit.position,true,_exclude_actors()):return false
			if is_finite(y) and absf(float(hit.position.y)-y)>.48:return false
			y = hit.position.y
	return true

func _spawn(id: String, player: Node3D) -> bool:
	var group: Dictionary = zones[id]
	if group.active or not is_local_player(player) or group.stretch.is_empty(): return false
	var data: Dictionary = group.stretch
	var c: Vector2 = data.center
	var axis: Vector2 = data.axis.normalized()
	var side:=Vector2(-axis.y,axis.x)
	var entrant:=Vector2(player.global_position.x,player.global_position.z)
	var e1:=_axis_edge(data,-1.)
	var e2:=_axis_edge(data,1.)
	var picked: Array[Vector3] = []
	var bystanders: Array[Vector3] = []
	var near_bounds: Rect2 = data.bounds.grow(3.)
	# Some world folk deliberately have no collision layer. Do not pop
	# enemies underneath a visible nonblocking villager/patrol either.
	for folk in get_tree().get_nodes_in_group("folk"):
		if folk is Node3D and is_instance_valid(folk) and folk.is_visible_in_tree():
			var at: Vector3 = folk.global_position
			if near_bounds.has_point(Vector2(at.x,at.z)):bystanders.append(at)
	# One composition draw, then descending safe alternatives only. Never
	# spawn a partial unsafe formation or reroll under an existing player.
	var layouts:=encounter_layouts(data,id,player.global_position.y,rng.randf())
	var chosen:Dictionary={}
	for layout in layouts:
		for attempt in 18:
			var center:=e1.lerp(e2,rng.randf())+side*rng.randf_range(-.65,.65)
			if center.distance_to(entrant)<5.0 or center.distance_to(entrant)>10.5:continue
			picked=_formation(layout,player.global_position,center,rng.randf_range(-.20,.20),false,bystanders)
			if picked.size()==pack_size(layout):break
		if picked.size()!=pack_size(layout):
			for center in _ordered_fixed_anchors(layout,entrant):
				picked=_formation(layout,player.global_position,center,0.0,false,bystanders)
				if picked.size()==pack_size(layout):break
		if picked.size()==pack_size(layout):
			chosen=layout
			break
	if chosen.is_empty():
		group.diagnostic="entry_crowd_or_clearance_blocked"
		return false
	data=chosen
	_clear_retreats(group)
	group.diagnostic="active"
	group.active=true
	group.max_players=_roster_count()
	group.attack_after={}
	group.power_decided=false
	group.power_due=clock+3.4
	group.residents={}
	for slot in group.occupants:group.health[slot]=3
	for i in pack_size(data):
		var enemy:=ENEMY.new().build(self,id,picked[i],pack_commander(data,i),group.max_players)
		add_child(enemy,true)
		group.pack.append(enemy)
	return true

