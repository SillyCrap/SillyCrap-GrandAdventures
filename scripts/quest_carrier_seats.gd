extends RefCounted
## Character bodies can change or disappear; the controller seat is the saved
## owner. If a split-screen seat is absent the host can still finish the job.

static func read_slot(value) -> int:
	if (value is int or value is float) and value >= 1 and value <= 5 and value == int(value):
		return int(value)
	return 1


static func owner(main, pet: Pet) -> int:
	for pl in main.players:
		if pl.pet == pet:
			return read_slot(pl.slot)
	return 1


static func pet_for(main, slot: int) -> Pet:
	var preferred = main.player(slot)
	if preferred and not preferred.leaving and is_instance_valid(preferred.pet) and preferred.pet.controlled:
		return preferred.pet
	for pl in main.players:
		if not pl.remote and not pl.leaving and is_instance_valid(pl.pet) and pl.pet.controlled:
			return pl.pet
	return null


static func free_prop(prop) -> void:
	if not is_instance_valid(prop):
		return
	if prop.get_parent():
		prop.get_parent().remove_child(prop)
	prop.queue_free()
