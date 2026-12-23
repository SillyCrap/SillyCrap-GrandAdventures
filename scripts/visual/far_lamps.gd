extends RefCounted
## A lamp a long way off lights nothing you can see, but it still counts: phones (and the compatibility renderer) take 32 lamps per view,
## in no particular order. Look across the whole mountain, and the lamps in the room you're standing in could be the ones left out.
## So lamps go out with distance, all of them: a small one from 45 m on, a big one (a lava glow, a beacon) from six times its reach.
## A lamp that says for itself how it fades is left alone.

static func tidy(root: Node) -> int:
	var n := 0
	for l in root.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D or l.distance_fade_enabled: continue
		var reach: float = l.omni_range if l is OmniLight3D else l.spot_range
		l.distance_fade_enabled = true; l.distance_fade_begin = maxf(45.0, reach * 6.0); l.distance_fade_length = maxf(14.0, reach * 1.5); l.distance_fade_shadow = minf(l.distance_fade_begin, 40.0); n += 1
	return n
