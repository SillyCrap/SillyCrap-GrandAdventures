extends SceneTree
const LANE=preload("res://scripts/story/jinx_warning_lane.gd")
const LINES_SOURCE=preload("res://scripts/narrator_lines.gd")
class Hero extends Node3D:
 var roster_dormant:=false
 var fainted:=false
class Host extends Node3D:
 var active:=true
 var split:=false
 var in_cutscene:=false
 var menus:Array=[]
 var players:Array=[]
 func is_playing()->bool:return active
 func local_split_menu_mode()->bool:return split
 func menu_for(slot:int):return self if menus.has(slot) else null
class VoiceLane extends Node:
 const LINES=LINES_SOURCE.LINES
 const QUIPS=["dolphin","idle","bonk"]
 const PARTY_BEATS=["start","bear"]
 const AMBIENT_GAP=55.
 var main:Node
 var _opening_voice_owner:WeakRef
 var _pending_dolphin:WeakRef
 var _pending_dolphin_slot:=0
 var said:Dictionary={}
 var voiced:Dictionary={}
 var local_said:Dictionary={}
 var clock:=0.
 var busy_until:=0.
 var ambient_next:=0.
 var _active_beat:=""
 var _answer_generation:=0
 var player:AudioStreamPlayer
 var bar:PanelContainer
 var label:Label
 var shown:=0.
 var speak:=true
 var calls:=0
 var queue:Array=[]
 var local_queue:Array=[]
 var captions:Dictionary={}
 func _ready():
  bar=PanelContainer.new();label=Label.new();bar.add_child(label);add_child(bar);bar.hide()
  player=AudioStreamPlayer.new();add_child(player)
 func _story_gated(beat:String)->bool:return beat in ["honey1","quest"]
 func _caption(seat,line:String,secs:float,_beat:String):captions[seat.slot]=[line,secs]
 func _speak(clip:String)->float:
  var stream=load("res://assets/narrator/"+clip+".ogg") as AudioStream
  if stream==null:return 0.
  if speak:
   player.stream=stream;player.play();calls+=1
  return stream.get_length()
var good:=0
var bad:=0
func ck(ok:bool,label:String):
 if ok:good+=1
 else:bad+=1
 print("JINX VOICE ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var h:=Host.new();root.add_child(h)
 var a:=Hero.new();h.add_child(a)
 var b:=Hero.new();h.add_child(b)
 var r:=Hero.new();h.add_child(r)
 for d in [[a,1,false],[b,2,false],[r,3,true]]:
  var view:=Control.new();h.add_child(view)
  h.players.append({"pet":d[0],"slot":d[1],"remote":d[2],"leaving":false,"view":view})
 var n:=VoiceLane.new();n.main=h;h.add_child(n)
 var clip=load(LANE.CLIP)
 ck(clip is AudioStreamOggVorbis and clip.get_length()>1.0 and clip.get_length()<4.0,"approved narrator voice recording imported, short urgent line")
 ck(n.LINES.jinx_warning[0]=="Oh no! A Jinx! Don't hit it!","canonical Jinx name, exact panic wording")
 h.active=false;ck(not LANE.present(n,a),"title excluded");h.active=true
 h.in_cutscene=true;ck(not LANE.present(n,a),"cutscene excluded");h.in_cutscene=false
 h.menus=[1];ck(not LANE.present(n,a),"menu excluded");h.menus=[]
 ck(not LANE.present(n,r),"remote seat cannot start local narrator")
 a.roster_dormant=true;ck(not LANE.present(n,a),"dormant player excluded");a.roster_dormant=false
 n.busy_until=20.;n._active_beat="honey1"
 ck(not LANE.present(n,a) and n.busy_until==20.,"critical story voice cannot be interrupted")
 n._active_beat="idle"
 n.queue=[["x",a,"","idle","idle"],["quest",a,"","quest","quest"]]
 n.local_queue=[{"beat":"dolphin"},{"beat":"quest"}]
 n._pending_dolphin=weakref(b);n._pending_dolphin_slot=1;n.said.dolphin=0;n.voiced.dolphin=0;n.local_said["1:dolphin"]=0
 ck(LANE.present(n,a) and n.player.playing and n.player.stream.resource_path==LANE.CLIP,"immediate existing narrator recording takes ordinary ambient lane")
 ck(n.bar.visible and n.label.visible_ratio==1.0 and n.label.text==n.LINES.jinx_warning[0],"full urgent text instantly visible; not typewriter delayed")
 ck(n._answer_generation==1 and n.queue.size()==1 and n.queue[0][4]=="quest" and n.local_queue.size()==1 and n._pending_dolphin==null and not n.said.has("dolphin"),"old ambient queue purged; actual story lines and dolphin future eligibility preserved")
 ck(n.ambient_next>=n.busy_until+55.,"after warning suppress automatic ambient spam")
 h.split=true;ck(LANE.present(n,b) and n.calls==1 and n.captions.has(2),"simultaneous local seat receives caption without replaying voice")
 n.clock=n.busy_until+1.;n.speak=false
 ck(LANE.present(n,a) and n.calls==1 and n.captions.has(1),"narration-muted mode shows warning without sound")
 h.queue_free();await process_frame
 await create_timer(1.).timeout
 print("JINX VOICE QA ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
