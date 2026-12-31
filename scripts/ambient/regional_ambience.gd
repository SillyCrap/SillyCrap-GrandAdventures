extends Node3D
## Quiet supplemental environmental beds + sparse authentic spatial details.
## Existing weather, water, fire, dialogue and music remain untouched.
const SCENE_GATE=preload("res://scripts/story/voice_scene_gate.gd")
const CAVE=preload("res://scripts/bee_cave_passage.gd")
const DIR="res://assets/sfx/ambience/"
const BED_DB:=-13.0 # native PCM RMS ~-22dBFS, Ambience bus another -2
const DETAIL_DB:=-12.0
const FLOOR_DB:=-60.0
const POLL:=0.25
const REACH:=44.0
const HUT_SOURCE_REACH:=26.0
const HUT_SOURCE_UNIT:=4.0
const HUT_GAIN:=-9.0
const UNIT:=13.0
# Source-based acoustic spots, not new gameplay positions. Vertical checks
# prevent a surface traveler from waking a cave or dock above/below them.
const ANCHORS={
 # First hut ambience belongs among the trees west of the home yard, not
 # directly above the checkpoint kettle at (-275.5,-28,-11.5).
 "hut":[Vector3(-300.0,-26.0,-11.5),Vector3(-244.0,-26.0,-24.0),Vector3(-219.0,-27.0,-35.0)],
 "bog":[Vector3(-174.0,-30.5,-65.5),Vector3(-181.0,-30.0,-96.0),Vector3(-195.5,-30.0,-112.0),Vector3(-155.0,-30.7,-89.0)],
 "cave":[Vector3(-180.7,-33.4,-147.2),Vector3(-177.6,-41.4,-162.8),Vector3(-181.0,-48.4,-181.0),Vector3(-181.0,-57.0,-204.0)],
 "dock":[Vector3(55.4,33.0,-61.4),Vector3(60.0,33.0,-85.0),Vector3(83.6,29.4,-75.6),Vector3(143.4,34.3,-71.4)],
 "lantern":[Vector3(0.0,1.0,11.0),Vector3(8.0,1.0,39.0),Vector3(4.0,2.0,74.0),Vector3(25.0,10.0,-13.0)]
}
var main:Node
var leases:Dictionary={}
var until:=0.0
var _rng:=RandomNumberGenerator.new()
func setup(host:Node)->Node3D:
 main=host
 name="RegionalAmbience"
 process_mode=Node.PROCESS_MODE_ALWAYS
 _rng.randomize()
 var liquid=preload("res://scripts/ambient/liquid_soundscape.gd").new().setup(host)
 add_child(liquid)
 add_child(preload("res://scripts/ambient/waterfall_soundscape.gd").new().setup(liquid))
 add_child(preload("res://scripts/ambient/dock_soundscape.gd").new().setup(host))
 add_child(preload("res://scripts/ambient/city_soundscape.gd").new().setup(host))
 return self

# Conservative local land bounds; cave uses its native passage shape.
static func zone(at:Vector3)->String:
 if not at.is_finite():return ""
 if CAVE.protects_fall(at):return "cave"
 if at.y>=-34.0 and at.y<=-19.0 and Rect2(-306.0,-44.0,100.0,82.0).has_point(Vector2(at.x,at.z)):return "hut"
 if at.y>=-38.0 and at.y<=-21.0 and Rect2(-219.5,-138.0,73.5,112.0).has_point(Vector2(at.x,at.z)):return "bog"
 if at.y>=22.0 and at.y<=48.0 and Rect2(18.0,-104.0,136.0,70.0).has_point(Vector2(at.x,at.z)):return "dock"
 if at.y>=-7.0 and at.y<=25.0 and Rect2(-42.0,-35.0,93.0,144.0).has_point(Vector2(at.x,at.z)):return "lantern"
 return ""

static func spot(at:Vector3)->Dictionary:
 var k:=zone(at)
 if k.is_empty():return {}
 var at_best:=Vector3.INF
 var i_best:=-1
 var best:=REACH*REACH
 for i in ANCHORS[k].size():
  var p:Vector3=ANCHORS[k][i]
  var d:=p.distance_squared_to(at)
  if d<best:
   i_best=i;at_best=p;best=d
 return {"key":k+":"+str(i_best),"zone":k,"at":at_best} if i_best>=0 else {}

func _clear()->void:
 for key in leases.keys():_remove(key)
 until=0.0

func _remove(key:String)->void:
 var r:Dictionary=leases[key]
 for p in [r.bed,r.detail]:
  if is_instance_valid(p):
   p.stop()
   p.queue_free()
 leases.erase(key)

# Local controlled seats only. The guest's local seat need not be authority.
func desired()->Dictionary:
 var wanted:Dictionary={}
 if not is_instance_valid(main) or not main.is_playing() or SCENE_GATE.cinematic(main):return wanted
 for pl in main.players:
  if pl.remote or pl.leaving or main.menu_for(pl.slot)!=null:continue
  var pet=pl.pet
  if not is_instance_valid(pet) or not pet.visible or pet.roster_dormant or pet.bubble_visit:continue
  var s:=spot(pet.global_position)
  if s.is_empty():continue
  var gain:=0.0
  if s.zone=="hut":
   gain=HUT_GAIN
   if is_instance_valid(main.level):
    var home=main.level.get("home")
    if is_instance_valid(home) and home.has_method("indoors") and home.indoors(pet.global_position):gain-=9.0
  var old:Dictionary=wanted.get(s.key,{})
  s.gain=maxf(gain,float(old.get("gain",-60.0)))
  wanted[s.key]=s
 return wanted

func _stream(k:String,detail:bool)->AudioStream:
 var path:=DIR+k+("_detail.ogg" if detail else "_bed.ogg")
 if not ResourceLoader.exists(path):return null
 var clip:=load(path) as AudioStream
 if clip is AudioStreamOggVorbis and not detail:
  clip=clip.duplicate()
  clip.loop=true
 return clip

func _make_player(at:Vector3,clip:AudioStream,zone_:String)->AudioStreamPlayer3D:
 var p:=AudioStreamPlayer3D.new()
 p.bus="Ambience" if AudioServer.get_bus_index("Ambience")>=0 else "Master"
 p.unit_size=UNIT
 p.max_distance=REACH
 if zone_=="hut":
  p.unit_size=HUT_SOURCE_UNIT
  p.max_distance=HUT_SOURCE_REACH
  p.max_db=DETAIL_DB+HUT_GAIN
 p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
 p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
 p.volume_db=FLOOR_DB
 p.stream=clip
 add_child(p)
 p.global_position=at
 return p

func _open(s:Dictionary)->void:
 var bed_clip:=_stream(s.zone,false)
 if bed_clip==null:return
 var bed:=_make_player(s.at,bed_clip,s.zone)
 var detail:=_make_player(s.at,_stream(s.zone,true),s.zone)
 bed.play(_rng.randf_range(0.0,maxf(0.0,bed_clip.get_length()-1.0)))
 leases[s.key]={"bed":bed,"detail":detail,"target":BED_DB+s.gain,"gain":s.gain,"next":_rng.randf_range(16.0,42.0)}

func _process(dt:float)->void:
 # Immediate silence for title/load/exit/any actual scene camera lease.
 if not is_instance_valid(main) or not main.is_playing() or SCENE_GATE.cinematic(main):
  if not leases.is_empty():_clear()
  return
 until-=dt
 if until<=0.0:
  until=POLL
  var want:=desired()
  for key in leases.keys():
   var r:Dictionary=leases[key]
   if want.has(key):
    r.gain=want[key].gain;r.target=BED_DB+r.gain
   else:
    r.target=FLOOR_DB;r.detail.stop()
  # At most five local acoustic leases, one deduped source per seat.
  for key in want:
   if not leases.has(key) and leases.size()<5:_open(want[key])
 for key in leases.keys():
  var r:Dictionary=leases[key]
  r.bed.volume_db=move_toward(r.bed.volume_db,float(r.target),dt*(42.0 if r.target>FLOOR_DB else 74.0))
  if r.target<=FLOOR_DB:
   if r.bed.volume_db<=FLOOR_DB+.01:_remove(key)
   continue
  r.next-=dt
  if r.next<=0.0 and r.detail.stream!=null and not r.detail.playing:
   r.next=_rng.randf_range(25.0,55.0)
   r.detail.volume_db=DETAIL_DB+r.gain
   r.detail.pitch_scale=_rng.randf_range(.94,1.05)
   r.detail.play()

func _exit_tree()->void:
 for key in leases:
  var r:Dictionary=leases[key]
  r.bed.stop();r.detail.stop()
 leases.clear()
