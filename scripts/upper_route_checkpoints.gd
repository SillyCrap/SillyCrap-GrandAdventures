extends RefCounted
## Authored arrival shoulders and return points. Do not derive a spawn from an
## atlas pin: some pins are placed over slopes, water, gates or other floors.
const SITES := [
	["SummitCampFire", Vector3(2.28, 13, -181.5), 3.3, "summit_camp"],
	["LanternPassFire", preload("res://scripts/world/lantern_pass.gd").FIRE, 4.7, "lantern_pass"],                                  # (on the square, where they let the wishes go; as wide as that, so going by in the street lights it)
	["MonkForestFire", Vector3(-80, 69, -411.9), 3.6, "monk_forest", Vector3(-80.325, 69, -411.3371)],                              # (where Lantern Pass used to be: whoever saved there wakes up where they were)
	["FrostbiteTrailFire", Vector3(-76.5, 146.9387, -741.), 3.9, "monastery", Vector3(-76.5, 146.7725, -738.)],
	["FrostbiteCourtFire",Vector3(-80.,185.,-759.),3.6,"monastery_court",Vector3(-84.,185.,-759.)],
	["GreatWallLakeshoreFire", Vector3(-22.56635, 154.0449, -861.0826), 4.05, "great_wall_lakeshore", Vector3(-25.56635, 153.9711, -862.0826)],
	["GreatWallPlayShoreFire", Vector3(95.01982, 153.728, -789.738), 3.85, "great_wall_play_shore", Vector3(92.01982, 154.0574, -791.738)],
	["WestPassTurnoutFire", Vector3(-78.754, -30.21, -41.666), 3.0, "west_pass"],
	["MedusaHollowFire", preload("res://scripts/medusa_hollow.gd").FIRE, 2.4, "medusa_hollow"],                         # (behind the running fall)
	["JadeValleyMarketFire", preload("res://scripts/world/jade_yard.gd").FIRE_AT, 3.4, "jade_valley"],              # (the middle of the honeycomb square)
	["HoneyBogDryJunctionFire", preload("res://scripts/world/bog_land.gd").FIRE, 4.7, "honey_bog"],                  # (by the dry way, where the boardwalk leaves it)
	["StumpHomeFire", preload("res://scripts/world/stump_home.gd").FIRE, 2.4, "stump_home"],                          # (home: it isn't on any map)
	["BeeCaveMouthFire", Vector3(-177.75, -30.03, -135.0), 4.2, "bee_cave", Vector3(-181.5, -30.03, -135.4)],         # (beside the way in, out of everybody's way)
	["EastTerracesFire", Vector3(50.0, 6.0, 23.25), 2.6, "east_terraces"],                                              # (the dairy's yard)
	["GlacierOverlookSpurFire", Vector3(84.6, 33.1, -27.4), 2.4, "glacier_overlook"],                                    # (the lookout, by the lake)
	["CloudDockApproachFire", Vector3(55, 32, -58), 3.0, "cloud_dock"],
	# West harbor is a full ferry destination, over 65 m from the nearest
	# existing fire. The bowl and five pads occupy its surveyed north
	# apron, not the two passenger boarding lanes or the mountain walk.
	["WestSwitchbackHarborFire", Vector3(-188.0,84.0,-502.5), 3.2, "west_switchback_dock"],
	["HiddenShrineSpurFire", Vector3(96.521, 37.135, -55.379), 2.4, "medusa_shrine"],
	["IceCanyonApproachFire", Vector3(-4.2, 8.42, -73.0), 4.6, "ice_canyon", Vector3(-3.0, 8.42, -71.4)],          # (where the hollow narrows into the ice)
	["WindBellFortressFire", preload("res://scripts/world/wind_bell.gd").FIRE, 2.5, "wind_bell"],                                    # (in the yard, up on the crag)
	["SpiresCenterFire", Vector3(54.675, 105, -594.563), 2.8, "frost_spires"],
	["AlfsPlateauFarmFire", Vector3(197, 115.45, -633.5), 2.8, "alfs_plateau"],
	["JadeMineMouthFire", Vector3(-170.349, 159.864, -801.3704), 2.4, "jade_mine"],
	["MountGloomMineExitFire", Vector3(-221.42, 172, -903.4), 2.7, "mount_gloom"],
	["MountGloomWharfFire", Vector3(-168.5, 172.84, -908.6), 2.8, "gloom_wharf"],
	["BearWharfFire", Vector3(-47.475, 192.67, -945.237), 2.6, "bear_wharf"],
	["WatchTerraceFire", Vector3(-32.75, 193.25, -939.58), 1.8, "bear_watch_terrace"],
	["BearPeakTrailFire", Vector3(-0.325, 192, -924.437), 2.8, "bears_peak"],
	["TwoSpoonsApproachFire", Vector3(-160.478, -32, -37.129), 2.6, "two_spoons"],
	["BootsAndPantsHallFire", Vector3(106.0, 53.75, -383.4), 2.6, "boots_old_turnout"],                                  # (the yard beside where the club used to be, off Paper Street)
	["BootsAndPantsSpiresFire", Vector3(157.4,131.5,-566.8), 2.6, "boots_club", Vector3(157.4,131.5,-565.9)],
	["HauntedMansionFire",Vector3(-20.5,159.,-690.),3.6,"haunted_mansion",Vector3(-21.,159.,-695.)],
	["ThreeLanternCityFire", preload("res://scripts/world/city_town.gd").FIRE, 2.4, "three_lantern_city"],                # (on the square, by the fountain)
	["CheeksChickCampFire", preload("res://scripts/chick_camp_landform.gd").FIRE, 2.3, "chick_camp"],
	["SouthBankSurveyFire", Vector3(-7.6, 8.42, -104.4), 4.6, "chasm_settlements", Vector3(-5.6, 8.42, -104.4)],                                # (beside the way to the bridges, not in it,
	["NorthBankSurveyFire", Vector3(5.4, 8.42, -139.6), 4.6, "chasm_north_bank"],                                  # with a reach wide enough that going by lights them)
	["SnowyRidgeOutpostFire", Vector3(-142.236, 90.91792, -533.694), 2.4, "snowy_ridge_outpost", Vector3(-140.236, 91.36907, -531.694)],
	["CarlsQuietTerraceFire", Vector3(-101.6, 107.2, -497.0), 2.4, "carl_terrace"],
	["BrassworksYardFire", Vector3(-169.7177, 172.84, -891.8928), 2.65, "brassworks", Vector3(-167.7177, 172.84, -893.8928)],
	["CaseysTavernFootpathFire", Vector3(-7.332, 0, 7.967), 2.4, "casey_tavern"],
	["OldSurveyWalkFire", Vector3(261.615, -213.442, -191.964), 2.4, "old_survey_walk"],
	["GoldenChasmUpperFire", Vector3(296.625, -196.0345, -329.716), 1.8, "golden_chasm"],
	["JadeExchangeHallFire", Vector3(-40, -205, -116), 2.8, "jade_exchange"],
	["HoneyveinLowerWorksFire", Vector3(-102, -215, -123), 2.3, "honeyvein_lower"],
	["CliffworksDryDeckFire", Vector3(-194.8002, 193.8882, -780.7477), 3.7, "cliffworks", Vector3(-194.8002, 193.3027, -777.7477)],
	["AshAditFire", Vector3(-39.35, -195, -197), 2.5, "ash_adit"],
	["BeeCaveDryFloorFire", Vector3(-205.0, -57.98, -199.0), 2.2, "bee_cave_interior"],
	["PirateDocksQuayFire", Vector3(180.0, 43.70, -337.3), 1.85, "pirate_docks", Vector3(180, 43.70, -336)],
	["GrannyRamCharmLaneFire", Vector3(-3.46, 2.4, -34.64), 1.55, "granny_ram", Vector3(-3.13, 2.4, -34.64)],
	["GomezWarmingStopFire", Vector3(-69.9, 100.06, -568.1), 1.9, "gomez_stop"],      # (in front of his own roof, outside the East Gate)
	["ChasmBellTowerFire", Vector3(0.2, 8.45, -122.3), 4.8, "chasm_bell_tower"],
	["SpiresWestHoneyMarketFire", Vector3(-8.0, 104, -577.2), 2.05, "spires_west", Vector3(-8, 104, -576)],
	["SpiresEastCliffHomesFire", Vector3(118.0, 106, -613.2), 2.05, "spires_east", Vector3(118, 106, -612)],
	["GoatShrineSummitFire", Vector3(-135.554466,137.526115,-700.042286), 1.7, "goat_shrine", Vector3(-135.243175,137.489286,-701.284501)],
	["PitColiseumFire",preload("res://scripts/pit_coliseum_plan.gd").FIRE,2.5,"pit_coliseum"],
]
const LEGACY := [
	["lantern_town", Vector3(4, 0, 2), Vector3(4.65, 0, 2)],
	["plaza_steps", Vector3(6, 2.4, -36), Vector3(6, 2.4, -36)],
	["cliff_shelf", Vector3(8, 8.4, -60), Vector3(5.8, 8.4, -60)],
	["chasm_approach", Vector3(6, 8.4, -104), Vector3(6, 8.4, -104)],
	["chasm_exit", Vector3(-6, 8.4, -140), Vector3(-6, 8.4, -140)],
]
# Save files identify checkpoints by where they stood. These have moved since (some of them twice): [every place they've stood before]
const MOVED := {"ThreeLanternCityFire": Vector3(87, 49, -339), "WindBellFortressFire": Vector3(-72, 79, -486), "CarlsQuietTerraceFire": Vector3(-104, 71.8, -456), "GomezWarmingStopFire": Vector3(-85.64, 69.0, -408.26), "BootsAndPantsHallFire": Vector3(103.65, 54.65, -382), "BeeCaveDryFloorFire": Vector3(-181.352, -58.485, -197.51), "SouthBankSurveyFire": [Vector3(-6.676, 8.415, -110.849), Vector3(1.2, 8.415, -109.9)], "NorthBankSurveyFire": [Vector3(-6.6, 8.415, -128.35), Vector3(1.0, 8.415, -130.5)], "ChasmBellTowerFire": Vector3(-2.40, 12.615, -117.31), "IceCanyonApproachFire": Vector3(2.08, 8.415, -83.95), "HoneyBogDryJunctionFire": Vector3(-171, -30.535, -108),
	"BeeCaveMouthFire": Vector3(-180.35, -29.997, -134.8), "WestPassTurnoutFire": [Vector3(-76.054, -29.491, -40.066), Vector3(-50, -12, -33)]}      # (the second: Medusa's, while she lived up there)
const FIRST_ICE_CANYON_CENTER := Vector3(.325, 8.915, -86.437)        # (and that one was saved by the middle of its seats)
const SOLID := 1
const FIVE_FEET := [
	Vector2(1.5, 0.45), Vector2(-1.5, 0.45), Vector2(-1.5, 1.98),
	Vector2(0, 1.98), Vector2(1.5, 1.98),
]
# Tight turns keep the same visible fire and move only an obstructed seat.
const PAD_NUDGES := {
	"monk_forest": {1: Vector2(-0.098991, 0.098999)},
	"jade_mine": {1: Vector2(0.098999, 0.098999)},
	"bear_watch_terrace": {1: Vector2(0.279999, 0.000000), 2: Vector2(0.139999, 0.000000)},
	"old_survey_walk": {4: Vector2(-0.140015, 0.000000)},
	"golden_chasm": {2: Vector2(-0.098999, 0.098999), 3: Vector2(0.159058, 0.230438)},
}
# The signal room is narrow, so its two outer seats use the railed bridge
# instead of forcing the same five-across pattern onto the door.
const PAD_LAYOUTS := {
	"west_pass": [Vector2(1.25, -.06), Vector2(-.7, 1.1), Vector2(-.75, 2.4), Vector2(.58, 2.4), Vector2(1.22, 1.22)],
	"goat_shrine": [Vector2(-.215036,-1.551212),Vector2(1.033404,1.176680),Vector2(2.424629,.539975),Vector2(1.800409,-.823971),Vector2(1.176189,-2.187917)],
	"west_switchback_dock": [Vector2(1.5,-.6),Vector2(-1.5,-.6),Vector2(-1.5,-2.1),Vector2(0.,-2.1),Vector2(1.5,-2.1)],
	"cliffworks": [Vector2(.45,-1.5),Vector2(.45,1.5),Vector2(1.98,1.5),Vector2(1.98,0.),Vector2(1.98,-1.5)],
	"brassworks": [Vector2(-1.5,-.45),Vector2(1.5,-.45),Vector2(1.5,-1.98),Vector2(0.,-1.98),Vector2(-1.5,-1.98)],
	"great_wall_lakeshore": [Vector2(-.45,1.5),Vector2(-.45,-1.5),Vector2(-1.98,-1.5),Vector2(-1.98,0.),Vector2(-1.98,1.5)],
	"great_wall_play_shore": [Vector2(-.45,1.5),Vector2(-.45,-1.5),Vector2(-1.98,-1.5),Vector2(-1.98,0.),Vector2(-1.98,1.5)],
	"three_lantern_city": [Vector2(1.5,-.45),Vector2(-1.5,-.45),Vector2(-1.5,-1.98),Vector2(0.,-1.98),Vector2(1.5,-1.98)],
	"boots_old_turnout": [Vector2(1.5,-.45),Vector2(-1.5,-.45),Vector2(-1.5,-1.98),Vector2(0.,-1.98),Vector2(1.5,-1.98)],
	"chasm_bell_tower": [Vector2(-1.8, -3.0), Vector2(-2.7, -1.6), Vector2(-4.0, -1.8), Vector2(-1.2, -1.3), Vector2(-4.0, -.5)],      # (the needle's square, between the two bridges)
}
const EDGE_SAMPLES := [Vector2(.38, 0), Vector2(-.38, 0), Vector2(0, .38), Vector2(0, -.38)]


static func install(level: Node3D, only_sites:Array=[], excluded_sites:Array=[]) -> void:
	# Wait for the assembled floors, including deferred terrain spurs and decks.
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	var tree: SceneTree = level.get_tree()
	await tree.physics_frame
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	await tree.physics_frame
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	var space := level.get_world_3d().direct_space_state
	for row: Array in LEGACY:
		if (not only_sites.is_empty() and not row[0] in only_sites) or row[0] in excluded_sites:continue
		for fire in level.campfires:
			if fire.global_position.distance_to(row[1]) > .12:
				continue
			var pads := _seat_pads(space, row[2], {})
			if pads.size() != FIVE_FEET.size():
				push_warning("Existing checkpoint needs a pad survey: " + String(row[0]))
				break
			fire.seat_pads = pads
			fire.set_meta("checkpoint_site", row[0])
			break
	for row: Array in SITES:
		if (not only_sites.is_empty() and not row[3] in only_sites) or row[3] in excluded_sites:continue
		if level.has_node(row[0]):
			continue
		# Suppress a redundant visible brazier only after the nearby retained
		# one exists and its five physical return pads are registered.
		var shared: Array=Game.SHARED_CHECKPOINT_CENTERS.get(row[3],[])
		if not shared.is_empty():
			var registered:=false
			for retained in level.campfires:
				if String(retained.get_meta("checkpoint_site",""))==shared[1]:
					registered=Game.register_shared_checkpoint_alias(row[3],shared[1],retained.checkpoint_position())
					break
			if registered:
				continue
			push_warning("Preserving redundant fire because retained site was not verified: "+String(row[3]))
		var point := _floor_at(space, row[1], .78)
		var pad_center: Vector3 = row[4] if row.size() > 4 else row[1]
		var pads := _seat_pads(space, pad_center, PAD_NUDGES.get(row[3], {}), PAD_LAYOUTS.get(row[3], FIVE_FEET))
		if point.is_empty() or point.normal.y < .8 or not _standing_clear(space, point.position) or pads.size() != FIVE_FEET.size():
			push_warning("Checkpoint campfire skipped: unfit surveyed shoulder at " + String(row[0]))
			continue
		var fire := Campfire.new().build(point.position + Vector3.UP * .015, row[2])
		fire.name = row[0]
		fire.set_meta("checkpoint_site", row[3])
		fire.seat_pads = pads
		fire.use_summit_wisp = fire.name == &"SummitCampFire"
		level.add_child(fire)
		level.campfires.append(fire)
		if row[3] in ["monastery","brassworks","cliffworks","snowy_ridge_outpost"]:
			if not Game.register_restored_checkpoint_alias(row[3],fire.checkpoint_position()):
				push_warning("Restored checkpoint alias rejected: " + String(row[0]))
		if MOVED.has(row[0]):                                       # (a save made at the old spot comes back to the new one)
			for was: Vector3 in MOVED[row[0]] if MOVED[row[0]] is Array else [MOVED[row[0]]]: Game.register_moved_checkpoint(was + fire.checkpoint_position() - fire.global_position, fire.checkpoint_position())
		if fire.name == &"IceCanyonApproachFire":
			Game.register_checkpoint_pads(FIRST_ICE_CANYON_CENTER, pads)
		if fire.name == &"SummitCampFire":
			fire.add_child(preload("res://scripts/summit_flipper_warmers.gd").new())


static func _seat_pads(space: PhysicsDirectSpaceState3D, at: Vector3, nudges: Dictionary, layout: Array = FIVE_FEET) -> PackedVector3Array:
	var pads := PackedVector3Array()
	for i in layout.size():
		var pad: Vector2 = layout[i] + nudges.get(i, Vector2.ZERO)
		var position := at + Vector3(pad.x, 0, pad.y)
		var hit := _floor_at(space, position, 1.0)
		if hit.is_empty() or hit.normal.y < .81 or not _standing_clear(space, hit.position):
			return PackedVector3Array()
		for edge: Vector2 in EDGE_SAMPLES:
			var foot := _floor_at(space, hit.position + Vector3(edge.x, 0, edge.y), .25)
			if foot.is_empty() or foot.normal.y < .81 or absf(foot.position.y - hit.position.y) > .24:
				return PackedVector3Array()
		var root_point: Vector3 = hit.position + Vector3.UP
		if not _full_body_lands(space, root_point):
			return PackedVector3Array()
		pads.append(root_point)
	return pads


static func _floor_at(space: PhysicsDirectSpaceState3D, at: Vector3, depth: float) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .65, at - Vector3.UP * depth, SOLID)
	return space.intersect_ray(ray)


static func _standing_clear(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = .46
	capsule.height = 1.78
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = SOLID | 8
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.02)
	return space.intersect_shape(query, 1).is_empty()

## The avatar starts above the foot point; check the whole drop with the
## widest Pet body box and extra headroom, not just a ray or round capsule.
static func _full_body_lands(space: PhysicsDirectSpaceState3D, root_point: Vector3) -> bool:
	var body := BoxShape3D.new()
	body.size = Vector3(1.10, 1.70, 1.10)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = SOLID | 8
	query.transform = Transform3D(Basis.IDENTITY, root_point + Vector3.UP * body.size.y * .5)
	if not space.intersect_shape(query, 1).is_empty():
		return false
	query.motion = Vector3(0, -1.30, 0)
	var motion := space.cast_motion(query)
	return motion.size() == 2 and motion[0] > .52 and motion[0] < .86
