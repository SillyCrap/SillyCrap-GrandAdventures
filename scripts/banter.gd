extends RefCounted
class_name Banter
## What they say. By character: idle mutterings, things said to you (the player), things said to each other
## (two-line exchanges), comments on what's around them, and reactions to what just happened.
## A bit crude (it's a goat and a llama), never nasty.

const IDLE := {
	"Stiffles": [
		"*yaaawn*", "Wake me when we're at the top.", "Snow's comfy. I'll just... lie here.", "Climbing is so... uphill.",
		"Head-butt something? ...Eh. Later.", "Five more minutes.", "My bell's too heavy to ring. *ding*... ugh.",
		"Is there a lift? There should be a lift.", "I'm not lazy. I'm conserving goat.", "Wake me up when there's honey.",
		"Mmm... nap o'clock.",
	],
	"Larry": [
		"C'mon c'mon c'mon!", "Race ya! Go! GO!", "Last one up's a frozen goat!", "Faster! I'm freezing standing still!",
		"Zoom! Bags and all!", "Why walk when you can SPRINT?", "Hurry hurry hurry!", "Already done. Waiting on you.",
		"Gotta go fast! Gotta go fast!",
	],
	"Carl": ["Is it cold, or is it just me being this fabulous?", "Moo-ve over, darling.", "These lashes don't curl themselves."],
	"Belton": ["Hmph.", "Stay sharp. Chickens about.", "I don't do hugs. I do punches."],
	"Alf": ["Whoa... the snow is like... sky dandruff, man.", "Chill, dude. Like, literally.", "Every snowflake is a little guy."],
}

const TO_PLAYER := {
	"Stiffles": ["You do the climbing. I'll do the... watching.", "Press X if you want. I'm resting.",
		"Could you, like... carry me?", "No rush. Seriously. Never rush.", "Mmh. Wake me at the summit."],
	"Larry": ["Faster, thumbs! FASTER!", "Hold forward! Never let go!", "Less looking, more running!",
		"You call that speed? I call that a stroll!"],
	"Carl": ["Hey there, handsome player~", "Call me. Moo."],
	"Belton": ["You. Keep up.", "Need a hand? Or a fist?"],
	"Alf": ["You're doing great, man. Probably.", "Whoa, are you, like, controlling me?"],
}

## Two-line exchanges: [who starts, what they say, what the other says back].
const EXCHANGES := [
	["Stiffles", "Larry, do you ever think about cheese?", "Not until right now. Thanks."],
	["Larry", "If you lick that pole, I'm not helping.", "Too late. Help."],
	["Larry", "Race you to the top!", "...race you to a nap."],
	["Larry", "Something smells.", "...wasn't me."],
	["Stiffles", "What's that big bear-shaped mountain?", "A bear-shaped problem."],
	["Larry", "Who farted?", "The mountain did."],
	["Stiffles", "Larry, your bags smell like feet.", "They're full of your socks."],
	["Larry", "Goat. Personal space. Look it up.", "I can't read. I'm a goat."],
	["Stiffles", "If we find the honey, can I eat it... lying down?", "Grab it and GO, goat!"],
	["Larry", "Your bell is giving me a headache.", "*ding* *ding* *ding*"],
	["Larry", "Hurry UP, goat!", "I am hurrying. On the inside."],
	["Carl", "Stiffles, darling, you've got snow on your horns.", "...thanks?"],
	["Carl", "Larry, those goggles. Mmm.", "Please don't."],
]

## Comments on things nearby: what it is -> lines (anyone can say them).
const SIGHTS := {
	"honey": ["HONEY! Mine. Ours. ...mine.", "Smells better than you do.", "Sticky treasure, dead ahead!"],
	"lantern": ["Pretty lantern. Can I eat it?", "If that lantern falls, I'm blaming the wind."],
	"campfire": ["Ahh. Toasty hooves.", "Warm butt, happy life."],
	"washing": ["Somebody's undies are flapping.", "Whose pants are those? ...asking for a friend."],
	"pagoda": ["That tower's got more hats than you.", "All those roofs. Show-off."],
	"gate": ["Fancy gate. Bet it's for us.", "In one end, out the other. Like my lunch."],
	"tavern": ["Is that tavern leaning, or am I?", "Even the house is tipsy. Good old Casey.", "I can smell the hooch from here."],
	"pond": ["Ice! Walk like a penguin.", "Last one across is a snowman."],
	"bridge": ["Look at the hump on that. No offence, Larry.", "Up, over, and don't look at the fish."],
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
	"charge": {"Stiffles": ["Fine. FINE. Chaaarge.", "Ugh... horns first, I guess.", "This better be worth it."], "*": ["Charge!"]},
	"bonk": {"Stiffles": ["Ow. Rock wins.", "I meant to do that.", "Who put that there?"], "*": ["Ow!"]},
	"glide": {"Larry": ["Brace for gas!", "Superman? More like Superfart.", "Fart, don't fail me now!"], "*": ["Wheee!"]},
	"scoot": {"Larry": ["Bum mode: ENGAGED!", "Scoot scoot scoot scoot!", "Zero to sixty, bum first!"], "*": ["Scooting!"]},
	"knocked": {"Larry": ["OI! Llama abuse!", "Not the face!"], "Stiffles": ["Hey! I'm the one who head-butts!"], "*": ["Ow!"]},
	"doored": {"Stiffles": ["That door head-butted ME.", "Respect.", "Rude."], "Larry": ["Who trained that door?!", "Right in the hat!"], "*": ["Ow! Stupid door!"]},
	"dived": {"Larry": ["Coming THROUGH!", "Knock knock!"], "Stiffles": ["I was too lazy for the door.", "Glass. Everywhere. Worth it."], "*": ["Woohoo!"]},
	"honey": {"*": ["Sticky!", "Honey get!", "Into the bag it goes."]},
	"smash": {"Stiffles": ["Smashy smashy!", "Horns of glory!"], "*": ["Smash!"]},
	"fall": {"*": ["This is fine!", "AAAAAAA", "Not again!"]},
	"got_up": {"Stiffles": ["...I'll just stay down here, actually.", "Ugh. Up. Fine."], "Larry": ["I'm up! I'm up! Let's go!", "Shake it off! Go go go!"], "*": ["I'm okay!"]},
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
