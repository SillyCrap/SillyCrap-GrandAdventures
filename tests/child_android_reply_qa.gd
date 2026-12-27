extends SceneTree
## Scope: genuine Android callback adapter and genuine bundled voice path; no physical mic.
const STT=preload("res://scripts/story/child_stt_android.gd")
const CHAT=preload("res://scripts/story/child_conversation.gd")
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
class Narrator extends Node:
 var speak:=false
 var player:AudioStreamPlayer
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print("CHILD ANDROID ","PASS " if ok else "FAIL ",label)
func run():
 var board=Board.new();root.add_child(board)
 var actor=Child.new();board.add_child(actor);actor.body=CharacterBody3D.new();board.add_child(actor.body)
 var seat=Seat.new();seat.pet=Hero.new();board.add_child(seat.pet);seat.pet.position.x=2.;seat.view=Control.new();board.add_child(seat.view);board.players.append(seat)
 var narrator=Narrator.new();narrator.name="Narrator";board.add_child(narrator)
 var chat=CHAT.new().setup(board,actor);board.add_child(chat);chat.set_process(false)
 await process_frame
 chat.seat=seat;chat.form="daughter";chat.opted=true;chat.enabled_backend=true;chat._build_ui()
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
 listener.onResults(Bundle.new());await process_frame
 check(results.size()==1 and chat.response_count==1,"late callback rejected by generation")
 chat._stop_turn();chat.opted=true;chat.enabled_backend=true
 stt.active=true;stt.generation=30;listener.serial=30
 listener.onResults(LowConfidenceBundle.new());await process_frame
 check(results.size()==2 and results[1][0].is_empty() and chat.response_count==1,"low-confidence speech never fabricated")
 stt.active=true;stt.generation=40;listener.serial=40
 listener.onError(8);await process_frame
 check(chat.status.begins_with("Speech service busy") and chat.retry_at>=chat.now+1.,"busy service explicitly retries without false listening")
 stt.active=true;stt.generation=50;listener.serial=50
 board.in_cutscene=true;listener.onResults(Bundle.new());await process_frame
 check(chat.response_count==1,"late recognition suppressed in cutscene")
 board.in_cutscene=false;chat._stop_turn();chat.opted=true;chat.enabled_backend=true;chat.form="son";actor.current_form="son";chat.last_intent=""
 check(chat._respond("hello") and chat.reply_player.playing and chat.reply_player.stream.resource_path.ends_with("son_hello.ogg"),"distinct male clip plays with narrator off")
 chat._stop_turn();board.queue_free();await process_frame;await process_frame
 print("CHILD ANDROID REPLY QA ",checks-failures,"/",checks)
 quit(1 if failures else 0)
