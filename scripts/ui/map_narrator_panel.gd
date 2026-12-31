extends PanelContainer
## Optional local map-side question desk, no background AI or microphone.
## The authentic recorded narrator clip, when applicable, is read through a
## single safe menu voice lane. Additional context always remains text.
const HELP:=preload("res://scripts/map_narrator_help.gd")
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
const UI:=preload("res://scripts/pause_adventure.gd")
const VOICE_KEY:=&"atlas_help_voice_owner"
var main:Node
var slot:=1
var atlas:Control
var question:LineEdit
var ask_button:Button
var answer_label:Label
var status:Label
var quick_buttons:Array[Button]=[]
var voice:AudioStreamPlayer
var last_reply:Dictionary={}

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel",UI.box(Color("#10252e"),Color("#967b4c"),8,8))
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.follow_focus=true;add_child(scroll)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",7);column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(column)
	var heading:=Label.new();heading.text="ASK THE NARRATOR";heading.add_theme_font_size_override("font_size",19);heading.add_theme_color_override("font_color",UI.HONEY);heading.clip_text=true;column.add_child(heading)
	var note:=UI.note("Ask for a hint, not a shortcut.",15,UI.DIM);column.add_child(note)
	for prompt in ["What should I do next?","My active quests","Where am I?","How do map fragments work?"]:
		var b:=Button.new();b.text=prompt;b.clip_text=true;b.add_theme_font_size_override("font_size",16);b.custom_minimum_size=Vector2(0,38);b.alignment=HORIZONTAL_ALIGNMENT_LEFT;UI.button_style(b,UI.TEAL);column.add_child(b);quick_buttons.append(b);b.pressed.connect(ask.bind(prompt))
	var ask_row:=HBoxContainer.new();ask_row.add_theme_constant_override("separation",5);column.add_child(ask_row)
	question=LineEdit.new();question.placeholder_text="Ask about the game…";question.max_length=180;question.custom_minimum_size=Vector2(0,40);question.size_flags_horizontal=Control.SIZE_EXPAND_FILL;question.add_theme_font_size_override("font_size",16);question.clear_button_enabled=true;ask_row.add_child(question)
	question.text_submitted.connect(ask)
	ask_button=Button.new();ask_button.text="Ask";ask_button.custom_minimum_size=Vector2(46,38);ask_button.add_theme_font_size_override("font_size",17);UI.button_style(ask_button,UI.HONEY);ask_row.add_child(ask_button);ask_button.pressed.connect(func():ask(question.text))
	status=UI.note("Type a question or use the quick choices.",13,UI.DIM);column.add_child(status)
	answer_label=UI.note("I can help with what you've discovered or what is already in your journal.",17,Color("#f4e7c9"));answer_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_child(answer_label)
	voice=AudioStreamPlayer.new();voice.bus="Voice";add_child(voice);voice.finished.connect(_release_voice)
	visibility_changed.connect(func():
		if not is_visible_in_tree():_stop_voice())

func context(host:Node,seat:int,chart:Control)->void:
	main=host;slot=seat;atlas=chart

func fit_width(available:float)->void:
	custom_minimum_size.x=clampf(available*.42,132.,350.)

func clear_help()->void:
	_stop_voice()
	last_reply.clear()
	if is_instance_valid(question):question.clear()
	if is_instance_valid(answer_label):answer_label.text="I can help with what you've discovered or what is already in your journal."
	if is_instance_valid(status):status.text="Type a question or use the quick choices."
	hide()

func ask(text:String)->void:
	if not is_visible_in_tree() or not is_instance_valid(main):return
	# A new question stops the previous answer; there is no queued replay.
	_stop_voice()
	question.text=text.left(180)
	last_reply=HELP.answer(main,slot,atlas,text)
	answer_label.text=String(last_reply.text)
	if _play_recorded(last_reply):status.text="Recorded narrator hint • related context in text."
	else:status.text="Text answer."

func _play_recorded(row:Dictionary)->bool:
	var beat:=String(row.get("beat",""))
	if beat.is_empty() or not is_instance_valid(main) or main.get("guest")==true or not get_tree().paused:return false
	if not GATE.quest_narration_ready(main,Game.opening_chapter) or GATE.cinematic(main):return false
	# Same real narrator, same settings, same recorded words. Do not
	# interrupt ordinary voice, queued story beats or another menu owner.
	var n=main.get("narrator")
	if not is_instance_valid(n) or not n.speak or not SaveGame.get_setting("narrator") or not n._story_allowed(beat) or n._opening_voice_owner!=null or n.clock<n.busy_until or not n.queue.is_empty() or not n.local_queue.is_empty() or (is_instance_valid(n.player) and n.player.playing):return false
	if not n.LINES.has(beat) or n.LINES[beat][0]!=row.get("quote",""):return false
	var other=main.get_meta(VOICE_KEY,null) if main.has_meta(VOICE_KEY) else null
	if other is WeakRef and is_instance_valid(other.get_ref()) and other.get_ref()!=self:return false
	var clip:AudioStream=n._clip(beat)
	if clip==null:return false
	main.set_meta(VOICE_KEY,weakref(self))
	voice.stream=clip;voice.play()
	return true

func _process(_dt:float)->void:
	if not is_instance_valid(voice) or not voice.playing:return
	var n=main.get("narrator") if is_instance_valid(main) else null
	if not is_visible_in_tree() or not get_tree().paused or not is_instance_valid(n) or not n.speak or not SaveGame.get_setting("narrator") or not GATE.quest_narration_ready(main,Game.opening_chapter) or GATE.cinematic(main):
		_stop_voice()
		status.text="Text answer."

func _release_voice()->void:
	if not is_instance_valid(main) or not main.has_meta(VOICE_KEY):return
	var ref=main.get_meta(VOICE_KEY)
	if ref is WeakRef and ref.get_ref()==self:main.remove_meta(VOICE_KEY)

func _stop_voice()->void:
	if is_instance_valid(voice):voice.stop();voice.stream=null
	_release_voice()

func _exit_tree()->void:_stop_voice()
