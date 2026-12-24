extends RefCounted
## One source of truth for the captions and recordings of the approved opening.
## Each row: [voice role, exact visible subtitle]. No musical audio.
const LINES := {
	"father_gate": ["narrator", "They'd driven the creatures out of the snow. In Jade Valley, the Queen Bee had a much stickier problem."],
	"father_daughter": ["narrator", "That's my daughter. Somebody has to do the talking."],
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
}

static func key_for(speaker: String, line: String) -> String:
	var role := "narrator" if speaker == "Narrator" else ("daughter" if speaker == "Narrator's daughter" else "")
	if role.is_empty():
		return ""
	for id in LINES:
		if LINES[id][0] == role and LINES[id][1] == line:
			return id
	return ""
