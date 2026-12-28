extends RefCounted
## Read-only selected-save arrival intent. Coordinates are not permission to
## spawn: a streaming caller must request/certify the actual physical cells.
## Never use atlas pins as checkpoints or mutate Game during title selection.
const MIGRATION := preload("res://scripts/chick_camp_landform.gd")
const SHRINE_MIGRATION:=preload("res://scripts/world/goat_shrine_checkpoint_migration.gd")


## Explicit ID only, never the current active slot by implication and never
## an arbitrary path. Use the same SaveGame record parser as actual Load.
static func selected(slot_id: String, seats: Variant, game,
		fallback_primary: Vector3 = Vector3.INF,
		surveyed_pads: Dictionary = {}) -> Dictionary:
	var path: String
	if slot_id == SaveGame.LEGACY_SLOT:
		path = SaveGame.SAVE
	elif SaveGame._valid_id(slot_id):
		path = SaveGame._slot_path(slot_id)
	else:
		return _failure("invalid_save_id")
	var before := FileAccess.get_sha256(path)
	if before.is_empty(): return _failure("unreadable_or_empty_save")
	var progress: Variant
	if slot_id == SaveGame.LEGACY_SLOT:
		progress = SaveGame._read_json(path)
	else:
		progress = SaveGame._slot_record(slot_id).get("progress")
	if not progress is Dictionary:
		return _failure("unreadable_or_empty_save")
	var after := FileAccess.get_sha256(path)
	if before!=after: return _failure("save_changed_during_preview")
	var result := from_progress(progress,seats,game,fallback_primary,surveyed_pads)
	if result.ok:
		result.slot_id = slot_id
		result.save_sha256 = after # re-preview/compare just before dispatch
	return result


## Pure metadata preview of already-read progress. A caller may pass an
## audited sidecar pad table before the world exists. If no table is passed,
## inspect Game's existing registered pads without modifying them.
static func from_progress(progress: Dictionary, seats: Variant, game,
		fallback_primary: Vector3 = Vector3.INF,
		surveyed_pads: Dictionary = {}) -> Dictionary:
	if not is_instance_valid(game): return _failure("game_unavailable")
	if not seats is Array and not seats is PackedInt32Array:
		return _failure("invalid_seats")
	if seats.is_empty(): return _failure("invalid_seats")
	var offsets: Array = game.CHECKPOINT_PADS
	var chosen: Array[int] = []
	for seat: Variant in seats:
		if not seat is int or seat < 1 or seat > offsets.size() or chosen.has(seat):
			return _failure("invalid_seats")
		chosen.append(seat)
	var host := _parse(progress.get("checkpoint"))
	var host_source := "stored_primary"
	if host.is_finite():
		host = SHRINE_MIGRATION.migrate_checkpoint(MIGRATION.migrate_checkpoint(host))
	elif fallback_primary.is_finite():
		# Game.restore_checkpoints keeps the caller's current default when
		# a legacy/malformed primary is missing. That default must be an
		# explicit audited candidate; do not silently guess Lantern Town.
		host = fallback_primary
		host_source = "explicit_default"
	else:
		return _failure("primary_checkpoint_unavailable")
	var secondary: Variant = progress.get("seat_checkpoints")
	var registry: Dictionary = surveyed_pads
	if registry.is_empty():
		var current: Variant = game.get("_checkpoint_site_pads")
		if current is Dictionary: registry = current
	var rows: Array[Dictionary] = []
	var candidate_positions := PackedVector3Array()
	var surveyed_count := 0
	for seat: int in chosen:
		var center := host
		var source := host_source if seat == 1 else "inherited_primary"
		if seat > 1 and secondary is Dictionary:
			var local := _parse(secondary.get(str(seat)))
			if local.is_finite():
				center = SHRINE_MIGRATION.migrate_checkpoint(MIGRATION.migrate_checkpoint(local))
				source = "stored_seat"
		# This key exactly matches Game.checkpoint_spawn_for() and its migrated
		# historical pad aliases; preserve the full Y coordinate for strata.
		# The actual decimeter Vector3i registry cannot encode arbitrary
		# astronomic but finite corrupt-save coordinates without overflow.
		if center.abs().x>214748000.0 or center.abs().y>214748000.0 or center.abs().z>214748000.0:
			return _failure("checkpoint_key_out_of_range")
		var alias := Vector3i((center*10.0).round())
		var point: Vector3
		var has_survey := registry.has(alias)
		if has_survey:
			var pads: Variant = registry[alias]
			if not pads is PackedVector3Array and not pads is Array:
				return _failure("malformed_pad_registry")
			if pads.size()!=offsets.size(): return _failure("malformed_pad_registry")
			for pad: Variant in pads:
				if not pad is Vector3 or not pad.is_finite() or pad.distance_to(center)>10.0:
					return _failure("malformed_pad_registry")
			point = pads[seat-1]
			surveyed_count += 1
		else:
			# This mirrors Game's fallback coordinate only. No assurance
			# of ground, headroom or cell residency: require new physical
			# survey/certification before using it for streamed admission.
			point = center + offsets[seat-1]
		rows.append({"seat":seat,"checkpoint_center":center,"pad_candidate":point,
			"center_key":alias,"source":source,"has_survey":has_survey,
			"requires_physical_admission":true})
		candidate_positions.append(point)
	return {"ok":true,"rows":rows,"candidate_positions":candidate_positions,
		"all_have_survey":surveyed_count==rows.size(),"requires_physical_admission":true}


static func _parse(value: Variant) -> Vector3:
	if not value is Array or value.size()!=3: return Vector3.INF
	for component: Variant in value:
		if not component is float and not component is int: return Vector3.INF
	var point := Vector3(float(value[0]),float(value[1]),float(value[2]))
	return point if point.is_finite() else Vector3.INF


static func _failure(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason,"rows":[],"candidate_positions":PackedVector3Array(),
		"all_have_survey":false,"requires_physical_admission":true}
