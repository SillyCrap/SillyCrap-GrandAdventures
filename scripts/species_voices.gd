extends RefCounted
## Genuine, licensed species-specific calls. No new ambient timers. Selected
## by existing dialogue emotions and gameplay vocal cues; human/narrator,
## dimension guides, Medusa and fantastical slug remain separate.
const BASE := "res://assets/sfx/species/"
const MODELS := {
	"stiffles":"goat", "goat":"goat",
	"larry":"llama", "llama":"llama", "alf":"alpaca",
	"carl":"cow", "belton":"bull", "casey":"horse",
	"cheeks":"chick", "chick":"chick", "walter":"penguin", "penguin":"penguin",
	"ram":"sheep", "ralph":"frog",
	"cat":"cat", "cat_honey":"cat", "cat_frantic":"cat", "thief_cat":"cat", "pirate_cat":"cat",
	"badger":"badger", "gomez":"wolf"
}
const BANKS := {
	"goat":{"talk":["goat_bleat_a","goat_bleat_b","goat_goofy"],
		"happy":["goat_goofy","goat_bleat_a"],"greet":["goat_bleat_a","goat_bleat_b"],
		"surprise":["goat_goofy"],"effort":["goat_bleat_b"]},
	# This is the authentic llama's comic spit burst, not a claimed humming
	# recording. A fuller bank remains a sourcing task, never an alpaca swap.
	"llama":{"talk":["llama_burst"],"surprise":["llama_burst"],"effort":["llama_burst"]},
	"alpaca":{"talk":["alpaca_coo","alpaca_coo_b"],"greet":["alpaca_coo"],"happy":["alpaca_coo_b"],
		"surprise":["alpaca_stutter"],"effort":["alpaca_coo_b"],"grumble":["alpaca_stutter"]},
	"cow":{"talk":["cow_moo","cow_call_native"],"happy":["cow_moo"],"greet":["cow_call_native"],
		"effort":["cow_huff","cow_huff_b"],"surprise":["cow_huff_b"],"grumble":["cow_huff"]},
	"bull":{"talk":["bull_bellow"],"greet":["bull_bellow"],"grumble":["bull_bellow"],
		"effort":["cow_huff_b","cow_huff"],"surprise":["cow_huff_b"]},
	"horse":{"talk":["horse_snort_a","horse_snort_b","horse_call_native"],
		"greet":["horse_call_native"],"happy":["horse_snort_a"],"effort":["horse_snort_c","horse_snort_b"],
		"surprise":["horse_snort_b"],"grumble":["horse_snort_c"]},
	"chick":{"talk":["chick_peeps_a","chick_peeps_b","chick_peeps_c"],
		"greet":["chick_peeps_a"],"happy":["chick_peeps_c"],"effort":["chick_peeps_b"],
		"surprise":["chick_peeps_b"],"grumble":["chick_peeps_c"]},
	"penguin":{"talk":["penguin_call_a","penguin_call_b","penguin_call_c"],"greet":["penguin_call_a"],
		"happy":["penguin_call_c"],"effort":["penguin_call_b"],"surprise":["penguin_call_a"]},
	"sheep":{"talk":["sheep_bleat","sheep_bleat_b"],"greet":["sheep_bleat"],"happy":["sheep_bleat_b"],
		"surprise":["sheep_bleat"],"grumble":["sheep_bleat_b"],"effort":["sheep_bleat"]},
	"frog":{"talk":["frog_croak_a","frog_croak_b","frog_croak_c"],"greet":["frog_croak_a"],
		"happy":["frog_croak_b","frog_croak_c"],"effort":["frog_croak_c"],"surprise":["frog_croak_a"]},
	"cat":{"talk":["cat_chirp","cat_chirp_b"],"greet":["cat_chirp"],"happy":["cat_chirp_b","cat_chirp"],
		"effort":["cat_chirp"],"surprise":["cat_chirp"],"rest":["cat_snore"]},
	"badger":{"talk":["badger_grumble"],"greet":["badger_grumble"],"grumble":["badger_grumble"],
		"effort":["badger_short"],"surprise":["badger_short"]},
	# This source is an authentic recorded pack howl, not a close single
	# wolf huff. Avoid playing a long howl on every impact; no effort bank.
	"wolf":{"talk":["wolf_howl"],"greet":["wolf_howl"]}
}
static var _cache := {}


static func bank_for(model: String, role := "") -> String:
	if role in ["dimension_guide","medusa","narrator","narrator_daughter","narrator_son"]:
		return ""
	return str(MODELS.get(model,""))


static func dialogue_group(emotion: String) -> String:
	match emotion:
		"hearts","sparkle": return "happy"
		"anger": return "grumble"
		"shock","sweat","dizzy": return "surprise"
		"zzz": return "rest"
	return "talk"


static func action_group(event: String) -> String:
	match event:
		"hey","hurt","ow":return "surprise"
		"tap":return "effort"
		"happy","laugh":return "happy"
		"hello":return "greet"
	return ""


static func choices(bank: String, kind: String, dialogue_fallback := false) -> Array:
	var groups: Dictionary = BANKS.get(bank,{})
	var ids: Array = groups.get(kind,[])
	if ids.is_empty() and dialogue_fallback:
		ids = groups.get("talk",[])
	var result: Array = []
	for id in ids:
		var path := BASE+str(id)+".wav"
		if not _cache.has(path) and ResourceLoader.exists(path):
			_cache[path] = load(path)
		var clip: AudioStream = _cache.get(path)
		if clip:result.append(clip)
	return result


static func choose(bank: String, kind: String, dialogue_fallback := false) -> AudioStream:
	var available := choices(bank,kind,dialogue_fallback)
	return available.pick_random() if not available.is_empty() else null
