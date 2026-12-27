extends Node
## Read-only projection of host P1's actual validated cinematic lens.
## No chapter claim, movement, teleport or guest save write.
const CAPTIONS=preload("res://scripts/story/opening_caption_layout.gd")
const VOICE=preload("res://scripts/story/opening_scene_voice.gd")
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
var token:=0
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
var animal_seen:Dictionary={}

func setup(world)->Node:
	main=world;name="OpeningLanView";process_mode=Node.PROCESS_MODE_ALWAYS
	return self

func apply(row:Array)->void:
	if row.size()!=11:
		clear();return
	var pl=main.player(1)
	if not is_instance_valid(pl) or not is_instance_valid(pl.pet) or not is_instance_valid(pl.cam) or not is_instance_valid(pl.vp) or not is_instance_valid(pl.view) or main.menu_for(1)!=null:
		clear();return
	if not row[3] is Transform3D or not row[3].is_finite() or not is_finite(float(row[4])) or float(row[4])<10. or float(row[4])>120.:return
	if token!=int(row[0]) or pl!=seat or pl.pet!=held_pet or pl.cam!=held_cam or not is_instance_valid(camera):
		clear()
		seat=pl;original=pl.vp.get_camera_3d()
		if original!=pl.cam.cam:return
		token=int(row[0]);held_pet=pl.pet;held_cam=pl.cam
		old_block=pl.pet.menu_input_blocked;old_cam_block=pl.cam.menu_input_blocked
		pl.pet.set_meta("opening_lan_view",token);pl.cam.set_meta("opening_lan_view",token)
		pl.pet.menu_input_blocked=true;pl.cam.menu_input_blocked=true
		camera=Camera3D.new();camera.name="OpeningGuestCamera";camera.cull_mask=original.cull_mask
		camera.environment=original.environment;camera.attributes=original.attributes
		camera.near=original.near;camera.far=original.far;camera.keep_aspect=original.keep_aspect
		pl.vp.add_child(camera);camera.global_transform=row[3];camera.fov=float(row[4]);camera.make_current()
		overlay=Control.new();overlay.name="OpeningGuestSubtitles";overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pl.view.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for n in ["Top","Bottom"]:
			var bar:=ColorRect.new();bar.name=n;bar.color=Color(.015,.012,.01,.94);bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.add_child(bar)
		caption=Label.new();caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_color_override("font_color",Color(1,.94,.82));overlay.add_child(caption)
		hint=Label.new();hint.text="Host leads this scene";hint.mouse_filter=Control.MOUSE_FILTER_IGNORE;hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;overlay.add_child(hint)
		voice=VOICE.new();add_child(voice);voice.setup(main)
	last_tick=Time.get_ticks_msec()
	camera.global_transform=row[3];camera.fov=float(row[4])
	if shot!=int(row[2]):
		shot=int(row[2]);animal_seen.clear();speaker=str(row[5]).left(100);line=str(row[6]).left(500)
		if is_instance_valid(voice):
			var duration:float=voice.cue(speaker,line)
			if voice.player.playing and duration>0. and float(row[7])<duration:voice.player.seek(maxf(0.,float(row[7])))
	_animal_cues(row[10],float(row[7]))
	montage_phase=str(row[9]);montage_time=float(row[7]);montage_duration=float(row[8])
	_sync_montage()
	_layout()

## Repeat-safe native species-bank calls. Never speak translated text.
func _animal_cues(cues:Array,age:float)->void:
	if age>1.6:return
	for row in cues:
		if not row is Array or row.size()!=2:continue
		var id:String=str(row[0]);var cue:String=str(row[1])
		if animal_seen.has(id):continue
		if cue=="insect" and id=="Queen Bee":
			var actor=main.folk.by_name.get(id) if main.folk else null
			var sfx=get_node_or_null("/root/Sfx")
			if is_instance_valid(actor) and actor.role=="queenbee" and actor.voice and sfx:
				sfx.play_stream(actor.voice,actor.global_position+Vector3.UP*actor.height,-8.,1.,"Voice",22.,3.5)
				animal_seen[id]=true
		elif cue in ["tap","hey","happy"]:
			for actor in main.all_pets():
				if is_instance_valid(actor) and actor.char_name==id and actor.has_method("play_sound"):
					actor.play_sound(cue,.95 if cue=="tap" else .94);animal_seen[id]=true;break

func _sync_montage()->void:
	if montage_phase.is_empty():
		if is_instance_valid(montage):montage.queue_free();montage=null
		return
	var path:="res://scripts/story/opening_bear_montage.gd"
	if not ResourceLoader.exists(path):return
	var script=load(path)
	if not is_instance_valid(montage):
		script.warm()
		if not script.ready():return
		montage=script.new();overlay.add_child(montage);overlay.move_child(montage,0)
		if not montage.setup():montage.queue_free();montage=null;return
	montage.present(montage_phase,montage_time,montage_duration)

func _layout()->void:
	if not is_instance_valid(overlay):return
	var state:=[overlay.size,speaker,line]
	if state==key:return
	key=state
	CAPTIONS.apply(overlay,caption,hint,speaker,line,[])

func _process(dt:float)->void:
	if token==0:return
	if not main.guest or not is_instance_valid(seat) or main.player(1)!=seat or main.menu_for(1)!=null or Time.get_ticks_msec()-last_tick>1700:
		clear();return
	montage_time+=dt
	_sync_montage()
	_layout()

func clear()->void:
	if is_instance_valid(voice):voice.stop_and_release();voice.queue_free();voice=null
	if is_instance_valid(seat):
		if is_instance_valid(camera) and is_instance_valid(seat.vp) and seat.vp.get_camera_3d()==camera and is_instance_valid(original):original.make_current()
		if is_instance_valid(held_pet) and held_pet.get_meta("opening_lan_view",0)==token:
			held_pet.remove_meta("opening_lan_view");held_pet.menu_input_blocked=old_block or main.menu_for(1)!=null
		if is_instance_valid(held_cam) and held_cam.get_meta("opening_lan_view",0)==token:
			held_cam.remove_meta("opening_lan_view");held_cam.menu_input_blocked=old_cam_block or main.menu_for(1)!=null;held_cam.pending_drag=Vector2.ZERO
	if is_instance_valid(camera):camera.queue_free()
	if is_instance_valid(overlay):overlay.queue_free()
	camera=null;overlay=null;caption=null;hint=null;montage=null;seat=null;held_pet=null;held_cam=null;original=null;token=0;shot=-1;key.clear();montage_phase="";animal_seen.clear()

func _exit_tree()->void:
	clear()
