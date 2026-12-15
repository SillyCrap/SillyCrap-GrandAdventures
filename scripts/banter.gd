extends RefCounted
class_name Banter
## What they say. By character: idle mutterings, things said to you (the player), things said to each other
## (two-line exchanges), comments on what's around them, and reactions to what just happened.
## A bit crude (it's a goat and a llama), never nasty.

const IDLE := {
	"Stiffles": [
		"Snow tastes like cold.", "I licked a lantern once. Ten out of ten.", "My bell's been ringing since birth.",
		"Is it just me or is my butt frozen?", "Bear? What bear? ...oh. THAT bear.", "I could eat this whole mountain.",
		"Who wants to see me head-butt something?", "I'm not lost. The mountain moved.", "Hoof check: all four. Nice.",
		"I've had snow up my nose for an hour.", "Brain freeze. Didn't even eat anything.",
	],
	"Larry": [
		"My scarf is the only thing keeping me alive.", "I've got snow in places snow shouldn't be.",
		"Somebody stop me from farting. ...Too late.", "These goggles are for style. And wind. And farts.",
		"This mountain owes me a hot bath.", "My spit's frozen. That's new.", "I packed six bags. All snacks.",
		"Cold enough to freeze the fluff off a llama.", "I can feel my toes. I wish I couldn't.",
	],
	"Carl": ["Is it cold, or is it just me being this fabulous?", "Moo-ve over, darling.", "These lashes don't curl themselves."],
	"Belton": ["Hmph.", "Stay sharp. Chickens about.", "I don't do hugs. I do punches."],
	"Alf": ["Whoa... the snow is like... sky dandruff, man.", "Chill, dude. Like, literally.", "Every snowflake is a little guy."],
}

const TO_PLAYER := {
	"Stiffles": ["Oi! Thumbs! Less waiting, more climbing!", "You hold that controller like a hoof.",
		"Press X. Go on. Something might explode.", "Are you even watching me?", "Left stick. LEFT. The other left."],
	"Larry": ["Hey you. Yes you. Stop staring at my bum.", "If I fall off this mountain, it's on you.",
		"You call this steering?", "I'm not your pack animal. ...okay I am. Still."],
	"Carl": ["Hey there, handsome player~", "Call me. Moo."],
	"Belton": ["You. Keep up.", "Need a hand? Or a fist?"],
	"Alf": ["You're doing great, man. Probably.", "Whoa, are you, like, controlling me?"],
}

## Two-line exchanges: [who starts, what they say, what the other says back].
const EXCHANGES := [
	["Stiffles", "Larry, do you ever think about cheese?", "Not until right now. Thanks."],
	["Larry", "If you lick that pole, I'm not helping.", "Too late. Help."],
	["Stiffles", "Race you to the top!", "Race you to a nap."],
	["Larry", "Something smells.", "...wasn't me."],
	["Stiffles", "What's that big bear-shaped mountain?", "A bear-shaped problem."],
	["Larry", "Who farted?", "The mountain did."],
	["Stiffles", "Larry, your bags smell like feet.", "They're full of your socks."],
	["Larry", "Goat. Personal space. Look it up.", "I can't read. I'm a goat."],
	["Stiffles", "If we find the honey, can I eat it?", "If we find the honey, you can SMELL it."],
	["Larry", "Your bell is giving me a headache.", "*ding* *ding* *ding*"],
	["Stiffles", "I'm gonna jump on your back again.", "I'm gonna fart on your face again."],
	["Carl", "Stiffles, darling, you've got snow on your horns.", "...thanks?"],
	["Carl", "Larry, those goggles. Mmm.", "Please don't."],
]

## Comments on things nearby: what it is -> lines (anyone can say them).
const SIGHTS := {
	"honey": ["HONEY! Mine. Ours. ...mine.", "Smells better than you do.", "Sticky treasure, dead ahead!"],
	"lantern": ["Pretty lantern. Can I eat it?", "If that lantern falls, I'm blaming the wind."],
	"campfire": ["Ahh. Toasty hooves.", "Warm butt, happy life."],
	"washing": ["Somebody's undies are flapping.", "Whose pants are those? ...asking for a friend."],
	"pagoda": ["That tower's got more hats than you.", "Five roofs. Show-off."],
	"gate": ["Fancy gate. Bet it's for us.", "Through the big red door, then up!"],
	"incense": ["Smells like a fancy grandma.", "Achoo! Incense up my nose."],
	"ice": ["A wall of ice. Somebody head-butt it.", "I can see my reflection. Gorgeous."],
	"boulder": ["That rock's got cracks. Just saying.", "Big rock. Bigger head-butt."],
	"log": ["Too low to walk under. Too lazy to jump over.", "Somebody's going to have to scoot."],
	"chasm": ["That's a long way down.", "Don't look down. ...I looked down."],
	"bear": ["The bear's watching. I can feel it.", "Big furry jerk up there."],
}

## Reactions: what happened -> by character (or "*" for anyone).
const REACT := {
	"bounce": {"Stiffles": ["BOING!", "Thanks for the bum-trampoline!", "Wheee!"], "*": ["Boing!"]},
	"squished": {"Larry": ["OOF! Get off my spine!", "Every. Single. Time.", "I'm a llama, not a trampoline!"], "*": ["Oof!", "Hey!"]},
	"charge": {"Stiffles": ["HEADS UP! Mostly mine!", "CHAAARGE!", "Horns first!"], "*": ["Charge!"]},
	"bonk": {"Stiffles": ["Ow. Rock wins.", "I meant to do that.", "Who put that there?"], "*": ["Ow!"]},
	"glide": {"Larry": ["Brace for gas!", "Superman? More like Superfart.", "Fart, don't fail me now!"], "*": ["Wheee!"]},
	"scoot": {"Larry": ["Bum mode: ENGAGED.", "Chafing... worth it.", "Scoot scoot scoot!"], "*": ["Scooting!"]},
	"knocked": {"Larry": ["OI! Llama abuse!", "Not the face!"], "Stiffles": ["Hey! I'm the one who head-butts!"], "*": ["Ow!"]},
	"honey": {"*": ["Sticky!", "Honey get!", "Into the bag it goes."]},
	"smash": {"Stiffles": ["Smashy smashy!", "Horns of glory!"], "*": ["Smash!"]},
	"fall": {"*": ["This is fine!", "AAAAAAA", "Not again!"]},
	"got_up": {"Stiffles": ["Who moved the ground?", "Still pretty."], "Larry": ["My knees!", "I'm fine. Nobody look."], "*": ["I'm okay!"]},
	"campfire": {"*": ["Ahh, a fire!", "Toasty."]},
	"splat": {"Larry": ["...I meant to stop.", "Wall. Face. Ow."], "*": ["Splat."]},
}


static func pick(table: Dictionary, who: String) -> String:
	var lines: Array = table.get(who, table.get("*", []))
	return lines[randi() % lines.size()] if not lines.is_empty() else ""


static func reaction(kind: String, who: String) -> String:
	if not REACT.has(kind):
		return ""
	return pick(REACT[kind], who)
