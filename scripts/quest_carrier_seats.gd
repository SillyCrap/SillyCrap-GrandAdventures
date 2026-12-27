extends RefCounted
## Character bodies can change or disappear; the controller seat is the saved
## owner. If a split-screen seat is absent the host can still finish the job.

static func read_slot(value) -> int:
	if (value is int or value is float) and value >= 1 and value <= 5 and value == int(value):
		return int(value)
	return 1


## One actual controlled host Pet, matching its current seat and (for
## remote seats) an authenticated peer. Freshness is needed for actions,
## not carrying props while a controller briefly pauses.
static func eligible(main,pet:Pet,fresh:=false)->bool:
	if not is_instance_valid(main) or main.get("guest")==true or not is_instance_valid(pet) or not pet.controlled or pet.puppet or pet.fainted or pet.death_active or pet.roster_dormant or pet.bubble_visit!=null:return false
	for pl in main.players:
		if pl.pet!=pet or pl.leaving:continue
		var wallet=pet.get_node_or_null("/root/Game")
		if is_instance_valid(wallet) and wallet.has_method("wallet_owner") and wallet.wallet_owner(pet)!=pl.slot:return false
		if fresh and pet.menu_input_blocked:return false
		if not pl.remote:return true
		var net=main.get("net")
		return is_instance_valid(net) and net.has_method("quest_remote_owner") and net.quest_remote_owner(pl.slot,pet) and (not fresh or net.snow_remote_ready(pl.slot))
	return false

static func owner(main, pet: Pet) -> int:
	if not eligible(main,pet):return 0
	for pl in main.players:
		if pl.pet == pet:return read_slot(pl.slot)
	return 0

static func pet_for(main, slot: int, fallback:=true) -> Pet:
	var preferred = main.player(slot)
	if preferred and eligible(main,preferred.pet):return preferred.pet
	if fallback:
		for pl in main.players:
			if not pl.remote and eligible(main,pl.pet):return pl.pet
	return null


static func free_prop(prop) -> void:
	if not is_instance_valid(prop):
		return
	if prop.get_parent():
		prop.get_parent().remove_child(prop)
	prop.queue_free()
