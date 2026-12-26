extends RefCounted
## Authority-bound connector for future actual arena/collision adapter. It is
## not called by UI, cheats, existing NPCs or live levels. #2 is blocked until
## the approved chain receives a real entrance. No gameplay reward amount.
const BATTLE := preload("res://scripts/tarot_boss_battle.gd")
var _main: Node
var _actor: Node
var _game: Node
var _slot := 0
var _card := 0
var _battle
var _reported := false
var _chain
var _token := 0

func _same_encounter() -> bool:
	return is_instance_valid(_game) and _game.tarot_progression==_chain and _token>0 and _chain.encounter_token(_slot,_card)==_token

func _can_control() -> bool:
	if not is_instance_valid(_main) or not _main.is_inside_tree() or _main.get("guest")!=false or not _main.has_method("is_playing") or not _main.is_playing():
		return false
	if not is_instance_valid(_actor) or not _actor is Pet or not is_instance_valid(_game) or not _main.has_method("player"):
		return false
	var owner=_main.player(_slot)
	return owner!=null and owner.slot==_slot and owner.pet==_actor and not owner.leaving and (not owner.remote or _remote_owner(_main,_slot,_actor)) and _game.wallet_owner(_actor)==_slot and _same_encounter()

static func _remote_owner(main:Node,slot:int,actor:Node)->bool:
	var net=main.get("net")
	return is_instance_valid(net) and net.has_method("tarot_remote_owner") and net.tarot_remote_owner(slot,actor)

func identity()->int:return _token

func begin(main: Node, slot: int, card: int, entrance: String) -> bool:
	if _battle!=null or not is_instance_valid(main) or not main.is_inside_tree() or main.get("guest")!=false or not main.has_method("player") or not main.has_method("is_playing") or not main.is_playing():
		return false
	var game:=main.get_node_or_null("/root/Game")
	if game==null or not game.has_method("wallet_owner"):
		return false
	var owner=main.player(slot)
	if owner==null or owner.slot!=slot or owner.leaving:return false
	if owner.remote and not _remote_owner(main,slot,owner.pet):return false
	var actor: Node=owner.pet
	if not is_instance_valid(actor) or not actor is Pet or game.wallet_owner(actor)!=slot:
		return false
	var battle=BATTLE.new()
	if not battle.configure(card) or not game.tarot_progression.start_encounter(slot,card,entrance,game):
		return false
	_main=main
	_actor=actor
	_game=game
	_slot=slot
	_card=card
	_battle=battle
	_chain=game.tarot_progression
	_token=_chain.encounter_token(slot,card)
	_reported=false
	return true

## The same authority-bound battle model drives the production actor's
## presentation. The connector alone reports and seals verified victory.
func battle_model():
	return _battle

func snapshot() -> Dictionary:
	if _battle==null:return {}
	return _battle.snapshot()

func step(delta: float, observation: Dictionary) -> Array[Dictionary]:
	if _battle==null:return []
	if not _can_control():
		abandon()
		return []
	return _battle.step(delta,observation)

## Call only from a verified local collision/hitbox event, never player UI or
## a remote request. The seat identity is rechecked on every hit.
func hit_from_authoritative_collision(source: Node, damage: float) -> bool:
	if _battle==null:return false
	if not _can_control():
		abandon()
		return false
	if source!=_actor or _reported:return false
	var defeated: bool=_battle.receive_verified_hit(damage)
	if defeated:
		_reported=_chain.encounter_defeated(_slot,_card)
		if not _reported:abandon()
	return _reported

## Actual boss defeat and seal are separate; the chain's existing guarded
## transaction remains sole owner of the next card and pot entitlement.
func seal(source: Node) -> bool:
	if _battle==null:return false
	if not _can_control():
		abandon()
		return false
	if source!=_actor or not _reported or _battle.snapshot().phase!=BATTLE.DEFEATED:
		return false
	if not _chain.seal(_slot,_card,_game):return false
	_clear()
	return true

func abandon() -> void:
	if _battle!=null:
		_battle.abort()
		if _same_encounter():
			_chain.abandon_encounter(_slot)
	_clear()

func _clear() -> void:
	_main=null
	_actor=null
	_game=null
	_slot=0
	_card=0
	_battle=null
	_chain=null
	_token=0
	_reported=false
