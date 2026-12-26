extends RefCounted
## A single visual identity driven by the real active P1 dimension context.
## Owning a Tarot card, previewing cheats, visiting a town or P2's encounter
## never selects the son. Doc/Marty will call the same policy only when a
## real authoritative dimension quest implementation exists.
const DAUGHTER := "daughter"
const SON := "son"

static func desired_for(main,game)->String:
	if not is_instance_valid(main) or not is_instance_valid(game) or not main.is_playing() or main.guest:
		return DAUGHTER
	var seat=main.player(1)
	if seat==null or seat.slot!=1 or seat.remote or seat.leaving or not is_instance_valid(seat.pet) or game.wallet_owner(seat.pet)!=1:
		return DAUGHTER
	var chain=game.tarot_progression
	if chain!=null and chain.has_method("active_encounter_card") and chain.active_encounter_card(1)>0:
		return SON
	# There is no live Doc/Marty quest authority in the current source.
	# Do not infer one from a pickup or journal preview. The mansion’s owner-
	# approved alternating cosmetic glitch is handled on the one live actor,
	# not by granting an active dimension quest.
	return DAUGHTER
