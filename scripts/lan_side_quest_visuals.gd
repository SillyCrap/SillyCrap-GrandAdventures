extends Node3D
## Authenticated host visual projection, never a job director or wallet writer.
## All instances are decoration-only and exist only within the host's lease.
const ART:=preload("res://scripts/quest_prop_art.gd")
const FUEL:=preload("res://scripts/quest_gomez_barrel.gd")
const THIEF:=preload("res://scripts/quest_thief_drop.gd")
var main:Node
var live:Dictionary={}
var revision:=-1
var offer_art:Node3D

func setup(owner:Node)->Node3D:
 main=owner;name="NearbySideQuestVisuals";offer_art=load("res://scripts/side_job_offer_art.gd").new().setup(owner);add_child(offer_art);return self

func _pet(actor:String)->Node3D:
 for p in main.all_pets():
  if is_instance_valid(p) and p.char_name==actor:return p
 return null

func _free(id:String)->void:
 if live.has(id):
  var n=live[id]
  if is_instance_valid(n):
   if n.get_parent():n.get_parent().remove_child(n)
   n.queue_free()
  live.erase(id)

func _find_anim(node:Node)->AnimationPlayer:
 if node is AnimationPlayer:return node
 for child in node.get_children():
  var a:=_find_anim(child)
  if is_instance_valid(a):return a
 return null

func _snowman():
 var level=main.get("level")
 if not is_instance_valid(level):return null
 var town=level.get("town")
 return town.get("snowman") if is_instance_valid(town) else null

func _build(kind:String,extra)->Node3D:
 match kind:
  "rusty_crate":return load("res://scripts/rusty_loading_side_job.gd").crate_art()
  "ralph_creel":return load("res://scripts/market_training_jobs.gd").creel_art()
  "casey_jug":return load("res://scripts/terrace_jobs.gd").jug_art()
  "anti_berry":return JuiGrove.berry_model(.30)
  "anti_parcel":
   var scene:=load("res://assets/models/props/honey_blunt.glb") as PackedScene
   if scene==null:return null
   var parcel:=scene.instantiate() as Node3D;parcel.scale=Vector3.ONE*.22;return parcel
  "crate":return ART.crate()
  "milk":return ART.milk_pail()
  "logs":return FUEL.firewood()
  "logs_pickup":return FUEL.firewood(.64)
  "hat":return ART.hat()
  "clapper_drop":return ART.clapper_drop()
  "clapper_carry":
   var clapper:=Node3D.new();ART.clapper_mesh(clapper,Vector3.ZERO).rotation.z=.58;return clapper
  "thief":
   var scene:=load(THIEF.CAT) as PackedScene
   if scene==null:return null
   var cat=scene.instantiate() as Node3D;cat.scale=Vector3.ONE*.95
   Anime.toonify(cat)
   if not cat.find_children("*","CollisionObject3D",true,false).is_empty():
    for n in cat.find_children("*","CollisionObject3D",true,false):n.collision_layer=0;n.collision_mask=0
   return cat
  "snow_pat":
   var sm=_snowman()
   if not is_instance_valid(sm) or sm.balls.is_empty():return null
   var pile:=Node3D.new()
   for item in [[Vector3(-.15,.055,0),Vector3(.32,.20,.34)],[Vector3(.09,.075,.055),Vector3(.45,.24,.37)],[Vector3(.05,.042,-.14),Vector3(.23,.15,.27)]]:
    var clump:=MeshInstance3D.new();clump.mesh=sm.balls[0].mesh;clump.position=item[0];clump.scale=item[1];clump.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;pile.add_child(clump)
   return pile
  "rocco_restored":
   var holder:=Node3D.new();ART.clapper_mesh(holder,Vector3.ZERO);return holder
 return null

func apply(rows:Array,stamp:int)->bool:
 if stamp<=revision or rows.size()>36 or not main.is_playing():return false
 var wanted:Dictionary={}
 for row in rows:
  if not row is Array or row.size()!=5 or not row[0] is String or row[0].length()>70 or row[0] in wanted or not row[1] is String or not row[2] is Vector3 or not row[2].is_finite() or not row[3] is String or row[3].length()>80:return false
  if row[1] not in ["crate","milk","logs","logs_pickup","hat","clapper_drop","clapper_carry","thief","snow_pat","snow_progress","rocco_restored","offer","anti_parcel","anti_berry","casey_jug","ralph_creel","rusty_crate"]:return false
  if row[1]=="thief" and (not row[4] is Array or row[4].size()!=2 or not (row[4][0] is float or row[4][0] is int) or not is_finite(float(row[4][0])) or not row[4][1] is String or row[4][1].length()>32):return false
  if row[1]=="snow_progress" and (not (row[4] is float or row[4] is int) or not is_finite(float(row[4])) or row[4]<0. or row[4]>1.):return false
  if row[1]=="offer" and (not row[4] is String or row[4].length()>80):return false
  wanted[row[0]]=row
 revision=stamp
 var offers:Array=[]
 for row in wanted.values():
  if row[1]=="offer":offers.append([row[4],1])
 offer_art.apply(offers)
 for id in live.keys():
  if not wanted.has(id):_free(id)
 for id in wanted:
  var row:Array=wanted[id];var kind:String=row[1]
  if kind=="offer":continue
  if kind=="snow_progress":
   var sm=_snowman()
   if is_instance_valid(sm) and absf(sm.progress-float(row[4]))>.001:
    sm.progress=float(row[4]);sm._shape()
   continue
  var parent:Node3D=self
  if not row[3].is_empty():
   var p=_pet(row[3])
   if not is_instance_valid(p) or not is_instance_valid(p.model_root):_free(id);continue
   parent=p.model_root
  if kind=="rocco_restored":
   var quests=main.get("quests")
   var job=quests.get("rocco_job") if is_instance_valid(quests) else null
   if not is_instance_valid(job) or not is_instance_valid(job.bell):continue
   parent=job.bell
  var n:Node3D=live.get(id)
  if is_instance_valid(n) and (n.get_parent()!=parent or n.get_meta("wire_kind","")!=kind):_free(id);n=null
  if not is_instance_valid(n):
   n=_build(kind,row[4])
   if not is_instance_valid(n):continue
   n.name="SideQuest_"+id.replace(":","_");n.set_meta("wire_kind",kind)
   parent.add_child(n);live[id]=n
  if parent==self:
   if kind=="rusty_crate":
    var previous:Vector3=n.get_meta("rusty_target",Vector3.INF)
    if previous!=row[2]:
     var old:Tween=n.get_meta("rusty_slide") if n.has_meta("rusty_slide") else null
     if is_instance_valid(old):old.kill()
     n.set_meta("rusty_target",row[2])
     if previous.is_finite() and previous.distance_to(row[2])<.9:
      var slide:=n.create_tween();slide.tween_property(n,"global_position",row[2],.22)
      n.set_meta("rusty_slide",slide)
     else:n.global_position=row[2]
   else:n.global_position=row[2]
  else:n.position=row[2]
  if kind=="thief":
   n.rotation.y=float(row[4][0])
   var anim:=_find_anim(n)
   if is_instance_valid(anim) and anim.has_animation(row[4][1]) and anim.assigned_animation!=row[4][1]:anim.play(row[4][1],.12)
 return true

func cue(kind:String,at:Vector3,index:int)->void:
 # Exact original local cue visuals/sounds, never a job input or payout.
 var qs=main.get("quests")
 match kind:
  "alf":
   var actor=main.folk.by_name.get("Alf") if is_instance_valid(main.folk) else null
   if is_instance_valid(actor):Anime.emote(actor,"sparkle",.95)
   else:main._flash("Alf: tap on the guitar sparkle!")
  "pip":
   var actor=main.folk.by_name.get("Pip") if is_instance_valid(main.folk) else null
   if is_instance_valid(actor):Anime.emote(actor,"sparkle",.65)
   else:main._flash("Pip: Jump on the sparkle!")
  "belton":
   var actor=main.folk.by_name.get("Belton") if is_instance_valid(main.folk) else null
   if is_instance_valid(actor):Anime.emote(actor,"sparkle",1.4)
   else:main._flash("Belton: Dodge on the spark!")
  "granny":
   var lane=qs._granny_lane() if is_instance_valid(qs) else null
   if is_instance_valid(lane):lane.ring_job_bank(index)
  "snow":
   var fx=get_tree().get_first_node_in_group("snowfx")
   if fx:fx.puff(at+Vector3.UP*(.28+.3*index),.68)
  "gomez":
   var barrel=main.folk.gomez_barrel if is_instance_valid(main.folk) else null
   if is_instance_valid(barrel):
    var logs=FUEL.firewood();add_child(logs);logs.global_position=at+Vector3.UP*.6
    FUEL.fuel_throw(logs,main.level,barrel)
  "rocco":
   var job=qs.get("rocco_job") if is_instance_valid(qs) else null
   if is_instance_valid(job) and is_instance_valid(job.ring_animation):
    job.ring_animation.play("restored_ring");job._strike(at,1.07)
func clear()->void:
 if is_instance_valid(offer_art):offer_art.clear()
 for id in live.keys():_free(id)
