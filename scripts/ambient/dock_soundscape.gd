extends Node3D
## Local acoustic leases at the real passenger landings. Existing berth bells and
## visual downdraft whooshes remain the sole signal and wing-wash emitters.
const GATE=preload("res://scripts/story/voice_scene_gate.gd")
const BED="res://assets/sfx/ambience/dock_bed.ogg"
const DETAIL="res://assets/sfx/ambience/dock_detail.ogg"
const ROPE_A="res://assets/sfx/ambient/rope_bridge_creak_01.ogg"
const ROPE_B="res://assets/sfx/ambient/rope_bridge_creak_02.ogg"
const CONTACT="res://assets/sfx/ambient/contact_wood_metal_01.ogg"
const RADIUS:=38.0
const UNIT:=11.0
const POLL:=0.20
const FLOOR:=-60.0
# Cloud island / West timber / Gloom basalt and ore / Bear expedition.
const GAINS:=[-16.0,-15.0,-19.0,-17.0]
const PITCHES:=[1.0,.96,.88,1.03]
var main:Node
var leases:Dictionary={}
var samples:Dictionary={}
var events:Dictionary={"approach":0,"arrival":0,"depart":0}
var _network_id:=0
var _until:=0.0
var _rng:=RandomNumberGenerator.new()

func setup(host:Node)->Node3D:
 main=host
 name="DockSoundscape"
 process_mode=Node.PROCESS_MODE_ALWAYS
 _rng.randomize()
 return self

func _network():
 if not is_instance_valid(main) or not "level" in main or not is_instance_valid(main.level) or not "passenger_network" in main.level:return null
 var net=main.level.passenger_network
 if not is_instance_valid(net) or not net.is_inside_tree() or not "landings" in net or not "saddles" in net or not "ferries" in net:return null
 return net

func _eligible()->Array:
 var listeners:Array=[]
 if not is_instance_valid(main) or not main.is_playing() or GATE.cinematic(main):return listeners
 for pl in main.players:
  if pl.remote or pl.leaving or main.menu_for(pl.slot)!=null:continue
  var pet=pl.pet
  if not is_instance_valid(pet) or not pet.is_visible_in_tree() or pet.roster_dormant or pet.bubble_visit:continue
  if "fainted" in pet and pet.fainted:continue
  if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(pl.slot):continue
  var private_realm:=false
  for key in ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review","dev_encounter_practice"]:
   if pet.has_meta(key):private_realm=true;break
  if private_realm:continue
  listeners.append(pet.global_position)
 return listeners

func _ready_port(net,port:int)->bool:
 return port>=0 and port<4 and port<net.landings.size() and port<net.saddles.size() and net.has_method("is_port_ready") and net.is_port_ready(port)

func _point(net,port:int,saddle:=false)->Vector3:
 var at:Vector3=net.saddles[port] if saddle else net.landings[port]
 if net.has_method("_motion_offset"):at+=net._motion_offset(port)
 return net.to_global(at)

func _wanted(net,listeners:Array)->Dictionary:
 var out:Dictionary={}
 for port in range(4):
  if not _ready_port(net,port):continue
  var at:=_point(net,port)+Vector3.UP*.75
  for listener:Vector3 in listeners:
   if absf(listener.y-at.y)<12.0 and listener.distance_squared_to(at)<RADIUS*RADIUS:
    out[port]=at;break
 return out

func _make(at:Vector3)->AudioStreamPlayer3D:
 var p:=AudioStreamPlayer3D.new()
 p.bus="Ambience" if AudioServer.get_bus_index("Ambience")>=0 else "Master"
 p.unit_size=UNIT;p.max_distance=RADIUS
 p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
 p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
 p.volume_db=FLOOR
 add_child(p);p.global_position=at
 return p

func _clip(path:String,loop:=false)->AudioStream:
 if not ResourceLoader.exists(path):return null
 var s=load(path) as AudioStream
 if s is AudioStreamOggVorbis and loop:
  s=s.duplicate();s.loop=true
 return s

func _open(port:int,at:Vector3)->void:
 var clip:=_clip(BED,true)
 if clip==null:return
 var bed:=_make(at);bed.stream=clip;bed.pitch_scale=PITCHES[port]
 bed.play(_rng.randf_range(0.0,maxf(0.0,clip.get_length()-1.0)))
 var cue:=_make(at)
 leases[port]={"bed":bed,"cue":cue,"target":GAINS[port],"next":_rng.randf_range(13.0,29.0)}

func _remove(port:int)->void:
 if not leases.has(port):return
 var r:Dictionary=leases[port]
 for p in [r.bed,r.cue]:
  if is_instance_valid(p):p.stop();p.queue_free()
 leases.erase(port)

func _clear()->void:
 for port in leases.keys():_remove(port)

func _cue(port:int,kind:String)->void:
 if not leases.has(port):return
 var r:Dictionary=leases[port]
 if r.target<=FLOOR:return
 var p:AudioStreamPlayer3D=r.cue
 if kind=="detail" and p.playing:return
 var path:String=CONTACT if kind=="arrival" else ROPE_A if kind=="depart" else ROPE_B if kind=="approach" else (ROPE_A if port==2 else DETAIL)
 var clip:=_clip(path)
 if clip==null:return
 p.stop();p.stream=clip
 p.volume_db=-14.0 if kind=="detail" else (-11.0 if kind=="arrival" else -12.0)
 if port==2:p.volume_db-=2.0
 p.pitch_scale=PITCHES[port]*_rng.randf_range(.94,1.06)
 p.play();r.next=_rng.randf_range(22.0,40.0)
 if events.has(kind):events[kind]+=1

# A departure is a real departure edge, never a countdown or a spawn. Arrival
# is a real stop change after flying; a held/custody-blocked landing stays in
# flight and cannot fire it. Approach is one closing distance threshold per leg.
func _observe(net,wanted:Dictionary)->void:
 var fresh:Dictionary={}
 for ferry in net.ferries:
  if not is_instance_valid(ferry) or not ferry.is_inside_tree() or not "at_stop" in ferry or not "flying" in ferry:continue
  var id:int=ferry.get_instance_id()
  var stop:int=ferry.at_stop
  var flight:float=ferry.flying
  if stop<0 or stop>=4 or not is_finite(flight):continue
  var dest:int=(stop+1)%4
  if dest>=net.saddles.size():continue
  var distance:float=ferry.global_position.distance_to(_point(net,dest,true))
  var close:bool=flight>=.55 and distance<=46.0
  var prev:Dictionary=samples.get(id,{})
  var approach_done:bool=close if prev.is_empty() or prev.stop!=stop else bool(prev.approach_done)
  if not prev.is_empty():
   if prev.flight<0.0 and flight>=0.0 and prev.stop==stop:
    # Consume edges even with no local listeners, never replay late.
    if wanted.has(stop) and ferry.global_position.distance_to(_point(net,stop,true))<=35.0:_cue(stop,"depart")
    approach_done=false
   elif prev.flight>=0.0 and flight<0.0 and prev.stop!=stop and stop==(int(prev.stop)+1)%4:
    if wanted.has(stop) and ferry.global_position.distance_to(_point(net,stop,true))<=4.0:_cue(stop,"arrival")
    approach_done=false
   elif prev.stop==stop and prev.flight>=0.0 and flight>=0.0 and close and not approach_done and distance<float(prev.distance)-.01:
    if wanted.has(dest):_cue(dest,"approach")
    approach_done=true
  fresh[id]={"stop":stop,"flight":flight,"distance":distance,"approach_done":approach_done}
 samples=fresh

func _process(dt:float)->void:
 var net=_network()
 if not is_instance_valid(net) or not is_instance_valid(main) or not main.is_playing():
  _clear();samples.clear();_network_id=0;_until=0.0;return
 if _network_id!=net.get_instance_id():
  _clear();samples.clear();_network_id=net.get_instance_id();_until=0.0
 var listeners:=_eligible()
 # Scene/menu exit immediately quiet; keep observing edges on the poll so
 # coming back never replays a departure, approach or arrival from offscreen.
 if listeners.is_empty():_clear()
 _until-=dt
 if _until<=0.0:
  _until=POLL
  var wanted:=_wanted(net,listeners)
  for port in leases.keys():
   var r:Dictionary=leases[port]
   r.target=GAINS[port] if wanted.has(port) else FLOOR
   if not wanted.has(port):r.cue.stop()
  for port in wanted:
   if not leases.has(port):_open(port,wanted[port])
  _observe(net,wanted)
 for port in leases.keys():
  var r:Dictionary=leases[port]
  if not _ready_port(net,port):_remove(port);continue
  var at:=_point(net,port)+Vector3.UP*.75
  r.bed.global_position=at;r.cue.global_position=at
  r.bed.volume_db=move_toward(r.bed.volume_db,float(r.target),dt*(32.0 if r.target>FLOOR else 65.0))
  if r.target<=FLOOR:
   if r.bed.volume_db<=FLOOR+.01:_remove(port)
   continue
  r.next-=dt
  if r.next<=0.0:_cue(port,"detail")

func _exit_tree()->void:
 for r in leases.values():r.bed.stop();r.cue.stop()
 leases.clear();samples.clear()
