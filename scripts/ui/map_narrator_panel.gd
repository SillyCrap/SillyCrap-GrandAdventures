extends PanelContainer
## Optional local map-side question desk, no background AI or microphone.
## The authentic recorded narrator clip, when applicable, is read through a
## single safe menu voice lane. Additional context always remains text.
const LOCAL_RUNTIME:=preload("res://scripts/story/map_narrator_runtime.gd")
const LOCAL_CONTEXT:=preload("res://scripts/story/map_narrator_context.gd")
const HELP:=preload("res://scripts/map_narrator_help.gd")
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
const UI:=preload("res://scripts/pause_adventure.gd")
const VOICE_KEY:=&"atlas_help_voice_owner"
var main:Node
var slot:=1
var atlas:Control
var question:LineEdit
var ask_button:Button
var setup_button:Button
var answer_label:Label
var status:Label
var quick_buttons:Array[Button]=[]
var voice:AudioStreamPlayer
var last_reply:Dictionary={}
var local_ai
var _ai_serial:=-1
var _ai_owner:=0
var _fallback:Dictionary={}

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel",UI.box(Color("#10252e"),Color("#967b4c"),8,8))
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.follow_focus=true;add_child(scroll)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",7);column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(column)
	var heading:=Label.new();heading.text="ASK THE NARRATOR";heading.add_theme_font_size_override("font_size",19);heading.add_theme_color_override("font_color",UI.HONEY);heading.clip_text=true;column.add_child(heading)
	var note:=UI.note("Ask for a hint, not a shortcut.",15,UI.DIM);column.add_child(note)
	setup_button=Button.new();setup_button.text="Set up local AI";setup_button.custom_minimum_size=Vector2(0,34);setup_button.add_theme_font_size_override("font_size",15);UI.button_style(setup_button,UI.HONEY);column.add_child(setup_button);setup_button.pressed.connect(_open_setup);setup_button.hide()
	for prompt in ["What should I do next?","My active quests","Where am I?","How do map fragments work?"]:
		var b:=Button.new();b.text=prompt;b.clip_text=true;b.add_theme_font_size_override("font_size",16);b.custom_minimum_size=Vector2(0,38);b.alignment=HORIZONTAL_ALIGNMENT_LEFT;UI.button_style(b,UI.TEAL);column.add_child(b);quick_buttons.append(b);b.pressed.connect(ask.bind(prompt))
	var ask_row:=HBoxContainer.new();ask_row.add_theme_constant_override("separation",5);column.add_child(ask_row)
	question=LineEdit.new();question.placeholder_text="Ask about the game…";question.max_length=180;question.custom_minimum_size=Vector2(0,40);question.size_flags_horizontal=Control.SIZE_EXPAND_FILL;question.add_theme_font_size_override("font_size",16);question.clear_button_enabled=true;ask_row.add_child(question)
	question.text_submitted.connect(ask)
	ask_button=Button.new();ask_button.text="Ask";ask_button.custom_minimum_size=Vector2(46,38);ask_button.add_theme_font_size_override("font_size",17);UI.button_style(ask_button,UI.HONEY);ask_row.add_child(ask_button);ask_button.pressed.connect(func():ask(question.text))
	status=UI.note("Type a question or use the quick choices.",13,UI.DIM);column.add_child(status)
	answer_label=UI.note("I can help with what you've discovered or what is already in your journal.",17,Color("#f4e7c9"));answer_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_child(answer_label)
	voice=AudioStreamPlayer.new();voice.bus="Voice";add_child(voice);voice.finished.connect(_release_voice)
	local_ai=LOCAL_RUNTIME.new();add_child(local_ai)
	local_ai.generated.connect(_local_reply);local_ai.failed.connect(_local_failed);local_ai.voice_ready.connect(_local_voice);local_ai.voice_unavailable.connect(_local_voice_unavailable)
	visibility_changed.connect(func():
		if not is_visible_in_tree():_stop_voice();_cancel_ai(true))

func context(host:Node,seat:int,chart:Control)->void:
	if main!=host or slot!=seat:_cancel_ai(true)
	main=host;slot=seat;atlas=chart
	_refresh_setup_action()

func _refresh_setup_action()->void:
	if not is_instance_valid(setup_button) or not is_instance_valid(main):return
	var detector=main.get_node_or_null("LocalAISetupAuto")
	var enabled:bool=SaveGame.get_setting("child_ai_experimental")
	var detected:bool=is_instance_valid(detector) and detector.has_method("selection_ready_now") and detector.selection_ready_now()
	var voices_ready:bool=is_instance_valid(detector) and detector.has_method("voice_files_ready") and detector.voice_files_ready()
	# Explicitly disabled AI never triggers a forced wizard. This visible
	# first-use choice opens the shared setup panel only when pressed.
	setup_button.visible=not enabled or not detected or not voices_ready

func _open_setup()->void:
	if not is_instance_valid(main) or not is_visible_in_tree() or GATE.cinematic(main):return
	var menu=main.menu_for(slot) if main.has_method("menu_for") else null
	if not is_instance_valid(menu):menu=main.get("pause")
	if is_instance_valid(menu) and menu.has_method("show_local_ai_setup") and int(menu.get("by_slot"))==slot:
		_cancel_ai(true);_stop_voice();menu.show_local_ai_setup(slot)
	else:status.text="Local AI setup is not available in this build."

func fit_width(available:float)->void:
	custom_minimum_size.x=clampf(available*.42,132.,350.)

func clear_help()->void:
	_cancel_ai(true)
	_stop_voice()
	last_reply.clear()
	if is_instance_valid(question):question.clear()
	if is_instance_valid(answer_label):answer_label.text="I can help with what you've discovered or what is already in your journal."
	if is_instance_valid(status):status.text="Type a question or use the quick choices."
	hide()

func ask(text:String)->void:
	if not is_visible_in_tree() or not is_instance_valid(main) or text.strip_edges().is_empty():return
	if not GATE.cinematic(main):
		var detector=main.get_node_or_null("LocalAISetupAuto")
		if is_instance_valid(detector) and detector.has_method("authorize_first_ask"):detector.authorize_first_ask()
	_cancel_ai(false)
	_refresh_setup_action()
	_stop_voice()
	question.text=text.left(180)
	_fallback=HELP.answer(main,slot,atlas,text)
	last_reply=_fallback.duplicate(true)
	if SaveGame.get_setting("child_ai_experimental") and is_instance_valid(local_ai):
		var context:=LOCAL_CONTEXT.build(main,slot,atlas,text,_fallback)
		if not context.is_empty():
			_ai_owner=_owner_id()
			if _ai_owner>0:
				answer_label.text="Let me think about that…"
				status.text="Thinking • local AI"
				_ai_serial=local_ai.begin(context,str(SaveGame.get_setting("child_ai_provider")),int(SaveGame.get_setting("child_ai_port")),str(SaveGame.get_setting("child_ai_model")),_can_voice())
				if _ai_serial>=0:return
				_show_fallback("Local AI unavailable. ");return
	_show_fallback("")

func _owner_id()->int:
	if not is_instance_valid(main):return 0
	var row=main.player(slot)
	return row.pet.get_instance_id() if row!=null and is_instance_valid(row.pet) and not row.leaving and not row.remote else 0

func _valid_ai(id:int)->bool:
	return id==_ai_serial and _ai_owner>0 and _owner_id()==_ai_owner and is_visible_in_tree() and SaveGame.get_setting("child_ai_experimental")

func _show_fallback(prefix:String)->void:
	last_reply=_fallback.duplicate(true)
	answer_label.text=String(last_reply.get("text","I don't know that yet."))
	if _play_recorded(last_reply):status.text=prefix+"Recorded narrator hint • related context in text."
	else:status.text=prefix+"Text answer."

func _local_reply(id:int,result:Dictionary)->void:
	if not _valid_ai(id):return
	last_reply=result.duplicate(true)
	last_reply["beat"]="" # Not a prerecorded beat; never label a fresh voice as one.
	answer_label.text=result.text
	status.text="Local AI • preparing original narrator voice" if _can_voice() else "Local AI • text answer"

func _local_failed(id:int,_why:String)->void:
	if not _valid_ai(id):return
	setup_button.show()
	_show_fallback("Local AI unavailable. ")

func _local_voice(id:int,stream:AudioStreamWAV)->void:
	if not _valid_ai(id):return
	if not _can_voice():status.text="Local AI • text answer";return
	main.set_meta(VOICE_KEY,weakref(self))
	voice.stream=stream;voice.play()
	status.text="Local AI • original narrator voice"

func _local_voice_unavailable(id:int)->void:
	if _valid_ai(id):
		status.text="Local AI • text (local narrator voice unavailable)"
		setup_button.show()

func _cancel_ai(shutdown:bool)->void:
	_ai_serial=-1;_ai_owner=0;_fallback.clear()
	if is_instance_valid(local_ai):local_ai.cancel(shutdown)

func _can_voice()->bool:
	if not is_instance_valid(main) or main.get("guest")==true or not get_tree().paused:return false
	if not GATE.quest_narration_ready(main,Game.opening_chapter) or GATE.cinematic(main):return false
	var n=main.get("narrator")
	if not is_instance_valid(n) or not n.speak or not SaveGame.get_setting("narrator") or n._opening_voice_owner!=null or n.clock<n.busy_until or not n.queue.is_empty() or not n.local_queue.is_empty() or (is_instance_valid(n.player) and n.player.playing):return false
	var other=main.get_meta(VOICE_KEY,null) if main.has_meta(VOICE_KEY) else null
	return not (other is WeakRef and is_instance_valid(other.get_ref()) and other.get_ref()!=self)

func _play_recorded(row:Dictionary)->bool:
	var beat:=String(row.get("beat",""))
	if beat.is_empty() or not _can_voice():return false
	var n=main.get("narrator")
	if not n._story_allowed(beat) or not n.LINES.has(beat) or n.LINES[beat][0]!=row.get("quote",""):return false
	var clip:AudioStream=n._clip(beat)
	if clip==null:return false
	main.set_meta(VOICE_KEY,weakref(self));voice.stream=clip;voice.play()
	return true

func _process(_dt:float)->void:
	if _ai_serial>=0 and not _valid_ai(_ai_serial):_cancel_ai(true)
	if not is_instance_valid(voice) or not voice.playing:return
	var n=main.get("narrator") if is_instance_valid(main) else null
	if not is_visible_in_tree() or not get_tree().paused or not is_instance_valid(n) or not n.speak or not SaveGame.get_setting("narrator") or not GATE.quest_narration_ready(main,Game.opening_chapter) or GATE.cinematic(main):
		_stop_voice()
		status.text="Local AI • text answer" if last_reply.has("fact_id") else "Text answer."

func _release_voice()->void:
	if not is_instance_valid(main) or not main.has_meta(VOICE_KEY):return
	var ref=main.get_meta(VOICE_KEY)
	if ref is WeakRef and ref.get_ref()==self:main.remove_meta(VOICE_KEY)

func _stop_voice()->void:
	if is_instance_valid(voice):voice.stop();voice.stream=null
	_release_voice()

func _exit_tree()->void:_cancel_ai(true);_stop_voice()
