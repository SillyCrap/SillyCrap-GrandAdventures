extends SceneTree
const DIR="res://scripts/ambient/dock_soundscape.gd"
class Hero extends Node3D:
 var roster_dormant:=false
 var bubble_visit:=false
 var fainted:=false
class Boat extends Node3D:
 var at_stop:=0
 var flying:=-1.0
class Network extends Node3D:
 var landings:=PackedVector3Array([Vector3(297,37.31,-102.4),Vector3(-198,84,-500),Vector3(-157,225,-905.45),Vector3(65,205,-966)])
 var saddles:=PackedVector3Array([Vector3(297,37.31,-108.4),Vector3(-204,84,-500),Vector3(-157,225,-911.45),Vector3(65,205,-972)])
 var ferries:Array=[]
 var ready_ports:=[true,true,true,true]
 var bob:=0.0
 func is_port_ready(i:int)->bool:return ready_ports[i]
 func _motion_offset(i:int)->Vector3:return Vector3.UP*bob if i==0 else Vector3.ZERO
class Level extends Node3D:
 var passenger_network:Node3D
class Host extends Node3D:
 var players:Array=[]
 var in_cutscene:=false
 var level:Node3D
 var active:=true
 var menus:Array=[]
 var dungeon_slots:Array=[]
 func is_playing()->bool:return active
 func menu_for(slot:int):return self if menus.has(slot) else null
 func dungeon_has_visit(slot:int)->bool:return dungeon_slots.has(slot)
var good:=0
var bad:=0
func ck(x:bool,label:String)->void:
 if x:good+=1
 else:bad+=1
 print("DOCK AUDIO ","PASS " if x else "FAIL ",label)
func _initialize():call_deferred("run")
func hero(h,at:Vector3,slot:int,remote:=false):
 var p:=Hero.new();h.add_child(p);p.global_position=at
 h.players.append({"slot":slot,"remote":remote,"leaving":false,"pet":p})
 return p
func tick(d,secs:=.25)->void:
 d._process(secs)
 await process_frame
func run():
 AudioServer.add_bus();var bus:=AudioServer.bus_count-1
 AudioServer.set_bus_name(bus,"Ambience");AudioServer.set_bus_volume_db(bus,-25.)
 var h:=Host.new();root.add_child(h)
 var level:=Level.new();h.add_child(level);h.level=level
 var net:=Network.new();level.add_child(net);level.passenger_network=net
 var boat:=Boat.new();net.add_child(boat);net.ferries.append(boat);boat.position=net.saddles[0]
 var d=load(DIR).new().setup(h);h.add_child(d);d.set_process(false)
 for path in [d.BED,d.DETAIL,d.ROPE_A,d.ROPE_B,d.CONTACT]:
  var c=d._clip(path);ck(c is AudioStreamOggVorbis and c.get_length()>.1,"actual OGG "+path.get_file())
 var a=hero(h,net.landings[0],1)
 var b=hero(h,net.landings[0],2)
 var remote=hero(h,net.landings[3],3,true)
 h.active=false;await tick(d)
 ck(d.leases.is_empty(),"title no audio")
 h.active=true;await tick(d)
 ck(d.leases.size()==1 and d.leases.has(0) and d.leases[0].bed.playing and d.leases[0].bed.stream.loop,"same dock local-seat dedupe and actual looping playback")
 ck(d.leases[0].bed.bus=="Ambience" and AudioServer.get_bus_volume_db(bus)==-25.,"user Ambience mix unchanged")
 ck(d.events.depart==0 and d.events.arrival==0,"boat initially docked is not an event")
 net.bob=2.2;await tick(d)
 ck(absf(d.leases[0].bed.global_position.y-net.landings[0].y-2.2-.75)<.001,"follows actual moving island offset")
 boat.flying=.02;await tick(d)
 ck(d.events.depart==1 and d.leases[0].cue.playing and d.leases[0].cue.stream.resource_path==d.ROPE_A,"actual departure rope once")
 await tick(d);ck(d.events.depart==1,"no repeated departure")
 a.position=net.landings[1];b.position=net.landings[1]
 boat.flying=.70;boat.position=net.saddles[1]+Vector3(0,0,70);await tick(d,1.1)
 ck(d.leases.has(1) and not d.leases.has(0),"switch region releases old bed")
 boat.position=net.saddles[1]+Vector3(0,0,40);boat.flying=.80;await tick(d)
 ck(d.events.approach==1 and d.leases[1].cue.stream.resource_path==d.ROPE_B,"genuine closing approach rope cue")
 boat.position=net.saddles[1];boat.flying=1.0;await tick(d)
 ck(d.events.approach==1 and d.events.arrival==0,"custody-held endpoint does not invent arrival")
 boat.at_stop=1;boat.flying=-1.0;await tick(d)
 ck(d.events.arrival==1 and d.leases[1].cue.stream.resource_path==d.CONTACT,"actual changed stop contact, no duplicate bell")
 h.in_cutscene=true;boat.flying=.01;await tick(d)
 ck(d.leases.is_empty() and d.events.depart==1,"cinematic drops all audio and consumes departure silently")
 h.in_cutscene=false;await tick(d)
 ck(d.events.depart==1,"no replay after cinematic")
 h.menus=[1,2];await tick(d);ck(d.leases.is_empty(),"menus and remote-only listening silent")
 h.menus=[];net.ready_ports[2]=false;a.position=net.landings[2];b.position=net.landings[3];await tick(d)
 ck(d.leases.size()==1 and d.leases.has(3),"cold streamed port excluded; other port independent")
 net.ready_ports[2]=true;await tick(d)
 ck(d.leases.size()==2 and d.leases.has(2),"resident Gloom and Bear simultaneously")
 a.position=net.landings[2]+Vector3.DOWN*20.;b.bubble_visit=true;await tick(d,1.1)
 ck(d.leases.is_empty(),"vertical deck separation and bubble world")
 b.bubble_visit=false;h.dungeon_slots=[2];await tick(d);ck(d.leases.is_empty(),"private dungeon lease cannot wake dock")
 h.dungeon_slots=[];b.set_meta("xianhe_mirror_review",true);await tick(d);ck(d.leases.is_empty(),"private mirror lease cannot wake dock")
 b.remove_meta("xianhe_mirror_review");await tick(d);ck(d.leases.has(3),"active before teardown")
 var refs:Array=[];for r in d.leases.values():refs.append(weakref(r.bed));refs.append(weakref(r.cue))
 h.queue_free();await process_frame;await process_frame
 ck(refs.all(func(w):return w.get_ref()==null),"all real audio nodes freed")
 await create_timer(1.0).timeout
 print("DOCK AUDIO QA ",good,"/",good+bad);quit(0 if bad==0 else 1)
