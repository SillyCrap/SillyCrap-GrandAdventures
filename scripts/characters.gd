extends RefCounted
class_name Characters
## Who each player is. Player 1 is always Stiffles, player 2 Larry, then the rest of the gang.
## kit "goat": high jump + a second jump, X head-butts (smashes ice).  kit "llama": fastest runner, X fart-glides.
## Carl, Belton and Alf borrow Larry's and Stiffles' bodies (tinted) until their own models are made.
## (Cheeks and his chicks, and the honey-thief cats, aren't players: they're trouble.)

const ALL := [
	{"name": "Stiffles", "model": "stiffles", "kit": "goat", "tint": Color(1, 1, 1), "color": Color(0.95, 0.75, 0.3)},
	{"name": "Larry", "model": "larry", "kit": "llama", "tint": Color(1, 1, 1), "color": Color(0.85, 0.25, 0.25)},
	{"name": "Carl", "model": "larry", "kit": "llama", "tint": Color(1.0, 0.86, 0.72), "color": Color(0.35, 0.55, 0.95)},
	{"name": "Belton", "model": "stiffles", "kit": "goat", "tint": Color(0.62, 0.32, 0.24), "color": Color(0.55, 0.3, 0.2)},
	{"name": "Alf", "model": "larry", "kit": "llama", "tint": Color(1.0, 0.95, 0.85), "color": Color(0.7, 0.4, 0.95)},
]
const MAX_PLAYERS := 5


static func of(slot: int) -> Dictionary:
	return ALL[clampi(slot - 1, 0, ALL.size() - 1)]
