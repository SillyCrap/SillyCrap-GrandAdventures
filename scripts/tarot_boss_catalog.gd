extends RefCounted
## Tarot source appearances, not world spawn or unlock logic. Real Medusa is not
## a boss: never reuse/overwrite her regular NPC model or questkeeper script.
const MOLDFANG_ID := "tarot_01_spore_rot_moldfang"
const SERPENT_ID := "tarot_02_venom_coil_serpent_queen"
const WASP_ID := "tarot_03_swarm_blight_queen"
const MODELS := {
	1: {"asset_id": MOLDFANG_ID,
		"title": "Spore Rot Alchemist", "model_name": "Moldfang the Red Panda",
		"path": "res://assets/characters/tarot/tarot_01_spore_rot_moldfang.gltf",
		"role": "tarot_dimension_superboss", "entry_id":"honey_bog_brewers_spur"},
	2: {"asset_id": SERPENT_ID,
		"title": "Venom Coil Medusa", "model_name": "Serpent Queen",
		"path": "res://assets/characters/tarot/tarot_02_venom_coil_serpent_queen.gltf",
		"role": "tarot_dimension_superboss", "entry_id":""},
	3: {"asset_id": WASP_ID,
		"title": "Swarm Blight Queen", "model_name": "The Wasp Queen",
		"path": "res://assets/characters/tarot/tarot_03_swarm_blight_queen.gltf",
		"role": "tarot_dimension_superboss", "entry_id":"queen_cave"}
}
static func source_for(card: int) -> Dictionary:
	return (MODELS.get(card, {}) as Dictionary).duplicate(true)
