extends RefCounted
## Independent per-seat progression, only called by an authoritative quest/boss.
## Runtime fight/defeat are ephemeral: reload never restores an active victory.
## Pot entitlement is one unique claim per sealed boss; exact quantities are a
## future design decision, not an award of ordinary honey or a final gate.
const FIRST := 1
const FIRST_SOURCE := "rider_waite"
const ACTIVATION_SOURCE := "medusas_hollow"
const FIRST_ENTRANCE := "rider_waite"
const AVAILABLE_ENCOUNTERS := {1: FIRST_ENTRANCE}
const AVAILABLE_NEXT := {1: 2}
const SEATS := 5
const PHASE_FOUND := "found"
const PHASE_ACTIVATED := "activated"
const PHASE_DROPPED := "dropped"
var _entries: Dictionary = {}
var _encounters: Dictionary = {}
# Runtime identity survives reset/restore monotonicity, never save it.
var _encounter_serial := 0

func _valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SEATS

func state(slot: int) -> Dictionary:
	return (_entries.get(slot, {}) as Dictionary).duplicate(true)

func reset() -> void:
	_entries.clear()
	_encounters.clear()

func find_first(slot: int, source: String, game) -> bool:
	if not _valid_slot(slot) or source != FIRST_SOURCE or _entries.has(slot):
		return false
	if FIRST not in game.tarot_for(slot) and not game.award_tarot(slot, FIRST):
		return false
	_entries[slot] = {"card": FIRST, "phase": PHASE_FOUND, "sealed": []}
	return true

func activate(slot: int, card: int, source: String, game) -> bool:
	var entry := state(slot)
	if entry.is_empty() or card != entry.card or source != (FIRST_SOURCE if card==FIRST else ACTIVATION_SOURCE):
		return false
	if entry.phase != PHASE_FOUND or card not in game.tarot_for(slot):
		return false
	entry.phase = PHASE_ACTIVATED
	_entries[slot] = entry
	return true

## Death removes only the unsealed first key. A dropped card is still
## an unfinished mansion objective, not a lost or completed quest.
func drop_first(slot:int,game,local:=Vector2(0,-10))->bool:
	var entry:=state(slot)
	if entry.get("card")!=FIRST or entry.get("phase")!=PHASE_ACTIVATED or not entry.sealed.is_empty():return false
	if not game.drop_mansion_tarot(slot):return false
	entry.phase=PHASE_DROPPED
	entry["drop"]=[local.x,local.y] if local.is_finite() and absf(local.x)<=16.5 and absf(local.y)<=17.5 else [0.,-10.]
	_entries[slot]=entry
	_encounters.erase(slot)
	return true

func reclaim_first(slot:int,source:String,game)->bool:
	var entry:=state(slot)
	if source!=FIRST_SOURCE or entry.get("card")!=FIRST or entry.get("phase")!=PHASE_DROPPED:return false
	if FIRST not in game.tarot_for(slot) and not game.award_tarot(slot,FIRST):return false
	entry.phase=PHASE_ACTIVATED
	entry.erase("drop")
	_entries[slot]=entry
	return true

func start_encounter(slot: int, card: int, entrance: String, game) -> bool:
	var entry := state(slot)
	if entry.is_empty() or card != entry.card or entry.phase != PHASE_ACTIVATED:
		return false
	if card not in game.tarot_for(slot) or not AVAILABLE_ENCOUNTERS.has(card):
		return false
	if entrance != AVAILABLE_ENCOUNTERS[card] or _encounters.has(slot):
		return false
	_encounter_serial+=1
	_encounters[slot] = {"card": card, "defeated": false, "token": _encounter_serial}
	return true

## Generation check for an authority-bound arena adapter. Old callbacks must
## not mutate a newly started fight for the same seat/card after reset.
func encounter_token(slot: int, card: int) -> int:
	var current: Dictionary = _encounters.get(slot,{})
	if current.is_empty() or current.card!=card:return 0
	return current.token

## Read-only live dimension context for the one narrator-child identity.
## Defeated-but-unsealed remains inside the active encounter. Saving/restoring,
## abandonment and sealing clear it; inventory/cheat previews cannot set it.
func active_encounter_card(slot: int) -> int:
	var encounter:Dictionary = _encounters.get(slot,{})
	var entry:Dictionary = _entries.get(slot,{})
	if encounter.is_empty() or entry.is_empty() or entry.get("phase")!=PHASE_ACTIVATED:
		return 0
	var card:int = int(encounter.get("card",0))
	return card if entry.get("card")==card and card>0 and int(encounter.get("token",0))>0 else 0

func encounter_defeated(slot: int, card: int) -> bool:
	var encounter: Dictionary = _encounters.get(slot, {})
	if encounter.is_empty() or encounter.card != card or encounter.defeated:
		return false
	encounter.defeated = true
	return true

func abandon_encounter(slot: int) -> void:
	_encounters.erase(slot)

func seal(slot: int, card: int, game) -> bool:
	var entry := state(slot)
	var encounter: Dictionary = _encounters.get(slot, {})
	if entry.is_empty() or encounter.is_empty() or entry.card != card:
		return false
	if encounter.card != card or not encounter.defeated or card in entry.sealed:
		return false
	# Later numbered keys and the final -1 need real source and encounters.
	# No generic +1, no fabricated 16, and no silent skipping the gap.
	if not AVAILABLE_NEXT.has(card):
		return false
	var next: int = AVAILABLE_NEXT[card]
	if next not in game.tarot_for(slot) and not game.award_tarot(slot, next):
		return false
	entry.sealed.append(card)
	entry.card = next
	entry.phase = PHASE_FOUND
	_entries[slot] = entry
	_encounters.erase(slot)
	return true

func required_pot_entitlements(slot: int) -> Array:
	return state(slot).get("sealed", []).duplicate()

func save_state() -> Dictionary:
	var result := {}
	for slot in range(1, SEATS+1):
		if _entries.has(slot):
			result[str(slot)] = state(slot)
	return result

func restore(data: Variant, game) -> void:
	reset()
	if not data is Dictionary:
		return
	for slot in range(1, SEATS+1):
		var entry: Variant = data.get(str(slot), null)
		if not entry is Dictionary:
			continue
		var card: Variant = entry.get("card")
		var phase: Variant = entry.get("phase")
		var sealed: Variant = entry.get("sealed")
		if card != 1 and card != 2:
			continue
		if not (card is int or card is float) or not (phase == PHASE_FOUND or phase == PHASE_ACTIVATED or (card==FIRST and phase==PHASE_DROPPED)):
			continue
		if not sealed is Array or (phase!=PHASE_DROPPED and int(card) not in game.tarot_for(slot)):
			continue
		# Only the implemented first encounter can have been sealed.
		if int(card) == FIRST and not sealed.is_empty():
			continue
		if int(card) == 2 and (sealed.size() != 1 or not (sealed[0] is int or sealed[0] is float) or float(sealed[0]) != 1.0 or FIRST not in game.tarot_for(slot)):
			continue
		_entries[slot] = {"card": int(card), "phase": phase, "sealed": [1] if int(card)==2 else []}
		if phase==PHASE_DROPPED:
			if FIRST in game.tarot_for(slot):game.drop_mansion_tarot(slot)
			var at:Variant=entry.get("drop",[0.,-10.])
			if not at is Array or at.size()!=2 or not (at[0] is int or at[0] is float) or not (at[1] is int or at[1] is float) or not is_finite(float(at[0])) or not is_finite(float(at[1])) or absf(float(at[0]))>16.5 or absf(float(at[1]))>17.5:at=[0.,-10.]
			_entries[slot]["drop"]=[float(at[0]),float(at[1])]
