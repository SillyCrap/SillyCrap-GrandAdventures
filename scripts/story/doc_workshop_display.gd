extends Node3D
## Real permanent physical workshop cabinet immediately beside Doc's
## authentic instrument bench. Exactly one original visual per installed
## world tool, never a pickup/reward/collision authority.
const STATE=preload("res://scripts/jui_conversion_state.gd")
const ASSETS="res://assets/models/dungeons/doc_workshop_tools/"
const BENCH_CENTER=Vector3(-9.88,0,-9.30)
const CABINET_SIZE=Vector3(4.86,.92,1.04)
const SLOT_SPACING:=.96
var bays:Dictionary={}
var displays:Dictionary={}
var _since:=0.
var _seen_initial:=false

func build(wood:Material,stone:Material,brass:Material,steel:Material)->Node3D:
 name="DocPermanentDungeonTechnology"
 position=BENCH_CENTER
 # Closed original-material cabinet, physical collider matching the
 # visible timber body. Brass-trimmed shallow stone display counter.
 var base:=StaticBody3D.new();base.name="AuthenticWorkshopCabinet";add_child(base)
 var shape:=BoxShape3D.new();shape.size=CABINET_SIZE
 var col:=CollisionShape3D.new();col.shape=shape;col.position.y=CABINET_SIZE.y*.5;base.add_child(col)
 _box(base,Vector3(0,CABINET_SIZE.y*.5,0),CABINET_SIZE,wood)
 _box(base,Vector3(0,.98,0),Vector3(4.94,.12,1.08),stone)
 var top_col:=CollisionShape3D.new();var top:=BoxShape3D.new();top.size=Vector3(4.94,.12,1.08);top_col.shape=top;top_col.position.y=.98;base.add_child(top_col)
 _box(base,Vector3(0,.14,.535),Vector3(4.89,.10,.035),brass)
 _box(base,Vector3(0,.85,.535),Vector3(4.89,.055,.035),brass)
 for i in range(5):
  var x:=(i-2)*SLOT_SPACING
  _box(base,Vector3(x,.50,.53),Vector3(.83,.63,.035),steel)
  _box(base,Vector3(x,.51,.566),Vector3(.20,.075,.055),brass)
  var mount:=Node3D.new();mount.position=Vector3(x,1.04,0);add_child(mount)
  var tray:=CylinderMesh.new();tray.top_radius=.37;tray.bottom_radius=.41;tray.height=.08;tray.radial_segments=28
  _mesh(mount,Vector3(0,.04,0),tray,brass)
  var bed:=CylinderMesh.new();bed.top_radius=.34;bed.bottom_radius=.34;bed.height=.03;bed.radial_segments=28
  _mesh(mount,Vector3(0,.095,0),bed,steel)
  var holder:=Node3D.new();holder.position.y=.11;mount.add_child(holder)
  var tool:String=STATE.TOOLS.TOOLS.keys()[i]
  holder.name="Installed_"+tool;bays[tool]=holder
 # Back brass edge and thin slots neither block the original Doc route
 # nor float on the ordinary floor.
 _box(base,Vector3(0,1.09,-.51),Vector3(4.94,.11,.05),brass)
 set_process(true)
 return self

func _mesh(parent:Node3D,at:Vector3,mesh:Mesh,mat:Material)->MeshInstance3D:
 var geo:=MeshInstance3D.new();geo.mesh=mesh;geo.material_override=mat;parent.add_child(geo);geo.position=at;return geo
func _box(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->void:
 var mesh:=BoxMesh.new();mesh.size=size;_mesh(parent,at,mesh,mat)

func _world_tools()->Array:
 var main=get_tree().root.get_node_or_null("Main")
 if is_instance_valid(main) and main.get("guest")==true:
  var n=main.get("net")
  # No local guest wallet or guest-provided claim can materialize
  # technology. Await the authenticated host's world projection.
  return n.guest_doc_installed.duplicate() if is_instance_valid(n) and "guest_doc_installed" in n else []
 var game=get_node_or_null("/root/Game")
 return game.jui_conversions.installed_tools() if is_instance_valid(game) else []

func _process(dt:float)->void:
 var main=get_tree().root.get_node_or_null("Main")
 if not is_instance_valid(main) or not main.has_method("is_playing") or not main.is_playing():return
 if main.get("guest")==true:
  var net=main.get("net")
  if not is_instance_valid(net) or not "guest_doc_installed_ready" in net or not net.guest_doc_installed_ready:return
 _since+=dt
 if _since<.25:return
 _since=0.
 refresh(_world_tools(),_seen_initial)
 _seen_initial=true

func refresh(ids:Array,animate_new:bool=false)->bool:
 if not STATE.valid_installed_wire(ids):return false
 for tool:String in displays.keys():
  if tool in ids:continue
  if is_instance_valid(displays[tool]):displays[tool].queue_free()
  displays.erase(tool)
 for tool:String in ids:
  if is_instance_valid(displays.get(tool)):continue
  if not _place(tool,animate_new):return false
 return true

func _place(tool:String,animate:bool)->bool:
 if not bays.has(tool) or not STATE.TOOLS.TOOLS.has(tool):return false
 var scene:=load(ASSETS+tool+".scn") as PackedScene
 if scene==null:return false
 var item:=scene.instantiate() as Node3D
 if item==null:return false
 var bay:Node3D=bays[tool];bay.add_child(item)
 if item.get_meta("source_room","")!="res://dungeons/"+STATE.TOOLS.TOOLS[tool].dungeon+".tscn" or not item.find_children("*","CollisionObject3D",true,false).is_empty() or not item.find_children("*","Label3D",true,false).is_empty():
  item.queue_free();return false
 # Measure the original source mesh, never substitute a generic icon.
 # Uniformly fit the genuine item to a physical counter bay; leave all
 # original mesh/material proportions and the native source orientation.
 var bounds:=AABB();var found=false;var inv:Transform3D=item.global_transform.affine_inverse()
 for g:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
  if g.mesh==null:continue
  var box:AABB=(inv*g.global_transform)*g.mesh.get_aabb()
  bounds=box if not found else bounds.merge(box);found=true
 if not found or not bounds.is_finite() or bounds.size.x<=0. or bounds.size.y<=0. or bounds.size.z<=0.:
  item.queue_free();return false
 var factor:float=minf(1.,minf(.85/bounds.size.x,minf(1.08/bounds.size.y,.72/bounds.size.z)))
 item.scale=Vector3.ONE*factor
 var target:=Vector3(-bounds.get_center().x,-bounds.position.y,-bounds.get_center().z)*factor
 item.position=target
 item.set_meta("doc_installed_tool",tool)
 displays[tool]=item
 if animate:
  # New world install only: a short set-down onto the exact physical bay.
  # Save load and repeated personal delivery retain the existing item.
  item.position=target+Vector3(.08,.24,.11)
  item.create_tween().tween_property(item,"position",target,.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 return true
