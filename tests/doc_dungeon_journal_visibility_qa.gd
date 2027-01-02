extends SceneTree
## The same real deployment/replication capability as the native gate owner.
class Host extends Node:
 var world_stream_decision:Dictionary={"stream":false}
 var world_stream_host
 var guest:=false
 var net
class Peer extends Node:
 var mode:=1
 var bridge_ready:=true
 var permitted:Array[String]=[]
 func is_guest()->bool:return mode==2 and bridge_ready
 func dungeon_room_replication_ready()->bool:return mode==1 and bridge_ready
 func dungeon_lan_room_enabled(id:String)->bool:return id in permitted
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 passed+=int(ok);failed+=int(not ok);print("DOC JOURNAL ","PASS " if ok else "FAIL ",label)
func run()->void:
 var journal=load("res://scripts/dungeons/doc_quest_journal.gd")
 var catalog=load("res://scripts/dungeons/dungeon_catalog.gd")
 var wire=load("res://scripts/dungeons/dungeon_lan_replication.gd")
 var host:=Host.new();root.add_child(host)
 var empty={"tools":{}}
 var local:Array[String]=journal.available_rooms(host)
 check(local==catalog.IDS and catalog.IDS.all(func(id):return catalog.scene_ready(id)),"all five real native scenes and resident local policy")
 var resident:String=journal.summarize(empty,false,false,local).detail
 for id in catalog.IDS:check(resident.contains(catalog.display_name_for(id)+" • Find hidden gateway"),"resident original "+id)
 var peer:=Peer.new();host.add_child(peer);host.net=peer;peer.permitted=wire.ENABLED_ROOMS.duplicate()
 var lan:Array[String]=journal.available_rooms(host)
 check(lan==wire.ENABLED_ROOMS and lan.size()==5,"resident LAN host uses actual verified enabled-room catalog")
 var lan_text:String=journal.summarize(empty,true,false,lan).detail
 check(lan_text.contains("host verifies") and not lan_text.contains("local only"),"journal no longer falsely denies resident LAN")
 peer.permitted=["hall_of_mirrors"]
 check(journal.available_rooms(host)==["hall_of_mirrors"],"disabled host rooms are not advertised")
 peer.bridge_ready=false
 check(journal.available_rooms(host).is_empty(),"unready host bridge does not advertise native admission")
 host.guest=true;peer.mode=2;peer.bridge_ready=true
 check(journal.available_rooms(host)==wire.ENABLED_ROOMS,"same-build resident guest sees certified catalog, host still verifies")
 host.world_stream_decision={"stream":true}
 check(journal.available_rooms(host).is_empty(),"streamed guest cannot advertise resident LAN rooms")
 host.guest=false;host.net=null
 check(journal.available_rooms(host).is_empty(),"ordinary unapproved streamed host remains closed")
 var stream:String=journal.summarize(empty,false,true,journal.available_rooms(host)).detail
 check(stream.contains("Access still closed") and stream.contains("streamed world"),"unapproved streamed mode explains current limit")
 # Presentation-only supplied eligible list; no fake native package or permission.
 var hall:String=journal.summarize(empty,false,true,["hall_of_mirrors"]).detail
 check(hall.contains("Hall of Mirrors • Find hidden gateway") and hall.contains("Mountain of Knives • Access still closed"),"authorized-stream view lists only supplied approved room")
 var tools={"tools":{"hall_optical_tool":"delivered","knives_jade_fan":"carried"}}
 var summary:Dictionary=journal.summarize(tools,true,true,[])
 check(summary.status=="1 / 5" and summary.detail.contains("Mirror Optical Tool • Delivered to Doc") and summary.detail.contains("Jade Fan • Return to Doc"),"actual carried/delivered progress stays visible regardless of gate mode")
 check(not resident.contains("-61.") and not lan_text.contains("-106.") and not stream.contains("-100.") and not hall.contains("-61."),"no hidden coordinates or fabricated site")
 print("DOC JOURNAL MODE ",passed,"/",passed+failed)
 host.queue_free();await process_frame;await process_frame;quit(int(failed>0))
