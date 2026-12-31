extends SceneTree
const DIR="res://scripts/ambient/regional_ambience.gd"
class Hero extends Node3D:
 var roster_dormant:=false
 var bubble_visit:=false
class Home extends Node3D:
 var inside:=false
 func indoors(_at:Vector3)->bool:return inside
class Level extends Node3D:
 var home:Node3D
class Host extends Node3D:
 var players:Array=[]
 var in_cutscene:=false
 var guest:=false
 var level:Node3D
 var active:=true
 var menus:Array=[]
 func is_playing()->bool:return active
 func menu_for(slot:int):return self if menus.has(slot) else null
var good:=0
var bad:=0
func ck(x:bool,label:String)->void:
 if x:good+=1
 else:bad+=1
 print("AMBIENCE ", "PASS " if x else "FAIL ", label)
func _initialize():call_deferred("run")
func hero(h,at:Vector3,slot:int,remote:=false):
 var p:=Hero.new();h.add_child(p);p.global_position=at
 h.players.append({"slot":slot,"remote":remote,"leaving":false,"pet":p,"cam":null,"vp":null})
 return p
func tick(d,secs:float)->void:
 d._process(secs)
 await process_frame
func run():
 AudioServer.add_bus()
 AudioServer.set_bus_name(AudioServer.bus_count-1,"Ambience")
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"),-2.0)
 var h:=Host.new();root.add_child(h)
 var level:=Level.new();h.add_child(level);h.level=level
 var home:=Home.new();level.add_child(home);level.home=home
 var director=load(DIR).new().setup(h);h.add_child(director);director.set_process(false)
 for row in [["hut",Vector3(-275.5,-27.0,-11.5)],["bog",Vector3(-181,-31,-96)],["cave",Vector3(-181,-57,-204)],["dock",Vector3(55.4,32,-61.4)],["lantern",Vector3(0,0,11)]]:
  ck(director.zone(row[1])==row[0],"authored anchor "+row[0])
  var stream=director._stream(row[0],false)
  var detail=director._stream(row[0],true)
  ck(stream is AudioStreamOggVorbis and stream.loop and stream.get_length()>30.0 and detail is AudioStreamOggVorbis and not detail.loop and detail.get_length()>1.5,"actual imported native bed and detail "+row[0])
 ck(director.zone(Vector3(-181,0,-204))=="" and director.zone(Vector3(55.4,0,-61.4))=="","vertical separation prevents cave and dock leaking")
 ck(director.zone(Vector3(1200,100,1000))=="","distant area not in batch")
 var a=hero(h,Vector3(-275.5,-27,-11.5),1)
 var b=hero(h,Vector3(-181,-31,-96),2)
 var c=hero(h,Vector3(55.4,32,-61.4),3,true)
 h.active=false;await tick(director,.3)
 ck(director.leases.is_empty(),"title/no active adventure has no regional audio")
 h.active=true;await tick(director,.3)
 ck(director.leases.size()==2,"two independent local regions, remote dock excluded")
 var hut:Dictionary=director.leases["hut:0"];var bog:Dictionary=director.leases["bog:1"]
 ck(hut.bed.playing and bog.bed.playing and hut.bed.bus=="Ambience" and hut.bed.max_distance==26.0 and hut.bed.unit_size==4.0 and bog.bed.max_distance==44.0 and bog.bed.unit_size==13.0,"real local 3D loop players and inherited volume bus")
 var old:=AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"),-27.0)
 await tick(director,1.5)
 ck(hut.bed.volume_db==-22.0 and bog.bed.volume_db==-13.0 and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))==-27.0,"quiet nominal volume and user audio setting preserved")
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"),old)
 home.inside=true;await tick(director,.3)
 ck(hut.target==-31.0 and bog.target==-13.0,"inside hut dampens only applicable source")
 hut.next=0.;await tick(director,.05)
 ck(hut.detail.playing and hut.detail.bus=="Ambience" and hut.detail.volume_db==-30.0 and hut.next>=25.0,"actual sparse quiet spatial one-shot with long randomized cadence")
 b.global_position=Vector3(-275,-27,-11)
 await tick(director,1.0)
 ck(director.leases.size()==1 and director.leases.has("hut:0") and not is_instance_valid(bog.bed),"same anchor dedupe, old region fades out")
 h.menus=[1,2];await tick(director,1.0)
 ck(director.leases.is_empty(),"menus retire local sources")
 h.menus=[];h.guest=true;c.global_position=Vector3(55.4,32,-61.4)
 b.global_position=Vector3(-181,-57,-204)
 await tick(director,1.0)
 ck(director.leases.size()==2 and director.leases.has("cave:3"),"guest local presentation remains independent of authority")
 h.in_cutscene=true;await tick(director,.05)
 ck(director.leases.is_empty(),"actual global cinematic lease stops all new environmental beds")
 h.in_cutscene=false
 a.global_position=Vector3(55.4,32,-61.4);b.global_position=Vector3(0,0,11)
 await tick(director,.3)
 ck(director.leases.has("dock:0") and director.leases.has("lantern:0"),"dock and Lantern native sources wake only when present")
 a.set_meta("opening_cinematic_token",1);await tick(director,.05)
 ck(director.leases.is_empty(),"actual opening local actor camera token suppresses ambience")
 a.remove_meta("opening_cinematic_token");a.bubble_visit=true;b.roster_dormant=true
 await tick(director,.3)
 ck(director.leases.is_empty(),"bubble-world and dormant roster not treated as local listener")
 # Actual mixer runs on its own wall-clock thread. Synthetic dt above
 # deliberately advances gameplay without consuming real audio time.
 a.bubble_visit=false
 await tick(director,.3)
 ck(director.leases.size()==1 and director.get_node_or_null("DockSoundscape")!=null and director.get_children().filter(func(n):return n is AudioStreamPlayer3D).size()==2,"active source present before world teardown")
 var owner_ref:WeakRef=weakref(director)
 var owned_nodes: Array[WeakRef]=[]
 var owned_streams:Array[WeakRef]=[]
 for node in director.get_children():
  owned_nodes.append(weakref(node))
  if node is AudioStreamPlayer3D and node.stream!=null:owned_streams.append(weakref(node.stream))
 h.queue_free()
 await process_frame
 await process_frame
 ck(owner_ref.get_ref()==null and owned_nodes.all(func(w):return w.get_ref()==null),"director and every remaining owned audio node freed")
 # Allow the real audio server to finish its stop/fade command queue
 # before ending this rapidly advanced headless test process.
 await create_timer(1.0).timeout
 ck(owned_streams.all(func(w):return w.get_ref()==null),"native bed/detail stream ownership released after mixer drain")
 print("REGIONAL AMBIENCE QA ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
