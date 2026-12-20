extends RefCounted
## Original project concepts. Images are offline; no downloader or network at reveal.
## Titles and descriptions never enter the UI until the matching place is charted.
const DIR := "res://assets/concept_atlas/"
const PLATES := {
	"lantern_town": ["THE FOOTHILLS", "The mountain’s first lights gather around a steep little market town."],
	"jade_valley": ["THE WESTERN VALLEY", "Homes and market lanes follow the cuts in the mountainside, all the way down to the water."],
	"honey_bog": ["THE AMBER LOWLAND", "Boardwalks and lanterns pick their way through the pools below the hive."],
	"bee_cave": ["THE QUEEN’S DOMAIN", "Past the honey-lit stone is a court built around an unexpectedly patient turtle."],
	"cloud_dock": ["THE EASTERN RIDGE", "The cliffside cranes belong to a harbor that trades with the sky."],
	"medusa_hollow": ["THE WEST PASS", "A quiet, tucked-away house marks Medusa’s retreat away from the main road."],
	"medusa_shrine": ["THE HIDDEN SHRINE", "Beyond the docks, the trail gives way to a stone stair and a shrine carved into the cliff."],
	"wind_bell": ["THE WINDWARD RIDGE", "The cow-folk’s homes spill down the hillside beneath a bell that carries across the valley."],
	"jade_mine": ["THE JADEITE WORKS", "Ore carts and timber platforms disappear into seams of green stone."],
	"bears_peak": ["ABOVE THE CLOUDS", "The bear’s face is carved by the mountain itself, with the summit tucked into the rocks above it."],
	"grand_bee_latis": ["THE QUEENS’ CITY", "Bridges and honeyfalls hang between the districts of an entire city above the clouds."],
	"pirate_docks": ["THE HIDDEN HARBOR", "The pirate cats’ timber decks cling to a cliff above the cloud bank."],
	"carl_terrace": ["THE SHELTERED BENCH", "A quiet stream winds through gardens and low bridges beneath Wind-Bell."],
	"casey_tavern": ["THE RIVER LANDING", "A weathered tavern under an overhang is built around the water that turns its wheel."],
	"brassworks": ["THE ORE ROAD", "Rock, timber and hot metal share the freight side of the mountain."],
	"chasm_settlements": ["THE PUBLIC CROSSING", "Homes and bridges hang from both sides of the gorge."],
}
const RUMOR_FROM := {
	"bee_cave": "honey_bog",
	"medusa_hollow": "west_pass",
	"medusa_shrine": "cloud_dock",
	"wind_bell": "summit_camp",
	"alfs_plateau": "frost_spires",
}
# Chart-space reserves only. No world position, save state, pin, rumor or route
# exists until that location's live builder registers a verified walking anchor.
# The city is always secret until physical discovery, even after its gate unlocks.
const RESERVED := {
	"old_survey_walk": {"title":"Old Survey Walk","kind":"trail","uv":Vector2(0.336, 0.587),"parent":"jade_mine","r":4.4,"h":3.0,"secret":true},
	"golden_chasm": {"title":"Golden Honey Chasm","kind":"cave","uv":Vector2(0.272, 0.639),"parent":"old_survey_walk","r":5.2,"h":3.4,"secret":true},
	"pirate_docks": {"title":"Cat Burglar Pirate Docks","kind":"dock","uv":Vector2(0.943, 0.473),"parent":"cloud_dock","r":5.5,"h":3.4,"secret":true},
	"carl_terrace": {"title":"Carl’s Quiet Terrace","kind":"trail","uv":Vector2(0.748, 0.378),"parent":"wind_bell","r":4.2,"h":2.5},
	"casey_tavern": {"title":"Casey’s Tumbledown Tavern","kind":"town","uv":Vector2(0.327, 0.893),"parent":"lantern_town","r":5.3,"h":3.2},
	"brassworks": {"title":"Belton’s Brassworks","kind":"town","uv":Vector2(0.238, 0.367),"parent":"gloom_wharf","r":5.4,"h":3.6},
	"chasm_settlements": {"title":"Chasm Settlements","kind":"town","uv":Vector2(0.391, 0.517),"parent":"summit_camp","r":6.0,"h":3.5},
	"grand_bee_latis": {"title":"Grand Bee-latis","kind":"town","uv":Vector2(0.075, 0.617),"parent":"bee_cave","r":5.6,"h":3.1,"secret":true},
}


static func plate(id: String) -> Dictionary:
	if not PLATES.has(id):
		return {}
	var file := DIR + id + ".jpg"
	if not ResourceLoader.exists(file, "Texture2D"):
		return {}
	return {"image": file, "region": PLATES[id][0], "note": PLATES[id][1]}
