extends SceneTree
## Actual selected local desktop text backend + actual optional local TTS
## pack + real ChildConversation typed entry + actual 3D voice mixer.
## No microphone/user voice, no full world or physical phone assertion.
var passed:=0
var failed:=0
class Board extends Node3D:
	var players:Array=[]
	var in_cutscene:=false
	var guest:=true
	func is_playing()->bool:return true
	func menu_for(_slot):return null
class Hero extends CharacterBody3D:
	var controlled:=true
	var fainted:=false
	var death_active:=false
	var roster_dormant:=false
	var dozing:=false
	var bubble_visit:=false
	var frozen:=false
	var menu_input_blocked:=false
	var puppet:=false
	var char_name:="Stiffles"
class Seat extends RefCounted:
	var slot:=1
	var remote:=false
	var leaving:=false
	var pet:Hero
	var view:Control
class Child extends Node:
	var available:=true
	var body:CharacterBody3D
	var shadow_active:=false
	var story_owner:=""
	var mansion_glitch:=-1.
	var story_departing:=false
	var current_form:="daughter"
	var network_point:=Vector3.ZERO
	var face_overlay=null
var chat
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	passed+=int(ok);failed+=int(not ok);print("CHILD AI COMBINED ", "PASS " if ok else "FAIL ",label)
func wait_until(condition:Callable,seconds:float)->bool:
	var start=Time.get_ticks_msec()
	while not condition.call() and Time.get_ticks_msec()-start<int(seconds*1000):
		await process_frame
	return bool(condition.call())
func amps(capture:AudioEffectCapture)->Vector2:
	var samples:=capture.get_buffer(capture.get_frames_available())
	var sum:=Vector2.ZERO
	for frame in samples:
		sum+=Vector2(frame.x*frame.x,frame.y*frame.y)
	return Vector2(sqrt(sum.x/maxi(1,samples.size())),sqrt(sum.y/maxi(1,samples.size())))
func sample_at(cam:Camera3D,position:Vector3,capture:AudioEffectCapture,player:AudioStreamPlayer3D)->Vector2:
	player.stop()
	cam.position=position
	await create_timer(.12).timeout
	capture.clear_buffer()
	player.play(0.1)
	await create_timer(.45).timeout
	var result:=amps(capture)
	player.stop()
	return result
func run():
	if not OS.get_user_data_dir().contains("child-ai-combined."):quit(2);return
	var save=load("res://scripts/save_game.gd")
	save.set_setting("child_voice_conversation",false)
	save.set_setting("child_ai_experimental",true)
	save.set_setting("child_ai_provider","llama_cpp")
	save.set_setting("child_ai_port",18652)
	save.set_setting("child_ai_model","child-local")
	var board:=Board.new();root.add_child(board)
	root.audio_listener_enable_3d=true
	var cam:=Camera3D.new();board.add_child(cam);cam.position=Vector3(0,1.65,3);cam.make_current()
	var actor:=Child.new();board.add_child(actor);actor.body=CharacterBody3D.new();board.add_child(actor.body)
	var seat:=Seat.new();seat.pet=Hero.new();board.add_child(seat.pet);seat.pet.position.x=2;seat.view=Control.new();board.add_child(seat.view);board.players.append(seat)
	chat=load("res://scripts/story/child_conversation.gd").new().setup(board,actor)
	board.add_child(chat);chat.set_process(false)
	await process_frame
	chat._attach_seat(seat)
	var voice_bus:=AudioServer.get_bus_index("Voice")
	var capture:=AudioEffectCapture.new();capture.buffer_length=1.0;AudioServer.add_bus_effect(voice_bus,capture)
	if not await wait_until(func():return chat.ai.available,35.):
		check(false,"local model and voice pack ready: "+chat.ai.state);board.queue_free();await process_frame;quit(1);return
	check(true,"actual local model and persistent voice ready")
	chat.input.text_submitted.emit("My favorite color is turquoise. What's yours?")
	if not await wait_until(func():return chat.response_count==1 or not chat.ai.busy,45.):
		check(false,"first live turn timed out");board.queue_free();await process_frame;quit(1);return
	if chat.response_count!=1:
		check(false,"first generated voice reply failed: "+chat.status);board.queue_free();await process_frame;quit(1);return
	var reply1:String=chat.caption.text
	print("SYNTHETIC REPLY 1: ",reply1)
	check(chat.reply_player is AudioStreamPlayer3D and chat.reply_player.stream is AudioStreamWAV and chat.reply_player.get_parent()==actor.body,"actual generated WAV attached to child mouth, not prerecorded voice")
	check(chat.ai.session.history.size()==2,"spoken result commits actual local memory")
	capture.clear_buffer();await create_timer(.45).timeout
	var voiced:=amps(capture)
	check(maxf(voiced.x,voiced.y)>.001,"real audible mixed voice signal")
	var left:=await sample_at(cam,Vector3(3,1.65,2),capture,chat.reply_player)
	var right:=await sample_at(cam,Vector3(-3,1.65,2),capture,chat.reply_player)
	var far:=await sample_at(cam,Vector3(0,1.65,24),capture,chat.reply_player)
	print("SPATIAL left=",left," right=",right," beyond max=",far)
	check(left.x>left.y*1.08 and right.y>right.x*1.08,"stereo channels reverse with listener side")
	check(maxf(far.x,far.y)<maxf(left.x,left.y)*.10,"distance attenuates voice outside 20m")
	cam.position=Vector3(0,1.65,3)
	chat._stop_turn()
	chat.input.text_submitted.emit("What color did I say I liked?")
	await wait_until(func():return chat.response_count==2 or not chat.ai.busy,45.)
	print("SYNTHETIC REPLY 2: ",chat.caption.text)
	check(chat.response_count==2 and chat.caption.text.to_lower().contains("turquoise") and chat.ai.session.history.size()==4,"actual model recalls prior synthetic conversation and speaks it")
	chat._stop_turn()
	chat.input.text_submitted.emit("Tell me a silly joke about Larry.")
	check(chat.ai.busy,"third real request starts")
	chat._leave_seat()
	check(chat.ai.session.history.is_empty() and not chat.ai.busy,"leaving clears history and stops provider")
	await create_timer(.6).timeout
	check(chat.response_count==2,"no reply arrives after leaving")
	AudioServer.remove_bus_effect(voice_bus,AudioServer.get_bus_effect_count(voice_bus)-1)
	board.queue_free()
	await process_frame;await process_frame
	print("CHILD AI COMBINED ",passed,"/",passed+failed)
	quit(int(failed>0))
