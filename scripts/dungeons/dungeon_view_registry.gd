extends RefCounted
## Native SceneTree census: one initial directional scan, then real node
## additions/removals. Room-local registries are seeded on first mount.
## Live class, world, ancestry and layer checks remain at view admission.
var _tree:SceneTree
var _directionals:Dictionary={}
var _rooms:Dictionary={}

func begin(tree_:SceneTree)->bool:
 if not is_instance_valid(tree_) or is_instance_valid(_tree):return false
 _tree=tree_
 _tree.node_added.connect(_added)
 _tree.node_removed.connect(_removed)
 for node in _tree.root.find_children("*","DirectionalLight3D",true,false):_directionals[node.get_instance_id()]=node
 return true

func stop()->void:
 if is_instance_valid(_tree):
  if _tree.node_added.is_connected(_added):_tree.node_added.disconnect(_added)
  if _tree.node_removed.is_connected(_removed):_tree.node_removed.disconnect(_removed)
 _tree=null;_directionals.clear();_rooms.clear()

func watch_room(room:Node3D)->bool:
 if not is_instance_valid(_tree) or not is_instance_valid(room) or not room.is_inside_tree() or room.get_tree()!=_tree:return false
 var id:=room.get_instance_id()
 if _rooms.has(id):return _rooms[id].root==room
 var row={"root":room,"geometry":{},"lights":{},"actors":{}}
 _rooms[id]=row
 for node in room.find_children("*","Node3D",true,false):_remember(row,node)
 return true

func _remember(row:Dictionary,node:Node)->void:
 var id:=node.get_instance_id()
 if node is GeometryInstance3D:row.geometry[id]=node
 if node is Light3D:row.lights[id]=node
 if node is CharacterBody3D:row.actors[id]=node

func _added(node:Node)->void:
 if node is DirectionalLight3D:_directionals[node.get_instance_id()]=node
 if not node is GeometryInstance3D and not node is Light3D and not node is CharacterBody3D:return
 for row in _rooms.values():
  if is_instance_valid(row.root) and row.root.is_ancestor_of(node):_remember(row,node)

func _removed(node:Node)->void:
 var id:=node.get_instance_id()
 _directionals.erase(id)
 _rooms.erase(id)
 for row in _rooms.values():
  for kind in ["geometry","lights","actors"]:row[kind].erase(id)

func directionals()->Array[DirectionalLight3D]:
 var out:Array[DirectionalLight3D]=[]
 for id in _directionals.keys():
  var node=_directionals[id]
  if not is_instance_valid(node) or not node.is_inside_tree() or node.get_tree()!=_tree:_directionals.erase(id)
  else:out.append(node)
 return out

func room_nodes(room:Node3D,kind:String)->Array:
 if kind not in ["geometry","lights","actors"] or not watch_room(room):return []
 var row:Dictionary=_rooms[room.get_instance_id()]
 var out:Array=[]
 for id in row[kind].keys():
  var node=row[kind][id]
  if not is_instance_valid(node) or not node.is_inside_tree() or node.get_tree()!=_tree or not room.is_ancestor_of(node):row[kind].erase(id)
  else:out.append(node)
 return out
