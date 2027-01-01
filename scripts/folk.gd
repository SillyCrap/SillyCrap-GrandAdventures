extends Node3D
class_name Folk
## Everybody else on the mountain: who they are, where they live and what they say, plus the things that
## happen between them (Alf's guitar stopping everyone nearby, Cheeks' squad, Belton coming to help).

const WALKING_ROUTES := preload("res://scripts/walking_routes.gd")
const FOLK_HECKLE := preload("res://scripts/folk_heckle.gd")
var _heckles=FOLK_HECKLE.new()
const CHICK_CAMP_PLAN := preload("res://scripts/chick_camp_landform.gd")

const GUITAR_REACH := 14.0
var main
var all: Array = []                 # every Npc
var by_name := {}
var guitar_player: Npc = null
var bear_gate: StaticBody3D
var _bear_gate_requested := false
var _bear_gate_map_complete := false
var _bear_gate_local_game := true
var _bear_gate_open := false
var _bear_gate_slide: Tween
var _bear_gate_claim: SceneTreeTimer
var pecks := 0
var tagged := 0
## Loops round town that groups walk together.
const LANTERN_YARD := preload("res://scripts/world/lantern_yard.gd")
const PATHS := {
	"terrace": [Vector3(-10, 2.4, -29), Vector3(-2, 2.4, -28.5), Vector3(5, 2.4, -30), Vector3(5, 2.4, -37), Vector3(-2, 2.4, -38), Vector3(-10, 2.4, -37.5)],
	"sweep_plaza": [Vector3(0, 0, 10.8), Vector3(-4.2, 0, 8), Vector3(-7.2, 0, 3.0), Vector3(-9.0, 0, -4.4), Vector3(-3.4, 0, -7.6), Vector3(3.0, 0, -7.2), Vector3(7.6, 0, -2.8), Vector3(7.4, 0, 0.6), Vector3(5.2, 0, -1.6), Vector3(0.4, 0, 0.4)],
	"sweep_street": [Vector3(3.9, 0, 26.4), Vector3(4.4, 0, 31), Vector3(4.7, 0, 36), Vector3(5.0, 0, 41), Vector3(4.8, 0, 47), Vector3(4.5, 0, 53), Vector3(4.0, 0, 58)],
}
var heard_guitar := 0

## [name, role, model, height, where, extras]
const CAST := [
	{"name": "Carl", "role": "carl", "model": "carl", "height": 1.35, "at": Vector3(-8.4, 0.1, 0.8), "voice": "carl", "pitch": 1.05, "speed": 1.6, "roam": 2.0},
	{"name": "Belton", "role": "belton", "model": "belton", "height": 1.55, "at": Vector3(-2.4, 0.1, -8.4), "voice": "belton", "pitch": 0.9, "speed": 1.5, "roam": 2.5},
	{"name": "Alf", "role": "alf", "model": "alf", "height": 1.45, "at": Vector3(-8.0, 2.4, -36.0), "voice": "alf", "pitch": 1.15, "speed": 1.1, "roam": 2.5},
	{"name": "Casey", "role": "casey", "model": "casey", "height": 1.75, "at": Vector3(21.4, 3.7, -7.4), "voice": "casey", "pitch": 0.95, "gait": "stagger", "roam": 2.2},
	{"name": "Cheeks", "role": "cheeks", "model": "cheeks", "height": 0.8, "at": CHICK_CAMP_PLAN.START, "voice": "chick", "pitch": 0.62, "gait": "waddle", "roam": 3.5, "speed": 1.3},
	{"name": "Gomez", "role": "gomez", "model": "gomez", "height": 1.25, "at": Vector3(9.6, 0.1, 1.4), "voice": "gomez", "pitch": 1.0},
	{"name": "Walter", "role": "walter", "model": "walter", "height": 0.85, "at": Vector3(-6.0, 2.4, -29.0), "voice": "walter", "pitch": 1.0, "gait": "waddle", "roam": 4.0, "speed": 0.9},
	{"name": "Granny Ram", "role": "ram", "model": "ram", "height": 1.15, "at": Vector3(-0.6, 2.46, -36.4), "voice": "ram", "pitch": 0.85, "roam": 4.0, "speed": 0.7},
	{"name": "Rusty", "role": "rat", "model": "rat", "height": 0.95, "at": Vector3(10.4, 0.1, 5.0), "voice": "rat", "pitch": 0.95, "speed": 1.3},
	{"name": "Pip", "role": "ratkid", "model": "ratkid", "height": 0.55, "at": Vector3(4.0, 0.1, 7.4), "voice": "rat", "pitch": 1.4, "gait": "hop"},
	{"name": "Squeak", "role": "ratkid", "model": "ratkid", "height": 0.52, "at": Vector3(2.4, 0.1, 7.4), "voice": "rat", "pitch": 1.5},
	{"name": "Nib", "role": "ratkid", "model": "ratkid", "height": 0.5, "at": Vector3(5.6, 0.1, 7.4), "voice": "rat", "pitch": 1.45},
	{"name": "Ralph", "role": "ralph", "model": "ralph", "height": 0.9, "at": Vector3(5.4, 0.1, -6.8), "voice": "ralph", "pitch": 1.0, "gait": "hop", "roam": 8.0, "speed": 1.5},
	{"name": "Medusa", "role": "medusa", "model": "medusa", "height": 1.6, "at": Vector3(10.6, 2.4, -32), "voice": "medusa", "pitch": 1.0, "roam": 0.8, "speed": 0.5, "turn": 0.0},
	{"name": "Officer Brock", "role": "cop", "model": "badger", "height": 1.2, "at": Vector3(0.2, 0.1, 24.0), "voice": "gomez", "pitch": 0.8, "roam": 9.0, "speed": 0.9},
	{"name": "Moo Shu", "role": "yak", "model": "yak", "height": 1.9, "at": Vector3(-1.4, 0.1, 28.7), "voice": "ram", "pitch": 0.45, "roam": 0.0, "speed": 1.7},
	{"name": "The Bear", "role": "bear", "model": "bear", "height": 3.0, "at": Vector3(4.5, 192.0, -931.0), "voice": "bear", "pitch": 0.8, "state": "sleep", "turn": 0.0},
	{"name": "Queen Bee", "role": "queenbee", "model": "queenbee", "height": 0.38, "at": Vector3(-2.0, 13.0, -176.0), "voice": "queenbee", "pitch": 1.4, "gait": "hover", "roam": 1.5, "speed": 0.8},
]

const LINES := {
	"carl": ["*flips hair*", "Is it hot up here or is it just me?", "I moisturise. Daily."],
	"belton": ["Anybody bothering you, you tell Belton.", "Hrmph.", "I punch things. For good."],
	"alf": ["*whistles*", "Duuude. The snow is, like, breathing.", "Found some good... herbs. On the farm.", "Everything's connected, man."],
	"casey": ["Anybody got a drink? *hic*", "I'm not drunk, the mountain's wobbly.", "Booooze. Where's the booze.", "Whose hooves are these?"],
	"cheeks": ["This is MY boot camp!", "Nobody walks here without paying the Cheeks tax.", "Chicks! Formation!"],
	"chick": ["Peep!", "PEEP PEEP!", "Yes boss!"],
	"camp_chick": ["Left, left, PEEP!", "Yes, sergeant!", "Ten-hut!"],
	"gomez": ["Spare a nugget, pal?", "This barrel's got the best fire in town.", "I used to be a sled dog. Don't ask.", "*warms paws*"],
	"walter": ["I can fly, you know. I just don't want to.", "*waddle waddle*", "Penguins are birds. Look it up."],
	"ram": ["Listen... the chimes.", "When I was a lamb, the snow was deeper.", "Slow down, dearie. The mountain isn't going anywhere."],
	"rat": ["Crates don't carry themselves.", "Break's in five. Five hours.", "*grunts*", "Union says I get a cheese break."],
	"ratkid": ["Cinderella, dressed in yella!", "You stepped on it!", "My turn, my turn!", "One... two... three... FOUR!", "Ha, you're out!"],
	"ralph": ["Heh. Heh heh.", "*chuckles to himself*", "Oh, I'm hilarious.", "What? I didn't do nothin'."],
	"penguin": ["*waddle waddle*", "Are we there yet, Walter?", "Follow the leader!", "My feet are cold."],
	"keeper": ["Step right up!", "Best prices on the mountain!", "No cats! NO CATS."],
	"local": ["Long way down, isn't it?", "The stairs keep you young, they say.", "Water's coming down fast today.",
		"Medusa? She's moved. Somewhere damp, somewhere loud. Bring gold.", "You're not from round here.", "Mind the icicles, dear."],
	"frog": ["Rrrribbit.", "Honey's warm today. Get in.", "Don't mind the sticky. You get used to it.", "*slurps a fly out of the honey*",
		"Ralph? Never heard of him. ...He owes me money.", "The Queen's just up the cliff. Bring her something nice.", "Croak."],
	"pass": ["Lanterns! Get your lanterns!", "Long way up still. Have a bun first.", "The monks? Up past the blizzard. Bring a scarf.",
		"Every lantern's a wish. Mine's for a bigger house.", "*puffs on a honey pipe*", "Warm Mug's got soup. And honey. Mostly honey."],
	"monk": ["Om... om... is that a goat?", "The bell is not a toy. ...Ring it again.", "Stillness. STILLNESS.", "I have meditated for forty winters. I am still cold.",
		"Spin the wheels as you pass, friend.", "The bear above sleeps. Let us keep it so.", "I vowed to give up honey. Then I vowed to give up making vows."],
	"goat": ["Ommm... Stiffles...", "Baaa.", "She sees all. She eats all.", "Have you brought an offering? Honey. She likes honey.",
		"*chews a hat*", "Blessed be the hoof.", "Baaaa-men.", "I came for the view. I stayed for the goat."],
	"walker": ["...so I says to him, I says...", "Lovely day for it.", "Did you hear about Ralph?", "Cheese prices, I tell ya."],
	"camper": ["Pull up a log. Mind the pot.", "Been walking this pass forty years. Still lost.", "Beans again. Always beans.", "Jade Valley's that way. Probably."],
	"referee": ["Ding ding! ...nobody? Fine.", "Clean fight, gentlemen. CLEAN.", "In this corner... a very large bear.", "No biting. No honey below the belt."],
	"cop": ["*licks ice cream*", "Move along. Or don't. I'm not your mum.", "Honey Patrol. Serving and... serving.", "Mmm. Rocky road.", "Nice day for it."],
	"yak": ["Mmmrrrooo.", "*bells jingle*", "*chews something, slowly*"],
	"herder": ["My jui jui. MINE.", "*puff puff*", "Don't touch the bushes.", "Bad jui jui, bad...", "Hrrrm. Wind's picking up."],
	"medusa": ["Three gold and I'll change the sky, darling.", "Don't look me in the eyes, sweetie. Kidding. Mostly.", "Weather's my business. Business is gold.", "*hisssss*"],
	"bear": ["Zzzz...", "*snoooore*", "Mmmf... honey..."],
	"queenbee": ["My honey... my poor honey.", "That bear took everything!", "Will someone PLEASE help?", "*sniff*"],
}
const CARL_FLIRT := ["Hey {who}, nice horns. I mean hooves. I mean... hi.", "{who}! Fancy seeing you here. Again. *wink*",
	"Did it get warmer, or did {who} just walk in?", "Oh {who}, you've got snow on your... no, leave it, it's cute.",
	"*sighs dreamily at {who}*", "{who}, wanna split a honey pot? Two straws?"]
const CARL_SHUN := ["Not now. I'm busy being fabulous.", "Talk to the tail.", "Ew. Shoo.", "*turns away*", "Did someone say something? No."]
const BELTON_PUNCH := ["Back off, nugget!", "Leave 'em ALONE.", "Belton SMASH. Politely.", "Pick on someone your size."]
## Everyone's day: a loop of places round the plaza, the lower street and the lookout, and what they do
## there: [spot, what, seconds, facing (optional)]. "what": graze, view, chat, shop, drink, train, busk,
## drill, sit, work. They stroll from one to the next; the town's spread out and busy, not crowded round you.
const ROUTINES := {
	"Carl": [[Vector3(7.85, 0, 33.43), "sell", 45.0, 4.677, "milk"], [Vector3(6.2, 0, 29.2), "graze", 14.0],
		[Vector3(-2.6, 0, 59.4), "view", 12.0, 0.0], [Vector3(-7.9, 0, 5.5), "shop", 8.0, -PI * 0.5]],
	"Belton": [[Vector3(-6.65, 0, 30.97), "sell", 40.0, 1.536, "gloves"], [Vector3(-4.6, 0, 26.4), "train", 16.0, -PI * 0.5],
		[Vector3(-9.6, 0, 9.0), "drink", 12.0, -PI * 0.5], [Vector3(1.3, 1.3, 18.2), "view", 8.0, PI * 0.5]],
	"Alf": [[Vector3(7.95, 0, 42.93), "sell", 30.0, 4.782, "song"], [Vector3(1.0, 0, 41), "busk", 26.0, -PI * 0.5],
		[Vector3(1.4, 0, 56.6), "busk", 22.0, PI], [Vector3(5.0, 0, 56.4), "smoke", 14.0, PI]],
	"Cheeks": CHICK_CAMP_PLAN.STOPS,
	"Ralph": [[Vector3(9.65, 0, 9.78), "sell", 40.0, 4.049, "insult"], [Vector3(-1.3, 1.3, 18.2), "view", 10.0, -PI * 0.5],
		[Vector3(-4.6, 0, 41.4), "chat", 10.0], [Vector3(0.4, 0, 59.6), "view", 10.0, 0.0]],
}
## Things said while doing them.
const DOING := {
	"view": ["What a view.", "You can see the whole valley from here.", "Pretty, isn't it?", "Lanterns are up again."],
	"shop": ["How much for the big jar?", "Just looking.", "Smells good."],
	"drink": ["Another, please.", "Just the one.", "*slurp*"],
	"chat": ["Lovely day for it.", "Did you hear about the dolphins?", "Brr.", "Busy today."],
}
## What the stalls sell, for gold: buy with X (action) at the counter.
const SHOP := {
	"honey": {"power": "honey", "price": 2, "item": "Honey", "pitch": "Honey! Two gold. Makes you quick!"},
	"noodles": {"power": "giant", "price": 3, "item": "BIG Noodles", "pitch": "BIG noodles, three gold. You'll grow into them."},
	"gloves": {"power": "gloves", "price": 3, "item": "Boxing gloves", "pitch": "Gloves! Three gold. Punch above your weight."},
	"milk": {"treat": "happy", "price": 1, "item": "Warm milk", "pitch": "Warm milk? One gold, friend. Fresh from... never mind."},
	"song": {"treat": "song", "price": 1, "item": "A song", "pitch": "One gold and I'll play you something, man."},
	"eggs": {"treat": "happy", "price": 1, "item": "Eggs", "pitch": "EGGS. One gold. Do NOT ask where they came from."},
	"insult": {"treat": "flip", "price": 1, "item": "A personal insult", "pitch": "One gold and you get the VIP treatment. Heh."},
	"chestnuts": {"treat": "warm", "price": 1, "item": "Roast chestnuts", "pitch": "Hot chestnuts, pal. One gold."},
	"charms": {"treat": "lucky", "price": 2, "item": "A lucky charm", "pitch": "A charm for luck, dearie? Two gold."},
	"flying": {"treat": "flight", "price": 2, "item": "A flying lesson", "pitch": "Flying lessons! Two gold. Watch and learn."},
	"market_chestnut": {"treat":"warm","price":1,"item":"Candied chestnuts","pitch":"Candied chestnuts. Crunch like a snowshoe. One gold!"},
	"market_slush": {"treat":"happy","price":1,"item":"Pine ice","pitch":"Pine ice! Green snow, not yellow. One gold."},
	"market_tea": {"treat":"warm","price":1,"item":"Honey hot cocoa","pitch":"Hot cocoa with a drizzle of honey. Thaws your whiskers for one gold!"},
	"market_pickle": {"treat":"happy","price":2,"item":"Pickled mountain roots","pitch":"Two gold for pickled roots. They'll wake up your face."},
	"market_fern": {"treat":"happy","price":1,"item":"Pocket fern","pitch":"One gold for a fern with more layers than my winter coat."},
	"market_bells": {"treat":"market_chime","price":2,"item":"Trail bell","pitch":"Two gold. Give it a ring; the whole cliff will hear you."},
	"market_wrap": {"treat":"warm","price":2,"item":"Wool trail wrap","pitch":"Two gold for a wrap. Can be worn as a scarf or a very confident belt."},
	"market_lantern": {"treat":"market_glow","price":2,"item":"Pocket lantern","pitch":"Two gold. A little light for the road."},
	"market_cider": {"treat":"warm","price":1,"item":"Hot ginger cider","pitch":"One gold for a cider. It'll warm up parts you didn't know were cold."},
	"market_rice_cake": {"treat":"happy","price":2,"item":"Honey rice cake","pitch":"Hot honey rice cakes. The sticky bit is the point. Two gold."},
	"market_map": {"treat":"map_fragment","price":2,"item":"Pocket trail map","pitch":"Two gold for a pocket trail map. Use the fragment from your inventory to guide an active quest."},
	"market_ceramic": {"treat":"warm","price":3,"item":"Warm glazed mug","pitch":"A warm glazed mug straight from the kiln. Three gold."},
}
## Who sells what (and the sign over their shop).
const SIGNS := {"milk": ["MILK BAR", Color(0.95, 0.95, 1.0)], "gloves": ["GLOVES", Color(0.25, 0.35, 0.85)],
	"song": ["MUSIC", Color(0.6, 0.3, 0.85)], "eggs": ["EGGS", Color(1.0, 0.85, 0.3)], "insult": ["INSULTS", Color(0.3, 0.65, 0.25)]}
const SHOP_STOCK := preload("res://scripts/shop_stock.gd")
const WARDROBE:=preload("res://scripts/cosmetic_wardrobe.gd")
const RETAIL_SITES:=preload("res://scripts/shop_site_registry.gd")
const BOG_RETAIL:=preload("res://scripts/bog_retail_sites.gd")
const COSMETIC_SIGNS:=preload("res://scripts/cosmetic_shop_signs.gd")
var cosmetic_signs:Node3D
var shop_stock = SHOP_STOCK.new()
var sales := 0                       # things bought (tests)
var stolen := 0                      # honey the cats have nicked (tests)
var recovered := 0                   # honey knocked back out of them
var mischiefs := 0                   # naughty spells handed out (tests)
var mischief_t := 25.0

const ALF_PLAY := ["Hang on... I feel a song.", "This one's called 'Snow'.", "*flips the guitar upside down*", "Lemme play you something, man."]
const ALF_AFTER := ["...thank you. Thank you.", "Whoa. Where am I?", "I've been playing it backwards this whole time?"]
const CHEEKS_ORDER := ["CHICKS! Get {who}!", "Peck 'em, babies!", "Look who's on MY turf. {who}! Get 'em!", "Formation! TARGET: {who}!"]
const CHEEKS_RECALL := ["Alright, fall back!", "Good work, chicks.", "That'll teach 'em."]
const CHICK_FLUNG := ["PEEEEP!", "Wheeee-ow!", "Boss, help!"]
## Officer Brock, seeing something go on (he'll say so; he won't stop it).
const COP_SEES := {
	"fight": ["Ooh, a scrap! ...not my jurisdiction.", "I'm on my break.", "*licks ice cream* Carry on, lads.", "Somebody should really do something about that.", "Fight! Fight! ...I mean, break it up. Eventually."],
	"fall": ["Ooh. That's gotta hurt.", "Gravity: still undefeated.", "I'll file that under 'not my problem'."],
	"smash": ["Property damage. Eh, I didn't see nothin'.", "That's a fine. Probably. I'll look it up later."],
	"glide": ["Is that... legal? Probably legal.", "Flying by fart. Seen it all now."],
	"weird": ["Well, that's something.", "Hm. Kids these days.", "Not in the handbook, that."],
}
const COP_BERRY := ["Evidence. *nom*", "Confiscated.", "I'll be taking that, thank you.", "Jui jui? On MY beat? *eats it*"]
const RAM_CHIME := ["Oh, listen to that.", "Ting... ting...", "The wind's singing today."]
const RALPH_FLIP := ["*flips you off* Heh heh heh.", "Hey {who}. *flip* HAH!", "*flip* Gotcha. Heh.", "This one's for you, {who}. *flip*", "*double bird* Hehehehe."]
const RALPH_FLIPPED := ["Did that frog just...?", "Real mature, Ralph.", "RALPH!", "...wow.", "Same to you, pal!"]
const OUCH_SMALL := ["Oof!", "Hey!", "Ow!", "Watch it!", "Ack!", "Excuse YOU."]
const OUCH_BIG := ["WAAAGH!", "OOOF!", "Not again!", "Whoa-oa-oa!", "MY SPLEEN!", "Aaaaah!"]
const PECKED := ["Ow! Quit it!", "Get off me, you little nuggets!", "OW. My ankles!", "Belton! BELTON!", "Not the face!"]


static var _voices := {}

## A real recording for [name] (assets/sfx/voices/<name>_N.ogg): a random one of its takes.
static func voice(name_: String) -> AudioStream:
	if not _voices.has(name_):
		var takes: Array = []
		for i in range(1, 6):
			var path := "res://assets/sfx/voices/%s_%d.wav" % [name_, i]
			if ResourceLoader.exists(path):
				takes.append(load(path))
		_voices[name_] = takes
	var t: Array = _voices[name_]
	return t[randi() % t.size()] if not t.is_empty() else null


static func pick(arr: Array) -> String:
	return arr[randi() % arr.size()]


static func line(role: String) -> String:
	var arr: Array = LINES.get(role, ["..."])
	return pick(arr)


func _configure_shop_stock() -> void:
	var rows := {}
	var plan = load("res://scripts/high_lake_market_plan.gd")
	for vendor in plan.VENDORS:
		var seller: String = vendor[0]
		var what: String = vendor[3]
		var item: Dictionary = SHOP[what]
		var key: String = SHOP_STOCK.item_key(seller,what)
		rows[key] = {"shop":seller,"item":what,"price":item.price,"capacity":6 if item.price==1 else 4,"restock":180.0,"stealable":what!="market_map"}
	# All original city product keys remain logical even while cold.
	# Older builds tracked only maps; admit existing goods using same prices.
	for row in load("res://scripts/snow_city_locals.gd").vendor_rows():
		var seller:String=row[0];var what:String=row[1];var info:Dictionary=SHOP[what]
		rows[SHOP_STOCK.item_key(seller,what)]={"shop":seller,"item":what,"price":info.price,"capacity":6 if info.price==1 else 4,"restock":180.0,"stealable":what!="market_map"}
	# Original ordinary merchandise now lives on the same authoritative
	# shelf; song/insult/flight are individual character services.
	for row in [["Carl","milk"],["Belton","gloves"],["Gomez","chestnuts"],["Granny Ram","charms"],["Cheeks","eggs"],["Copper Nose","market_bells"],["Cloud Cream Mei","milk"]]:
		var info:Dictionary=SHOP[row[1]]
		rows[SHOP_STOCK.item_key(row[0],row[1])]={"shop":row[0],"item":row[1],"price":info.price,"capacity":6 if info.price==1 else 4,"restock":180.0,"stealable":true}
	# Early Lantern stalls are limited merchandise, but initially protected
	# from theft so ordinary early combat resources aren't unavailable by chance.
	for row in [["Honey Fern","honey"],["Noodles","noodles"]]:
		var what: String = row[1]
		rows[SHOP_STOCK.item_key(row[0],what)] = {"shop":row[0],"item":what,"price":SHOP[what].price,"capacity":6,"restock":180.0,"stealable":false}
	rows.merge(WARDROBE.stock_rows())
	rows.merge(BOG_RETAIL.ordinary_rows(SHOP))
	shop_stock.configure(rows,randi_range(1,2147483647))


func shop_stock_to_save() -> Dictionary:
	return shop_stock.to_save()


func restore_shop_stock(value: Variant) -> void:
	if not value is Dictionary or value.is_empty(): return
	if shop_stock.restore(value): return
	# Migrate older catalogs by adding ONLY newly tracked SKU keys.
	# Do not reset otherwise valid stock timers just because of this addition.
	var old = value.get("state")
	if old is Dictionary:
		var migrated: Dictionary = value.duplicate(true)
		for id in shop_stock._catalog:
			if not old.has(id):migrated.state[id]={"quantity":shop_stock._catalog[id].capacity,"until":0.0,"cause":""}
		if shop_stock.restore(migrated): return
	_configure_shop_stock()


func setup(main_) -> Folk:
	main = main_
	name = "Folk"
	_configure_shop_stock()
	cosmetic_signs=COSMETIC_SIGNS.new().setup(main_,self)
	add_child(cosmetic_signs)
	return self


var farm_alf: Npc
var farm_cats: Array[Npc] = []


func _ready() -> void:
	for def in CAST:
		_add(def)
	# Cheeks' squad: ten chicks huddled round him till he gives the word
	for k in 10:
		var c := _add({"name": "Chick %d" % (k + 1), "role": "chick", "model": "chick", "height": 0.42,
			"at": by_name["Cheeks"].home + Vector3(cos(k * TAU / 10.0), 0, sin(k * TAU / 10.0)) * 1.0, "voice": "chick", "pitch": randf_range(1.0, 1.2),
			"gait": "waddle", "speed": 1.6})
		c.leader = by_name["Cheeks"]
		# The surrounding chicks must not pin their own leader at a turn.
		c.add_collision_exception_with(c.leader)
		c.leader.add_collision_exception_with(c)
		# Formation lanes are visual ranks, not ten mutually blocking
		# rigid obstacles. Preserve every chick's player/world contacts,
		# but let squadmates pass one another while reforming.
		for m in range(k):
			var mate:Npc=by_name["Chick %d"%(m+1)]
			c.add_collision_exception_with(mate)
			mate.add_collision_exception_with(c)
		c.extra["drill_slot"] = k
		c.extra["slot"] = k * TAU / 10.0 + (k % 2) * 0.3
		c.extra["row"] = 0.35 * (k % 2)
	# Rusty's round: crates from the woodpile to the cart
	var rusty: Npc = by_name["Rusty"]
	rusty.extra["spots"] = [Vector3(10.2, 0, 4.4), Vector3(6.2, 0, 47.4)]          # (crates down to the street's store)
	rusty.extra["loading_stack"] = _crates(Vector3(11.0, 0, 4.2))
	_crates(Vector3(7.0, 0, 47.6))
	# a second rat, working the other side of the plaza
	var mo := _add({"name": "Mo", "role": "rat", "model": "rat", "height": 0.9, "at": Vector3(-10.0, 0.1, -4.6), "voice": "rat", "pitch": 1.0})
	mo.extra["spots"] = [Vector3(-9.9, 0, -5.4), Vector3(-5.6, 0, 37.6)]
	_crates(Vector3(-10.7, 0, -5.8))
	_crates(Vector3(-6.4, 0, 37.9))
	# the rat kids: two turning the rope, one jumping
	var rope := JumpRope.new().build(by_name["Squeak"].home + Vector3(0, 0.32, 0), by_name["Nib"].home + Vector3(0, 0.32, 0))
	add_child(rope)
	rope.held_by(by_name["Squeak"], by_name["Nib"])                      # (the ends go where the turners' hands go)
	by_name["Pip"].extra["job"] = "jump"; by_name["Pip"].extra["rope"] = rope
	add_child(preload("res://scripts/visual/keepie_uppie.gd").new().configure(main))
	by_name["Squeak"].extra["job"] = "turn"; by_name["Squeak"].extra["face"] = PI * 0.5
	by_name["Nib"].extra["job"] = "turn"; by_name["Nib"].extra["face"] = -PI * 0.5
	# the Honey Patrol: Officer Brock, Moo Shu the yak, and the police ice-cream wagon
	if by_name.has("Officer Brock") and by_name.has("Moo Shu"):
		patrol = HoneyPatrol.new()
		add_child(patrol)
		patrol.build(main, by_name["Officer Brock"], by_name["Moo Shu"])
		by_name["Officer Brock"].ice_cream(true)
		WALKING_ROUTES.assign(by_name["Officer Brock"], WALKING_ROUTES.BROCK, main.level.terrain)
	# Cheeks' crate (his soapbox, now its own prop) where he drills his chicks
	var box := Kit.place(self, "cheeks_crate", CHICK_CAMP_PLAN.ORIGIN+Vector3(-3.3,.75,-13.8), 0.3, 0.55, "box")
	if box:
		box.name = "CheeksCrate"
	# Walter leads a line of penguins round the plaza (the rest of his lot fly in the flock overhead)
	var walter: Npc = by_name["Walter"]
	walter.path = PATHS["terrace"]
	var last := walter
	for k in 3:
		var pg := _add({"name": "Penguin %d" % (k + 1), "role": "penguin", "model": "walter", "height": 0.7 - k * 0.06,
			"at": walter.home - Vector3(0, 0, 0.9 * (k + 1)), "voice": "walter", "pitch": 1.15 + k * 0.1, "gait": "waddle", "speed": 1.0})
		pg.ahead = last
		last = pg
	# Gus tends the plaza; Fern keeps the outer edge of the lower market
	# lane clear.
	var market_sweep: Array = PATHS["sweep_street"].duplicate()
	var out_count := market_sweep.size()
	for i in range(out_count-2,0,-1):
		market_sweep.append(market_sweep[i])
	for k in 2:
		var route: Array = PATHS["sweep_plaza"] if k == 0 else market_sweep
		var index := 0 if k == 0 else floori(float(route.size())*0.5)
		var w := _add({"name": ["Gus", "Fern"][k], "role": "sweeper", "model": "rat", "height": [0.92, 0.86][k],
			"at": route[index], "voice": "rat", "pitch": [0.9, 1.05][k], "speed": 0.9})
		w.path = route; w.path_i = (index+1)%route.size()
	# Who keeps the market's stalls (scripts/world/lantern_yard.gd built them).
	var honey_at: Array = LANTERN_YARD.seller("honey"); var noodles_at: Array = LANTERN_YARD.seller("noodles")
	_add({"name": "Honey Fern", "role": "keeper", "model": "rat", "height": 0.86, "at": honey_at[0], "voice": "rat",
		"pitch": 1.15, "roam": 0.12, "face": honey_at[1], "calls": "honey"})
	by_name["Honey Fern"].set_meta("retail_scenic",true)
	_add({"name": "Noodles", "role": "keeper", "model": "rat", "height": 0.9, "at": noodles_at[0], "voice": "rat",
		"pitch": 0.95, "roam": 0.12, "face": noodles_at[1], "calls": "noodles"})
	# The original three kids follow their existing snowman to its nearby
	# walkable verge, so none starts inside the soup stall or its back rail.
	var snowman_centre:Vector3=main.level.town.snowman.global_position
	for k in 3:
		var angle:float=k*TAU/3.0
		var foot:=snowman_centre+Vector3(cos(angle),0,sin(angle))
		foot.y=main.level.terrain.ground_y(foot.x,foot.z)+.035
		var kid := _add({"name": ["Tiny", "Bean", "Dot"][k], "role": "ratkid", "model": "ratkid", "height": 0.48 + k * 0.03,
			"at": foot, "voice": "rat", "pitch": 1.35 + k * 0.08, "roam": 4.0, "speed": 1.6})
		kid.extra["job"] = "snowman"                                    # (and tag, when they're feeling naughty)
		kid.extra["slot"] = k * TAU / 3.0
	# everyone's daily round
	for nm in ROUTINES:
		if by_name.has(nm):
			by_name[nm].routine = ROUTINES[nm].duplicate(true)
			if RETAIL_SITES.active_seller(nm)!=nm:
				for stop in by_name[nm].routine:
					if stop[1]=="sell":stop[1]="view"
	main.level.add_child(preload("res://scripts/chick_camp.gd").new().build(main.level.high,by_name["Cheeks"]))
	# Separate trainers and visiting cadets, not extra copies of the
	# original ten commanded chicks. Their patrol never blocks a course.
	for def:Array in CHICK_CAMP_PLAN.TRAINING.TRAINERS:
		var stops:Array=def[2]
		_dockhand(def[0],"chick",def[1],"chick",1.08,stops)
	# Two additional independent full squads, not duplicates of the
	# ten-command squad. Each follows one real named instructor.
	var camp_groups:Array=[]
	for group_i in CHICK_CAMP_PLAN.TRAINING.SQUADS.size():
		var plan:Dictionary=CHICK_CAMP_PLAN.TRAINING.SQUADS[group_i]
		var instructor:Npc=by_name[plan["leader"]]
		var members:Array=[]
		for i in plan["members"].size():
			var pos:Vector3=CHICK_CAMP_PLAN.TRAINING.mark(group_i,0,i)
			var chick:=_add({"name":plan["members"][i],"role":"camp_chick","model":"chick",
				"height":.43+float((i*3+group_i)%5)*.026,"at":pos,"voice":"chick",
				"pitch":1.04+float(i%4)*.055,"gait":"waddle","speed":1.78})
			chick.leader=instructor
			chick.collision_layer=0
			chick.extra["drill_slot"]=i
			chick.extra["slot"]=i*TAU/10.
			chick.extra["row"]=float(i%2)*.22
			members.append(chick)
		camp_groups.append({"leader":instructor,"members":members})
	add_child(preload("res://scripts/chick_camp_recruits.gd").new().setup(main,camp_groups))
	var alf: Npc = by_name["Alf"]                                      # (Alf busks down on the street now)
	alf.home = ROUTINES["Alf"][0][0]
	alf.position = alf.home
	# the glove stall on the lower street, and Belton's punching post
	# everyone's own shop, round the town: they work it, and run errands in between
	for nm in ROUTINES:
		for stop in ROUTINES[nm]:
			if stop[1] == "sell" and not LANTERN_YARD.LAND.covers(stop[0].x, stop[0].z):      # (Lantern Town's stalls are its own)
				var face: float = stop[3]
				var counter: Vector3 = stop[0] + Vector3(sin(face), 0, cos(face)) * 0.8
				_stall(counter, face, SIGNS[stop[4]][0], SIGNS[stop[4]][1])
	_sign(by_name["Gomez"].home + Vector3(0.9, 2.2, 0.5), "CHESTNUT ROASTER", Color(1.0, 0.6, 0.25))
	_sign(by_name["Granny Ram"].home + Vector3(0, 2.4, 0), "LUCKY CHARMS  2g", Color(0.85, 0.75, 1.0))
	_sign(by_name["Walter"].home + Vector3(0, 2.2, 0), "FLYING LESSONS  2g", Color(0.6, 0.9, 1.0))
	by_name["Gomez"].extra["sells"] = "chestnuts"
	by_name["Granny Ram"].extra["sells"] = "charms"
	by_name["Walter"].extra["sells"] = "flying"
	_post(Vector3(-5.8, 0, 26.4))
	# the honey-thief cats: two chefs who'd rather not pay for their honey
	for k in 2:
		var cat := _add({"name": ["Chef Whiskers", "Chef Purrcy"][k], "role": "cat", "model": "cat_frantic", "height": 0.95,
			"at": [Vector3(-5.6, 0.1, 55.6), Vector3(4.6, 0.1, -8.8)][k], "voice": "rat", "pitch": [1.25, 1.4][k], "speed": 2.4, "roam": 3.0})
		cat.extra["den"] = cat.home
		cat.extra["next_steal"] = randf_range(25.0, 45.0)
		cat.alt_model("cat_honey")
	# the farm terraces across the river: the cow folk, and the four who were there before them
	if main and main.level and main.level.get("farm"): install_farm_folk(main.level.farm)
	# Cloud Dock, up the ridge: the dockmaster, her porters, and the rats under the boardwalk
	if main and main.level and main.level.get("ridge"): install_dock_folk(main.level.ridge)
	if main and main.level and main.level.get("canyon"): install_canyon_folk(main.level.canyon)
	if main and main.level and main.level.get("falls"): install_falls_folk(main.level.falls)
	# goats: the faithful, kneeling round Stiffles' secret shrine; and mountain goats out all over the climb
	var gs = main.level.get("goat_shrine") if main and main.level else null
	var tints := [0.85, 1.0, 1.15, 0.9, 1.1, 0.95]
	if gs:
		var faithful := ["Brother Bleat", "Sister Nanny", "Kid Kidd", "Old Horns", "Billy", "Sister Grazey"]
		# Two banks of worshippers. Leave the ruin aisle, incense pots,
		# brazier and all five return pads open even with everyone present.
		for i in faithful.size():
			var place: Vector2 = GoatShrine.KNEEL[mini(i,5-i)]
			var at: Vector3 = gs.court_point(Vector3(place.x if i<3 else -place.x, .3, place.y))
			var n := _add({"name": faithful[i], "role": "goat", "model": "goat", "height": 0.8 * tints[i], "at": at, "voice": "ram",
				"pitch": 1.3 * tints[i], "roam": 0.26, "speed": 0.5, "state": "sit"})
			var to: Vector3 = gs.statue.position - at
			n.facing = atan2(to.x, to.z)
			n.model_root.rotation.y = n.facing
			n.extra["faces"] = gs.statue.position
	var hm: Array = HighMountain.TRAIL
	var herd := [["Craggy", 3], ["Nimble Nell", 6], ["Butters", 9], ["Ledge", 12], ["Scree", 16], ["Pebble", 19], ["Gruff", 24]]
	for i in herd.size():
		var tp: Vector3 = hm[herd[i][1]]
		var at := Vector3(tp.x + 6.0, tp.z + 0.6, tp.y + 4.0)
		_add({"name": herd[i][0], "role": "goat", "model": "goat", "height": 0.85 * tints[i % tints.size()], "at": at, "voice": "ram",
			"pitch": 1.25 * tints[i % tints.size()], "roam": 7.0, "speed": 1.2})
	# up the grand climb: the folk of Lantern Pass, and the monks of Frostbite Monastery
	for e in [["lantern_pass", "pass", [["Innkeeper Bo", "ram", 1.1, "ram", 0.9], ["Lantern Seller Mei", "rat", 0.95, "rat", 1.1],
			["Old Wen", "gomez", 1.15, "gomez", 0.75], ["Ping Ping", "ratkid", 0.58, "rat", 1.5], ["Peddler Tso", "belton", 1.3, "belton", 0.9],
			["Auntie Lu", "ram", 1.0, "ram", 1.2]]],
			["monastery", "monk", [["Brother Tenzo", "ram", 1.1, "ram", 0.7], ["Brother Yak", "gomez", 1.2, "gomez", 0.65],
			["Sister Dawa", "ram", 1.0, "ram", 1.0], ["Little Brother Pema", "ratkid", 0.6, "rat", 1.3], ["Abbot Gyal", "belton", 1.35, "belton", 0.6]]]]:
		var pd: Array = HighMountain.PADS[e[0]]
		var people: Array = e[2]
		for i in people.size():
			var d: Array = people[i]
			var a := TAU * i / people.size() + 0.4
			var at := Vector3(pd[0] + cos(a) * pd[3] * 0.32, pd[2] + 0.3, pd[1] + sin(a) * pd[3] * 0.32)
			if e[1]=="monk":
				var q:Vector2=preload("res://scripts/frostbite_monastery_plan.gd").RESIDENTS[i]
				at=Vector3(q.x,main.level.high.land_face_y(q.x,q.y)+.15,q.y)
			else: at=load("res://scripts/world/saddle_folk.gd").home(d[0])      # (Lantern Pass is up on the saddle: where each of them starts the day)
			var resident:=_add({"name": d[0], "role": e[1], "model": d[1], "height": d[2], "at": at, "voice": d[3], "pitch": d[4],
				"roam": 5.0 if e[1] == "pass" else 1.15, "speed": 0.9 if e[1] == "pass" else 0.95})
			if e[1]=="monk":
				resident.routine=[[at,"sit",6.0], [at+Vector3(.7,0,.6),"smoke" if i==0 else ("work" if i==2 else "chat"),5.0], [at+Vector3(-.6,0,.8),"sit",4.5]]
	# Jade Valley, round the other side and down: its people; and the Queen Bee, at home in the bee cave
	var val = main.level.valley if main and main.level and "valley" in main.level else null
	if val:
		var vy: float = val.Y
		# The authentic owner-supplied ordinary Mayor replaces the provisional
		# ram at the same authored location and same network actor index.
		_add_jade_mayor(Vector3(-123.0,main.level.terrain.ground_y(-123.0,-99.4)+.15,-99.4))
		for d in [["Noodle Seller Fu", "rat", 0.95, Vector2(-116.2, -64.6), "rat", 1.0],
				["Mei Mei", "ratkid", 0.58, Vector2(-132.6, -73.4), "rat", 1.5], ["Bao", "ratkid", 0.55, Vector2(-124.6, -73.2), "rat", 1.45],
				["Captain Hu", "belton", 1.4, Vector2(-103.4, -60.3), "belton", 0.85], ["Forest Monk Jin", "gomez", 1.15, Vector2(-116.6, -128.0), "gomez", 0.8]]:
			_add({"name": d[0], "role": "local", "model": d[1], "height": d[2], "at": Vector3(d[3].x, main.level.terrain.ground_y(d[3].x, d[3].y) + 0.15, d[3].y),
				"voice": d[4], "pitch": d[5], "roam": 1.2, "speed": 0.9})
		# Beats of their own (walking_routes.gd). Who they are, and the order they're made in, stay as they are: the network's snapshot goes by that.
		for walk in [["Captain Hu", WALKING_ROUTES.GATE], ["Bao", WALKING_ROUTES.ROUND], ["Mei Mei", WALKING_ROUTES.SLIDE], ["Forest Monk Jin", WALKING_ROUTES.GARDEN]]:
			WALKING_ROUTES.assign(by_name[walk[0]], walk[1], main.level.terrain, true)
		# Same six actors, names and spawn order as before for the network snapshot.
		# A walk's name: up and down that (bog_town.gd). Otherwise a beat on the dry ground.
		for d in [
			["Old Croaker", 1.05, 0.8, "EastWalk"],
			["Lily", 0.7, 1.3, "WestWalk"],
			["Hopsworth", 0.85, 1.1, [Vector2(-163.5, -54.6), Vector2(-169.0, -56.5), Vector2(-174.4, -57.4), Vector2(-169.0, -57.6)]],
			["Sir Ribbington", 0.95, 0.9, "CaveWalk"],
			["Gloop", 0.75, 1.25, [Vector2(-152.0, -58.0), Vector2(-150.6, -66.0), Vector2(-149.9, -73.0), Vector2(-151.2, -65.0)]],
			["Bogdan", 1.0, 0.95, "SouthWalk"],
		]:
			_bog_frog(d, vy)
			if is_instance_valid(val.cold_bog_qa):
				var parked:Npc=by_name[d[0]]
				parked.set_meta("source_qa_cold_bog_actor",true);parked.set_played(true)
		_add({"name": "Stallkeeper Lan", "role": "local", "model": "ram", "height": 1.05, "at": Vector3(-117.4, vy + 0.5, -58.6),
			"voice": "ram", "pitch": 1.05, "roam": 2.0, "speed": 0.8})
		WALKING_ROUTES.assign(by_name["Stallkeeper Lan"], WALKING_ROUTES.MARKET, main.level.terrain, true)
		# whoever's camped on the pass, halfway down
		_add({"name": "Dusty the Wanderer", "role": "camper", "model": "gomez", "height": 1.2, "at": val.CAMP + Vector3(1.5, 0.3, 2.5),
			"voice": "gomez", "pitch": 0.75, "roam": 2.0, "speed": 0.7})
		var qb: Npc = by_name.get("Queen Bee")
		if qb:
			qb.home = val.nest
			qb.position = val.nest
			qb.target = val.nest
			qb.roam = 0.8                                       # (she stays by her seat, and sits down in it when somebody comes)
			qb.extra["hover"] = 0.55
	# Ja-Wu (say "Jaw-Woo"), who looks after the jui jui bushes (with a stick)
	var grove = main.level.jui if main and main.level and main.level.jui else null
	if grove:
		var h := _add({"name": "Ja-Wu", "role": "herder", "model": "jui_herder", "height": 1.15,
			"at": grove.bushes[0] + Vector3(1.5, 0.2, 0), "voice": "ram", "pitch": 1.35, "speed": 1.5, "roam": 2.0})
		h.extra["grove"] = grove
		h.extra["grove_region"] = "lantern_0" # one persistent named hermit, never clones
	# Casey's beer bottle, on a rope
	var booze := Booze.new().build(by_name["Casey"])
	by_name["Casey"].extra["booze"] = booze
	add_child(booze)
	# Medusa's weather shrine on the terrace (she stays indoors)
	var med: Npc = by_name["Medusa"]
	if main and main.level and main.level.get("hollow"):                # she lives behind the running fall now
		med.home = main.level.hollow.home
		med.target = med.home
		med.position = med.home
	elif main and main.level and main.level.shrine:
		med.home = main.level.shrine.courtyard
		med.target = med.home
		med.position = med.home + Vector3(0, 0.3, 0)
	else:
		_shrine(med.home)
	# Gomez's barrel fire
	_barrel_fire(by_name["Gomez"].home + Vector3(0.9, 0, 0.5))
	# the bear's cave mouth (closed until the map is found) and the bee queen's hive
	_cave(CaveShelter.BEAR_GYM)
	_farm_scene()
	MountainLocals.build(self)
	if val and is_instance_valid(val.cold_jade_qa):
		for name_ in val.cold_jade_qa.ACTORS:
			var actor:Npc=by_name.get(name_)
			if is_instance_valid(actor):actor.set_meta("source_qa_cold_jade_actor",true);actor.set_played(true)
	if val and is_instance_valid(val.bog): preload("res://scripts/world/frogs.gd").on(self, val.bog)      # (the rest of the Ralphs: only for show, so they aren't in [all])
	_high_lake_sellers()
	if main.level.high and main.level.high.has_node("Saddle"): install_saddle_folk(main.level.high.get_node("Saddle"))
	if main.level.high and main.level.high.has_node("MonkForest"): install_monk_folk(main.level.high.get_node("MonkForest"))
	if main.level.high and main.level.high.has_node("Three Lantern City"):
		install_snow_city_locals(main.level.high.get_node("Three Lantern City"))
	var freight=main.level.find_child("MountGloomWharf",true,false)
	if freight!=null:
		add_child(preload("res://scripts/brassworks_crew.gd").new().build(self,freight))
	# Local lookout keeper has no named/network roster entry.
	var weather_scope=main.level.find_child("HoneyHorizonScope",true,false)
	if is_instance_valid(weather_scope):
		add_child(load("res://scripts/watch_terrace_keeper.gd").new().build(self,weather_scope))
	# The original five named Frostbite monks retain their courtyard
	# routines. One anonymous goat kin tends the new actual temple hall.
	if main.level.high and is_instance_valid(main.level.high.towns):
		for shelf in main.level.high.towns.houses:
			var interior=shelf.get_node_or_null("ShelfHouse/QuietHallCenter")
			if interior==null:continue
			var at:Vector3=shelf.to_global(Vector3(-1.85,.03,.38))
			var mend:Vector3=shelf.to_global(Vector3(-1.85,.03,-.88))
			var monk:=MountainLocals.Resident.new()
			monk.setup({"name":"Brother Hush","role":MountainLocals.RESIDENT_ROLE,"model":"goat","height":1.01,"at":at,"voice":"ram","speed":.65,"roam":0.,"vary":false},self)
			monk.lines.assign(["Silence, please. The honey can make as much noise as it wants.","I was meditating on the meaning of life. Turns out it's a honey pot."])
			monk.routine=[[at,"sit",9.,shelf.rotation.y],[mend,"work",4.,shelf.rotation.y+PI],[at,"sit",6.,shelf.rotation.y]]
			monk.collision_layer=0
			add_child(monk);all.append(monk);by_name[monk.char_name]=monk
			break
	# Append named dimensional researchers after existing resident indices.
	load("res://scripts/rider_waite_guides_actor.gd").install(self)

# Only actors actually enrolled in the authoritative Folk.all roster are
# hidden/puppeted here. Decorative harbor/flock locals keep their local
# visual schedules and existing special quest replicas remain distinct.
func _guest_new_roster(start:int)->void:
	if not is_instance_valid(main) or not main.guest:return
	for i in range(start,all.size()):
		var n:Npc=all[i]
		if is_instance_valid(n):n.puppet=true;n.visible=false;n.lan_snapshot_seen=false;n.lan_snapshot_visible=false

func install_farm_folk(farm:Node)->void:
	if not is_instance_valid(farm) or not farm.is_resident() or by_name.has("Dozy Lu"):return
	var start:=all.size()
	load("res://scripts/world/farm_folk.gd").build(self,farm)
	_guest_new_roster(start)

func install_dock_folk(ridge:Node)->void:
	if not is_instance_valid(ridge) or not ridge.is_resident() or by_name.has("Dockmaster Wu"):return
	var start:=all.size()
	load("res://scripts/world/dock_folk.gd").build(self,ridge.place)
	_guest_new_roster(start)

func install_canyon_folk(canyon:Node)->void:
	if not is_instance_valid(canyon) or not canyon.is_resident() or by_name.has("Head Judge"):return
	var start:=all.size()
	load("res://scripts/world/canyon_folk.gd").build(self,canyon)
	_guest_new_roster(start)

func install_falls_folk(falls:Node)->void:
	if not is_instance_valid(falls) or by_name.has("First Fall Watcher"):return
	var start:=all.size()
	load("res://scripts/world/falls_folk.gd").build(self,falls)
	_guest_new_roster(start)

## Lantern Pass and Wind-Bell Fortress: what the six of the Pass do all day, the ten of the fort, and whoever's new.
func install_saddle_folk(saddle:Node)->void:
	if not is_instance_valid(saddle) or not saddle.is_resident() or by_name.has("The Wish Clerk"):return
	var start:=all.size()
	load("res://scripts/world/saddle_folk.gd").build(self,saddle)
	_guest_new_roster(start)

## The monks' forest: the five who've always walked it, and whoever else has sat down there since.
func install_monk_folk(forest:Node)->void:
	if not is_instance_valid(forest) or not forest.is_resident() or by_name.has("The Statue Champion"):return
	var start:=all.size()
	load("res://scripts/world/monk_folk.gd").build(self,forest)
	_guest_new_roster(start)

func install_snow_city_locals(city:Node)->void:
	if not is_instance_valid(city) or not city.is_resident() or has_node("ThreeLanternCityLocals"):return
	var start:=all.size()
	add_child(load("res://scripts/world/city_folk.gd").new().build(self,city,main.level.high))
	_guest_new_roster(start)

func _high_lake_sellers() -> void:
	var high=main.level.high
	var has_high_lake:bool=high!=null and high.has_node("HighLakeAdventure/HighLakeSnowJungleShops")
	var plan=load("res://scripts/high_lake_market_plan.gd")
	var defs:Array=plan.VENDORS
	for j in defs.size():
		var spec:Array=defs[j]
		# Relocated merchants remain known even if their district geometry is
		# cold. Visual streaming still loads their model only near players.
		if by_name.has(spec[0]) or (not has_high_lake and not plan.RELOCATED.has(spec[0])):continue
		var site:Dictionary=plan.vendor_site(j)
		var merchant:=_add({"name":spec[0],"role":"keeper","model":spec[1],"voice":spec[2],"calls":spec[3],
			"height":spec[4],"at":site.seller,"face":site.face,"roam":.18,"speed":.72,"vary":false})
		merchant.collision_layer=0 # Vendors do not pinch controller travel.
		merchant.set_meta("high_lake_merchant",true) # stock/work-animation behavior, independent of location
		merchant.set_meta("retail_region",site.region)
		if RETAIL_SITES.active_seller(spec[0])!=spec[0]:merchant.set_meta("retail_scenic",true)
		merchant.extra["market_index"]=j
		# Awake near customers: the stock-specific stall routines use each
		# species' rig rather than waiting for the generic 9–20s idle fidget.
		merchant.extra["market_gestures"]=[
			["fidget","crouch"], # chestnuts: wave, check the roast
			["crouch","fidget"], # ice seller: crouch, show the cup
			["fidget","crouch"], # mug seller: fuss, fetch a mug
			["fidget","crouch"], # pickle penguin: head wag, check jar
			["crouch","fidget"], # fernkeeper: tend a plant
			["fidget","fidget","crouch"], # bellkeeper: make a show
			["crouch","fidget"], # wraps: reach down and fuss
			["fidget","crouch"], # lamp cat: fuss with the stock
			["fidget","crouch"], # cider: greet, check kettle
			["crouch","fidget"], # rice cakes: check griddle
			["fidget","fidget","crouch"], # map cat: confused gestures
			["crouch","fidget"], # pottery: inspect a mug
		][j]
		merchant.extra["market_next_work"]=1.5+fposmod(float(j)*.93,3.2)
		merchant.next_fidget=INF


func _farm_scene() -> void:
	if main == null or main.level == null or main.level.high == null or main.level.weed == null:
		return
	var high = main.level.high
	var weeds: WeedField = main.level.weed
	# Optional actors append last for stable co-op IDs, outside by_name and the player roster.
	var at := Vector3(193.55, high.ground_y(193.55, -634.7), -634.7)
	farm_alf = _farm_actor({"name": "Alf", "role": "farm_alf", "model": "alf", "height": 1.45,
		"at": at, "voice": "alf", "pitch": 1.15, "speed": 1.48, "roam": 2.0})
	farm_alf.name = "AlfFarmNPC"
	farm_alf.on_visual_ready(func(m):preload("res://scripts/alf_field_kit.gd").dress(m))
	farm_alf.extra["farm_plot"] = weeds
	for i in 2:
		var p := Vector2(206.7, -637.0) if i == 0 else Vector2(207.7, -626.8)
		var den := Vector3(p.x, high.ground_y(p.x, p.y), p.y)
		var cat := _farm_actor({"name": ["Thistle", "Marmalade"][i], "role": "farm_cat", "model": "cat_frantic",
			"height": 0.87 + 0.06 * i, "at": den, "voice": "rat", "pitch": 1.24 + 0.12 * i, "speed": 2.38, "roam": 0.44})
		cat.name = ["FarmCatThistle", "FarmCatMarmalade"][i]
		cat.extra["farm_plot"] = weeds
		cat.extra["farm_guard"] = farm_alf
		cat.extra["farm_lane"] = Vector3(197.8, 0.0, -636.6 if i == 0 else -630.1)
		cat.extra["farm_delay"] = 1.15 + i * 7.2
		farm_cats.append(cat)


func _farm_actor(def: Dictionary) -> Npc:
	var actor := Npc.new().setup(def, self)
	actor.collision_layer = 0                                    # Story actors cannot block fields or bridges.
	add_child(actor)
	all.append(actor)
	return actor


## Mischief, rationed: every half a minute or so one troublemaker near a player gets a short naughty spell
## (Carl swoons after Stiffles or Larry, Cheeks sends the squad, Ralph comes over to flip you off, the rat
## kids want a game of tag). The rest of the time they get on with their day.
func _mischief(dt: float) -> void:
	mischief_t -= dt
	if mischief_t > 0.0:
		return
	mischief_t = randf_range(30.0, 50.0)
	var near: Array = []
	for nm in ["Carl", "Cheeks", "Ralph", "Tiny"]:
		var n: Npc = by_name.get(nm)
		if n == null or n.hidden_for_player or n.listening_to != null or n.extra.has("hide_seek_mode"):
			continue
		for p in pets():
			if p.global_position.distance_to(n.global_position) < 18.0:
				near.append(n)
				break
	if near.is_empty():
		return
	var who: Npc = near[randi() % near.size()]
	mischiefs += 1
	var gang: Array = [who]
	if who.char_name == "Tiny":
		gang = [by_name["Tiny"], by_name["Bean"], by_name["Dot"]]
	for n in gang:
		if n.extra.has("hide_seek_mode"):continue
		n.extra["mischief_until"] = n.clock + 14.0
		n.extra["next_run"] = 0.0
		n.extra["cool"] = 0.0
		n.extra["next_play"] = 0.0


## Shopping: a player at a counter who presses X (action) buys, if they've the gold.
func sell(keeper: Npc, customer: Node3D) -> bool:
	return sell_as(keeper, keeper.extra.get("calls", ""), customer)


func shop_pitch(keeper: Npc, what: String, stock_vendor:String="") -> String:
	var item: Dictionary = SHOP.get(what,{})
	if item.is_empty(): return ""
	var vendor:String=stock_vendor if stock_vendor!="" else BOG_RETAIL.stock_vendor(what) if keeper.char_name==BOG_RETAIL.EXCHANGE else keeper.char_name
	var status: Dictionary = main.net.guest_shop_status(vendor,what) if main and main.guest and is_instance_valid(main.net) else RETAIL_SITES.availability(shop_stock,vendor,SHOP_STOCK.item_key(vendor,what))
	if not status.is_empty() and status.quantity == 0:
		if status.cause == "thief":
			return "Thief Cat shut this shop! Back in %d seconds." % status.seconds
		return "Sold out! Back in %d seconds." % status.seconds
	var pitch:String=item.pitch+" (B to buy)"
	for id in WARDROBE.IDS:
		if WARDROBE.display_vendor(WARDROBE.CATALOG[id].vendor)==keeper.char_name:
			pitch+=" • Wearables in Inventory."
			break
	return pitch


## Actual one active cashier per region, never a decorative former
## seller. Character-specific paid song/insult/flight preserve their NPCs.
func is_active_counter(keeper,what:String)->bool:
	if not is_instance_valid(keeper) or not SHOP.has(what) or keeper.get_meta("retail_scenic",false):return false
	if BOG_RETAIL.SITES.has(keeper.char_name):return BOG_RETAIL.authentic_actor(main,keeper,what)
	if RETAIL_SITES.active_seller(keeper.char_name)!=keeper.char_name or by_name.get(keeper.char_name)!=keeper:return false
	if keeper.char_name=="Cheeks" and what=="eggs" and keeper.global_position.distance_to(CHICK_CAMP_PLAN.SELL)>3.2:return false
	return true

func sell_as(keeper: Npc, what: String, customer: Node3D, stock_vendor: String = "") -> bool:
	var item: Dictionary = SHOP.get(what, {})
	var g = get_node_or_null("/root/Game")
	if item.is_empty() or g == null or not is_instance_valid(keeper) or (main and main.guest):
		return false
	var bog_named:bool=BOG_RETAIL.SITES.has(keeper.char_name)
	var supplier:String=stock_vendor if stock_vendor!="" else BOG_RETAIL.stock_vendor(what) if keeper.char_name==BOG_RETAIL.EXCHANGE else keeper.char_name
	if stock_vendor!="" and RETAIL_SITES.active_seller(stock_vendor)!=keeper.char_name:return false
	if not is_active_counter(keeper,what):return false
	if bog_named and (keeper.char_name!=BOG_RETAIL.EXCHANGE or supplier.is_empty()):return false
	var id: String = SHOP_STOCK.item_key(supplier,what)
	var seat: int = g.wallet_owner(customer)
	var status: Dictionary = shop_stock.status(id)
	# All purchases, even legacy unmetered treats, require the real host
	# registered counter and living numbered controlled Pet in reach.
	var player = main.player(seat) if is_instance_valid(main) else null
	var bog_vendor:bool=BOG_RETAIL.authentic_actor(main,keeper,what) and BOG_RETAIL.near(main,customer,keeper.char_name)
	var eligible:bool = is_instance_valid(customer) and customer is Pet and player != null and not player.leaving and player.pet == customer and customer.controlled and not customer.puppet and not customer.fainted and not customer.roster_dormant and customer.bubble_visit==null and keeper.visible and not keeper.hidden_for_player and (by_name.get(keeper.char_name)==keeper or bog_vendor) and keeper.is_inside_tree() and customer.is_inside_tree() and keeper.global_position.distance_to(customer.global_position)<=4.0 and main.is_playing()
	if not eligible or (item.has("power") and customer.has_node("SpicyJui")):return false
	# Only the three original character performances are unmetered. All
	# physical goods require an authentic catalog row, including B.
	if status.is_empty() and (stock_vendor!="" or {"Alf":"song","Ralph":"insult","Walter":"flying"}.get(keeper.char_name,"")!=what):return false
	if RETAIL_SITES.closed_seconds(shop_stock,supplier)>0:
		keeper.say(shop_pitch(keeper,what,supplier));return false
	var is_map := what == "market_map"
	# A map must originate from a real protected vendor, never the old
	# unstocked fallback. Check exact identity and numbered local owner
	# before a gold or stock mutation.
	if is_map and (status.is_empty() or by_name.get(keeper.char_name) != keeper or not keeper.visible or not is_instance_valid(main) or not is_instance_valid(main.quest_compass) or not main.quest_compass.can_buy_fragment(seat,customer)):
		return false
	var paid: bool
	if not status.is_empty():
		var result: String = shop_stock.purchase(id,seat,eligible,true,func(price:int,owner:int):return g.spend_gold(price,owner))
		if result == "sold_out":
			keeper.say(shop_pitch(keeper,what,supplier))
			return false
		if result not in ["ok","no_gold"]:
			return false
		paid = result == "ok"
	else:
		paid = g.spend_gold(item.price,seat)
	if not paid:
		keeper.say(pick(["Come back with %d gold, love." % item.price, "No gold, no %s." % item.item.to_lower(), "That's %d gold, friend." % item.price]))
		return false
	if is_map:
		main.quest_compass.credit_purchase(seat)
	sales += 1
	if item.has("power"):
		Powers.grant(customer, item.power, main)
		keeper.say(pick(["Pleasure doing business!", "Enjoy!", "Come again!", "There you go!"]))
	else:
		_treat(item.treat, keeper, customer, g)
	keeper.play_act()
	Sfx.play("bell", keeper.global_position, -8.0, 1.4)
	return true


## Explicit Inventory counter choice, same authenticated physical actor and
## stock transaction as B. Original SKU key survives changes of storefront.
func buy_counter_item(slot:int,vendor:String,what:String)->bool:
	if slot<1 or slot>5 or not is_instance_valid(main) or main.guest or not SHOP.has(what):return false
	var player=main.player(slot)
	if player==null or player.leaving or not is_instance_valid(player.pet):return false
	var key:String=SHOP_STOCK.item_key(vendor,what)
	if shop_stock.status(key).is_empty():return false
	var keeper=BOG_RETAIL.find_active_actor(main) if BOG_RETAIL.SITES.has(vendor) else by_name.get(RETAIL_SITES.active_seller(vendor))
	if not is_instance_valid(keeper) or not is_active_counter(keeper,what) or keeper.global_position.distance_to(player.pet.global_position)>4.0:return false
	# Prevent any stale gameplay B edge from also purchasing at this counter.
	player.pet.set_meta("last_shop_press",player.pet.last_interact_t)
	return sell_as(keeper,what,player.pet,vendor)


## What you get for your gold at the shops that don't sell power-ups.
func _treat(kind: String, seller: Npc, who: Node3D, g) -> void:
	match kind:
		"map_fragment":
			seller.say("One usable map fragment. Pick a quest from your inventory!")
			Anime.emote(who, "sparkle", 1.4)
			if who.has_method("play_sound"): who.play_sound("happy")
			if main.has_method("_show_local_notice"): main._show_local_notice(main.player(g.wallet_owner(who)), "Map fragment purchased")
		"happy":
			seller.say(pick(["Enjoy!", "Good, right?", "Come again!"]))
			Anime.emote(who, "hearts", 1.6)
			if who.has_method("play_sound"):
				who.play_sound("happy")
		"warm":
			seller.say(pick(["Careful, they're hot.", "Warms you right up."]))
			Anime.emote(who, "sparkle", 1.4)
			var fx := get_tree().get_first_node_in_group("snowfx")
			if fx:
				fx.puff(who.global_position + Vector3.UP * 0.8, 0.3)
		"market_chime":
			seller.say("Now that's a proper trail bell.")
			Anime.emote(who,"sparkle",1.4)
			Sfx.play("bell",who.global_position,-12.0,.84)
		"market_glow":
			seller.say("Mind the wick. It gets excited.")
			Anime.emote(who,"sparkle",2.6)
		"song":
			seller.start_guitar(14.0)
		"flip":
			seller.flip(who)
		"lucky":
			if randf() < 0.4:
				g.add_gold(randi_range(2, 4),g.wallet_owner(who))
				seller.say("Ooh! The charm's working already, dearie.")
				Anime.emote(who, "sparkle", 1.6)
			else:
				seller.say(pick(["Give it time, dearie.", "Luck's a slow thing."]))
		"flight":
			seller.say("Right. Watch closely.")
			seller.extra["next_fly"] = seller.clock


## A shop sign on a post where someone sells (for those without a stall).
func _sign(at: Vector3, text: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72; l.pixel_size = 0.007; l.outline_size = 14
	l.modulate = col; l.outline_modulate = Color(0.1, 0.06, 0.04)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = at
	add_child(l)


## A smashed pot or vase: after a bit, whoever's nearest and not busy goes over with a new one.
var replace_t := 0.0
func _replacements(dt: float) -> void:
	replace_t -= dt
	if replace_t > 0.0:
		return
	replace_t = 1.0
	var weed = main.level.weed if main and main.level else null
	var local_alf: Npc = farm_alf if is_instance_valid(farm_alf) else by_name.get("Alf")
	if weed and local_alf:
		var town_alf: Npc = by_name.get("Alf")
		# If brought to the field, the original Alf can still whistle up the rows.
		if town_alf and not town_alf.hidden_for_player and town_alf.global_position.distance_to(weed.centre) < local_alf.global_position.distance_to(weed.centre):
			local_alf = town_alf
		var nearby: bool = local_alf.is_physics_processing() and not local_alf.hidden_for_player and absf(local_alf.global_position.y - weed.centre.y) < 4.0 \
			and local_alf.global_position.distance_to(weed.centre) <= 27.0
		weed.remote_recovery = not nearby
		var sneaking := farm_cats.any(func(cat): return is_instance_valid(cat) and cat.extra.get("farm_phase", "") == "sneak")
		if nearby and not sneaking and weed.needs_tending() and not local_alf.extra.has("tend") \
				and local_alf.clock > local_alf.extra.get("next_tend", 0.0):
			local_alf.extra["tend"] = weed
	for pot in get_tree().get_nodes_in_group("smashable"):
		if not pot.wants_replacing():
			continue
		var best: Npc = null; var bd := 30.0
		for n in all:
			if n.hidden_for_player or not n.visible or n.power != "" or n.mischief() or n.extra.has("replace") \
					or n.role in ["keeper", "medusa", "bear", "queenbee", "chick", "penguin", "walter", "casey", "gomez", "herder", "cat", "dimension_guide"]:
				continue
			if absf(n.global_position.y - pot.global_position.y) > 1.5:
				continue
			var d: float = n.global_position.distance_to(pot.global_position)
			if d < bd:
				bd = d; best = n
		if best:
			best.extra["replace"] = pot
			pot.replacer = best


var seek_t := 0.0
var patrol: HoneyPatrol
## Now and then someone spots a power-up lying about and goes for it.
func _process(dt: float) -> void:
	# The host owns physical admission, including a pending safe closure.
	# A client never derives gate collision from its local map.
	var authority := bear_gym_available()
	if authority != _bear_gate_local_game:
		_bear_gate_local_game = authority
		if authority:
			_request_bear_gate(_bear_gate_map_complete)
	if main and main.guest:
		return                                                          # (the host's townsfolk do the thinking)
	if main and main.is_playing():
		shop_stock.advance(dt,true,true)
	_mischief(dt)
	_replacements(dt)
	_small_talk(dt)
	if not _threaded_town_physics:
		_local_contact_tick(dt)


# Native space queries must run inside the physics-step notification when
# the physics server uses its own thread. Leave cosmetic cadence unchanged.
var _threaded_town_physics := bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread", false))
func _physics_process(dt:float)->void:
	if _threaded_town_physics and not (main and main.guest):
		_local_contact_tick(dt)

func _local_contact_tick(dt:float)->void:
	# Existing gags, tasks and conversations keep priority. Rare local heckles use the same budget.
	_heckles.tick(self,dt)
	seek_t -= dt
	if seek_t > 0.0:
		return
	seek_t = 1.0
	_cop_berries()
	for pu in get_tree().get_nodes_in_group("powerup"):
		if not pu.visible or pu.kind=="spicy" or randf() > 0.35:
			continue
		var best: Npc = null; var bd := 9.0
		for n in all:
			if (n.stream_visual and not n.has_visual()) or n.hidden_for_player or n.power != "" or n.listening_to != null or n.speech.speaking() or n.extra.has("seek") or n.role in ["bear", "queenbee", "chick", "medusa", "gomez", "cop", "yak", "dimension_guide", "herder"] \
					or n.extra.get("job", "") in ["jump", "turn"] or n.extra.has("hide_seek_mode") \
					or n.state in ["play", "listen", "harass", "flung"] or n.listening_to != null:
				continue
			var d: float = n.global_position.distance_to(pu.global_position)
			if d < bd:
				bd = d; best = n
		if best:
			best.extra["seek"] = pu
			best.extra["seek_until"] = best.clock + 7.0
			best.say(pick(["Ooh, shiny!", "Mine!", "Is that... for me?", "Dibs!"]))


## Officer Brock spots a stray jui jui lying about and goes to confiscate it (and eat it). No powers for him.
func _cop_berries() -> void:
	var cop: Npc = by_name.get("Officer Brock")
	if cop == null or cop.riding != null or cop.extra.has("confiscate") or cop.extra.has("board") or cop.hidden_for_player:
		return
	if cop.clock < float(cop.extra.get("route_next_confiscation", 0.0)):
		return
	for pu in get_tree().get_nodes_in_group("powerup"):
		if not pu.visible or pu.kind=="spicy" or pu.falling >= 0.0 or pu.global_position.distance_to(cop.global_position) >= 6.0:
			continue
		var a := cop.global_position + Vector3.UP * 0.52
		var b: Vector3 = pu.global_position + Vector3.UP * 0.33
		var check := PhysicsRayQueryParameters3D.create(a, b, 1, [cop.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(check).is_empty():
			cop.extra["route_next_confiscation"] = cop.clock + 22.0
			cop.extra["confiscate"] = pu
			cop.extra["confiscate_until"] = cop.clock + 7.0
			cop.say(Folk.pick(["Hello hello hello...", "What's this, then?", "Is that a jui jui?"]))
			return


var cop_said := -99.0
var cop_lines := 0                     # (tests)
## Something's happened to [who] ([kind]: a pet's event, or "fight" for townsfolk flung about). If Officer
## Brock is about, he passes comment. He never does anything about it.
func witness(who: Node3D, kind: String) -> void:
	var cop: Npc = by_name.get("Officer Brock")
	if cop == null or cop.hidden_for_player or who == cop or not is_instance_valid(who):
		return
	if cop.global_position.distance_to(who.global_position) > 25.0 or cop.clock - cop_said < 6.0:
		return
	var key := "weird"
	if kind in ["knocked", "knocked_hard", "bonked_someone", "fight", "flung"]: key = "fight"
	elif kind in ["fall", "splat"]: key = "fall"
	elif kind in ["smash", "charge"]: key = "smash"
	elif kind == "glide": key = "glide"
	elif kind in ["bonk", "scoot", "got_up", "honey"]: return                # (nothing to see there)
	cop_said = cop.clock
	cop_lines += 1
	cop.say(pick(COP_SEES[key]))
	var d: Vector3 = who.global_position - cop.global_position
	cop.facing = atan2(d.x, d.z)


## Now and then two townsfolk who've wandered close stop, turn to each other and have a word.
const SMALL_TALK := [["Cold one today.", "Is it ever not?"], ["You hear about the bear?", "Don't. I'll have nightmares."],
	["Seen my honey anywhere?", "...no. *licks lips*"], ["Nice hat.", "Thanks. It's mostly snow."],
	["That goat's up to something.", "That goat's ALWAYS up to something."], ["Lovely weather.", "Where?"],
	["Did you hear Alf last night?", "The whole mountain heard Alf last night."], ["How's business?", "Sticky."],
	["Those cats were round again.", "Lock up your honey."], ["Morning!", "Is it? Feels like it's been morning for ages."]]
var chat_t := 17.0
var chats := 0                         # (tests)
func _small_talk(dt: float) -> void:
	chat_t -= dt
	if chat_t > 0.0:
		return
	chat_t = randf_range(24.0, 40.0)
	var free := all.filter(_chatty)
	free.shuffle()
	for a in free:
		for b in free:
			if a != b and a.global_position.distance_to(b.global_position) < 3.5 and a.speech.reserve_ambient():
				talk(a, b, SMALL_TALK[randi() % SMALL_TALK.size()], true)
				return


func _chatty(n: Npc) -> bool:
	return n.state in ["idle", "walk"] and n.routine.is_empty() and n.path.is_empty() and n.ahead == null and not n.hidden_for_player and n.power == "" \
		and not n.speech.speaking() and not n.extra.has("talking_to") and not n.role in ["bear", "queenbee", "chick", "yak", "medusa", "farm_alf", "farm_cat", "dimension_guide"] \
		and n.extra.get("job", "") == ""


## [a] says [lines[0]] to [b]; [b] answers [lines[1]] a moment later. They face each other while they do.
func talk(a: Npc, b: Npc, lines: Array, ambient := false) -> void:
	chats += 1
	a.extra["talking_to"] = b; b.extra["talking_to"] = a
	for n in [a, b]:                                       # (stop where they are for it)
		n.wait_until = n.clock + 5.0; n.target = n.global_position; n.state = "idle"
	a.say(lines[0], ambient)
	get_tree().create_timer(2.2, false).timeout.connect(_answer.bind(b, lines[1], ambient))
	get_tree().create_timer(5.0, false).timeout.connect(_done_talking.bind(a, b))


func _answer(b: Npc, line: String, ambient := false) -> void:
	if is_instance_valid(b) and not b.speech.speaking():
		b.say(line, ambient)


func _done_talking(a: Npc, b: Npc) -> void:
	for n in [a, b]:
		if is_instance_valid(n):
			n.extra.erase("talking_to")


func _bog_frog(def: Array, valley_y: float) -> void:
	var route: Array[Vector3] = []
	if def[3] is String:
		var there := HoneyBog.TOWN.way(def[3], 3.0); route.assign(there); there.reverse(); route.append_array(there.slice(1, -1))
	else:
		for p: Vector2 in def[3]: route.append(Vector3(p.x, main.level.terrain.ground_y(p.x, p.y) if main.level.terrain else valley_y, p.y))
	var frog := _add({"name": def[0], "role": "frog", "model": "ralph", "height": def[1], "at": route[0],
		"voice": "ralph", "pitch": def[2], "gait": "hop", "roam": 0.0, "speed": 1.3})
	frog.path.assign(route)
	frog.path_i = 1
	frog.collision_layer = 0 # Cosmetic neighbors: keep the scenery/floor mask, but never block player passage.
	frog.extra["next_bog_reaction"] = 3.0 + float(absi(hash(def[0])) % 80) * 0.1


# Canonical normal character. The separate corrupted Tarot #16 never
# participates in this registry/role/asset path.
func _add_jade_mayor(at:Vector3)->Npc:
	var ext:="glb" if ResourceLoader.exists("res://assets/models/folk/mayor_chuanshan.glb") else "gltf"
	var mayor:=_add({"name":"Mayor Chuanshan","role":"mayor_chuanshan","model":"mayor_chuanshan","model_ext":ext,
		"height":1.15,"at":at,"voice":"","pitch":1.0,"roam":4.0,"speed":.9,"turn":0.0,"vary":false})
	mayor.set_meta("owner_source_id","mayor_chuanshan")
	return mayor


func _add(def: Dictionary) -> Npc:
	var n := Npc.new().setup(def, self)
	add_child(n)
	all.append(n)
	by_name[def.name] = n
	return n


func _dockhand(label: String, model: String, height: float, voice_name: String, pitch: float, stops: Array) -> void:
	var n := _add({"name": label, "role": "dockhand", "model": model, "height": height,
		"at": stops[0][0], "voice": voice_name, "pitch": pitch, "roam": 0.0, "speed": 1.22})
	n.collision_layer = 0
	n.routine = stops
	if stops[0][1] == "dock_pickup":
		# Reuse the dock's wood finish; this decorative parcel rides the existing rig root.
		var parcel := MeshInstance3D.new()
		var wood_box := BoxMesh.new()
		wood_box.size = Vector3(0.46, 0.33, 0.38) * height
		wood_box.material = Mats.wood()
		parcel.mesh = wood_box
		parcel.position = Vector3(0, 0.53, 0.35) * height
		parcel.visible = false
		n.model_root.add_child(parcel)
		n.extra["dock_parcel"] = parcel


func pets() -> Array:
	if main == null:
		return []
	return main.all_pets().filter(func(p): return is_instance_valid(p) and not p.fainted and p.visible)


## Ordinary footsteps use a soft nearby shuffle, not impact audio or vibration.
## Giant Mode applies its own authorized stomp feedback.
var steps := 0
func footstep(n: Npc) -> void:
	steps += 1
	var weight := clampf((n.height - 1.1) / 1.9, 0.1, 1.0)             # the bear gets a slightly heavier step
	Sfx.play_near("snow_step", n.global_position, 8.0 + 4.0 * weight, -25.0 + weight * 8.0, 1.16 - weight * 0.29)


## A chick bothering somebody near [at] (for Belton to deal with).
func chick_bothering(at: Vector3, radius: float) -> Npc:
	for n in all:
		if n.role == "chick" and n.state == "harass" and n.global_position.distance_to(at) < radius:
			return n
	return null


var flips := 0
## Ralph flipped [who] off: they might have something to say about it.
func flipped(who: Node3D) -> void:
	flips += 1
	if who == null:
		return
	Anime.emote(who, "sweat")
	if who.get("speech") and main and main.banter and who.has_signal("event"):
		if randf() < 0.6:
			main.banter.say(who, pick(RALPH_FLIPPED))
	elif who is Npc and randf() < 0.5:
		who.say(pick(RALPH_FLIPPED))


func pecked(who: Node3D) -> void:
	pecks += 1
	if randf() < 0.5:
		Anime.emote(who, "sweat")
	if main and main.banter and who.get("speech") and randf() < 0.35:
		main.banter.say(who, pick(PECKED))


## The guitar really stops nearby retaliation. Passersby still have a choice;
## anyone actively causing trouble in earshot settles, including Cheeks.
func guitar_started(alf: Npc) -> void:
	guitar_player = alf
	heard_guitar += 1
	for n in all:
		if n == alf or n.hidden_for_player or not n.visible or n.role in ["keeper","medusa","bear","queenbee","dimension_guide"] \
				or n.extra.get("job","") in ["jump","turn"] \
				or n.global_position.distance_to(alf.global_position) >= GUITAR_REACH:
			continue
		var trouble: bool = n.role == "cheeks" or n.mischief() or n.power != "" or n.state == "fight" \
			or n.extra.has("grudge") or n.extra.has("hit_by") or n.extra.has("seek")
		if trouble or randf() < 0.5:
			n.settle_for_guitar(alf)


func guitar_stopped(alf: Npc) -> void:
	if guitar_player == alf:
		guitar_player = null
	for n in all:
		if n.listening_to == alf:
			n.listening_to = null


## While Alf plays, is [at] somewhere the music reaches? (For sneaking past.)
func music_at(at: Vector3) -> bool:
	return guitar_player != null and guitar_player.global_position.distance_to(at) < GUITAR_REACH


## A player has become (or stopped being) Carl, Belton or Alf: their wandering self steps aside.
func set_played(char_name: String, on: bool) -> void:
	if by_name.has(char_name):
		var n: Npc = by_name[char_name]
		if on and n == guitar_player:
			guitar_stopped(n)
			n.extra.erase("guitar_override")
			n.extra.erase("guitar_ambient")
			n.extra.erase("at_stop")
		n.set_played(on)


## A market stall: a counter, posts, a striped cloth awning and a sign.
## Stall counters are on their own layer (4): players bump into them, the keeper slips round behind.
const STALL_LAYER := 8

func _stall(at: Vector3, face: float, sign_text: String, col: Color) -> void:
	var b := StaticBody3D.new(); b.position = at; b.rotation.y = face
	b.collision_layer = STALL_LAYER
	var counter := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(2.2, 1.0, 0.7); cm.material = Mats.wood()
	counter.mesh = cm; counter.position = Vector3(0, 0.5, 0); b.add_child(counter)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = cm.size; cs.shape = sh; cs.position = counter.position
	b.add_child(cs)
	for x in [-1.05, 1.05]:
		for z in [-0.3, -1.3]:
			var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.05; pm.bottom_radius = 0.05; pm.height = 2.4
			pm.material = Mats.dark_wood(); post.mesh = pm; post.position = Vector3(x, 1.2, z); b.add_child(post)
	var awn := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(2.5, 0.06, 1.6)
	var amat := StandardMaterial3D.new(); amat.albedo_color = col; am.material = amat
	awn.mesh = am; awn.position = Vector3(0, 2.4, -0.75); awn.rotation.x = 0.18; b.add_child(awn)
	var lab := Label3D.new(); lab.text = sign_text; lab.font_size = 56; lab.pixel_size = 0.006; lab.outline_size = 10
	lab.modulate = Color(1, 0.95, 0.85); lab.position = Vector3(0, 2.7, 0.05); b.add_child(lab)
	for k in 4:                                                    # wares on the counter
		var ware := MeshInstance3D.new(); var wm := CylinderMesh.new(); wm.top_radius = 0.1; wm.bottom_radius = 0.12; wm.height = 0.2
		var wmat := StandardMaterial3D.new(); wmat.albedo_color = col.lightened(0.2); wm.material = wmat
		ware.mesh = wm; ware.position = Vector3(-0.75 + k * 0.5, 1.1, 0.05); b.add_child(ware)
	add_child(b)


func _crates(at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); b.position = at
	for k in 3:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.5, 0.4, 0.45); bm.material = Mats.wood()
		m.mesh = bm; m.position = Vector3((k % 2) * 0.1 - 0.05, 0.2 + 0.4 * k, 0); m.rotation.y = k * 0.4
		b.add_child(m)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(0.6, 1.2, 0.6)
	cs.shape = sh; cs.position.y = 0.6
	b.add_child(cs)
	add_child(b)
	return b


var gomez_barrel: StaticBody3D

func _barrel_fire(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	b.name = "GomezBarrelFire"; gomez_barrel = b
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.32; cm.bottom_radius = 0.3; cm.height = 0.85
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.3, 0.2, 0.15); mat.metallic = 0.6; mat.roughness = 0.6
	cm.material = mat; m.mesh = cm; m.position.y = 0.42
	b.add_child(m)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.34; sh.height = 0.9
	cs.shape = sh; cs.position.y = 0.45
	b.add_child(cs)
	b.add_child(Smoke.new().build(Vector3(0, 0.85, 0), "embers"))
	var f := CPUParticles3D.new(); f.name = "BarrelFlames"
	f.amount = 24; f.lifetime = 0.6; f.direction = Vector3.UP; f.spread = 12
	f.initial_velocity_min = 0.8; f.initial_velocity_max = 1.6; f.gravity = Vector3(0, 1, 0)
	f.scale_amount_min = 0.15; f.scale_amount_max = 0.3
	var q := QuadMesh.new(); q.size = Vector2(0.4, 0.4)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(1.0, 0.55, 0.15); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = fm; f.mesh = q; f.position.y = 0.85
	b.add_child(f)
	var lt := OmniLight3D.new(); lt.name = "WarmLight"; lt.light_color = Color(1, 0.55, 0.25); lt.light_energy = 1.4; lt.omni_range = 5.0
	lt.position.y = 1.3
	b.add_child(lt)
	add_child(b)
	Sfx.loop_at("fire_loop", b, -14.0)


## A training post for Belton: a padded log on a stake.
func _post(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.18; cm.bottom_radius = 0.22; cm.height = 1.7
	cm.material = Mats.wood(); m.mesh = cm; m.position.y = 0.85; b.add_child(m)
	var pad := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.26; pm.bottom_radius = 0.26; pm.height = 0.6
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.7, 0.2, 0.15); pm.material = pmat
	pad.mesh = pm; pad.position.y = 1.2; b.add_child(pad)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.24; sh.height = 1.7; cs.shape = sh; cs.position.y = 0.85
	b.add_child(cs)
	add_child(b)


func _shrine(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at + Vector3(0.4, 0, 0)
	var wall := Mats.plaster(); var wood := Mats.dark_wood()
	for w in [[Vector3(1.6, 1.6, 0), Vector3(0.25, 3.2, 4.0)], [Vector3(0, 1.6, -2.0), Vector3(3.4, 3.2, 0.25)], [Vector3(0, 1.6, 2.0), Vector3(3.4, 3.2, 0.25)]]:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = w[1]; bm.material = wall
		m.mesh = bm; m.position = w[0]; b.add_child(m)
		var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = w[1]; cs.shape = sh; cs.position = w[0]
		b.add_child(cs)
	var roof := MeshInstance3D.new(); var rm := BoxMesh.new(); rm.size = Vector3(4.2, 0.3, 4.8); rm.material = Mats.roof("green")
	roof.mesh = rm; roof.position = Vector3(0, 3.35, 0); b.add_child(roof)
	var rcs := CollisionShape3D.new(); var rsh := BoxShape3D.new(); rsh.size = rm.size; rcs.shape = rsh; rcs.position = roof.position
	b.add_child(rcs)
	for z in [-2.0, 2.0]:                                              # red pillars at the open front
		var p := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.14; cm.bottom_radius = 0.16; cm.height = 3.2
		cm.material = Mats.lacquer(); p.mesh = cm; p.position = Vector3(-1.7, 1.6, z); b.add_child(p)
	var ball := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.22; sm.height = 0.44
	var bm2 := StandardMaterial3D.new(); bm2.albedo_color = Color(0.5, 0.3, 1.0, 0.6); bm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm2.emission_enabled = true; bm2.emission = Color(0.55, 0.3, 1.0); bm2.emission_energy_multiplier = 1.5
	sm.material = bm2; ball.mesh = sm; ball.position = Vector3(0.6, 1.15, -1.2); b.add_child(ball)
	var stand := MeshInstance3D.new(); var stm := CylinderMesh.new(); stm.top_radius = 0.15; stm.bottom_radius = 0.25; stm.height = 0.9
	stm.material = wood; stand.mesh = stm; stand.position = Vector3(0.6, 0.45, -1.2); b.add_child(stand)
	var lt := OmniLight3D.new(); lt.light_color = Color(0.65, 0.4, 1.0); lt.light_energy = 1.6; lt.omni_range = 5.0
	lt.position = Vector3(0, 2.4, 0); b.add_child(lt)
	var sign_ := Label3D.new(); sign_.text = "WEATHER\n3 gold"; sign_.font_size = 48; sign_.pixel_size = 0.006
	sign_.modulate = Color(1.0, 0.85, 0.4); sign_.outline_size = 10
	sign_.position = Vector3(-1.75, 2.9, 0); sign_.rotation.y = -PI * 0.5
	b.add_child(sign_)
	b.add_child(Smoke.new().build(Vector3(1.0, 0.2, 1.4), "incense"))
	add_child(b)


func _cave(at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "BearSummitCave"
	root.position = at
	add_child(root)
	const DRESS := preload("res://scripts/bear_summit_dressing.gd")
	var room := DRESS.cave(root)
	bear_gate = DRESS.gate(room)


func bear_gym_available() -> bool:
	return main != null and not main.guest and (not main.net or main.net.mode != NetCoop.Mode.CLIENT)


func set_bear_gate(map_complete: bool) -> void:
	_bear_gate_map_complete = map_complete
	_bear_gate_local_game = bear_gym_available()
	if _bear_gate_local_game:
		_request_bear_gate(map_complete)


## The authenticated host sends the actual open state, not just a map count.
## Ignore local trap detection on a puppet view; the host has the real bodies.
func apply_network_bear_gate(open: bool) -> void:
	if main != null and main.guest:
		_request_bear_gate(open)


func _request_bear_gate(open: bool) -> void:
	if not is_instance_valid(bear_gate) or _bear_gate_requested == open:
		return
	_bear_gate_requested = open
	_refresh_bear_gate()


func bear_gate_is_open() -> bool:
	return _bear_gate_open


func _refresh_bear_gate() -> void:
	if _bear_gate_requested == _bear_gate_open or not is_instance_valid(bear_gate):
		return
	if not _bear_gate_requested and main and not main.guest:
		# A map reset must not trap a player
		# already inside. Wait for the vault and threshold to clear.
		for p: Pet in main.all_pets():
			if is_instance_valid(p) and p.visible:
				var at := bear_gate.to_local(p.global_position)
				if absf(at.x) < 4.4 and at.y < 4.5 and at.y >= -0.5 and at.z > -7.2 and at.z < 0.90:
					if _bear_gate_claim == null:
						_bear_gate_claim = get_tree().create_timer(0.4,false)
						_bear_gate_claim.timeout.connect(func():
							_bear_gate_claim = null
							_refresh_bear_gate())
					return
	_bear_gate_open = _bear_gate_requested
	bear_gate.get_node("ClosedPassage").set_deferred("disabled",_bear_gate_open)
	var panels := bear_gate.get_node("OakGate") as Node3D
	if _bear_gate_slide and _bear_gate_slide.is_valid():
		_bear_gate_slide.kill()
	panels.visible = true
	_bear_gate_slide = create_tween().set_trans(Tween.TRANS_SINE)
	_bear_gate_slide.tween_property(panels,"position:y",-4.15 if _bear_gate_open else 0.0,0.53)
	if _bear_gate_open:
		_bear_gate_slide.tween_callback(panels.hide)


static var _bird: Texture2D

## Ralph's rude little sign: a cartoon fist with one finger up, in a pop-up circle.
static func bird_texture() -> Texture2D:
	if _bird == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var skin := Color(0.45, 0.72, 0.3); var line := Color(0.12, 0.2, 0.08)
		for y in n:
			for x in n:
				var c := Color(0, 0, 0, 0)
				var r := Vector2(x - 32, y - 32).length()
				if r < 31: c = Color(1, 1, 1, 0.92)
				if r >= 29 and r < 31: c = Color(0.85, 0.2, 0.2)
				var fist := x >= 18 and x <= 46 and y >= 30 and y <= 52
				var finger := x >= 28 and x <= 36 and y >= 10 and y <= 32
				var knuckles := y >= 28 and y <= 34 and x >= 18 and x <= 46 and (x < 28 or x > 36)
				if fist or finger or knuckles:
					c = skin
					var edge := (fist and (x == 18 or x == 46 or y == 52)) or (finger and (x == 28 or x == 36 or y == 10)) \
						or (knuckles and y == 28) or (fist and y > 34 and (x == 25 or x == 39) and y < 42)
					if edge: c = line
				img.set_pixel(x, y, c)
		_bird = ImageTexture.create_from_image(img)
	return _bird


static var _heart: Texture2D

static func heart_texture() -> Texture2D:
	if _heart == null:
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var u := (x - n * 0.5) / (n * 0.42); var v := -(y - n * 0.45) / (n * 0.42)
				var f := pow(u * u + v * v - 1.0, 3.0) - u * u * v * v * v
				img.set_pixel(x, y, Color(1.0, 0.35, 0.55, 1.0) if f <= 0.0 else Color(0, 0, 0, 0))
		_heart = ImageTexture.create_from_image(img)
	return _heart
