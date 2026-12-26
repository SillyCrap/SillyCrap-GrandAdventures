extends RefCounted
## Local, real-world interaction bridge for the existing TarotChain. It is
## not the weather shop, a dev cheat, or a portal. No next card / pot grant.
const CHAIN := preload("res://scripts/tarot_chain.gd")
const REACH := 3.4

static func pending_card(main, medusa: Node3D, pet: Node3D) -> int:
	if not is_instance_valid(main) or not main.is_inside_tree() or not main.is_playing() or main.guest or (main.net and main.net.mode!=NetCoop.Mode.OFF):return 0
	if not is_instance_valid(medusa) or not medusa is Npc or medusa.role!="medusa" or medusa.char_name!="Medusa" or medusa.puppet or medusa.hidden_for_player:return 0
	if not is_instance_valid(main.folk) or medusa.folk!=main.folk or main.folk.by_name.get("Medusa")!=medusa:return 0
	if not is_instance_valid(main.level) or not is_instance_valid(main.level.hollow) or not main.level.hollow is MedusaHollow or main.level.hollow.get_parent()!=main.level:return 0
	var hollow:MedusaHollow=main.level.hollow
	if medusa.home.distance_to(hollow.home)>.06 or medusa.global_position.distance_to(hollow.home)>3.0:return 0
	if not is_instance_valid(pet) or not pet is Pet or not pet.visible or not pet.controlled or not pet.can_return_to_checkpoint() or pet.menu_input_blocked or pet.has_meta("dev_encounter_practice"):return 0
	if main.get("in_cutscene")==true or (main.has_method("menu_for") and main.menu_for(Game.wallet_owner(pet))!=null):return 0
	if not pet.global_position.is_finite() or pet.global_position.distance_to(medusa.global_position)>REACH:return 0
	var slot:int=Game.wallet_owner(pet)
	var seat=main.player(slot)
	if slot<1 or seat==null or seat.pet!=pet or seat.slot!=slot or seat.remote or seat.leaving:return 0
	var entry:Dictionary=Game.tarot_progression.state(slot)
	var card:int=int(entry.get("card",0))
	if card==CHAIN.FIRST or entry.get("phase","")!=CHAIN.PHASE_FOUND or card not in Game.tarot_for(slot):return 0
	return card

static func consume_interact(main, medusa: Node3D, pet: Node3D) -> int:
	var card:=pending_card(main,medusa,pet)
	if card<=0 or card==2:return 0 # Next battle held for first-mansion playtest; no spend or activation.
	var slot:int=Game.wallet_owner(pet)
	var pressed:float=pet.last_interact_t
	var key: String="paid_at_"+str(slot)
	# Share the weather shop's input watermark. This press cannot buy weather
	# as well as activate a card, even on the following physics frame.
	var age:float=pet.power_t-pressed
	if not is_finite(pressed) or not is_finite(age) or age<0. or age>=.25 or pressed<=float(medusa.extra.get(key,-1.)):return 0
	medusa.extra[key]=pressed
	if not Game.tarot_progression.activate(slot,card,CHAIN.ACTIVATION_SOURCE,Game):return 0
	return card
