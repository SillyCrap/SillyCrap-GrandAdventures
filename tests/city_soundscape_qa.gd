extends SceneTree
const SOUND="res://scripts/ambient/city_soundscape.gd"
class Hero extends Node3D:
 var roster_dormant:=false
 var bubble_visit:=false
class ControlCamera extends Node3D:
 var cam:Camera3D
class City extends Node3D:
 var made:Dictionary={}
 var resident:=true
 func is_resident()->bool:return resident
class Level extends Node3D:
 var high:Node3D
class Host extends Node3D:
 var players:Array=[]
 var level:Node3D
 var active:=true
 var menus:Array=[]
 var dungeon_slots:Array=[]
 var in_cutscene:=false
 func is_playing()->bool:return active
 func menu_for(i:int):return self if menus.has(i) else null
 func dungeon_has_visit(i:int)->bool:return dungeon_slots.has(i)
var good:=0
var bad:=0
func ck(x:bool,what:String)->void:
 if x:good+=1
 else:bad+=1
 print("CITY SOUND ","PASS " if x else "FAIL ",what)
func _initialize():call_deferred("run")
func house(c,k,at,rotation_y:=0.,socket:=Vector3.ZERO):
 var n:=Node3D.new()
 n.name=k;c.add_child(n);n.position=at;n.rotation.y=rotation_y
 n.set_meta("sockets",{"door":socket})
 c.made[k]=n
 return n
func seat(h,slot:int,remote:bool,enabled:bool)->Dictionary:
 var pet:=Hero.new();h.add_child(pet)
 var vp:=SubViewport.new();h.add_child(vp);vp.audio_listener_enable_3d=enabled
 var camera:=Camera3D.new();vp.add_child(camera);camera.make_current()
 var ctrl:=ControlCamera.new();h.add_child(ctrl);ctrl.cam=camera
 var s={"slot":slot,"remote":remote,"leaving":false,"pet":pet,"vp":vp,"cam":ctrl}
 h.players.append(s)
 return s
func go(s,at:Vector3)->void:
 s.pet.global_position=at
 s.cam.cam.global_position=at+Vector3(0,3.0,4.0)
func tick(d,sec:=.25)->void:
 d._process(sec)
 await process_frame
func cycle(d)->void:
 for i in 10:await tick(d,.25)
func kind(d)->String:
 return d.voices.get("music",{}).get("kind","")
func run():
 for b in ["Music","Ambience"]:
  AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,b)
 var h:=Host.new();root.add_child(h)
 var l:=Level.new();h.add_child(l);h.level=l
 l.high=Node3D.new();l.add_child(l.high)
 var c:=City.new();c.name="Three Lantern City";l.high.add_child(c)
 # Exact original CityTown HOUSES x/z and street floor heights. Actual
 # BuildingMaker entrance socket is supplied by the native plan probe.
 house(c,"WarmWool",Vector3(79.04,49.3,-333.61),deg_to_rad(154.8))
 house(c,"BootsPants",Vector3(110.95,53.7,-376.47),deg_to_rad(304.8))
 var inn=house(c,"Inn",Vector3(.03,62.1,-350.69),deg_to_rad(271.9),Vector3(1.2,.7,1.5))
 house(c,"BrewFountain",Vector3(78.1,49.3,-346.4))
 var a=seat(h,1,false,true)
 var b=seat(h,2,false,false)
 var r=seat(h,3,true,false)
 var d=load(SOUND).new().setup(h);h.add_child(d);d.set_process(false)
 for path in d.PATHS.values():
  var audio=load(path)
  ck(audio is AudioStreamOggVorbis and audio.get_length()>10.,"native Ogg "+path.get_file())
 var gate:=Vector3(126,46.8,-338)
 go(a,gate);go(b,Vector3(94,49.3,-345));go(r,Vector3(-6,62.,-350))
 await cycle(d)
 ck(kind(d)=="city" and not d.voices.has("market"),"actual east gate activates city music only, other seats cannot mix")
 ck(d.voices.music.player.playing and d.voices.music.player.stream.loop,"native city loop active")
 ck(d.voices.music.player.bus=="Music" and is_equal_approx(d.voices.music.player.volume_db,d.MUSIC_DB),"city gain and user music slider bus")
 ck(d.voices.music.player.global_position.distance_to(gate)<5.,"fixed physical music anchor near actual gate")
 go(a,Vector3(94,49.3,-345))
 await cycle(d)
 ck(kind(d)=="" and d.voices.has("market"),"market band owns musical space; foley only")
 ck(d.voices.market.player.bus=="Ambience" and is_equal_approx(d.voices.market.player.volume_db,d.MARKET_DB),"subtle independent foley bus")
 ck(d.desired(c,a.pet.global_position,a.cam.cam.global_position,true).market.db==d.FLOOR_DB,"market mute for nearby speech")
 go(a,Vector3(53,50.,-344));await cycle(d)
 ck(d.voices.is_empty(),"river and quay sound priority")
 go(a,Vector3(106.4,53.0,-368));await cycle(d)
 ck(kind(d)=="","club and its nearby patio retain existing audio")
 var at:Vector3=d._forecourt(inn)
 go(a,Vector3(-3.82807,62.8,-349.3614));await cycle(d)
 ck(kind(d)=="inn" and d.voices.size()==1,"only Sound Sleeper wakes exact title track")
 ck(d.voices.music.player.global_position.is_equal_approx(at),"exact ground-floor entrance socket")
 ck(d.voices.music.player.playing and d.voices.music.player.stream.loop,"title native looping playback")
 ck(is_equal_approx(d.voices.music.player.volume_db,d.THEME_DB),"title level is very quiet")
 ck(d.desired(c,a.pet.global_position,a.cam.cam.global_position,true).music.db==d.FLOOR_DB,"title fully muted under local speech")
 var p=d.voices.music.player
 go(a,gate);await tick(d,.2)
 ck(kind(d)=="inn","old track fades before new track may start")
 await cycle(d)
 ck(kind(d)=="city" and d.voices.size()==1 and not is_instance_valid(p),"single music lease; replaced audio resource released")
 h.menus=[1];await tick(d)
 ck(d.voices.is_empty(),"paused listener stops all city tracks")
 h.menus=[];await cycle(d)
 h.dungeon_slots=[1];await tick(d)
 ck(d.voices.is_empty(),"private dungeon cannot wake surface audio")
 h.dungeon_slots=[];await cycle(d)
 c.resident=false;await cycle(d)
 ck(d.voices.is_empty(),"unloaded city no audio")
 c.resident=true;await cycle(d)
 h.in_cutscene=true;await tick(d)
 ck(d.voices.is_empty(),"immediate cutscene silence")
 h.in_cutscene=false
 go(a,Vector3(94,25,-345));await cycle(d)
 ck(d.voices.is_empty(),"lower mountain / beneath city excludes sources")
 a.vp.audio_listener_enable_3d=false
 b.vp.audio_listener_enable_3d=true;await cycle(d)
 ck(d.voices.has("market") and kind(d)=="","active local listener reassigns to P2")
 a.vp.audio_listener_enable_3d=true
 go(a,Vector3(94,25,-345));go(b,gate);await cycle(d)
 ck(kind(d)=="city" and d.voices.size()==1,"P2 near city activates one native music layer even while P1 listener enabled elsewhere")
 go(a,gate);await cycle(d)
 ck(kind(d)=="city" and d.voices.size()==1,"both local views near same city anchor do not duplicate music")
 go(a,Vector3(94,49.3,-345));go(b,Vector3(-3.82807,62.8,-349.3614));await cycle(d)
 ck(kind(d)=="" and d.voices.has("market"),"P1 real band area and P2 inn never stack competing supplemental music")
 a.vp.audio_listener_enable_3d=false;b.vp.audio_listener_enable_3d=false
 r.vp.audio_listener_enable_3d=true;await tick(d)
 ck(d.voices.is_empty(),"remote seat never acts as local audio listener")
 h.queue_free();await process_frame;await process_frame;await process_frame
 print("CITY SOUND TOTAL ",good,"/",good+bad)
 quit(1 if bad else 0)
