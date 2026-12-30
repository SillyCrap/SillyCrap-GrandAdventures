extends RefCounted
## Read-only owner workbook location register. This is PREPARATION, not an
## encounter authority or permission to teleport. Only existing TarotChain
## #1 is live; later keys and the five capture creatures stay unspawned.
const SOURCE := {
  "title": "GameSideQuests.xlsx",
  "source_commit": "af45545082d1e8598fc21add6aa90c6718cb6b8b"
}

const TAROT := [
  {
    "card": 1,
    "owner_character": "Panda",
    "owner_location": "Mansion",
    "site": "rider_waite",
    "asset_candidate": "tarot_01_spore_rot_moldfang",
    "native_model": "res://assets/characters/tarot/tarot_01_spore_rot_moldfang.gltf",
    "asset_state": "native_catalog",
    "status": "existing_live",
    "constraints": []
  },
  {
    "card": 2,
    "owner_character": "Medusa",
    "owner_location": "Medusa's Hut",
    "site": "medusas_hollow",
    "asset_candidate": "tarot_02_venom_coil_serpent_queen",
    "native_model": "res://assets/characters/tarot/tarot_02_venom_coil_serpent_queen.gltf",
    "asset_state": "native_catalog",
    "status": "owner_hold",
    "constraints": []
  },
  {
    "card": 3,
    "owner_character": "Queen Bee",
    "owner_location": "Cave",
    "site": "queen_cave",
    "asset_candidate": "tarot_03_swarm_blight_queen",
    "native_model": "res://assets/characters/tarot/tarot_03_swarm_blight_queen.gltf",
    "asset_state": "native_catalog",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 4,
    "owner_character": "Cheeks",
    "owner_location": "Boot Camp",
    "site": "chick_camp",
    "asset_candidate": "tarot_04_tyrant_sergeant_cheeks",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 5,
    "owner_character": "Larry",
    "owner_location": "Monk",
    "site": "monk_forest",
    "asset_candidate": "tarot_05_larry_the_llama",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 6,
    "owner_character": "Carl",
    "owner_location": "Windmill",
    "site": "wind_bell_mill",
    "asset_candidate": "tarot_06_corrupted_carl",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 7,
    "owner_character": "Casey",
    "owner_location": "Boots And Pants",
    "site": "boots_club",
    "asset_candidate": "tarot_07_cinder_draught_casey",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 8,
    "owner_character": "Bear",
    "owner_location": "Bear Summit",
    "site": "bears_peak",
    "asset_candidate": "tarot_08_blood_mad_boxer_bear",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": [
      "ordinary_bear_defeated_first"
    ]
  },
  {
    "card": 9,
    "owner_character": "Old Turtle",
    "owner_location": "Bee-Lantis",
    "site": "grand_bee_latis",
    "asset_candidate": "tarot_09_rot_carapace_turtle",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": [
      "existing_bee_latis_access_required"
    ]
  },
  {
    "card": 10,
    "owner_character": "The Cop's Mule",
    "owner_location": "Spawn Location by Latern Town",
    "site": "lantern_old_spawn",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 11,
    "owner_character": "Walter",
    "owner_location": "Penguin Flying Zone",
    "site": "penguin_flying_zone",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 12,
    "owner_character": "Alf",
    "owner_location": "Alf's Farm",
    "site": "alfs_plateau",
    "asset_candidate": "tarot_12_dread_chord_alpaca",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 13,
    "owner_character": "Belton",
    "owner_location": "BeltonsIron",
    "site": "brassworks",
    "asset_candidate": "tarot_13_tyrant_belton",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 14,
    "owner_character": "Old Ram",
    "owner_location": "The Old River",
    "site": "old_river",
    "asset_candidate": "tarot_14_iron_horn_crone",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 15,
    "owner_character": "Stinky Bees",
    "owner_location": "Mines",
    "site": "jade_mine",
    "asset_candidate": "tarot_15_stinky_mine_bees",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 16,
    "owner_character": "MISSING? / Mayor?",
    "owner_location": "Lantern Town",
    "site": "lantern_town",
    "asset_candidate": "tarot_16_mayor_chuanshan",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": [
      "owner_character_identity_ambiguous",
      "corrupted_mayor_candidate_not_neutral"
    ]
  },
  {
    "card": 17,
    "owner_character": "Hobo Wolf",
    "owner_location": "The Lake By The Bridge (Bridge)",
    "site": "high_lake_shore",
    "asset_candidate": "tarot_17_dark_gomez",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 18,
    "owner_character": "Thief Cat",
    "owner_location": "PirateDocks",
    "site": "pirate_docks",
    "asset_candidate": "tarot_18_feral_honey_thief",
    "native_model": "",
    "asset_state": "candidate_source_not_deployed",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 19,
    "owner_character": "Adult/Baby Rats",
    "owner_location": "LanternCity",
    "site": "three_lantern_city",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 20,
    "owner_character": "Ralph",
    "owner_location": "Bog",
    "site": "honey_bog",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 21,
    "owner_character": "Cop",
    "owner_location": "RefuelStation",
    "site": "two_spoons",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 22,
    "owner_character": "Ja-Wu",
    "owner_location": "Any Location Next To Bush",
    "site": "berry_bush",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 23,
    "owner_character": "Dolphin",
    "owner_location": "Bridge",
    "site": "bridge",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": 24,
    "owner_character": "Slug",
    "owner_location": "Coliseum",
    "site": "pit_coliseum",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": []
  },
  {
    "card": -1,
    "owner_character": "Feral Stiffles",
    "owner_location": "StifflesHome",
    "site": "stump_home",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "authentic_model_unverified",
    "status": "location_preparation_only",
    "constraints": [
      "after_card_24"
    ]
  },
  {
    "card": 0,
    "owner_character": "Stiffles",
    "owner_location": "End",
    "site": "end",
    "asset_candidate": "",
    "native_model": "",
    "asset_state": "none_nonboss",
    "status": "nonboss",
    "constraints": [
      "after_feral_stiffles",
      "never_boss"
    ]
  }
]

const CAPTURE := [
  {
    "owner_name": "Huli Jing",
    "owner_location": "Monk",
    "site": "monk_forest",
    "model_id": "phantom_blizzard_fox",
    "native_model": "res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/rig/phantom_blizzard_fox_rig.gltf",
    "alias_evidence": "species-based alias match; confirm exact model alias before enrollment",
    "status": "location_preparation_only",
    "capture_device": "jade_chrono_talisman"
  },
  {
    "owner_name": "Niu Hu",
    "owner_location": "Spawn Location by Latern Town",
    "site": "lantern_old_spawn",
    "model_id": "niu_hu_crushing_chasm",
    "native_model": "res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/locomotion/niu_hu_crushing_chasm_locomotion.gltf",
    "alias_evidence": "direct phonetic source name",
    "status": "location_preparation_only",
    "capture_device": "jade_chrono_talisman"
  },
  {
    "owner_name": "Yang Yanguai",
    "owner_location": "BeltonsIron",
    "site": "brassworks",
    "model_id": "thunderhorn_bellwraith",
    "native_model": "res://assets/models/dimension_capture/beasts/thunderhorn_bellwraith/rig/thunderhorn_bellwraith_motion.gltf",
    "alias_evidence": "species-based alias match; confirm exact model alias before enrollment",
    "status": "location_preparation_only",
    "capture_device": "jade_chrono_talisman"
  },
  {
    "owner_name": "Fengxi",
    "owner_location": "LanternCity",
    "site": "three_lantern_city",
    "model_id": "tusker_boar_demon_fengxi",
    "native_model": "res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/rig/tusker_boar_demon_fengxi_rig.gltf",
    "alias_evidence": "direct source name",
    "status": "location_preparation_only",
    "capture_device": "jade_chrono_talisman"
  },
  {
    "owner_name": "Xianhe",
    "owner_location": "Bridge",
    "site": "bridge",
    "model_id": "shadow_wing_crane_xianhe",
    "native_model": "res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/rig/shadow_wing_crane_xianhe_motion.gltf",
    "alias_evidence": "direct source name",
    "status": "location_preparation_only",
    "capture_device": "jade_chrono_talisman"
  }
]

const SITES := {
  "rider_waite": {
    "owner_node": "ScaryMansion",
    "owner_script": "res://scripts/scary_mansion.gd",
    "owner_name_source": "res://scripts/scary_mansion.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "HauntedMansionFire",
    "checkpoint_site": "haunted_mansion",
    "notes": "existing live #1 encounter; do not modify"
  },
  "medusas_hollow": {
    "owner_node": "MedusaHollow",
    "owner_script": "res://scripts/medusa_hollow.gd",
    "owner_name_source": "res://scripts/medusa_hollow.gd",
    "subowner_node": "MedusaHut",
    "subowner_name_source": "res://scripts/medusa_hollow.gd",
    "return_fire": "MedusaHollowFire",
    "checkpoint_site": "medusa_hollow",
    "notes": "ordinary real Medusa remains separate; #2 encounter explicitly held"
  },
  "queen_cave": {
    "owner_node": "BeeCavern",
    "owner_script": "res://scripts/world/queen_cave.gd",
    "owner_name_source": "res://scripts/world/queen_cave.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "BeeCaveMouthFire",
    "checkpoint_site": "bee_cave",
    "notes": "dry floor/way down; deep hall native stream owner required, no arena yet"
  },
  "chick_camp": {
    "owner_node": "CheeksChickCamp",
    "owner_script": "res://scripts/chick_camp.gd",
    "owner_name_source": "res://scripts/chick_camp.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "CheeksChickCampFire",
    "checkpoint_site": "chick_camp",
    "notes": "existing entrance/camp yards; not training lanes"
  },
  "monk_forest": {
    "owner_node": "Three Lantern City",
    "owner_script": "res://scripts/world/city_place.gd",
    "owner_name_source": "res://scripts/world/city_place.gd",
    "subowner_node": "StifflesMonkForest",
    "subowner_name_source": "res://scripts/snow_city.gd",
    "return_fire": "",
    "checkpoint_site": "",
    "notes": "existing forest loop and Cedar Rest; nearby LanternPassFire/ThreeLanternCityFire are approach only; no local return certified for portal"
  },
  "wind_bell_mill": {
    "owner_node": "WindBellFortress",
    "owner_script": "res://scripts/wind_bell_fortress.gd",
    "owner_name_source": "res://scripts/wind_bell_fortress.gd",
    "subowner_node": "WindWheel",
    "subowner_name_source": "res://scripts/wind_bell_fortress.gd",
    "return_fire": "WindBellFortressFire",
    "checkpoint_site": "wind_bell",
    "notes": "existing animated windmill and native fortress route; verify owner picture match"
  },
  "boots_club": {
    "owner_node": "BootsAndPantsClub",
    "owner_script": "res://scripts/boots_pants_club.gd",
    "owner_name_source": "res://scripts/boots_pants_club.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "BootsAndPantsSpiresFire",
    "checkpoint_site": "boots_club",
    "notes": "real relocated Spires club, not obsolete old hall turnout"
  },
  "bears_peak": {
    "owner_node": "BearCrag",
    "owner_script": "res://scripts/bear_crag.gd",
    "owner_name_source": "res://scripts/bear_crag.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "BearPeakTrailFire",
    "checkpoint_site": "bears_peak",
    "notes": "native Bear approach; ordinary Bear must be defeated first"
  },
  "grand_bee_latis": {
    "owner_node": "GrandBeeLatis",
    "owner_script": "res://scripts/bee_latis_arrival.gd",
    "owner_name_source": "res://scripts/bee_latis_road.gd",
    "subowner_node": "BeeCity",
    "subowner_name_source": "res://scripts/world/bee_city.gd",
    "return_fire": "",
    "checkpoint_site": "",
    "notes": "private story-gated city; no bypass or substitute public return; owner access and arrival required"
  },
  "lantern_old_spawn": {
    "owner_node": "LanternTown",
    "owner_script": "res://scripts/world/lantern_place.gd",
    "owner_name_source": "res://scripts/world/lantern_place.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "",
    "checkpoint_site": "lantern_town",
    "notes": "owner specifies old spawn by Lantern Town, not new StumpHome; patrol route and old legacy checkpoint are references, exact area needs survey"
  },
  "penguin_flying_zone": {
    "owner_node": "WaltersPenguinTown",
    "owner_script": "res://scripts/penguin_town_first_pass.gd",
    "owner_name_source": "res://scripts/penguin_town_first_pass.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "SpiresCenterFire",
    "checkpoint_site": "frost_spires",
    "notes": "existing launch/landing zone; select safe non-flight-deck portal separate from routes"
  },
  "alfs_plateau": {
    "owner_node": "AlfsPlateauFarm",
    "owner_script": "res://scripts/alf_farm.gd",
    "owner_name_source": "res://scripts/alf_farm.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "AlfsPlateauFarmFire",
    "checkpoint_site": "alfs_plateau",
    "notes": "existing authored farm; Tarot must stay upside-down floating"
  },
  "brassworks": {
    "owner_node": "MountGloomWharf",
    "owner_script": "res://scripts/mount_gloom_wharf.gd",
    "owner_name_source": "res://scripts/mount_gloom_wharf.gd",
    "subowner_node": "BeltonsBrassworks",
    "subowner_name_source": "res://scripts/brassworks.gd",
    "return_fire": "BrassworksYardFire",
    "checkpoint_site": "brassworks",
    "notes": "physical freight-side workshop; keep ore and passenger lanes open"
  },
  "old_river": {
    "owner_node": "River",
    "owner_script": "res://scripts/river.gd",
    "owner_name_source": "res://scripts/river.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "",
    "checkpoint_site": "",
    "notes": "owner label exact, current river spans multiple locations; exact reach/return not identified"
  },
  "jade_mine": {
    "owner_node": "JadeMine",
    "owner_script": "res://scripts/jade_mine.gd",
    "owner_name_source": "res://scripts/jade_mine.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "JadeMineMouthFire",
    "checkpoint_site": "jade_mine",
    "notes": "actual public mine mouth; exact mine chamber still survey, clear cart lanes"
  },
  "lantern_town": {
    "owner_node": "LanternTown",
    "owner_script": "res://scripts/world/lantern_place.gd",
    "owner_name_source": "res://scripts/world/lantern_place.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "",
    "checkpoint_site": "lantern_town",
    "notes": "actual lower Lantern Town; not Three Lantern City or Jade Valley; legacy return is not a boss spawn"
  },
  "high_lake_shore": {
    "owner_node": "HighLakeAdventure",
    "owner_script": "res://scripts/high_lake_adventure.gd",
    "owner_name_source": "res://scripts/high_lake_adventure.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "GreatWallLakeshoreFire",
    "checkpoint_site": "great_wall_lakeshore",
    "notes": "lake side adjacent to bridge; verify specific shore and route, not Gomez warming stop"
  },
  "pirate_docks": {
    "owner_node": "PirateCatDocks",
    "owner_script": "res://scripts/pirate_cat_docks.gd",
    "owner_name_source": "res://scripts/pirate_cat_docks.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "PirateDocksQuayFire",
    "checkpoint_site": "pirate_docks",
    "notes": "real public freight quay; no Part II unlock/boarding"
  },
  "three_lantern_city": {
    "owner_node": "Three Lantern City",
    "owner_script": "res://scripts/world/city_place.gd",
    "owner_name_source": "res://scripts/world/city_place.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "ThreeLanternCityFire",
    "checkpoint_site": "three_lantern_city",
    "notes": "physical city may be deferred; choose one market-side encounter outside crowds"
  },
  "honey_bog": {
    "owner_node": "HoneyBog",
    "owner_script": "res://scripts/honey_bog.gd",
    "owner_name_source": "res://scripts/honey_bog.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "HoneyBogDryJunctionFire",
    "checkpoint_site": "honey_bog",
    "notes": "dry way; not golden pagoda planned dungeon entrance"
  },
  "two_spoons": {
    "owner_node": "TwoSpoonsIceCream",
    "owner_script": "res://scripts/two_spoons_station.gd",
    "owner_name_source": "res://scripts/two_spoons_station.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "TwoSpoonsApproachFire",
    "checkpoint_site": "two_spoons",
    "notes": "actual refuel station near Bog; confirm owner concept vs snowy outpost, avoid patrol/parking"
  },
  "berry_bush": {
    "owner_node": "",
    "owner_script": "",
    "owner_name_source": "",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "",
    "checkpoint_site": "",
    "notes": "owner explicitly allows any next-to-bush location; real Jui Jui bush and safe eligible area not selected"
  },
  "bridge": {
    "owner_node": "HighLakeAdventure",
    "owner_script": "res://scripts/high_lake_adventure.gd",
    "owner_name_source": "res://scripts/high_lake_adventure.gd",
    "subowner_node": "LakeInletBridge",
    "subowner_name_source": "res://scripts/props/high_lake_stone_crossing.gd",
    "return_fire": "",
    "checkpoint_site": "",
    "notes": "candidate High Lake Great Bridge stone crossing, owner says Bridge; distinguish other bridges, confirm target side/landing; no bridge deck spawn"
  },
  "pit_coliseum": {
    "owner_node": "PitColiseum",
    "owner_script": "res://scripts/pit_coliseum.gd",
    "owner_name_source": "res://scripts/pit_coliseum.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "PitColiseumFire",
    "checkpoint_site": "pit_coliseum",
    "notes": "real accessible arena; reserve independent dimensional version, not ordinary sparrer"
  },
  "stump_home": {
    "owner_node": "StumpHome",
    "owner_script": "res://scripts/world/stump_home.gd",
    "owner_name_source": "res://scripts/world/stump_home.gd",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "StumpHomeFire",
    "checkpoint_site": "stump_home",
    "notes": "final gated Feral Stiffles after #24; preserve hidden home/ordinary spawn"
  },
  "end": {
    "owner_node": "",
    "owner_script": "",
    "owner_name_source": "",
    "subowner_node": "",
    "subowner_name_source": "",
    "return_fire": "",
    "checkpoint_site": "",
    "notes": "The Fool reward/non-boss; never instantiate"
  }
}

const DEVICE := {
  "id": "jade_chrono_talisman",
  "path": "res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_equipped.gltf",
  "role": "capture_device",
  "location_assignment": "not in workbook; no placement or award"
}


static func tarot_for(card:int)->Dictionary:
 for row in TAROT:
  if int(row.card)==card:return row.duplicate(true)
 return {}

static func capture_for(id:String)->Dictionary:
 for row in CAPTURE:
  if row.model_id==id:return row.duplicate(true)
 return {}

static func site_for(id:String)->Dictionary:
 return SITES.get(id,{}).duplicate(true)

## Resolve an existing real source owner by stable node AND script identity.
## Deferred shells and ambiguous regions are not automatically built.
static func resolve_owner(level:Node,site_id:String)->Node3D:
 if not is_instance_valid(level) or not level.is_inside_tree() or level.get_script()==null or level.get_script().resource_path!="res://scripts/level.gd":return null
 var row:=site_for(site_id)
 if row.is_empty() or String(row.owner_node).is_empty() or String(row.owner_script).is_empty():return null
 var found:Array[Node]=[]
 for n in level.find_children(String(row.owner_node),"Node3D",true,false):
  if n.name==row.owner_node and n.get_script()!=null and n.get_script().resource_path==row.owner_script and not n.is_queued_for_deletion():found.append(n)
 if found.size()!=1:return null
 var owner:Node3D=found[0]
 if String(row.subowner_node).is_empty():return owner
 var sub:Array[Node]=[]
 for n in owner.find_children(String(row.subowner_node),"Node3D",true,false):
  if n.name==row.subowner_node and not n.is_queued_for_deletion():sub.append(n)
 return sub[0] as Node3D if sub.size()==1 else null

## Inspect a pre-existing public return checkpoint only. It is NOT a new
## dimensional portal coordinate, does not request streaming or change state,
## and cannot approve any encounter. Uses the real live read-only native
## standing-floor check on an admitted host, not an atlas/height guess.
static func inspect_existing_return(level:Node,site_id:String,slot:int,body:CharacterBody3D,host:Node)->Dictionary:
 var row:=site_for(site_id)
 var owner:=resolve_owner(level,site_id)
 if row.is_empty() or not is_instance_valid(owner):return {"return_ready":false,"portal_ready":false,"reason":"actual_owner_absent_or_ambiguous"}
 if String(row.return_fire).is_empty():return {"return_ready":false,"portal_ready":false,"reason":"no_local_return_selected"}
 if slot<1 or slot>5 or not is_instance_valid(body) or not body.is_inside_tree():return {"return_ready":false,"portal_ready":false,"reason":"invalid_actor"}
 if not is_instance_valid(host) or host.get_script()==null or host.get_script().resource_path!="res://scripts/world/world_stream_host_candidate.gd" or not host.admitted:return {"return_ready":false,"portal_ready":false,"reason":"no_admitted_native_host"}
 var main:Node=host.get_parent()
 if not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd" or main.level!=level or main.world_stream_host!=host or main.guest:return {"return_ready":false,"portal_ready":false,"reason":"not_actual_host_level"}
 var seat=main.player(slot)
 if not is_instance_valid(seat) or seat.pet!=body or load("res://scripts/world/lan_stream_seats.gd").actor(main,seat)!=body:return {"return_ready":false,"portal_ready":false,"reason":"not_registered_actor"}
 var fires:Array=[]
 for fire in level.campfires:
  if is_instance_valid(fire) and fire.is_inside_tree() and fire.name==row.return_fire and fire.seat_pads.size()==5 and not fire.is_queued_for_deletion():fires.append(fire)
 if fires.size()!=1:return {"return_ready":false,"portal_ready":false,"reason":"actual_return_cold_or_missing"}
 var fire=fires[0]
 var center:Vector3=fire.checkpoint_position()
 var registry=level.get_tree().root.get_node_or_null("Game")
 if not is_instance_valid(registry):return {"return_ready":false,"portal_ready":false,"reason":"no_actual_registry"}
 var key:=Vector3i((center*10.).round())
 var pads:Dictionary=registry.get("_checkpoint_site_pads")
 if not pads.has(key) or pads[key]!=fire.seat_pads:return {"return_ready":false,"portal_ready":false,"reason":"return_not_exact_registered_pad"}
 var at:Vector3=fire.seat_pads[slot-1]
 var native:bool=at.is_finite() and host._registered_floor_ready(body,at)
 return {"return_ready":native,"reason":"existing_public_return_only" if native else "native_floor_not_ready","site":site_id,"fire":String(fire.name),"return_at":at,"portal_ready":false}
