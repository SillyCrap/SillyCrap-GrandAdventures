extends SceneTree
## Actual director/actor and rigid drops; detached Hero/Npc body fixtures.
## The isolated NPC test fixture contains the production adapter's exact
## contact methods; no final creature art, real Main or live activation.
const DIRECTOR=preload("res://scripts/world/jinx_bad_luck_director.gd")
const ACTOR=preload("res://scripts/world/jinx_encounter.gd")
const NPC_FIXTURE=preload("res://scripts/npc.gd")
const STATE=preload("res://scripts/world/jinx_bad_luck_state.gd")
class Hero extends CharacterBody3D:
 var fainted:=false
 var roster_dormant:=false
 var bubble_visit:=false
 var frozen:=false
 var puppet:=false
 var death_active:=false
 var controlled:=true
 var menu_input_blocked:=false
 var facing:=Vector3.BACK
 var moving:=false
 var knocks:=0
 var contacts:=0
 func knocked(_dir:Vector3):knocks+=1
 func _physics_process(_dt:float)->void:
  if not moving:return
  velocity=Vector3(0,0,5.)
  move_and_slide()
  for i in get_slide_collision_count():
   var hit:=get_slide_collision(i)
   var actor=hit.get_collider()
   if is_instance_valid(actor) and actor.get_script()!=null and actor.get_script().resource_path=="res://scripts/world/jinx_encounter.gd":
    contacts+=1
    actor.get_hit(facing,.5,self)
    moving=false;velocity=Vector3.ZERO
class FolkFixture extends Node:
 var all:Array=[]
class Host extends Node3D:
 var active:=true
 var guest:=false
 var net=null
 var in_cutscene:=false
 var players:Array=[]
 var menus:Array=[]
 var folk:FolkFixture
 func is_playing()->bool:return active
 func menu_for(slot:int):return self if menus.has(slot) else null
 func dungeon_has_visit(_slot:int)->bool:return false
var good:=0
var bad:=0
func ck(ok:bool,label:String):
 if ok:good+=1
 else:bad+=1
 print("JINX OWNER ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func box(parent:Node3D,at:Vector3,size:Vector3):
 var b:=StaticBody3D.new();var s:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;s.shape=sh;b.add_child(s)
 parent.add_child(b);b.position=at;return b
func body_shape(n:CharacterBody3D,r:float,h:float)->CollisionShape3D:
 var c:=CollisionShape3D.new();var sh:=CapsuleShape3D.new();sh.radius=r;sh.height=h;c.shape=sh;c.position.y=h*.5;n.add_child(c)
 n.collision_layer=1;n.collision_mask=1;return c
func fixture_actor(host:Host,curse,at:Vector3,serial:int):
 # Isolated collider review ONLY. No actor ever instantiates this geometry
 # from the production configure/model gate; actual script handles contact.
 var a:=ACTOR.new()
 a.phase="run";a.curse=curse;a.incident=serial;a.body_height=.72;a.body_radius=.25
 a.points=PackedVector3Array([at,at+Vector3(0,0,2)])
 a._shape=body_shape(a,.25,.72)
 host.add_child(a);a.set_physics_process(false)
 return a
func run():
 var h:=Host.new();h.name="Main";root.add_child(h)
 h.folk=FolkFixture.new();h.add_child(h.folk)
 box(h,Vector3(0,-.3,0),Vector3(90,.6,90))
 var hs:Array=[]
 for slot in range(1,6):
  var p:=Hero.new();body_shape(p,.28,1.2)
  h.add_child(p);p.position=Vector3((slot-1)*9.,.025,-2.)
  hs.append(p);h.players.append({"slot":slot,"remote":false,"leaving":false,"pet":p})
 var npc=NPC_FIXTURE.new();body_shape(npc,.28,1.15);npc.folk=h.folk;npc.add_to_group("folk");h.folk.all.append(npc)
 h.add_child(npc);npc.position=Vector3(-9,.025,-2.)
 var curse=DIRECTOR.new().setup(h);h.add_child(curse);curse._rng.seed=3109
 ck(ACTOR.verified_asset().is_empty(),"without genuine owner model normal actor configure gate is closed")
 var a2=fixture_actor(h,curse,Vector3(9,0,0),101)
 var a5=fixture_actor(h,curse,Vector3(36,0,0),102)
 var an=fixture_actor(h,curse,Vector3(-9,0,0),103)
 var a4=fixture_actor(h,curse,Vector3(27,0,0),104)
 await physics_frame;await physics_frame
 ck(not curse.claim_actual_npc_hit(an,npc,103),"NPC without synchronous motion receipt cannot mint curse")
 hs[1].moving=true;hs[4].moving=true;npc.moving=true;hs[3].moving=true
 for i in 120:
  await physics_frame
  if curse.state.active.size()==4:break
 npc.moving=false;npc.velocity=Vector3.ZERO
 var nkey:=STATE.npc_key(npc.get_instance_id())
 ck(hs[1].contacts>0 and curse.state.active.has(2) and curse.state.active[2].incident==101,"P2's actual native collision claims its own slot")
 ck(hs[4].contacts>0 and curse.state.active.has(5) and curse.state.active[5].incident==102,"P5's actual native collision claims its own slot")
 ck(curse.state.active.has(nkey) and curse.state.active[nkey].incident==103 and an._spent,"powered NPC's exact source receipt consumes its own Jinx")
 ck(not curse.state.active.has(1) and not curse.state.active.has(3),"P1 and P3 bystanders never receive ownership")
 ck(curse.state.active.has(4),"P4 claims independently")
 ck(not curse.claim_actual_hit(a2,5,101),"spent actor cannot transfer to another player")
 npc.power="" # curse persists past honey rush
 ck(curse.state.target_seconds_left(nkey)>0.,"NPC curse remains after power expires")
 # Replace P4 seat's body in the fixture, demonstrating that its lease
 # does not automatically curse an unrelated replacement owner.
 hs[3].queue_free()
 var replacement:=Hero.new();body_shape(replacement,.28,1.2);h.add_child(replacement);replacement.position=Vector3(27,.025,-3.)
 h.players[3].pet=replacement
 for ob in [a2,a5,an,a4]:ob.queue_free()
 await physics_frame;await physics_frame
 ck(not curse.state.active.has(4),"removed/replaced seat cannot inherit a stale curse")
 # Compress the timetable ONLY in the isolated fixture: real weighted
 # piano/anchor and native target contact paths remain unchanged.
 for key in [2,5,nkey]:
  if curse.state.active.has(key):
   curse.state.active[key].times=PackedFloat32Array([curse.state.active[key].elapsed+.2])
   curse.state.active[key].next=0
 for i in 420:
  await physics_frame
  if hs[1].knocks>0 and hs[4].knocks>0 and npc.knocked_count>0:break
 ck(hs[1].knocks>0 and hs[4].knocks>0,"actual native rigid drops knock P2 and P5")
 ck(npc.knocked_count>0,"actual native rigid drop calls cursed NPC's ordinary hit response")
 ck(hs[0].knocks==0 and hs[2].knocks==0 and replacement.knocks==0,"unrelated P1, P3 and replacement have no synthetic knock")
 ck(curse._actual_hits==hs[1].knocks+hs[4].knocks+npc.knocked_count,"director contacts match only the actual three targets")
 h.active=false;await physics_frame;await physics_frame
 ck(curse.state.active.is_empty() and curse._npc_targets.is_empty() and curse._seat_leases.is_empty(),"world stop releases player and NPC identity leases")
 h.queue_free();await process_frame
 print("JINX OWNER QA ",good,"/",good+bad);quit(0 if bad==0 else 1)
