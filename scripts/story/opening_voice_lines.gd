extends RefCounted
## One source of truth for the captions and recordings of the approved opening.
## Each row: [voice role, exact visible subtitle]. No musical audio.
const LINES := {
	"father_snow_discovery": ["narrator", "Our two brave adventurers were about to discover that snow wasn't the only thing hiding on this mountain."],
	"daughter_hi_dad": ["daughter", "Hi, Dad!"],
	"father_bear_story": ["narrator", "Ah, the Bear. Now there's a story..."],
	"daughter_short_version": ["daughter", "The short version, Dad."],
	"daughter_help_queen": ["daughter", "Well, we can't just leave her like this, can we?"],
	"father_hero_volunteer": ["narrator", "One volunteered. The other appeared to be reconsidering his life choices."],
	"father_hero_fallback": ["narrator", "Our brave adventurers had a moment to consider their options."],
	"daughter_find_mayor": ["daughter", "Let's find the Mayor."],
	"daughter_up_there": ["daughter", "All the way up there?"],
	"father_reasonable_walk": ["narrator", "It's a perfectly reasonable walk."],
	"daughter_not_walking": ["daughter", "Easy for you to say. You're not walking."],
	"daughter_cave_pots": ["daughter", "There's honey everywhere... but her pots are gone."],
	"daughter_catch_up": ["daughter", "I'll catch up with you later."],
	"father_gate": ["narrator", "They'd driven the creatures out of the snow. In Jade Valley, the Queen Bee had a much stickier problem."],
	"father_daughter": ["narrator", "That's my daughter. Somebody has to do the talking."],
	"father_bear_champion": ["narrator", "Before all this, the Bear was the world boxing champion."],
	"father_bear_ring": ["narrator", "A formidable fellow in that ring. Not a chap you wanted to upset."],
	"father_bear_change": ["narrator", "Then the dimension beasts arrived. And the champion was never quite the same."],
	"father_mayor": ["narrator", "The Queen sent them to Jade Valley's mayor. He wanted a word about the missing honey."],
	"father_cave": ["narrator", "They followed the Queen through the mountains. Finally, the cave where her honey had been kept."],
	"father_ending": ["narrator", "The hunt for the Honey Pots had begun. Stiffles had been hoping for something involving less walking."],
	"daughter_intro": ["daughter", "Hi! I'm his daughter. Stiffles is my favorite. I'll translate."],
	"daughter_queen_generic": ["daughter", "That's as good as a yes."],
	"daughter_queen_stiffles": ["daughter", "He says yes. I know you don't get subtitles for goat."],
	"daughter_queen_larry": ["daughter", "That sniff means yes. Llama subtitles are mostly guessing."],
	"daughter_mayor_generic": ["daughter", "We'll walk there. No dramatic shortcuts."],
	"daughter_mayor_stiffles": ["daughter", "Come on, Stiffles. Walking isn't a fatal condition."],
	"daughter_mayor_larry": ["daughter", "Larry can get there. The trouble is slowing him down."],
	"daughter_cave": ["daughter", "For once, we arrived in one piece."],
	"daughter_intro_conversation": ["daughter", "Hi! I'm his daughter. Stiffles is my favorite. Mind if I join you?"],
	"daughter_queen_pots": ["daughter", "Your Honey Pots? The Bear took them? You need help getting them back, don't you?"],
	"daughter_queen_next": ["daughter", "Jade Valley's mayor might know more. Shall we meet him, then head for the cave?"],
	"daughter_queen_reply_generic": ["daughter", "That looks like a yes to me."],
	"daughter_queen_reply_stiffles": ["daughter", "Well, that looks like a yes. Right, Stiffles?"],
	"daughter_queen_reply_larry": ["daughter", "That sniff feels like a yes. Careful, Larry."],
	"daughter_mayor_conversation": ["daughter", "Ah, Mayor Chuanshan. Snow creatures and stolen honey? That's a rough combination."],
	"daughter_mayor_cave": ["daughter", "So the pots were kept in the Queen's cave. We'll see what we can find. No promises about the mess."],
	"daughter_mayor_hike": ["daughter", "Quite a hike, then."],
	"daughter_cave_missing": ["daughter", "There's still honey flowing here. But the Queen's pots are gone."],
}

static func key_for(speaker: String, line: String) -> String:
	var role := "narrator" if speaker == "Narrator" else ("daughter" if speaker == "Narrator's daughter" else "")
	if role.is_empty():
		return ""
	for id in LINES:
		if LINES[id][0] == role and LINES[id][1] == line:
			return id
	return ""
