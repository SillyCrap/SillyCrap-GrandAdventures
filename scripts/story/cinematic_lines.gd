extends RefCounted
## Cutscene narration. Existing narrator beats keep their recorded voice in
## assets/narrator. New cinematic beats live here until the owner records them.
## A missing clip still shows the subtitle; the narrator never borrows another voice.
##
## To add a line:
##   1. Add it to NEW_LINES below.
##   2. Copy the same text into scripts/narrator_lines.gd if it should also play in ordinary travel.
##   3. Run python3 tools/voices/record.py so assets/narrator/<id>.ogg exists.
##   4. Reference the id from a shot in the intro, a story beat, or an attract clip.

const NarratorLines := preload("res://scripts/narrator_lines.gd")

## New cinematic lines. Subtitles are live now. Recordings are still needed.
const NEW_LINES := {
	"cine_intro_ridge": "Before the mountain woke, two small shapes stood on the ridge and pretended they had a plan.",
	"cine_intro_heroes": "Stiffles, the goat. Larry, the llama. One of them had packed snacks. The other had packed opinions.",
	"cine_intro_map": "The old map did not promise treasure. It promised a climb, a storm, and a bear who had taken the honey.",
	"cine_intro_journey": "So they went up. Past the snow, past the weather, and toward the only fire that still felt like home.",
	"cine_beat_climb": "The path went up. Stiffles hopped. Larry complained. The mountain, as usual, did not care.",
	"cine_beat_blizzard": "The blizzard arrived without an invitation. Sensible folk were elsewhere. These two were not sensible.",
	"cine_beat_camp": "A cave, a fire, and one shared blanket. For a little while, the mountain could wait.",
	"cine_beat_summit": "Above the clouds, the summit finally looked close enough to touch. The bear, presumably, disagreed.",
	"cine_beat_sunset": "They sat where the day ran out of mountain. The scarf kept going. The adventure, for tonight, did not.",
	"cine_attract_climb": "Climb anything. Bounce off a friend. The mountain is taller than it looks, and so is the trouble.",
	"cine_attract_storm": "Weather is not decoration. When the blizzard hits, the trail disappears and the jokes get shorter.",
	"cine_attract_camp": "Find a campfire and the climb will wait. Warm hooves, saved progress, and a moment to be ridiculous.",
	"cine_attract_explore": "Honey, map scraps, strange towns, and a llama who can cross a gap by being extremely Larry.",
	"cine_attract_toll": "The dolphin ride costs six gold. Stiffles had zero gold and a great deal of confidence. Mayor Chuanshan arrived to correct the second part.",
	"cine_attract_spicy": "Spicy Jui Jui. Watery eyes, steam from the ears, and one seed with somewhere important to be.",
	"cine_attract_stomp": "Stiffles fell over. Larry, ever helpful, landed on his head. Then again. And again. The narrator has stopped counting.",
}

static func text_for(beat: String) -> String:
	if NEW_LINES.has(beat):
		return String(NEW_LINES[beat])
	if NarratorLines.LINES.has(beat):
		return String(NarratorLines.LINES[beat][0])
	return ""

static func clip_path(beat: String) -> String:
	return "res://assets/narrator/%s.ogg" % beat

static func has_recording(beat: String) -> bool:
	return ResourceLoader.exists(clip_path(beat))

static func missing_recordings() -> PackedStringArray:
	var missing := PackedStringArray()
	for beat: String in NEW_LINES:
		if not has_recording(beat):
			missing.append(beat)
	return missing
