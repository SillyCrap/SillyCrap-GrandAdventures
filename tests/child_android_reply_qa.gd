extends SceneTree
## Scope: genuine Android callback adapter and genuine bundled voice path; no physical mic.
var failures:=0
var checks:=0
var states:Array=[]
var results:Array=[]
class JavaString extends RefCounted:
 func toString()->String:return "hello"
class JavaIterator extends RefCounted:
 func hasNext()->bool:return true
 func next():return JavaString.new()
class JavaList extends RefCounted:
 func iterator():return JavaIterator.new()
class Bundle extends RefCounted:
 func getStringArrayList(_key:String):return JavaList.new()
 func getFloatArray(_key:String):return PackedFloat32Array([.92])
class LowConfidenceBundle extends Bundle:
 func getFloatArray(_key:String):return PackedFloat32Array([.20])
class UiActivity extends RefCounted:
 var jobs:Array[Callable]=[]
 func runOnUiThread(action:Callable):jobs.append(action)
 func flush():
  while not jobs.is_empty():jobs.pop_front().call()
class AndroidRuntimeFixture extends RefCounted:
 func createRunnableFromGodotCallable(action:Callable):return action
class RecognizerFixture extends RefCounted:
 var finishes:=0
 var cancels:=0
 var destroys:=0
 func stopListening():finishes+=1
 func cancel():cancels+=1
 func destroy():destroys+=1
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
class NarratorFixture extends Node:
 var speak:=false
 var player:AudioStreamPlayer
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print("CHILD ANDROID ","PASS " if ok else "FAIL ",label)
func run():
 var STT=load("res://scripts/story/child_stt_android.gd")
 var CHAT=load("res://scripts/story/child_conversation.gd")
 var board=Board.new();root.add_child(board)
 root.audio_listener_enable_3d=true
 var cam=Camera3D.new();board.add_child(cam);cam.position=Vector3(0,1.65,3);cam.make_current()
 var actor=Child.new();board.add_child(actor);actor.body=CharacterBody3D.new();board.add_child(actor.body)
 var seat=Seat.new();seat.pet=Hero.new();board.add_child(seat.pet);seat.pet.position.x=2.;seat.view=Control.new();board.add_child(seat.view);board.players.append(seat)
 var narrator=NarratorFixture.new();narrator.name="Narrator";board.add_child(narrator)
 var chat=CHAT.new().setup(board,actor);board.add_child(chat);chat.set_process(false)
 await process_frame
 chat.seat=seat;chat.form="daughter";chat.opted=true;chat.enabled_backend=true;chat._build_ui()
 var voice_bus=AudioServer.get_bus_index("Voice")
 check(voice_bus>=0 and AudioServer.get_bus_send(voice_bus)=="Master" and not AudioServer.is_bus_mute(voice_bus),"actual Voice bus routes to unmuted Master")
 var capture=AudioEffectCapture.new()
 capture.buffer_length=1.0
 AudioServer.add_bus_effect(voice_bus,capture)
 capture.clear_buffer()
 var stt=chat.android;stt.turn_state.connect(func(value):states.append(value));stt.result.connect(func(words,problem):results.append([words,problem]))
 stt.active=true;stt.generation=20
 var listener=STT.Listener.new();listener.target=weakref(stt);listener.serial=20
 check(not stt.device_ready,"queued start is not ready")
 listener.onReadyForSpeech(null);await process_frame
 check(stt.device_ready and chat.status=="Listening • on-device","actual readiness callback updates visible status")
 listener.onBeginningOfSpeech();await process_frame
 check(stt.hearing and chat.status=="Hearing you • on-device","speech-start callback updates visible status")
 listener.onEndOfSpeech();await process_frame
 check(not stt.hearing and chat.status.begins_with("Recognizing"),"end of speech enters recognition")
 listener.onResults(Bundle.new());await process_frame
 check(results.size()==1 and results[0][0]=="hello","erased Java-like string explicitly decoded, delivered once")
 check(chat.response_count==1 and chat.reply_player.playing and chat.reply_player.stream.resource_path.ends_with("daughter_hello.ogg"),"real recorded Bella reply starts while narrator disabled")
 check(chat.reply_player.stream.get_length()>1.,"imported OGG stream has real duration")
 check(chat.last_voice_result=="Reply started","successful recognition records only reply outcome")
 check(chat.reply_player.bus=="Voice","reply routes to the actual Voice bus")
 check(chat.reply_player is AudioStreamPlayer3D and chat.reply_player.get_parent()==actor.body and is_equal_approx(chat.reply_player.position.y,1.65),"reply is a real mouth-height 3D source attached to the moving child")
 await create_timer(.50).timeout
 var frames=capture.get_frames_available()
 var samples=capture.get_buffer(frames)
 var peak:=0.0
 for sample in samples:
  peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
 print("CHILD ANDROID MIX frames=",frames," peak=",peak)
 check(frames>0 and peak>.001,"genuine daughter reply produces audible signal on Voice bus")

 listener.onResults(Bundle.new());await process_frame
 check(results.size()==1 and chat.response_count==1,"late callback rejected by generation")
 chat._stop_turn();chat.opted=true;chat.enabled_backend=true
 stt.active=true;stt.generation=30;listener.serial=30
 listener.onResults(LowConfidenceBundle.new());await process_frame
 check(results.size()==2 and results[1][0].is_empty() and chat.response_count==1,"low-confidence speech never fabricated")
 check(chat.last_voice_result=="No words recognized","no-match outcome retained")
 chat._android_turn_state("ready")
 check(chat._voice_caption(true).contains("Last voice: No words recognized") and not chat._voice_caption(false).contains("Last voice"),"Android caption retains previous outcome across listening retry without desktop change")
 stt.active=true;stt.generation=40;listener.serial=40
 listener.onError(8);await process_frame
 check(chat.status.begins_with("Speech service busy") and chat.retry_at>=chat.now+1.,"busy service explicitly retries without false listening")
 check(chat.last_voice_result=="Speech service busy","busy outcome distinct from no match")
 stt.active=true;stt.generation=45;listener.serial=45
 listener.onError(13);await process_frame
 check(not chat.opted and chat.status.contains("offline speech unavailable") and chat.status.contains("code 13"),"offline language failure actionable; no cloud fallback")
 chat.opted=true;chat.enabled_backend=true
 stt.active=true;stt.generation=50;listener.serial=50
 board.in_cutscene=true;listener.onResults(Bundle.new());await process_frame
 check(chat.response_count==1,"late recognition suppressed in cutscene")
 board.in_cutscene=false;chat._stop_turn();chat.opted=true;chat.enabled_backend=true;chat.form="son";actor.current_form="son";chat.last_intent=""
 check(chat._respond("hello") and chat.reply_player.playing and chat.reply_player.stream.resource_path.ends_with("son_hello.ogg"),"distinct male clip plays with narrator off")
 chat._stop_turn();chat.opted=true;chat.enabled_backend=true;chat.form="daughter";actor.current_form="daughter";chat.last_intent=""
 chat.input.text_submitted.emit("hello")
 check(chat.response_count==3 and chat.reply_player.playing and chat.reply_player.stream.resource_path.ends_with("daughter_hello.ogg"),"real Type input signal triggers the same daughter voice")
 chat._stop_turn();chat.opted=true;chat.enabled_backend=true;chat.last_intent=""
 var ui=UiActivity.new();stt.activity=ui;stt.runtime=AndroidRuntimeFixture.new()
 var rec=RecognizerFixture.new();stt.recognizer=rec;stt.active=true;stt.generation=60;stt.hearing=true;stt.device_ready=true
 listener=STT.Listener.new();listener.target=weakref(stt);listener.serial=60;stt.listener=listener
 var before_results=results.size()
 chat.finish_button.pressed.emit()
 check(stt.finishing and stt.active and stt.generation==60 and chat.status.begins_with("Finishing"),"manual endpoint preserves the active callback and does not cancel")
 check(not chat._finish_android_turn(),"duplicate finish rejected")
 ui.flush()
 check(rec.finishes==1 and rec.cancels==0 and stt.active,"UI-thread stopListening requests captured speech result")
 listener.onBeginningOfSpeech();await process_frame
 check(not stt.hearing and stt.finishing,"stale hearing event cannot reopen a finished turn")
 listener.onResults(Bundle.new());await process_frame;ui.flush()
 check(results.size()==before_results+1 and chat.response_count==4 and chat.reply_player.playing and rec.destroys==1,"delayed final callback plays actual daughter and then releases service")
 chat._stop_turn();ui.flush();chat.opted=true;chat.enabled_backend=true
 rec=RecognizerFixture.new();stt.recognizer=rec;stt.active=true;stt.generation=70;stt.hearing=true;stt.device_ready=true
 listener=STT.Listener.new();listener.target=weakref(stt);listener.serial=70;stt.listener=listener
 check(chat._finish_android_turn(),"watchdog uses the same graceful finish path")
 listener.onEndOfSpeech();ui.flush();await process_frame
 check(rec.finishes==0 and stt.active,"natural end before queued finish avoids duplicate endpoint")
 chat._stop_turn();ui.flush()
 rec=RecognizerFixture.new();stt.recognizer=rec;stt.active=true;stt.generation=80;stt.hearing=true;stt.device_ready=true
 listener=STT.Listener.new();listener.target=weakref(stt);listener.serial=80;stt.listener=listener
 board.in_cutscene=true
 check(not chat._finish_android_turn() and rec.finishes==0,"cutscene forbids finish")
 board.in_cutscene=false
 check(chat._finish_android_turn(),"ordinary finish queued before leave")
 chat._leave_seat();ui.flush()
 check(rec.finishes==0 and rec.destroys==1 and not stt.active,"leaving invalidates queued finish and releases microphone")
 chat._disable();check(chat.last_voice_result.is_empty(),"mic off clears outcome");chat._stop_turn();AudioServer.remove_bus_effect(voice_bus,AudioServer.get_bus_effect_count(voice_bus)-1);board.queue_free();await process_frame;await process_frame
 print("CHILD ANDROID REPLY QA ",checks-failures,"/",checks)
 quit(1 if failures else 0)
