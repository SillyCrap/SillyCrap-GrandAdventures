extends RefCounted
## Original project concepts. Images are offline; no downloader or network at reveal.
## Titles and descriptions never enter the UI until the matching place is charted.
const DIR := "res://assets/concept_atlas/"
const PLATES := {
	"monk_forest": ["THE QUIET FOREST", "Deep old trees shelter carved stone halls and a quiet path."],
	"high_lake_bridge": ["THE THREE ARCHES", "A stone crossing spans High Lake, with market roofs and falls around the water."],
	"three_lantern_city": ["THREE LANTERN CITY", "Warm lanterns frame the terraces of the riverside city."],
	"haunted_mansion": ["RIDER–WAITE", "A mansion caught in the restless light of another dimension."],
	"boots_club": ["BOOTS & PANTS", "Music and laughter spill from a timber dance hall perched over the gorge."],
	"pit_coliseum": ["THE PIT COLISEUM", "A honey-lit fighting ring beneath the rock."],
	"lantern_town": ["THE FOOTHILLS", "The mountain’s first lights gather around a steep little market town."],
	"jade_valley": ["THE WESTERN VALLEY", "Homes and market lanes follow the cuts in the mountainside, all the way down to the water."],
	"honey_bog": ["THE AMBER LOWLAND", "Boardwalks and lanterns pick their way through the pools below the hive."],
	"bee_cave": ["THE QUEEN’S DOMAIN", "Past the honey-lit stone is a court built around an unexpectedly patient turtle."],
	"cloud_dock": ["THE EASTERN RIDGE", "The cliffside cranes belong to a harbor that trades with the sky."],
	"medusa_hollow": ["BEHIND THE WATER", "Where the old river used to go through the rock, a quiet house keeps its lanterns lit and its visitors standing."],
	"medusa_shrine": ["THE HIDDEN SHRINE", "Beyond the docks, the trail gives way to a stone stair and a shrine carved into the cliff."],
	"wind_bell": ["THE WINDWARD RIDGE", "The cow-folk’s homes spill down the hillside beneath a bell that carries across the valley."],
	"jade_mine": ["THE JADEITE WORKS", "Ore carts and timber platforms disappear into seams of green stone."],
	"bears_peak": ["ABOVE THE CLOUDS", "The bear’s face is carved by the mountain itself, with the summit tucked into the rocks above it."],
	"grand_bee_latis": ["THE QUEENS’ CITY", "Bridges and honeyfalls hang between the districts of an entire city above the clouds."],
	"pirate_docks": ["THE HIDDEN HARBOR", "The pirate cats’ timber decks cling to a cliff above the cloud bank."],
	"carl_terrace": ["THE SHELTERED BENCH", "Garden plots and a low timber crossing shelter beneath Wind-Bell."],
	"casey_tavern": ["THE TOWN TAPROOM", "A covered porch leads off the market into Casey’s timber taproom."],
	"brassworks": ["THE ORE ROAD", "Rock, timber and hot metal share the freight side of the mountain."],
	"chasm_settlements": ["THE PUBLIC CROSSING", "Homes and bridges hang from both sides of the gorge."],
}
const RUMOR_FROM := {
	"bee_cave": "honey_bog",
	"medusa_hollow": "summit_camp",
	"medusa_shrine": "cloud_dock",
	"wind_bell": "lantern_pass",
	"alfs_plateau": "frost_spires",
}
# Chart-space reserves only. No world position, save state, pin, rumor or route
# exists until that location's live builder registers a verified walking anchor.
# The city is always secret until physical discovery, even after its gate unlocks.
const RESERVED := {
	# The new world atlas ignores old hand-drawn UVs. These four keys only
	# register after their real public standing surfaces exist.
	"monk_forest": {"title":"Monk Forest","kind":"town","uv":Vector2.ZERO,"parent":"","r":13.0,"h":4.0},
	"high_lake_bridge": {"title":"High Lake Stone Bridge","kind":"trail","uv":Vector2.ZERO,"parent":"","r":10.0,"h":2.0},
	"great_wall_lakeshore": {"title":"Great Wall Lakeshore","kind":"lake","uv":Vector2.ZERO,"parent":"","r":12.0,"h":4.0},
	"great_wall_play_shore": {"title":"Great Wall Play Shore","kind":"lake","uv":Vector2.ZERO,"parent":"","r":12.0,"h":4.0},
	"pit_coliseum": {"title":"Pit Coliseum","kind":"town","uv":Vector2(.264,.291),"parent":"snowy_ridge_outpost","r":11.0,"h":5.0},
	"three_lantern_city": {"title":"Three Lantern City","kind":"town","uv":Vector2(.57,.57),"parent":"summit_camp","r":11.,"h":6.0},
	"two_spoons": {"title":"2 Spoons Ice Cream","kind":"town","uv":Vector2(.402,.802),"parent":"jade_valley","r":4.3,"h":3.0},
	"granny_ram": {"title":"Granny Ram’s Chime Lane","kind":"town","uv":Vector2(.475,.719),"parent":"lantern_town","r":3.6,"h":2.1},
	"gomez_stop": {"title":"Gomez’s Warming Stop","kind":"camp","uv":Vector2(.408,.520),"parent":"lantern_pass","r":3.6,"h":2.1},
	"goat_shrine": {"title":"Goat Shrine","kind":"shrine","uv":Vector2(.269,.249),"parent":"jade_mine","r":5.6,"h":2.0,"secret":true},
	"chick_camp": {"title":"Cheeks’s Chick Camp","kind":"camp","uv":Vector2(.620,.435),"parent":"lantern_pass","r":8.0,"h":2.8},
	"haunted_mansion": {"title":"Rider–Waite","kind":"town","uv":Vector2(.458,.258),"parent":"frost_spires","r":8.0,"h":4.0},
	"boots_club": {"title":"Boots and Pants Club","kind":"town","uv":Vector2(.514,.312),"parent":"frost_spires","r":12.0,"h":6.0},
	"snowy_ridge_outpost": {"title":"Snowy Ridge Outpost","kind":"trail","uv":Vector2(.334,.353),"parent":"lantern_pass","r":5.1,"h":2.8},
	"cliffworks": {"title":"Cliffworks","kind":"trail","uv":Vector2(.234,.547),"parent":"jade_mine","r":6.0,"h":3.0},
	"honeyvein_lower": {"title":"Honeyvein Lower Works","kind":"cave","uv":Vector2(.155,.494),"parent":"jade_mine","r":7.5,"h":3.2},
	"ash_adit": {"title":"Ash Adit","kind":"cave","uv":Vector2(.297,.311),"parent":"jade_mine","r":6.5,"h":3.2},
	"old_survey_walk": {"title":"Old Survey Walk","kind":"trail","uv":Vector2(0.336, 0.587),"parent":"cliffworks","r":4.4,"h":3.0,"secret":true},
	"golden_chasm": {"title":"Golden Honey Chasm","kind":"cave","uv":Vector2(0.272, 0.639),"parent":"old_survey_walk","r":5.2,"h":3.4,"secret":true},
	"pirate_docks": {"title":"Cat Burglar Pirate Docks","kind":"dock","uv":Vector2(0.692, 0.699),"parent":"summit_camp","r":6.6,"h":3.4,"secret":true},
	"carl_terrace": {"title":"Carl’s Quiet Terrace","kind":"trail","uv":Vector2(0.748, 0.378),"parent":"wind_bell","r":4.2,"h":2.5},
	"casey_tavern": {"title":"Casey’s Tumbledown Tavern","kind":"town","uv":Vector2(0.380, 0.913),"parent":"lantern_town","r":3.25,"h":3.2},
	"brassworks": {"title":"Belton’s Brassworks","kind":"town","uv":Vector2(0.238, 0.367),"parent":"gloom_wharf","r":5.4,"h":3.6},
	"chasm_settlements": {"title":"Chasm Settlements","kind":"town","uv":Vector2(0.592, 0.531),"parent":"ice_canyon","r":22.0,"h":9.0},
	"grand_bee_latis": {"title":"Grand Bee-lantis","kind":"town","uv":Vector2(0.075, 0.617),"parent":"bee_cave","r":5.6,"h":3.1,"secret":true},
}


static func plate(id: String) -> Dictionary:
	if not PLATES.has(id):
		return {}
	var file := DIR + id + ".jpg"
	if not ResourceLoader.exists(file, "Texture2D"):
		return {}
	return {"image": file, "region": PLATES[id][0], "note": PLATES[id][1]}
