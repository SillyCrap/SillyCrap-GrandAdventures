extends Node
## One microphone per local device; one visible child, one nearest local seat.
## Default-on proximity setting; OS microphone permissions still apply.
## Speech input stays in local RAM/OS on-device backend. No transcript log.
const CAPTURE:=preload("res://scripts/story/child_voice_capture.gd")
const DESKTOP:=preload("res://scripts/story/child_stt_desktop.gd")
const ANDROID:=preload("res://scripts/story/child_stt_android.gd")
const BANK:=preload("res://scripts/story/child_conversation_lines.gd")
const GATE:=preload("res://scripts/story/voice_scene_gate.gd")
const CHILD_MIC:=preload("res://scripts/story/child_mic_settings.gd")
const AI_RUNTIME:=preload("res://scripts/story/child_ai_runtime.gd")
const NEAR:=5.8
const RETAIN:=6.7
var main:Node
var child:Node
var seat
var form:=""
var opted:=false
var feature_enabled:=true
var suppressed_until_leave:=false
var enabled_backend:=false
var awaiting_permission:=false
var android_checked:=false
var last_intent:=""
var topic:=""
var reply_until:=0.
var retry_at:=0.
var now:=0.
var scan_left:=0.
var listening_since:=0.
var android_last_state:=""
# Ephemeral outcome only, not the words spoken. Keep it visible during auto-retry.
var last_voice_result:=""
var recognizing:=false
var status:=""
var panel:PanelContainer
var column:VBoxContainer
var toggle:Button
var type_button:Button
var finish_button:Button
var ai_hint:Label
var ai_setup_button:Button
var asked_local_setup:=false
var ai:Node
var ai_giggle_pending:=false
var ai_giggle_after:=0.0
var caption:Label
var input:LineEdit
var reply_player:AudioStreamPlayer3D
var capture:Node
var desktop:Node
var android:Node
var response_count:=0
var consent_owner_slot:=0
var stopped_due_scene:=false
var reply_form:=""
var foreground:=true
var permission_request_authorized:=false
var resume_permission_check:=false

func setup(world:Node,actor:Node)->Node:
	main=world;child=actor;name="ChildConversation"
	process_mode=Node.PROCESS_MODE_ALWAYS
	return self

func _ready()->void:
	feature_enabled=bool(SaveGame.get_setting("child_voice_conversation"))
	capture=CAPTURE.new();add_child(capture);capture.set_process(false)
	capture.utterance.connect(_utterance)
	capture.unavailable.connect(_backend_unavailable)
	desktop=DESKTOP.new();add_child(desktop);desktop.set_process(false)
	desktop.result.connect(_recognized)
	android=ANDROID.new();add_child(android)
	android.result.connect(_recognized);android.checked.connect(_android_support)
	android.turn_state.connect(_android_turn_state)
	ai=AI_RUNTIME.new();add_child(ai)
	ai.status_changed.connect(_ai_status)
	ai.reply_ready.connect(_ai_generated)
	ai.failed.connect(_ai_failed)

func _child_available()->bool:
	if not foreground or not is_instance_valid(main) or not main.is_playing() or GATE.cinematic(main) or get_tree().paused:return false
	if not is_instance_valid(child) or not child.available or not is_instance_valid(child.body) or not child.body.is_visible_in_tree() or child.shadow_active:return false
	if not child.story_owner.is_empty() or child.mansion_glitch>=0. or child.story_departing:return false
	if child.current_form not in ["daughter","son"]:return false
	if main.guest:
		return child.network_point.is_finite()
	return child.travel.phase==child.TRAVEL.Phase.PRESENT

func _seat_ok(pl,reach:float,check_sight:=true)->bool:
	if pl==null or pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not is_instance_valid(pl.view) or main.menu_for(pl.slot)!=null:return false
	var pet=pl.pet
	if not pet.visible or not pet.controlled or pet.fainted or pet.death_active or pet.roster_dormant or pet.dozing or pet.bubble_visit or pet.frozen or pet.menu_input_blocked:return false
	if pet.puppet and not main.guest:return false
	if pet.global_position.distance_to(child.body.global_position)>reach or absf(pet.global_position.y-child.body.global_position.y)>2.5:return false
	if not check_sight:return true
	var q:=PhysicsRayQueryParameters3D.create(child.body.global_position+Vector3.UP*1.35,pet.global_position+Vector3.UP*.7,1,[child.body.get_rid(),pet.get_rid()])
	return child.body.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _nearest():
	if not _child_available():return null
	var nearest=null
	var best:=NEAR
	for pl in main.players:
		var limit:=RETAIN if pl==seat else NEAR
		if not _seat_ok(pl,limit):continue
		var dist:float=pl.pet.global_position.distance_to(child.body.global_position)
		if nearest==null or dist<best:
			best=dist;nearest=pl
	return nearest

func _narrator_busy()->bool:
	var voice=main.get_node_or_null("Narrator")
	return is_instance_valid(voice) and is_instance_valid(voice.player) and voice.player.playing

func _process(dt:float)->void:
	now+=dt
	var setting:=bool(SaveGame.get_setting("child_voice_conversation"))
	if setting!=feature_enabled:
		feature_enabled=setting
		if not setting:_disable()
		elif seat!=null:
			suppressed_until_leave=false;_enable()
	# Active session is revoked immediately on unsafe state, not on the next
	# proximity scan. When inactive, only a 4 Hz nearby check exists.
	if seat!=null and (not _child_available() or not _seat_ok(seat,RETAIN,false) or child.current_form!=form):
		var same_safe_form_change:bool=child.current_form!=form and _child_available() and _seat_ok(seat,RETAIN)
		_leave_seat(same_safe_form_change)
		stopped_due_scene=GATE.cinematic(main)
	scan_left-=dt
	if scan_left<=0.:
		scan_left=.25
		var nearest=_nearest()
		if nearest!=seat:
			if seat!=null:_leave_seat()
			if nearest!=null:_attach_seat(nearest)
	if seat==null:return
	_configure_ai()
	if ai.busy or ai.voice_wait:
		if capture.enabled:capture.stop()
		if android.active:android.stop()
		# No microphone during generation or synthesis; the same safety
		# gates above revoke this turn when the local player leaves.
		_update_ui();return
	if resume_permission_check:
		resume_permission_check=false
		# Returning from Android app settings may restore a grant while the
		# same seat remains nearby. Recheck only an eligible existing grant;
		# never pop another OS dialog simply on resume.
		if OS.get_name()=="Android" and feature_enabled and not opted and not suppressed_until_leave and android.permission_granted():
			_enable()
	if reply_until>0. and now>=reply_until:
		if is_instance_valid(reply_player):reply_player.stop();reply_player.queue_free()
		reply_player=null;reply_until=0.;reply_form="";status="Mic on • local only" if opted else "Mic off"
		if ai_giggle_pending and now>=ai_giggle_after and not _narrator_busy() and _child_available() and child.has_method("_begin_giggle"):
			if child._begin_giggle():ai_giggle_after=now+9.
		ai_giggle_pending=false
		_update_ui()
	if not opted:return
	if awaiting_permission:
		if android.permission_granted():
			awaiting_permission=false;enabled_backend=true;status="Mic ready • on-device"
		elif now>=retry_at:
			_backend_unavailable("Android microphone not allowed. Tap Retry or Settings → Voice Conversation.")
		_update_ui()
		return
	if not enabled_backend:return
	if now<reply_until or recognizing or _narrator_busy() or child.speech.speaking() or (is_instance_valid(child.giggle) and child.giggle.running):
		if capture.enabled:capture.stop()
		if android.active:android.stop()
		if now<reply_until:status="Replying • microphone off"
		elif not recognizing:status="Waiting for quiet • microphone off"
		_update_ui();return
	if now<retry_at:return
	if OS.get_name()=="Android" and android.active and now-listening_since>(8. if android.finishing else (30. if android.device_ready else 12.)):
		# Prefer natural endpointing. At the existing long-session limit,
		# finish an actual captured turn instead of throwing it away.
		if _finish_android_turn():return
		android.stop();retry_at=now+.8;status="Speech service timed out • retrying";last_voice_result="Speech service timed out";_update_ui();return
	if OS.get_name()=="Android":
		if not android.permission_granted():
			_backend_unavailable("Android microphone not allowed. Tap Retry or Settings → Voice Conversation.");return
		if not android.active and android.start():
			listening_since=now;android_last_state="starting";status="Starting on-device speech…"
	else:
		if not capture.enabled and capture.start():status="Listening • local";listening_since=now
	_update_ui()

func _attach_seat(pl)->void:
	seat=pl;form=child.current_form
	_build_ui()
	_configure_ai()
	if feature_enabled and not suppressed_until_leave:_enable()
	_update_ui()

func _leave_seat(keep_ai_history:=false)->void:
	_stop_turn()
	if is_instance_valid(ai) and not keep_ai_history:ai.suspend()
	if is_instance_valid(panel):panel.queue_free()
	panel=null;toggle=null;caption=null;input=null;type_button=null;finish_button=null;ai_hint=null;ai_setup_button=null;asked_local_setup=false;column=null
	seat=null;form="";enabled_backend=false;awaiting_permission=false;topic="";last_intent="";opted=false;suppressed_until_leave=false;last_voice_result=""
	# Session opt-in remains only for the same numbered local seat. No mic
	# or recognizer survives distance, cutscene, appearance/form changes.

func _stop_turn()->void:
	var was_reply:=not reply_form.is_empty()
	ai_giggle_pending=false
	if is_instance_valid(ai):ai.cancel(false)
	if is_instance_valid(capture):capture.stop()
	if is_instance_valid(desktop):desktop.cancel()
	if is_instance_valid(android):android.stop()
	recognizing=false
	if is_instance_valid(reply_player):reply_player.stop();reply_player.queue_free()
	reply_player=null;reply_until=0.;reply_form=""
	if was_reply and is_instance_valid(child) and child.story_owner.is_empty() and "face_overlay" in child and is_instance_valid(child.face_overlay) and child.face_overlay.active:child.face_overlay.clear()

func _disable()->void:
	opted=false;enabled_backend=false;awaiting_permission=false;consent_owner_slot=0;permission_request_authorized=false;topic="";last_intent=""
	_stop_turn()
	if is_instance_valid(ai):ai.cancel(true)
	status="Mic off";last_voice_result=""
	_update_ui()

func _enable(explicit_retry:=false)->void:
	if not feature_enabled or seat==null or not _child_available():return
	opted=true;consent_owner_slot=seat.slot;permission_request_authorized=explicit_retry or not bool(SaveGame.get_setting("child_mic_permission_requested"))
	if explicit_retry and is_instance_valid(ai) and ai.enabled and not ai.available:
		ai.configuration=[];_configure_ai()
	suppressed_until_leave=false
	status="Checking local speech..."
	retry_at=now+.35
	if OS.get_name()=="Android":
		android_checked=false;android.check_support()
	else:_desktop_support()
	_update_ui()

func _desktop_support()->void:
	var reason:String=desktop.support_reason()
	if not reason.is_empty():_backend_unavailable(reason);return
	enabled_backend=true;status="Mic on • local only"

func _android_support(ok:bool,why:String)->void:
	if not opted or seat==null or not _child_available():return
	android_checked=ok
	if not ok:permission_request_authorized=false;_backend_unavailable(why);return
	if android.permission_granted():
		enabled_backend=true;status="Mic on • on-device"
	elif permission_request_authorized:
		permission_request_authorized=false
		# Only first eligible approach or an explicit local Retry tap can
		# request access. The operating system still grants or denies it.
		CHILD_MIC.request_android_permission()
		awaiting_permission=true;retry_at=now+12.;status="Waiting for microphone permission"
	else:
		_backend_unavailable("Android microphone not allowed. Tap Retry or Settings → Voice Conversation.")
	_update_ui()

func _backend_unavailable(why:String)->void:
	enabled_backend=false;awaiting_permission=false;recognizing=false;opted=false;consent_owner_slot=0;permission_request_authorized=false;topic=""
	if capture.enabled:capture.stop()
	if android.active:android.stop()
	status=why
	_update_ui()

func _utterance(pcm:PackedByteArray)->void:
	if not opted or not enabled_backend or seat==null or not _child_available() or _narrator_busy():return
	capture.stop()
	recognizing=true;status="Recognizing locally..."
	if not desktop.recognize(pcm):recognizing=false;retry_at=now+.4
	_update_ui()

func _finish_android_turn()->bool:
	if not opted or not enabled_backend or seat==null or not _child_available() or _narrator_busy():return false
	if not android.finish():return false
	listening_since=now;status="Finishing speech • on-device"
	_update_ui();return true

func _android_turn_state(state:String)->void:
	if not opted or seat==null or not _child_available():return
	android_last_state=state;listening_since=now
	match state:
		"ready":status="Listening • on-device"
		"hearing":status="Hearing you • on-device"
		"processing":status="Recognizing locally…"
		"busy":status="Speech service busy • retrying"
	_update_ui()

func _recognized(words:String,problem:String)->void:
	recognizing=false
	if not opted or seat==null or not _child_available() or child.current_form!=form:return
	if not problem.is_empty():
		last_voice_result=problem
		_backend_unavailable(problem);return
	if words.strip_edges().is_empty():
		retry_at=now+(1.0 if android_last_state=="busy" else .35)
		status="Speech service busy • retrying" if android_last_state=="busy" else "No words recognized • try again"
		last_voice_result="Speech service busy" if android_last_state=="busy" else "No words recognized"
		_update_ui();return
	# No transcript logging/storage, even if recognition fails.
	if _narrator_busy():
		last_voice_result="Heard you; narrator was speaking"
		retry_at=now+.6;_update_ui();return
	if _dispatch_reply(words):
		if ai.busy:last_voice_result="Heard you; local AI is responding"
		else:last_voice_result="Reply started" if is_instance_valid(reply_player) and reply_player.playing else "Reply audio unavailable"
	else:
		last_voice_result="Heard you; reply interrupted"
	_update_ui()


func _configure_ai()->void:
	if not is_instance_valid(ai) or seat==null:return
	var enabled=SaveGame.get_setting("child_ai_experimental")
	var provider=SaveGame.get_setting("child_ai_provider")
	var port=SaveGame.get_setting("child_ai_port")
	var model=SaveGame.get_setting("child_ai_model")
	ai.configure(enabled is bool and enabled,provider if provider is String else "",int(port) if port is int and port>=1 and port<=65535 else 0,model if model is String else "")
	ai.bind_owner(int(seat.slot),seat.pet.get_instance_id())

func _ai_status(_detail:String)->void:
	_update_ui()

func _dispatch_reply(words:String)->bool:
	if seat==null or not _child_available() or not _seat_ok(seat,RETAIN) or now<reply_until or child.current_form!=form:return false
	# Stop and goodbye must always be local deterministic commands; a
	# generated answer can never override a microphone-off request.
	if BANK.intent(words) in ["stop","goodbye"]:return _respond(words)
	if words.strip_edges().is_empty():return false
	# Only the actual spoken/typed interaction may authorize fresh local AI.
	# Mere proximity and background microphone readiness never authorize it.
	asked_local_setup=true
	var detector=main.get_node_or_null("LocalAISetupAuto")
	if is_instance_valid(detector) and detector.has_method("authorize_first_ask"):detector.authorize_first_ask()
	_configure_ai()
	if ai.enabled and ai.voice_wait:
		status="Warming local voice";_update_ui();return false
	if ai.enabled and ai.available:
		if ai.busy:return false
		if capture.enabled:capture.stop()
		desktop.cancel();android.stop()
		var character:String=str(seat.pet.char_name) if "char_name" in seat.pet else ""
		var serial:int=ai.begin(words,form,character)
		if serial>=0:
			status="Thinking • local AI";_update_ui();return true
		return false
	return _respond(words)

func _ai_generated(serial:int,text:String,emotion:String,stream:AudioStreamWAV)->void:
	if seat==null or not _child_available() or not _seat_ok(seat,RETAIN) or child.current_form!=form or not ai.session.same_owner(int(seat.slot),seat.pet.get_instance_id()) or ai.session.pending_form!=form or _narrator_busy() or ("speech" in child and is_instance_valid(child.speech) and child.speech.speaking()):
		ai.cancel(false);return
	if stream==null or now<reply_until or not is_instance_valid(caption):
		ai.cancel(false);return
	# Actual audio uses the same Voice mixer and actor-facing expression as
	# authored responses; runtime owns the generated turn until it is played.
	reply_form=form
	reply_player=_make_reply_player()
	if reply_player==null:ai.cancel(false);return
	reply_player.stream=stream;reply_player.play()
	if not reply_player.playing or not ai.commit(serial):
		_stop_turn();status="Local voice could not play";_update_ui();return
	reply_until=now+stream.get_length()+.35;retry_at=reply_until+.35
	response_count+=1;status=text;last_voice_result="Reply started"
	caption.text=text;caption.show()
	var expression:="quip" if emotion=="amused" else ("alert" if emotion in ["curious","surprised","annoyed"] else "smile")
	var expression_strength:=.88 if emotion=="amused" else (.65 if emotion in ["excited","surprised","curious","annoyed"] else .60)
	if child.face_overlay:child.face_overlay.begin(expression,expression_strength,minf(3.,reply_until-now))
	ai_giggle_pending=emotion=="amused"
	_update_ui()

func _ai_failed(_serial:int,why:String)->void:
	status=why;last_voice_result=why;retry_at=now+.6
	_update_ui()


func _make_reply_player()->AudioStreamPlayer3D:
	if not is_instance_valid(child) or not is_instance_valid(child.body):return null
	# Attach to the actual moving child at mouth height; the device's
	# active 3D listener handles stereo/surround and distance naturally.
	var voice:=AudioStreamPlayer3D.new()
	voice.name="NearbyChildReply"
	voice.bus="Voice" if AudioServer.get_bus_index("Voice")>=0 else "Master"
	voice.position=Vector3(0,1.65,0)
	voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	voice.unit_size=7.0
	voice.max_db=0.0
	voice.max_distance=20.0
	voice.panning_strength=1.0
	child.body.add_child(voice)
	return voice

func _respond(words:String)->bool:
	if seat==null or not _child_available() or not _seat_ok(seat,RETAIN) or now<reply_until or child.current_form!=form:return false
	var routed:Dictionary=BANK.route(words,topic)
	var intent:String=routed.intent
	topic=str(routed.topic)
	if intent.is_empty():return false
	if intent=="hello" and last_intent=="hello":intent="hello_again"
	last_intent=intent
	_stop_turn()
	if intent in ["stop","goodbye"]:opted=false;enabled_backend=false;consent_owner_slot=0;topic="";suppressed_until_leave=true
	var line:String=BANK.LINES.get(intent,BANK.LINES.unknown)
	var key:=form+"_"+intent
	var path:="res://assets/voices/child_chat/"+key+".ogg"
	var audio:AudioStream=load(path) if ResourceLoader.exists(path) else null
	reply_form=form
	reply_player=_make_reply_player()
	if reply_player==null:return false
	reply_player.stream=audio
	if audio:
		# Narration and child conversation are separate switches. The Voice
		# bus still respects the owner’s master/voice-volume settings.
		reply_player.play()
	else:
		# Keep the exact caption; do not silently substitute a system TTS
		# voice or speak an unrelated line if a packaged clip is missing.
		push_warning("Missing child conversation voice clip: "+key)
	reply_until=now+maxf(audio.get_length()+.4 if audio else 0.,2.2+line.length()*.04)
	retry_at=reply_until+.35
	response_count+=1
	status=line
	caption.text=line
	caption.show()
	if child.face_overlay:child.face_overlay.begin("quip" if intent in ["joke","favorite","larry"] else "smile",.60,minf(3.,reply_until-now))
	_update_ui()
	return true

func replying()->bool:
	return seat!=null and reply_until>now and reply_form==form

func engaged()->bool:
	return seat!=null and (opted or replying() or (is_instance_valid(ai) and ai.busy))

func look_target()->Vector3:
	if replying() and is_instance_valid(seat.cam) and is_instance_valid(seat.cam.cam):return seat.cam.cam.global_position
	return Vector3.INF

func _build_ui()->void:
	panel=PanelContainer.new()
	panel.name="LocalChildConversation"
	panel.mouse_filter=Control.MOUSE_FILTER_PASS
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.position=Vector2(12,125)
	panel.custom_minimum_size=Vector2(225,0)
	seat.view.add_child(panel)
	column=VBoxContainer.new();panel.add_child(column)
	var row:=HBoxContainer.new();column.add_child(row)
	toggle=Button.new();toggle.text="Voice conversation (F6)";toggle.tooltip_text="Near the narrator’s child, local microphone only. No voice audio is saved or sent. Toggle off in Settings or here."
	row.add_child(toggle);toggle.pressed.connect(_toggle)
	type_button=Button.new();type_button.text="Type";row.add_child(type_button);type_button.pressed.connect(func():
		input.visible=not input.visible
		if input.visible:input.grab_focus())
	finish_button=Button.new();finish_button.text="Done speaking";finish_button.hide()
	column.add_child(finish_button);finish_button.pressed.connect(_finish_android_turn)
	caption=Label.new();caption.custom_minimum_size=Vector2(225,0);caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_font_size_override("font_size",15);column.add_child(caption)
	ai_hint=Label.new();ai_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;ai_hint.custom_minimum_size.x=225;ai_hint.add_theme_font_size_override("font_size",13);ai_hint.hide();column.add_child(ai_hint)
	ai_setup_button=Button.new();ai_setup_button.text="Set up local AI";ai_setup_button.hide();column.add_child(ai_setup_button);ai_setup_button.pressed.connect(_open_local_setup)
	input=LineEdit.new();input.max_length=240;input.placeholder_text="Say something to the child…";input.hide();column.add_child(input)
	input.text_submitted.connect(func(words):input.clear();input.hide();input.release_focus();_dispatch_reply(words))
	_update_ui()

func _open_local_setup()->void:
	if seat==null or not _child_available() or not _seat_ok(seat,RETAIN):return
	var menu=main.menu_for(int(seat.slot)) if main.has_method("menu_for") else null
	if not is_instance_valid(menu):menu=main.get("pause")
	if is_instance_valid(menu) and menu.has_method("show_local_ai_setup"):
		_stop_turn();menu.show_local_ai_setup(int(seat.slot))

func _update_ui()->void:
	if not is_instance_valid(panel):return
	# Global preference, OS permission and actual listening are different.
	# A denied/unavailable backend should offer Retry rather than falsely
	# advertise a working microphone or invert the saved feature setting.
	var shortcut := "" if OS.get_name()=="Android" else " (F6)"
	if not feature_enabled:toggle.text="Enable mic"+shortcut
	elif not opted:toggle.text="Retry mic"+shortcut
	else:toggle.text="Disable mic"+shortcut
	if is_instance_valid(ai_hint) and is_instance_valid(ai):
		ai_hint.visible=ai.enabled
		ai_hint.text=ai.state if ai.available or ai.busy or ai.voice_wait else "Fixed replies • "+ai.state
	if is_instance_valid(ai_setup_button) and is_instance_valid(ai):
		var detector=main.get_node_or_null("LocalAISetupAuto") if is_instance_valid(main) else null
		var ready:bool=is_instance_valid(detector) and detector.has_method("selection_ready_now") and detector.selection_ready_now() and detector.has_method("voice_files_ready") and detector.voice_files_ready()
		ai_setup_button.visible=asked_local_setup and (not ai.enabled or not ready or (not ai.available and not ai.busy and not ai.voice_wait))
	if is_instance_valid(finish_button):
		finish_button.visible=OS.get_name()=="Android" and feature_enabled and opted and enabled_backend and android.active and android.hearing and not android.finishing and not replying()
	if replying():return
	caption.text=_voice_caption(OS.get_name()=="Android")
	caption.show()

func _voice_caption(android_ui:bool)->String:
	var message:=status if feature_enabled and not status.is_empty() else ("Voice near story characters only • nothing saved" if feature_enabled else "Voice conversation OFF • Settings")
	if android_ui and feature_enabled and not last_voice_result.is_empty() and last_voice_result!=status:
		message+="\nLast voice: "+last_voice_result
	return message

func _toggle()->void:
	if feature_enabled and not opted:
		# Explicit retry of a permission-denied/paused/unavailable session;
		# don't silently turn the whole feature off.
		if not replying():_enable(true)
		return
	SaveGame.set_setting("child_voice_conversation",not feature_enabled)
	feature_enabled=not feature_enabled
	if feature_enabled:_enable(true)
	else:_disable()

func _unhandled_key_input(event:InputEvent)->void:
	if seat!=null and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F6:
		_toggle();get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		foreground=false
		if is_instance_valid(capture):_stop_turn()
		if is_instance_valid(ai):ai.suspend()
		if opted:retry_at=now+1.
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		foreground=true;retry_at=now+1.
		resume_permission_check=true

func _exit_tree()->void:
	_stop_turn()
	if is_instance_valid(panel):panel.queue_free()
