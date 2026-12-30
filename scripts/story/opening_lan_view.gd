extends Node
## Read-only projection of host P1's actual validated cinematic lens.
## No chapter claim, movement, teleport or guest save write.
const CAPTIONS=preload("res://scripts/story/opening_caption_layout.gd")
const EARLY_CAVE=preload("res://scripts/story/early_cave_theft.gd")
const VOICE=preload("res://scripts/story/opening_scene_voice.gd")
const QUEEN_ILLUSTRATION=preload("res://scripts/story/opening_queen_anime.gd")
var main
var seat
var held_pet:Node
var held_cam:Node
var original:Camera3D
var camera:Camera3D
var overlay:Control
var caption:Label
var hint:Label
var voice:Node
var montage:Control
var queen_illustration
var scene_stage:=""
var scene_rows:Array=[]
var token:=0
var early_cave:Node3D
var early_time:=0.
var shot:=-1
var last_tick:=0
var old_block:=false
var old_cam_block:=false
var key:Array=[]
var speaker:=""
var line:=""
var montage_phase:=""
var montage_time:=0.
var montage_duration:=0.
var montage_warming:=false
var montage_viewport_mode:=-1
var acting:SkeletonModifier3D
var private_env:Environment
var cave_drip:AudioStreamPlayer
var acting_style:=""
var acting_speaker:=""
var acting_time:=0.
var acting_duration:=0.
var animal_seen:Dictionary={}

func setup(world)->Node:
	main=world;name="OpeningLanView";process_mode=Node.PROCESS_MODE_ALWAYS
	return self

func apply(row:Array)->void:
	if row.size() not in [11,12] or (row.size()==12 and str(row[1])!=EARLY_CAVE.BEAT):
		clear();return
	var pl=main.player(1)
	if not is_instance_valid(pl) or not is_instance_valid(pl.pet) or not is_instance_valid(pl.cam) or not is_instance_valid(pl.vp) or not is_instance_valid(pl.view) or main.menu_for(1)!=null:
		clear();return
	if not row[3] is Transform3D or not row[3].is_finite() or not is_finite(float(row[4])) or float(row[4])<10. or float(row[4])>120.:return
	if token!=int(row[0]) or pl!=seat or pl.pet!=held_pet or pl.cam!=held_cam or not is_instance_valid(camera):
		clear()
		seat=pl;original=pl.vp.get_camera_3d()
		if original!=pl.cam.cam:return
		if str(row[1])==EARLY_CAVE.BEAT:
			if row.size()!=12:return
			var visual=EARLY_CAVE.new();main.add_child(visual)
			if not visual.accept_packet(row[11]) or not visual.mount():visual.queue_free();return
			early_cave=visual
			early_time=maxf(0.,float(row[7]));early_cave.sample(early_time)
		token=int(row[0]);held_pet=pl.pet;held_cam=pl.cam
		if str(row[1])=="meet_queen":_warm_montage()
		old_block=pl.pet.menu_input_blocked;old_cam_block=pl.cam.menu_input_blocked
		pl.pet.set_meta("opening_lan_view",token);pl.cam.set_meta("opening_lan_view",token)
		pl.pet.menu_input_blocked=true;pl.cam.menu_input_blocked=true
		camera=Camera3D.new();camera.name="OpeningGuestCamera";camera.cull_mask=original.cull_mask
		if is_instance_valid(early_cave):camera.cull_mask|=EARLY_CAVE.MASK
		camera.environment=original.environment;camera.attributes=original.attributes
		camera.near=original.near;camera.far=original.far;camera.keep_aspect=original.keep_aspect
		pl.vp.add_child(camera);camera.global_transform=row[3];camera.fov=float(row[4]);camera.make_current()
		overlay=Control.new();overlay.name="OpeningGuestSubtitles";overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pl.view.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if str(row[1])=="meet_queen":
			var illustration=QUEEN_ILLUSTRATION.new();illustration.name="QueenGuestIllustratedBeat"
			overlay.add_child(illustration);illustration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			if illustration.setup(pl.vp):queen_illustration=illustration
			else:illustration.queue_free()
		for n in ["Top","Bottom"]:
			var bar:=ColorRect.new();bar.name=n;bar.color=Color(.015,.012,.01,.94);bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(bar)
		caption=Label.new();caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_color_override("font_color",Color(1,.94,.82));overlay.add_child(caption)
		hint=Label.new();hint.text="Host leads this scene";hint.mouse_filter=Control.MOUSE_FILTER_IGNORE;hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;overlay.add_child(hint)
		voice=VOICE.new();add_child(voice);voice.setup(main)
	last_tick=Time.get_ticks_msec()
	if is_instance_valid(early_cave):
		early_time=maxf(early_time,float(row[7]));early_cave.sample(early_time)
	camera.global_transform=row[3];camera.fov=float(row[4])
	if shot!=int(row[2]):
		shot=int(row[2]);animal_seen.clear();speaker=str(row[5]).left(100);line=str(row[6]).left(500)
		_clear_acting()
		var rows:Array=load("res://scripts/story/opening_cinematics.gd").BEATS.get(str(row[1]),[])
		scene_stage=str(row[1]);scene_rows=rows
		if shot>=0 and shot<rows.size():
			acting_style=str(rows[shot][4]);acting_speaker=speaker
			if str(row[1])=="cave_reveal" and rows[shot][0]=="cave" and speaker=="" and line=="" and float(row[7])<.5:
				if not is_instance_valid(cave_drip):
					cave_drip=AudioStreamPlayer.new();cave_drip.bus="SFX";cave_drip.volume_db=-18.;add_child(cave_drip)
				cave_drip.stream=load("res://assets/sfx/drip_2.ogg");cave_drip.play()
			camera.environment=original.environment
			if str(row[1])=="meet_queen" and acting_style in ["story_light","dad_deadpan"]:
				if private_env==null:
					var live_env:Environment=original.environment if original.environment else original.get_world_3d().environment
					private_env=live_env.duplicate() if live_env else Environment.new()
					private_env.adjustment_enabled=true;private_env.adjustment_brightness=.78;private_env.adjustment_contrast=1.12;private_env.adjustment_saturation=.78
				camera.environment=private_env
		if is_instance_valid(voice):
			var duration:float=voice.cue(speaker,line)
			if voice.player.playing and duration>0.:
				if float(row[7])<duration:voice.player.seek(maxf(0.,float(row[7])))
				else:voice.player.stop() # expired host cue, never replay from zero
	_animal_cues(row[10],float(row[7]))
	montage_phase=str(row[9]);montage_duration=clampf(float(row[8]),.01,20.);montage_time=clampf(float(row[7]),0.,montage_duration)
	acting_time=maxf(0.,float(row[7]));acting_duration=maxf(.01,float(row[8]))
	_sync_acting()
	_sync_montage()
	_layout()
	_sync_queen_illustration()

## Repeat-safe native species-bank calls. Never speak translated text.
func _animal_cues(cues:Array,age:float)->void:
	if age>1.6:return
	for row in cues:
		if not row is Array or row.size()!=2:continue
		var id:String=str(row[0]);var cue:String=str(row[1])
		if animal_seen.has(id):continue
		if cue=="insect" and id=="Queen Bee":
			var actor=main.folk.by_name.get(id) if main.folk else null
			if is_instance_valid(actor) and actor.role=="queenbee" and actor.voice and is_instance_valid(voice):
				var duration:float=voice.cue_nonverbal(actor.voice,1.)
				if voice.player.playing and age<duration:voice.player.seek(maxf(0.,age))
				elif voice.player.playing:voice.player.stop()
				animal_seen[id]=true
		elif cue in ["tap","hey","happy"]:
			for actor in main.all_pets():
				if is_instance_valid(actor) and actor.char_name==id and actor.has_method("play_sound"):
					actor.play_sound(cue,.95 if cue=="tap" else .94);animal_seen[id]=true;break

func _warm_montage()->void:
	var path:="res://scripts/story/opening_bear_montage.gd"
	if ResourceLoader.exists(path):
		load(path).warm()
		montage_warming=true

func _retire_montage()->void:
	if montage_warming and ResourceLoader.exists("res://scripts/story/opening_bear_montage.gd"):
		montage_warming=not load("res://scripts/story/opening_bear_montage.gd").retire()

func _hide_montage()->void:
	if is_instance_valid(montage):
		montage.hide();montage.queue_free()
	montage=null
	if montage_viewport_mode>=0 and is_instance_valid(seat) and is_instance_valid(seat.vp):
		seat.vp.render_target_update_mode=montage_viewport_mode
	montage_viewport_mode=-1

func _sync_montage()->void:
	if montage_phase not in ["champion","boxing","change"]:
		_hide_montage();return
	var path:="res://scripts/story/opening_bear_montage.gd"
	if not ResourceLoader.exists(path):return
	var script=load(path)
	if not is_instance_valid(montage):
		if not montage_warming:_warm_montage()
		if not script.ready():return
		var visual=script.new();overlay.add_child(visual);overlay.move_child(visual,0)
		visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if not visual.setup():visual.queue_free();return
		montage=visual
		if is_instance_valid(seat.vp):
			montage_viewport_mode=seat.vp.render_target_update_mode
			seat.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	montage.present(montage_phase,montage_time,montage_duration)
	if montage_viewport_mode>=0:seat.vp.render_target_update_mode=montage_viewport_mode if montage.needs_world() else SubViewport.UPDATE_DISABLED

## Local cosmetic acting on the actual replicated model, not simulation.
## Never instantiate or move a missing actor or bypass story authority.
func _clear_acting()->void:
	if is_instance_valid(acting):
		acting.active=false;acting.queue_free()
	acting=null;acting_style="";acting_speaker=""

func _sync_acting()->void:
	if is_instance_valid(acting):
		if "look_enabled" in acting:acting.target=camera.global_position
		return
	if acting_time>=acting_duration:return
	if acting_speaker=="Narrator's daughter" and acting_style in ["dad_wave","dad_deadpan"]:
		var daughter=main.get_node_or_null("NarratorDaughter")
		if not is_instance_valid(daughter) or not is_instance_valid(daughter.model):return
		for node in daughter.model.find_children("*","Skeleton3D",true,false):
			if node.find_bone("head")<0:continue
			acting=load("res://scripts/story/opening_daughter_look.gd").new()
			acting.actor_model=daughter.model;acting.target=camera.global_position;acting.look_enabled=true
			node.add_child(acting);return
		return
	var listening := scene_stage == "meet_queen" and acting_style == "concern"
	if (not listening and acting_speaker not in ["Queen Bee","Mayor Chuanshan"]) or main.folk==null:return
	var actor=main.folk.by_name.get("Queen Bee" if listening else acting_speaker)
	if not is_instance_valid(actor):return
	for child in actor.find_children("*","Skeleton3D",true,false):
		var sk:Skeleton3D=child
		if (listening or acting_speaker=="Queen Bee") and sk.find_bone("QueenJaw")>=0 and acting_style in ["plea","resolve","concern","exasperated","reveal"]:
			acting=load("res://scripts/story/opening_queen_expression.gd").new()
			acting.name = "OpeningQueenSilentExpression"
			sk.add_child(acting)
			var sound: AudioStream = actor.get("voice")
			acting.cue("" if listening else line, acting_duration, acting_style, sound.get_length() if sound else 0.0)
			if listening:
				var listener = main.get_node_or_null("NarratorDaughter")
				if is_instance_valid(listener):acting.listener_target = listener.body
		elif acting_speaker=="Mayor Chuanshan" and sk.find_bone("head")>=0 and acting_style in ["mayor_nod","mayor_direction"]:
			acting=load("res://scripts/story/opening_mayor_gesture.gd").new()
			sk.add_child(acting);acting.cue(acting_style,acting_duration)
		if is_instance_valid(acting):
			acting.elapsed=minf(acting_time,acting.length)
			return

func _layout()->void:
	if not is_instance_valid(overlay):return
	var state:=[overlay.size,speaker,line]
	if state==key:return
	key=state
	CAPTIONS.apply(overlay,caption,hint,speaker,line,[])
	hint.text="Host leads this scene" if overlay.size.x>=420. else "Host scene"

func _sync_queen_illustration()->void:
	if not is_instance_valid(queen_illustration):return
	var valid: bool = is_instance_valid(seat) and is_instance_valid(camera) and is_instance_valid(overlay) and overlay.visible and seat.vp.get_camera_3d()==camera and not is_instance_valid(montage)
	queen_illustration.present(scene_stage,scene_rows,shot,acting_time,acting_duration,valid,true)

func _process(dt:float)->void:
	if token==0:_retire_montage();return
	if not main.guest or not is_instance_valid(seat) or main.player(1)!=seat or main.menu_for(1)!=null or Time.get_ticks_msec()-last_tick>1700:
		clear();return
	if is_instance_valid(early_cave):
		early_time=minf(early_cave.finish,early_time+dt);early_cave.sample(early_time)
	montage_time=minf(montage_duration,montage_time+dt)
	acting_time+=dt
	_sync_acting()
	_sync_montage()
	_layout()
	_sync_queen_illustration()

func clear()->void:
	if is_instance_valid(early_cave):early_cave.hide();early_cave.queue_free()
	early_cave=null;early_time=0.
	_hide_montage();_retire_montage();_clear_acting()
	if is_instance_valid(cave_drip):cave_drip.stop();cave_drip.queue_free()
	cave_drip=null;private_env=null
	if is_instance_valid(voice):voice.stop_and_release();voice.queue_free();voice=null
	if is_instance_valid(seat):
		if is_instance_valid(camera) and is_instance_valid(seat.vp) and seat.vp.get_camera_3d()==camera and is_instance_valid(original):original.make_current()
		if is_instance_valid(held_pet) and held_pet.get_meta("opening_lan_view",0)==token:
			held_pet.remove_meta("opening_lan_view");held_pet.menu_input_blocked=old_block or main.menu_for(1)!=null
		if is_instance_valid(held_cam) and held_cam.get_meta("opening_lan_view",0)==token:
			held_cam.remove_meta("opening_lan_view");held_cam.menu_input_blocked=old_cam_block or main.menu_for(1)!=null;held_cam.pending_drag=Vector2.ZERO
	if is_instance_valid(camera):camera.queue_free()
	if is_instance_valid(queen_illustration):queen_illustration.clear()
	queen_illustration=null;scene_stage="";scene_rows=[]
	if is_instance_valid(overlay):overlay.queue_free()
	camera=null;overlay=null;caption=null;hint=null;montage=null;seat=null;held_pet=null;held_cam=null;original=null;token=0;shot=-1;key.clear();montage_phase="";animal_seen.clear()

func _exit_tree()->void:
	clear()
