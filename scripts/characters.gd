extends RefCounted
class_name Characters
## Who the players can be. Player 1 starts as Stiffles, player 2 as Larry, the rest as the next free one;
## anyone can change who they are from the pause menu ("Play as").
## All characters have a second jump. Walter flaps. The kit preserves pace,
## step pitch and bounce height. Pet and roster_moves select actions by model.
## The townsfolk play in their own bodies (assets/models/folk, made 1 m tall: [height] sizes them).
## Chef Whiskers uses the dock chef rig. Other cats, rats, Bear, Medusa and the Queen Bee remain NPCs.

const STARTERS := [
	{"name": "Stiffles", "model": "stiffles", "kit": "goat", "tint": Color(1, 1, 1), "jump": 11.2, "follow_jump": 9.4, "color": Color(0.95, 0.75, 0.3)},
	{"name": "Larry", "model": "larry", "kit": "llama", "tint": Color(1, 1, 1), "jump": 8.8, "follow_jump": 10.6, "color": Color(0.85, 0.25, 0.25)},
	{"name": "Carl", "model": "carl", "folk": true, "height": 1.35, "voice": "carl", "pitch": 1.05, "kit": "llama", "jump": 7.3, "follow_jump": 11.8, "color": Color(0.35, 0.55, 0.95)},
	{"name": "Belton", "model": "belton", "folk": true, "height": 1.55, "voice": "bull", "pitch": 0.9, "kit": "goat", "jump": 6.4, "follow_jump": 12.5, "color": Color(0.55, 0.3, 0.2)},
	{"name": "Alf", "model": "alf", "folk": true, "height": 1.45, "voice": "alpaca", "pitch": 1.15, "kit": "llama", "jump": 9.0, "follow_jump": 10.8, "color": Color(0.7, 0.4, 0.95)},
	{"name": "Casey", "model": "casey", "folk": true, "height": 1.75, "voice": "casey", "pitch": 0.95, "kit": "llama", "jump": 8.1, "follow_jump": 11.3, "color": Color(0.85, 0.6, 0.3)},
	{"name": "Cheeks", "model": "cheeks", "folk": true, "height": 1.05, "voice": "chick", "pitch": 0.62, "kit": "goat", "jump": 6.15, "follow_jump": 13.4, "color": Color(1.0, 0.85, 0.2)},
	{"name": "Walter", "model": "walter", "folk": true, "height": 0.85, "voice": "walter", "pitch": 1.0, "kit": "llama", "jump": 4.7, "follow_jump": 0.0, "color": Color(0.3, 0.75, 0.85)},
	{"name": "Granny Ram", "model": "ram", "folk": true, "height": 1.15, "voice": "ram", "pitch": 0.85, "kit": "goat", "jump": 9.4, "follow_jump": 10.4, "color": Color(0.85, 0.85, 0.8)},
	{"name": "Ralph", "model": "ralph", "folk": true, "height": 0.9, "voice": "ralph", "pitch": 1.0, "kit": "goat", "jump": 11.6, "follow_jump": 8.9, "color": Color(0.45, 0.8, 0.3)},
	{"name": "Gomez", "model": "gomez", "folk": true, "height": 1.25, "voice": "gomez", "pitch": 1.0, "kit": "llama", "jump": 8.4, "follow_jump": 11.1, "color": Color(0.6, 0.5, 0.4)},
	{"name": "Chef Whiskers", "model": "cat_frantic", "folk": true, "height": 0.95, "voice": "cat", "pitch": 1.25, "kit": "goat", "jump": 10.5, "follow_jump": 9.8, "color": Color(0.91, 0.62, 0.30)},
]
const MAX_PLAYERS := 5
const SLUG := {"name":"Super Slug","model":"super_slug","folk":true,"height":1.,"kit":"slug",
	"jump":8.4,"follow_jump":8.6,"color":Color("ffd465")}
static var ALL := STARTERS.duplicate()


## Ordinary species take precedence over old region-specific placeholder voices.
## Do not replace a missing animal recording with an unrelated animal sound.
## The species voice bank selects genuine clips for the player heroes, while
## supernatural guide voices are intentionally not remapped here.
static func species_voice(model: String, authored: String) -> String:
	match model:
		"cat", "cat_frantic", "cat_honey", "pirate_cat", "thief_cat":
			return "cat"
		"goat":
			return "goat"
		"carl":
			return "carl"
		"belton":
			return "bull"
		"badger":
			return "badger"
		"alf":
			return "alpaca"
		"llama":
			return "llama"
		"yak":
			return "" # genuine yak recording still unavailable
	return authored


static func set_slug(earned: bool) -> void:
	ALL = STARTERS.duplicate()
	if earned:
		ALL.append(SLUG)


## Who a player starts as: Stiffles, Larry, then Carl, Belton, Alf.
static func of(slot: int) -> Dictionary:
	return ALL[clampi(slot - 1, 0, ALL.size() - 1)]


static func named(n: String) -> Dictionary:
	for d in ALL:
		if d.name == n:
			return d
	return {}


## The next character after [from] that nobody in [taken] is playing (wrapping round).
static func next_free(from: String, taken: Array, step := 1) -> Dictionary:
	var i := 0
	for k in ALL.size():
		if ALL[k].name == from:
			i = k
	for k in range(1, ALL.size() + 1):
		var d: Dictionary = ALL[posmod(i + k * step, ALL.size())]
		if not d.name in taken:
			return d
	return {}
