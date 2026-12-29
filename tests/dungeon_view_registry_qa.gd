extends SceneTree
const INDEX:=preload("res://scripts/dungeons/dungeon_view_registry.gd")
const SESSION:=preload("res://scripts/dungeons/dungeon_session_coordinator.gd")
var count:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
 count+=1;failed+=int(not ok);print("PASS " if ok else "FAIL ",what)
func run()->void:
 var outside:=Node3D.new();root.add_child(outside)
 var sun:=DirectionalLight3D.new();outside.add_child(sun)
 var room:=Node3D.new();root.add_child(room)
 var geo:=MeshInstance3D.new();room.add_child(geo)
 var small_light:=OmniLight3D.new();room.add_child(small_light)
 var index:=INDEX.new()
 check(index.begin(self),"registry seeded exactly from existing real scene")
 check(index.directionals()==[sun],"original whole-world directional discovered")
 check(index.watch_room(room) and index.room_nodes(room,"geometry")==[geo] and index.room_nodes(room,"lights")==[small_light],"existing room physical visual nodes discovered")
 var exterior:=DirectionalLight3D.new();outside.add_child(exterior)
 check(index.directionals().has(exterior),"new exterior directional observed immediately")
 var insun:=DirectionalLight3D.new();room.add_child(insun)
 check(index.directionals().has(insun) and index.room_nodes(room,"lights").has(insun),"new interior directional observed as both light and global directional")
 var guard:=CharacterBody3D.new();var guard_mesh:=MeshInstance3D.new();guard.add_child(guard_mesh);room.add_child(guard)
 check(index.room_nodes(room,"actors").has(guard) and index.room_nodes(room,"geometry").has(guard_mesh),"real spawned actor and nested geometry observed")
 guard.reparent(outside)
 check(not index.room_nodes(room,"actors").has(guard) and not index.room_nodes(room,"geometry").has(guard_mesh),"reparent outside removes actor and nested geometry")
 guard.reparent(room)
 check(index.room_nodes(room,"actors").has(guard) and index.room_nodes(room,"geometry").has(guard_mesh),"reparent back admits same actual nodes")
 var exterior_id:int=exterior.get_instance_id()
 exterior.queue_free();await process_frame
 check(not index._directionals.has(exterior_id) and index.directionals().size()==2,"freed exterior is removed without stale membership")
 var other:=Node3D.new();root.add_child(other)
 var mesh_elsewhere:=MeshInstance3D.new();other.add_child(mesh_elsewhere)
 check(not index.room_nodes(room,"geometry").has(mesh_elsewhere) and index.room_nodes(other,"geometry")==[mesh_elsewhere],"distinct room identity cannot mix visual objects")
 room.queue_free();await process_frame
 check(index._rooms.size()==1 and index.directionals()==[sun],"entire unmount releases room and internal directional")
 index.stop()
 check(index.directionals().is_empty() and index._rooms.is_empty(),"shutdown disconnects and clears registry")
 # Real coordinator isolation must reject newly present nodes and invalid
 # masks until owner repairs them; no early-cached snapshot can pass.
 var session=SESSION.new();root.add_child(session)
 check(session.view_index.begin(self),"actual coordinator uses native index")
 var cam:=Camera3D.new();other.add_child(cam)
 var local_light:=OmniLight3D.new();other.add_child(local_light)
 var mask:int=1<<8
 var given:Array[DirectionalLight3D]=[sun]
 sun.light_cull_mask&=~mask;mesh_elsewhere.layers=mask;local_light.light_cull_mask=mask
 check(session._view_isolation_valid(other,cam,mask,given),"actual native isolation accepted only matching current scene/masks")
 var unlisted:=DirectionalLight3D.new();outside.add_child(unlisted)
 unlisted.light_cull_mask&=~mask
 check(not session._view_isolation_valid(other,cam,mask,given),"new unlisted exterior rejects even if otherwise masked")
 given.append(unlisted)
 check(session._view_isolation_valid(other,cam,mask,given),"complete new census accepted")
 var bad_geo:=MeshInstance3D.new();other.add_child(bad_geo)
 check(not session._view_isolation_valid(other,cam,mask,given),"new unmasked room mesh rejects")
 bad_geo.layers=mask
 var bad_light:=OmniLight3D.new();other.add_child(bad_light)
 check(not session._view_isolation_valid(other,cam,mask,given),"new unmasked room lamp rejects")
 bad_light.light_cull_mask=mask
 check(session._view_isolation_valid(other,cam,mask,given),"actual repaired layer assignment accepted")
 unlisted.light_cull_mask|=mask
 check(not session._view_isolation_valid(other,cam,mask,given),"live changed outside light mask rejects")
 session.queue_free();await process_frame
 print("DUNGEON NATIVE VIEW REGISTRY ",count-failed,"/",count)
 quit(1 if failed else 0)
