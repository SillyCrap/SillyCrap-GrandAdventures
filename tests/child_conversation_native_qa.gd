extends SceneTree
## Genuine imported child rigs + native seat UI and real local recognizer
## with supplied/generated test PCM (never recording player audio).
var n:=0
var bad:=0
var recognized:=""
var recognition_problem:=""
var done:=false
class Board extends Node3D:
 var players:Array=[]
 var in_cutscene:=false
 var guest:=false
 var net
 var level
 var pause
 var live:=true
 func is_playing():return live
 func player(i:int):
  for p in players:
   if p.slot==i:return p
  return null
 func menu_for(_i:int):return null
 func local_split_menu_mode():return false
class HeroShell extends CharacterBody3D:
 var controlled:=true
 var fainted:=false
 var death_active:=false
 var roster_dormant:=false
 var dozing:=false
 var bubble_visit:=false
 var frozen:=false
 var menu_input_blocked:=false
 var puppet:=false
class CameraShell extends Node:
 var cam:Camera3D
class Seat:
 var slot:int
 var pet:HeroShell
 var remote:=false
 var leaving:=false
 var view:Control
 var vp:SubViewport
 var cam:CameraShell
func check(ok:bool,label:String):
 n+=1
 if not ok:bad+=1
 print("CHILD CHAT ","PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func ticks(num:int):
 for i in num:await process_frame
func seat(board:Board,id:int,pos:Vector3)->Seat:
 var q:=Seat.new();q.slot=id
 q.pet=HeroShell.new();board.add_child(q.pet);q.pet.position=pos
 q.view=Control.new();q.view.size=Vector2(800,500);board.add_child(q.view)
 q.vp=SubViewport.new();q.vp.size=Vector2i(800,500);q.vp.world_3d=board.get_world_3d();q.view.add_child(q.vp)
 q.cam=CameraShell.new();q.vp.add_child(q.cam);q.cam.cam=Camera3D.new();q.cam.add_child(q.cam.cam);q.cam.cam.make_current()
 board.players.append(q);return q
func wait_result(stt:Node,pcm:PackedByteArray)->void:
 done=false;recognized="";recognition_problem=""
 stt.recognize(pcm)
 for i in 600:
  if done:break
  await create_timer(.01).timeout
func run():
 var saves=load("res://scripts/save_game.gd")
 saves.settings=saves.DEFAULTS.duplicate()
 var board:=Board.new();root.add_child(board)
 var a:=seat(board,1,Vector3(20,0,0));var b:=seat(board,2,Vector3(2,0,0))
 var child=load("res://scripts/narrator_daughter.gd").install(board)
 child.set_physics_process(false)
 check(child.available,"actual daughter source rig available")
 if not child.available:quit(1);return
 child.body.global_position=Vector3.ZERO;child.body.show();child.travel.phase=child.TRAVEL.Phase.PRESENT
 var chat=child.conversation
 await ticks(8)
 chat.scan_left=0.;chat._process(.26)
 check(chat.seat==b and chat.panel.get_parent()==b.view and chat.feature_enabled and not chat.capture.enabled,"nearest local P2 panel; default enabled, no headless microphone access")
 check(a.view.get_child_count()==1,"far seat no conversation UI")
 check(chat._respond("Tell me a joke") and chat.reply_player.stream.resource_path.ends_with("daughter_joke.ogg"),"actual Bella audio for typed fallback")
 check(chat.caption.text.contains("goat") and chat.replying(),"meaningful in-character private reply")
 chat._stop_turn()
 # Actual current form swap, not a fake flag.
 var form:Dictionary=child._load_form(child.SON_RIG)
 check(not form.is_empty(),"genuine separate son source rig available")
 if form.is_empty():quit(1);return
 child._install_form(form,"son")
 chat.scan_left=0.;chat._process(.26)
 check(chat.seat==b and chat.form=="son" and not chat.capture.enabled,"form swap closes old voice turn and updates eligibility")
 check(chat._respond("how are you") and chat.reply_player.stream.resource_path.ends_with("son_well.ogg"),"distinct provisional male source clip, shared persona")
 chat._stop_turn()
 b.pet.global_position=Vector3(20,0,0)
 chat.scan_left=0.;chat._process(.26)
 check(chat.seat==null and chat.panel==null and not chat.capture.enabled,"walking away destroys local panel and stops capture")
 a.pet.global_position=Vector3(2,0,0)
 chat.scan_left=0.;chat._process(.26)
 check(chat.seat==a and chat.form=="son","other nearby local seat can converse")
 check(chat._respond("hello"),"real son spoken reply available")
 board.in_cutscene=true;chat._process(.01)
 check(chat.seat==null and not chat.replying() and chat.reply_player==null and not chat.capture.enabled,"global cinematic interrupts voice and capture immediately")
 board.in_cutscene=false
 chat.scan_left=0.;chat._process(.26)
 check(chat.seat==a,"gameplay reentry restores eligible panel only")
 var cut:=Camera3D.new();a.vp.add_child(cut);cut.make_current()
 chat._process(.01)
 check(chat.seat==null and not chat.capture.enabled,"private ferry/opening alternate camera lease also blocks")
 a.cam.cam.make_current();cut.queue_free()
 chat.scan_left=0.;chat._process(.26)
 child.body.hide();chat._process(.01)
 check(chat.seat==null and not chat.capture.enabled,"vanish stops microphone/response")
 child.body.show();child.network_point=Vector3.ZERO;board.guest=true
 a.pet.puppet=true;chat.scan_left=0.;chat._process(.26)
 check(chat.seat==a,"actual visible replicated child permits own guest seat")
 a.remote=true;chat.scan_left=0.;chat._process(.26)
 check(chat.seat==null,"remote/nonlocal controller excluded")
 a.remote=false;board.guest=false;a.pet.puppet=false
 chat.scan_left=0.;chat._process(.26)
 check(chat.seat==a,"host eligible again")
 # Default-on desktop in dummy/headless has no audio hardware; never claims listening.
 chat._enable();chat._process(.8)
 check(not chat.capture.enabled and not chat.enabled_backend and chat.status.to_lower().contains("microphone"),"headless unavailable mic state, never claims listening")
 chat._disable()
 saves.settings["child_voice_conversation"]=false;chat._process(.01)
 check(not chat.feature_enabled and not chat.opted and not chat.capture.enabled,"actual Settings OFF immediately stops and suppresses voice")
 saves.settings["child_voice_conversation"]=true;chat._process(.01)
 check(chat.feature_enabled and not chat.capture.enabled,"actual Settings ON resumes eligibility but not absent mic")
 # Genuine shipped sidecar process: exact real PCM, no live microphone needed.
 var stt=chat.desktop
 stt.result.connect(func(words,err):recognized=words;recognition_problem=err;done=true)
 var root_dir=OS.get_environment("CHILD_CHAT_FIXTURES")
 check(stt.support_reason()=="","shipped self-contained offline helper present")
 for pair in [["hello","hello"],["joke","joke"],["well","well"],["help","help"],["meta","meta"],["dad","dad"],["stop","stop"]]:
  var pcm=FileAccess.get_file_as_bytes(root_dir.path_join(pair[0]+".raw"))
  await wait_result(stt,pcm)
  check(done and recognition_problem=="" and chat.BANK.intent(recognized)==pair[1],"real helper PCM recognized "+pair[0]+" -> "+recognized)
 # In-memory VAD receives real 16k waveform plus quiet tail; outputs one bounded utterance.
 var mic=chat.capture
 var emitted:Array=[]
 mic.utterance.connect(func(data):emitted.append(data))
 var pcm=FileAccess.get_file_as_bytes(root_dir.path_join("joke.raw"))
 var padded:=PackedVector2Array();padded.resize(320)
 for i in 12:mic.consume(padded,16000.)
 for offset in range(0,pcm.size(),640):
  var frames:=PackedVector2Array()
  for x in range(offset,mini(offset+640,pcm.size()),2):
   if x+1<pcm.size():
    var v:=float(pcm.decode_s16(x))/32768.
    frames.append(Vector2(v,v))
  mic.consume(frames,16000.)
 for i in 40:mic.consume(padded,16000.)
 check(emitted.size()==1 and emitted[0].size()>8000 and emitted[0].size()<=192000,"actual VAD emits one bounded utterance from real waveform")
 if emitted.size()==1:
  await wait_result(stt,emitted[0])
  print("VAD RECOGNIZED ",recognized," bytes ",emitted[0].size()," problem ",recognition_problem)
  check(done and chat.BANK.intent(recognized)=="joke","VAD-to-native helper genuine integrated recognition")
  # Real controller recognition callback dispatch, language -> response,
  # not a direct fake recognized string or typed path.
  chat.set_process(false);chat._stop_turn();chat.opted=true;chat.enabled_backend=true;chat.consent_owner_slot=a.slot
  chat.topic="";chat.last_intent="";chat.suppressed_until_leave=false
  var prior_count:int=chat.response_count
  chat._utterance(emitted[0])
  for i in 600:
   if chat.response_count>prior_count:break
   await create_timer(.01).timeout
  print("VAD ROUTED ",chat.response_count, " prior ",prior_count," transcript ",recognized," status ",chat.status," seat ",chat.seat!=null," topic ",chat.topic)
  check(chat.response_count==prior_count+1 and is_instance_valid(chat.reply_player) and chat.reply_player.stream.resource_path.ends_with("son_joke.ogg"),"actual microphone VAD PCM -> local native STT -> bounded son voice reply")
  chat._stop_turn();chat.opted=true;chat.enabled_backend=true
  chat._utterance(emitted[0]);board.in_cutscene=true;chat._process(.01)
  for i in 300:
   if stt.worker==null:break
   await create_timer(.01).timeout
  check(stt.worker==null and not chat.capture.enabled and chat.reply_player==null and chat.seat==null,"scene entering during recognition stops real process and suppresses pending response")
  board.in_cutscene=false;chat._disable();chat.scan_left=0.;chat._process(.26)
  chat.set_process(true)
 # Three real sequential spoken conversations through the helper and
 # response routing, not direct text injection; all speech is test PCM.
 chat.set_process(false)
 for conversation in [
  [["dad","dad","dad"],["more","dad_more","dad"],["brother","same_child","same_child"],["why","unknown_followup","same_child"]],
  [["joke","joke","joke"],["why","joke_more","joke"],["funny","humor","joke"]],
  [["help","help","help"],["mean","help_more","help"],["greet","well","well"],["bye","goodbye",""]]
 ]:
  chat._stop_turn();chat.topic="";chat.last_intent="";chat.opted=true;chat.enabled_backend=true;chat.suppressed_until_leave=false
  for row in conversation:
   var before:int=chat.response_count
   done=false;recognized=""
   chat._utterance(FileAccess.get_file_as_bytes(root_dir.path_join(row[0]+".raw")))
   for turn in 600:
    if chat.response_count>before:break
    await create_timer(.01).timeout
   var selected:String=chat.reply_player.stream.resource_path if is_instance_valid(chat.reply_player) and chat.reply_player.stream else ""
   print("CONTEXT ",row[0]," transcript=",recognized," reply=",selected," topic=",chat.topic)
   check(chat.response_count==before+1 and selected.ends_with("son_"+row[1]+".ogg") and chat.topic==row[2],"spoken context "+row[0]+" -> "+row[1])
   chat._stop_turn()
 check(not chat.opted and chat.suppressed_until_leave,"spoken goodbye stops microphone until leaving")
 chat._disable();chat.set_process(true)
 # Cancel in-flight local helper promptly and prevent result dispatch.
 done=false
 stt.recognize(pcm);stt.cancel()
 for i in 300:
  if stt.worker==null:break
  await create_timer(.01).timeout
 check(stt.worker==null and stt.pid==-1 and not done,"cancel releases native helper process and rejects stale result")
 # No voice recording on disk; pure PCM fixtures owned by this test.
 var silence:=PackedByteArray();silence.resize(32000)
 await wait_result(stt,silence)
 check(done and recognized.is_empty(),"silence never interpreted as player speech")
 for amplitude in [30,1500,5000]:
  var noise:=FileAccess.get_file_as_bytes(root_dir.path_join("../noise-%d.raw"%amplitude))
  await wait_result(stt,noise)
  check(done and recognized.is_empty(),"deterministic noise rejected at amplitude "+str(amplitude))
 var unsupported:=FileAccess.get_file_as_bytes(root_dir.path_join("unknown.raw"))
 await wait_result(stt,unsupported)
 check(done and recognized.is_empty(),"out-of-grammar spoken sentence rejected rather than unrelated answer")
 # Actual narrator same cinematic gate: active/queued speech discarded.
 var narrator=load("res://scripts/narrator.gd").new()
 var hud:=CanvasLayer.new();board.add_child(hud);narrator.setup(board,hud);board.add_child(narrator);narrator.set_process(false)
 narrator.queue=[["stale",null,"","fall","fall"]];narrator.local_queue=[{"beat":"fall"}]
 board.in_cutscene=true;narrator._process(.1)
 check(narrator.queue.is_empty() and narrator.local_queue.is_empty() and not narrator.bar.visible and not narrator.beat("fall",a.pet),"ambient narrator discards stale lines during global cinematic")
 board.in_cutscene=false;board.live=false;narrator._process(.1)
 check(not narrator._cinematic_suppressed and narrator.queue.is_empty() and narrator.ambient_next>=narrator.clock,"normal cadence resumes without stale lines")
 print("CHILD CHAT QA ",n-bad,"/",n)
 quit(1 if bad else 0)
