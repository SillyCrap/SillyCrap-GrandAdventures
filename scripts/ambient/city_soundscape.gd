extends Node3D
## Supplemental city music and genuine market foley. No map/music mutation.
## One shared musical layer and market bed per device; eligible local
## cameras may request them, but never multiply tracks or gain.
const GATE=preload("res://scripts/story/voice_scene_gate.gd")
const LAND=preload("res://scripts/world/city_land.gd")
const FLOOR_DB:=-60.0
const POLL:=.18
const MUSIC_DB:=-17.0
const THEME_DB:=-29.0
const MARKET_DB:=-23.0
const PATHS={
 "city":"res://assets/music/lantern_city_quiet.ogg",
 "inn":"res://assets/music/beyond_the_ridgeline.ogg",
 "market":"res://assets/sfx/ambience/lantern_city_market.ogg"
}
# Fixed positions on the authored streets; sources do not follow the camera.
# The market has its own non-tonal layer, and the band owns its music.
const MARKET:=Vector3(94.0,50.5,-345.0)
const MUSIC_SITES=[LAND.MAIN[0],LAND.PAPER[4],LAND.SPRING[1],LAND.CLIFF[0],
 LAND.MAIN[21],LAND.TEMPLE_STAIRS[3],LAND.LANE[4],LAND.BREW[2]]
var main:Node
var voices:Dictionary={}
var wait:=0.0

func setup(host:Node)->Node3D:
 main=host
 name="CitySoundscape"
 process_mode=Node.PROCESS_MODE_ALWAYS
 return self

func _listeners()->Array:
 var rows:Array=[]
 if not is_instance_valid(main) or not main.is_playing() or GATE.cinematic(main):return rows
 for pl in main.players:
  if pl.remote or pl.leaving:continue
  if not is_instance_valid(pl.vp) or not pl.vp.audio_listener_enable_3d:continue
  if main.menu_for(pl.slot)!=null:continue
  if not is_instance_valid(pl.pet) or not pl.pet.visible or pl.pet.roster_dormant or pl.pet.bubble_visit:continue
  if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(pl.slot):continue
  if pl.pet.has_method("_wonderland_test_visit") and is_instance_valid(pl.pet._wonderland_test_visit()):continue
  if ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review","dev_encounter_practice"].any(func(key):return pl.pet.has_meta(key)):continue
  if not is_instance_valid(pl.cam) or not is_instance_valid(pl.cam.cam):continue
  rows.append({"pet":pl.pet.global_position,"ear":pl.cam.cam.global_position})
 return rows

func _listener()->Dictionary:
 var rows:=_listeners()
 return rows[0] if not rows.is_empty() else {}

func _city()->Node3D:
 if not is_instance_valid(main.level) or not is_instance_valid(main.level.high):return null
 var c:=main.level.high.get_node_or_null("Three Lantern City") as Node3D
 if not is_instance_valid(c) or not ("made" in c) or not c.has_method("is_resident") or not c.is_resident():return null
 return c

static func _horizontal(a:Vector3,b:Vector3)->float:
 return Vector2(a.x-b.x,a.z-b.z).length()

static func _river_near(a:Vector3)->bool:
 var p:=Vector2(a.x,a.z)
 for i in LAND.RIVER.size()-1:
  var q:Vector3=LAND.RIVER[i]
  var r:Vector3=LAND.RIVER[i+1]
  var v:=Geometry2D.get_closest_point_to_segment(p,Vector2(q.x,q.z),Vector2(r.x,r.z))
  # Strong water sources have priority on both quays, bridge, and spring.
  if p.distance_to(v)<22.:return true
 return false

static func _town_floor(at:Vector3)->bool:
 if not at.is_finite() or not LAND.BOX.has_point(Vector2(at.x,at.z)):return false
 # Do not play on the distant mountain, under the street, or in the forest.
 for q in LAND.FLOORS:
  if q[0]==LAND.ROAD:continue
  if not Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),PackedVector2Array(q[1])):continue
  for p in q[0]:
   if absf(at.y-p.y)<12. and _horizontal(at,p)<45.:return true
 return false

static func _forecourt(inn:Node3D)->Vector3:
 if not is_instance_valid(inn):return Vector3.INF
 var socket:Dictionary=inn.get_meta("sockets",{})
 if not socket.has("door"):return Vector3.INF
 # The ground-floor entrance socket from BuildingMaker, not a guessed roof.
 return inn.to_global(socket.door+Vector3(0,.8,-.7))

func _speech_near(at:Vector3)->bool:
 var narrator=main.get("narrator") if "narrator" in main else null
 if is_instance_valid(narrator) and is_instance_valid(narrator.player) and narrator.player.playing:return true
 var daughter=main.get_node_or_null("NarratorDaughter")
 if is_instance_valid(daughter) and is_instance_valid(daughter.body) and daughter.body.global_position.distance_to(at)<22.:
  if is_instance_valid(daughter.speech) and daughter.speech.speaking():return true
  if is_instance_valid(daughter.conversation) and is_instance_valid(daughter.conversation.reply_player) and daughter.conversation.reply_player.playing:return true
 for npc in get_tree().get_nodes_in_group("folk"):
  if npc is Node3D and npc.global_position.distance_squared_to(at)<18.*18. and "speech" in npc and is_instance_valid(npc.speech) and npc.speech.speaking():return true
 return false

# Pure policy on the actual resident scene anchors, reusable for native tests.
func desired(c:Node3D,pet:Vector3,ear:Vector3,speaking:bool)->Dictionary:
 var want:={}
 if not pet.is_finite() or not ear.is_finite() or not _town_floor(pet):return want
 var band:Node3D=c.made.get("WarmWool")
 if not is_instance_valid(band):return want
 var inn:Node3D=c.made.get("Inn")
 var music_blocked:=_music_blocked(c,pet,ear)
 var inn_at:=_forecourt(inn)
 if not music_blocked and inn_at.is_finite() and _horizontal(pet,inn_at)<8. and absf(pet.y-inn_at.y)<4. and ear.distance_to(inn_at)<22.:
  want["music"]={"kind":"inn","at":inn_at,"db":THEME_DB if not speaking else FLOOR_DB}
 elif not music_blocked:
  var best:=34.*34.
  var selected:=Vector3.INF
  for source in MUSIC_SITES:
   var p:Vector3=source+Vector3.UP*1.4
   var d:=pet.distance_squared_to(p)
   if d<best:
    selected=p;best=d
  if selected.is_finite():
   want["music"]={"kind":"city","at":selected,"db":MUSIC_DB if not speaking else MUSIC_DB-19.}
 # Distant dry foley, not the fountain/water track, no musical competition.
 # Under actual nearby dialogue or competing water it is fully silent.
 if c.made.has("BrewFountain") and _horizontal(pet,MARKET)<21. and absf(pet.y-MARKET.y)<6. and ear.distance_to(MARKET)<32. and not _river_near(pet) and not _river_near(ear):
  want["market"]={"kind":"market","at":MARKET,"db":FLOOR_DB if speaking else MARKET_DB}
 return want

func _music_blocked(c:Node3D,pet:Vector3,ear:Vector3)->bool:
 var band:Node3D=c.made.get("WarmWool")
 if not is_instance_valid(band):return true
 var club:Node3D=c.made.get("BootsPants")
 return pet.distance_to(band.global_position)<46. or ear.distance_to(band.global_position)<46. or _river_near(pet) or _river_near(ear) or (is_instance_valid(club) and (_horizontal(pet,club.global_position)<19. or _horizontal(ear,club.global_position)<19.))

func desired_ears(c:Node3D,rows:Array)->Dictionary:
 var want:={}
 var distance:={}
 var block_music:=false
 for row in rows:
  if not _town_floor(row.pet):continue
  block_music=block_music or _music_blocked(c,row.pet,row.ear)
  var found:=desired(c,row.pet,row.ear,_speech_near(row.ear))
  for key in found:
   var d:float=row.ear.distance_squared_to(found[key].at)
   if not distance.has(key) or d<float(distance[key]):
    want[key]=found[key];distance[key]=d
 # Shared output cannot layer the title and city tracks, or a second
 # supplemental track over a nearby band/club/water source.
 if block_music:want.erase("music")
 return want

func _clear()->void:
 for key in voices.keys():_remove(key)
 wait=0.

func _remove(key:String)->void:
 var p:AudioStreamPlayer3D=voices[key].player
 p.stop();p.stream=null;p.queue_free()
 voices.erase(key)

func _open(key:String,s:Dictionary)->void:
 if s.db<=FLOOR_DB:return
 var path:String=PATHS[s.kind]
 if not ResourceLoader.exists(path):return
 var clip=ResourceLoader.load(path,"AudioStream",ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
 if clip==null:return
 clip.loop=true
 var p:=AudioStreamPlayer3D.new()
 p.name="City_"+s.kind
 p.bus="Ambience" if key=="market" else "Music"
 p.unit_size=7. if s.kind=="inn" else 13.
 p.max_distance=24. if s.kind=="inn" else (32. if key=="market" else 48.)
 p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
 p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
 p.volume_db=FLOOR_DB
 p.stream=clip
 add_child(p);p.global_position=s.at
 p.play()
 voices[key]={"player":p,"kind":s.kind,"at":s.at,"target":s.db}

func _process(dt:float)->void:
 var listeners:=_listeners()
 if listeners.is_empty():
  if not voices.is_empty():_clear()
  return
 wait-=dt
 if wait<=0.:
  wait=POLL
  var c:=_city()
  var want:={}
  if c!=null:want=desired_ears(c,listeners)
  for key in voices.keys():
   var old:Dictionary=voices[key]
   var target:Dictionary=want.get(key,{})
   # Serial fade-out/fade-in; the two musical tracks cannot play together.
   if target.is_empty() or target.kind!=old.kind or target.at!=old.at:old.target=FLOOR_DB
   else:old.target=target.db
  for key in want:
   if not voices.has(key):_open(key,want[key])
 for key in voices.keys():
  var r:Dictionary=voices[key]
  var p:AudioStreamPlayer3D=r.player
  p.volume_db=move_toward(p.volume_db,r.target,dt*(92. if r.target<p.volume_db else 36.))
  if r.target<=FLOOR_DB and p.volume_db<=FLOOR_DB+.01:_remove(key)

func _exit_tree()->void:
 for key in voices:
  voices[key].player.stop()
 voices.clear()
