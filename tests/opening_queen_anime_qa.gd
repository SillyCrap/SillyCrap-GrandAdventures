extends SceneTree
## Focused actual Godot presentation module test, not a full-world or device run.
const PRESENT=preload("res://scripts/story/opening_queen_anime.gd")
var passed:=0
var failed:=0

func _initialize()->void:
	call_deferred("_run")

func _check(ok: bool, label: String)->void:
	if ok:
		passed+=1;print("PASS ",label)
	else:
		failed+=1;push_error("FAIL "+label)

func _run()->void:
	# Semantic projection of the current authored rows: the voice text is
	# intentionally abbreviated because matching depends on role, not lines.
	var rows: Array=[
		["canopy",3.2,"Narrator","line",""],["presenter",1.8,"Queen Bee","[worried buzzing]","plea"],
		["daughter",2.7,"Narrator","line",""],["greeting",1.75,"Narrator's daughter","line","dad_wave"],
		["greeting",4.3,"Narrator's daughter","line","intro"],["greeting",4.5,"Narrator's daughter","line","question"],
		["daughter",2.9,"Narrator","line","story_light"],["greeting",2.2,"Narrator's daughter","line","dad_deadpan"],
		["bear_montage",4.,"Narrator","line","champion"],["bear_montage",4.7,"Narrator","line","boxing"],
		["bear_montage",5.3,"Narrator","line","change"],["presenter",2.1,"Queen Bee","[soft, worried buzz]","plea"],
		["greeting",3.6,"Narrator's daughter","line","question"],["hero",2.4,"","","reaction"],
		["hero",4.5,"Narrator","line","hero_aside"],["greeting",2.2,"Narrator's daughter","line","question"]]
	var selected: Array[int]=[]
	for i in rows.size():
		if PRESENT.kind_for("meet_queen",rows,i)!="":selected.append(i)
	_check(selected==[1,13],"exact two semantic accents")
	_check(PRESENT.kind_for("meet_mayor",rows,1)=="" and PRESENT.kind_for("cave_reveal",rows,13)=="","other scenes stay plain")
	_check(PRESENT.kind_for("meet_queen",rows,11)=="","repeated Queen plea remains unstyled")
	_check(PRESENT.envelope("plea",.10,1.8)==0. and PRESENT.envelope("plea",.50,1.8)>.99,"unhurried fade in")
	_check(PRESENT.envelope("response",1.25,2.4)==0. and PRESENT.envelope("response",3.,2.4)==0.,"two short accents do not change shot time")
	_check(PRESENT.envelope("response",NAN,2.4)==0. and PRESENT.envelope("response",.4,.5)==0.,"fail closed invalid or too short")
	var vp:=SubViewport.new();vp.size=Vector2i(640,360);root.add_child(vp)
	var layer:=Control.new();layer.size=Vector2(640,360);root.add_child(layer)
	var panel=PRESENT.new();layer.add_child(panel);panel.size=Vector2(640,360)
	_check(panel.setup(vp),"real seat viewport texture attached")
	_check(panel._image.texture==vp.get_texture() and vp.get_child_count()==0,"no extra world or camera render")
	_check(panel.mouse_filter==Control.MOUSE_FILTER_IGNORE and panel._image.mouse_filter==Control.MOUSE_FILTER_IGNORE,"does not intercept controls")
	panel.present("meet_queen",rows,1,.5,1.8,true,true)
	_check(panel.visible and panel._material.get_shader_parameter("strength")>.99 and panel.cues_played==0,"first illustrated plea quiet")
	panel.present("meet_queen",rows,1,.5,1.8,true,false)
	_check(not panel.visible,"PiP overlap leaves actual unmodified shot")
	panel.present("meet_queen",rows,1,.5,1.8,false,true)
	_check(not panel.visible,"bad lens leaves actual unmodified shot")
	panel.size=Vector2(280,160);panel.present("meet_queen",rows,1,.5,1.8,true,true)
	_check(not panel.visible,"small split frame remains original")
	panel.size=Vector2(640,360);panel.present("meet_queen",rows,13,.36,2.4,true,true)
	_check(panel.visible and panel.cues_played==1,"one actual source whoosh on silent hero reaction")
	panel.present("meet_queen",rows,13,.39,2.4,true,true)
	_check(panel.cues_played==1 and panel._cue.volume_db==-27.,"no repeated effect, low actual gain")
	panel.present("meet_queen",rows,14,.1,4.5,true,true)
	_check(not panel.visible and not panel._cue.playing,"next dialogue shot removes illustration and sound")
	panel.present("meet_queen",rows,13,.8,2.4,true,true)
	panel.present("meet_queen",rows,13,.4,2.4,true,true)
	_check(panel.cues_played==1,"late/repeated projected packet never replays cue")
	panel.clear()
	_check(not panel.visible and not panel._cue.playing,"skip/abort stops cue and view")
	layer.queue_free();vp.queue_free()
	await process_frame
	await process_frame
	await process_frame
	_check(not is_instance_valid(panel),"seat overlay teardown releases illustration")
	await create_timer(0.20).timeout # let headless audio mixer release its stopped playback
	print("QUEEN LIGHT ANIME SUMMARY ",passed,"/",passed+failed)
	quit(1 if failed else 0)
