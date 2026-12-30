extends RefCounted
## Offline/resident Continue only. The solo companion is not a numbered
## player's save, so use an unused surveyed pad of the *primary* checkpoint,
## never P3's possibly different saved checkpoint.
## A legacy checkpoint alias may preserve an old center many meters from
## its surveyed pads. The raw center offset is not a valid return there.
static func position(game) -> Vector3:
	var original: Vector3 = game.checkpoint + Vector3(-1.5, 0.5, 1.98)
	var key := Vector3i((game.checkpoint * 10.0).round())
	var registry: Dictionary = game.get("_checkpoint_site_pads")
	var pads: Variant = registry.get(key)
	# Keep legacy unsurveyed ordinary behavior, and don't manufacture a
	# streamed physical admission. Certified streamed entry is independent.
	if not pads is PackedVector3Array or pads.size() != game.CHECKPOINT_PADS.size():
		return original
	# Index 2 is precisely the old solo-companion offset on the ordinary
	# five-pad pattern, but now surveyed at the actual current destination.
	return pads[2] if pads[2].is_finite() else original
