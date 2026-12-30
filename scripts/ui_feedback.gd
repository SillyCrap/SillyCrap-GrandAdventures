extends RefCounted
## Quiet, nonspatial, tactile feedback on the existing Sound Effects bus.
## A single small player per kind lives under the existing Sfx autoload;
## menu pause never interrupts it, and no hover or global input hooks exist.
const PATHS:={"character":"res://assets/sfx/ambient/ui_character_plop.ogg","page":"res://assets/sfx/ambient/ui_page_turn.ogg","click":"res://assets/sfx/ambient/ui_menu_click.ogg"}
const GAIN:={"character":-7.,"page":-5.,"click":-6.}
static func play(anchor:Node,kind:String)->bool:
	if not is_instance_valid(anchor) or not anchor.is_inside_tree() or not PATHS.has(kind):return false
	var sound:=anchor.get_node_or_null("/root/Sfx")
	if not is_instance_valid(sound) or AudioServer.get_bus_index("SFX")<0:return false
	var node_name:="UIFeedback_"+kind
	var voice:=sound.get_node_or_null(node_name) as AudioStreamPlayer
	if voice==null:
		if not ResourceLoader.exists(PATHS[kind],"AudioStream"):return false
		var clip:=load(PATHS[kind]) as AudioStream
		if clip==null:return false
		if clip is AudioStreamOggVorbis and clip.loop:
			clip=clip.duplicate();clip.loop=false
		voice=AudioStreamPlayer.new();voice.name=node_name;voice.stream=clip
		voice.bus="SFX";voice.volume_db=GAIN[kind];voice.process_mode=Node.PROCESS_MODE_ALWAYS
		voice.max_polyphony=2 if kind=="character" else 1
		sound.add_child(voice)
	# A real deliberate character change is never throttled. For tick
	# bursts (e.g. two menus on the same screen), cap accidental stacking.
	var now:=Time.get_ticks_msec()
	if kind=="click" and now-int(voice.get_meta("ui_feedback_last_ms",-1000))<55:return true
	voice.set_meta("ui_feedback_last_ms",now)
	voice.set_meta("ui_feedback_count",int(voice.get_meta("ui_feedback_count",0))+1)
	voice.play()
	return true
static func page_changed(anchor:Node,before:String,after:String,audible:=true)->bool:
	return audible and not before.is_empty() and not after.is_empty() and before!=after and play(anchor,"page")
static func character_changed(anchor:Node,before:String,after:String,audible:=true)->bool:
	return audible and not before.is_empty() and not after.is_empty() and before!=after and play(anchor,"character")
static func preview_changed(anchor:Node,before:int,after:int,user_action:bool)->bool:
	return user_action and before!=after and play(anchor,"click")
