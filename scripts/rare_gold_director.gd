extends Node3D
## Independent renewable gold sources; reuse the genuine one-gold artwork,
## not regular 45-second authored nuggets or quest/heist objects.
const STATE=preload("res://scripts/rare_gold_state.gd")
const CATS={"cat_purrcy":"Chef Purrcy"}
const INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const POLL:=.50
const VIEW_RADIUS:=42.
const CAT_ARC:=.55
var main:Node3D
var snow:Node3D
var previous:Dictionary={}
var cat_previous:Dictionary={}
var visuals:Dictionary={}
var poll:=0.
var observed_revision:=-1
var qa_force:=false
func setup(owner:Node3D,fixture_force:=false)->Node3D:
 name="RareGoldDirector";main=owner;snow=owner.get_node_or_null("SnowEnemyEncounters")
 qa_force=fixture_force and (owner.get_script()==null or owner.get_script().resource_path!="res://scripts/main.gd")
 return self
func _active()->bool:
 return is_instance_valid(main) and main.state==1 and not main.guest and (main.net==null or main.net.mode in [0,1])
func _eligible(p:Node3D)->bool:
 if not is_instance_valid(p) or not p is Pet or p.puppet or not p.controlled or p.menu_input_blocked or p.roster_dormant or not p.can_return_to_checkpoint():return false
 for seat in main.players:
  if seat.pet!=p or seat.leaving:continue
  if seat.remote and (main.net==null or not main.net.snow_remote_ready(seat.slot)):return false
  return Game.wallet_owner(p)==seat.slot
 return false
func _near(at:Vector3,radius:float)->bool:
 for seat in main.players:
  if _eligible(seat.pet) and seat.pet.global_position.distance_to(at)<=radius:return true
 return false
func _physics_process(dt:float)->void:
 if not _active():
  previous.clear();cat_previous.clear();poll=0.
  if not main.guest:_clear_visuals()
  return
 if observed_revision!=Game.rare_gold.revision:
  observed_revision=Game.rare_gold.revision;previous.clear();cat_previous.clear();_clear_visuals()
 Game.rare_gold.advance(dt)
 for key in visuals.keys():
  if not Game.rare_gold.pending.has(key):_remove(key)
  elif is_instance_valid(visuals[key]):_pose(visuals[key],Game.rare_gold.pending[key],Game.rare_gold.clock)
 poll+=dt
 if poll<POLL:return
 var elapsed:=minf(poll,.5);poll=0.
 if not is_instance_valid(snow):snow=main.get_node_or_null("SnowEnemyEncounters")
 if is_instance_valid(snow):_observe_travel(elapsed)
 _observe_cats(elapsed)
 for key in Game.rare_gold.pending:
  var r:Dictionary=Game.rare_gold.pending[key]
  if _near(r.at,VIEW_RADIUS):
   if not visuals.has(key) and _still_supported(key,r.at):_mount(key,r,Game.rare_gold.clock,false)
  else:_remove(key)
func _observe_travel(dt:float)->void:
 var next:Dictionary={};var chosen:Dictionary={}
 for seat in main.players:
  var p:Node3D=seat.pet
  if not _eligible(p):continue
  var at:=p.global_position
  next[seat.slot]={"id":p.get_instance_id(),"at":at}
  var prior:Dictionary=previous.get(seat.slot,{})
  if prior.get("id")!=p.get_instance_id():continue
  var delta:Vector3=at-prior.at
  # A boundary teleport, ferry, fly-by, falling or loading is not effort.
  if delta.slide(Vector3.UP).length()<.28 or delta.length()>7. or not p.is_on_floor():continue
  var route:=_route_for(at)
  if route.is_empty() or chosen.has(route.key):continue
  chosen[route.key]={"window":route.window,"pet":p}
 previous=next
 for key in chosen:
  var r:RandomNumberGenerator=Game.rare_gold.ready_rng(key,dt)
  if r==null:continue
  if (qa_force or r.randf()<STATE.SEEK_CHANCE) and Game.rare_gold.may_offer(key):
   _trail_offer(key,chosen[key].window,chosen[key].pet,r)
func _route_for(at:Vector3)->Dictionary:
 var uv:=Vector2(at.x,at.z)
 for key in snow.available_stretches:
  if key not in STATE.KEYS:continue
  for window in snow.available_stretches[key]:
   if not window.bounds.grow(3.).has_point(uv):continue
   if not snow._away_from_checkpoint(at):continue
   var hit:Dictionary=snow._surface_near(at)
   if hit.is_empty() or absf(float(hit.position.y)-at.y)>.65:continue
   return {"key":key,"window":window}
 return {}
func _trail_offer(key:String,window:Dictionary,p:Node3D,r:RandomNumberGenerator)->bool:
 var axis:Vector2=window.axis.normalized()
 var side:=axis.orthogonal()
 var bounds:Rect2=window.bounds
 var centre:Vector2=window.center
 var entrant:=Vector2(p.global_position.x,p.global_position.z)
 for i in 12:
  # Off-center shoulder; multiple bounded deterministic physical candidates.
  var uv:=centre+axis*r.randf_range(-4.2,4.2)+side*r.randf_range(1.1,2.6)*(-1. if r.randf()<.5 else 1.)
  if not bounds.grow(-.35).has_point(uv) or uv.distance_to(entrant)<2. or uv.distance_to(entrant)>12.:continue
  var probe:=Vector3(uv.x,p.global_position.y,uv.y)
  if not snow._away_from_checkpoint(probe):continue
  var hit:Dictionary=snow._surface_near(probe)
  if hit.is_empty():continue
  var spot:Vector3=hit.position+Vector3.UP*.025
  var exclude:Array[RID]=[p.get_rid()]
  if not snow._empty(spot,false,exclude) or not snow._supported_path(p.global_position,spot):continue
  var clear:=true
  var steps:=maxi(1,ceili(p.global_position.distance_to(spot)/.80))
  for j in range(1,steps+1):
   var step_at:Vector3=p.global_position.lerp(spot,float(j)/steps)
   var step_hit:Dictionary=snow._surface_near(step_at)
   if step_hit.is_empty() or not snow._empty(step_hit.position,false,exclude):clear=false;break
  if not clear:continue
  if Game.rare_gold.offer(key,spot,spot):return true
 return false
# One existing ordinary thief visits physical Jui groves, never clones.
# While unobserved only, move the *logical* identity to a native surveyed lane.
# Once seen the ordinary Npc actually walks its bounded local visit.
func _grove():
 return main.level.jui if main.level and "jui" in main.level and is_instance_valid(main.level.jui) else null
func _bush_near(grove,at:Vector3)->bool:
 if not is_instance_valid(grove):return false
 for id in grove.regions:
  if not grove.guard_ready(id):continue
  var nb:Array=grove.nearest(at,id)
  if nb[0]!=null and float(nb[1])<=5.8:return true
 return false
func _busy_cat(cat:Npc)->bool:
 if cat.extra.has("anti_escape") or cat.hidden_for_player or cat.puppet or cat.power!="" or cat.state in ["flung","down","play","listen","harass","follow"] or cat.listening_to!=null or cat.victim!=null:return true
 if cat.extra.get("carrying",false) or cat.extra.has("berry_run") or cat.extra.has("chase") or cat.extra.has("mark") or cat.extra.has("grudge") or cat.extra.has("seek"):return true
 if is_instance_valid(cat.speech) and cat.speech.speaking():return true
 return cat.clock<cat.act_until
func _visit_points(grove,id:String,cat:Npc)->Array:
 var row:Dictionary=grove.regions[id]
 var a:Vector3=grove._clear_at(row.approach,.9)
 if not a.is_finite() or not _bush_near(grove,a):return []
 for i in 16:
  var dir:=Vector3(cos(TAU*float(i%8)/8.),0.,sin(TAU*float(i%8)/8.))
  var b:Vector3=grove._clear_at(a+dir*(1.70 if i<8 else 1.10),.88)
  if not b.is_finite() or absf(b.y-a.y)>.3 or b.distance_to(row.guard)<1.10 or b.distance_to(row.berry_at)<.90 or not _bush_near(grove,b) or not grove._route_clear(a,b,.88):continue
  var safe:=true
  for folk in get_tree().get_nodes_in_group("folk"):
   if folk!=cat and is_instance_valid(folk) and folk is Node3D and (folk.global_position.distance_to(a)<1.15 or folk.global_position.distance_to(b)<1.15):safe=false;break
  if safe:return [a,b]
 return []
func _maybe_visit(grove,cat:Npc)->bool:
 var state=Game.rare_gold
 if not is_instance_valid(grove) or state.clock<state.cat_visit_after or _busy_cat(cat):return false
 var eyes:PackedVector3Array=grove._seats()
 if eyes.is_empty():return false
 var views:=INTEREST.cameras(main)
 if grove._seen_at(cat.global_position,eyes,views):return false
 if cat.has_visual() and not cat.can_release_visual():return false
 var current:Dictionary=cat.extra.get("rare_grove_visit",{})
 var candidates:Array=[]
 for id in grove.regions:
  var row:Dictionary=grove.regions[id]
  if row.legacy or id==current.get("id","") or not grove.guard_ready(id) or not grove._near(eyes,row.center,72.,18.):continue
  var points:=_visit_points(grove,id,cat)
  if points.is_empty() or grove._seen_at(points[0],eyes,views) or grove._seen_at(points[1],eyes,views):continue
  candidates.append({"id":id,"points":points})
 if candidates.is_empty():
  # Original town identity resumes its existing honey/den routine, but
  # never appears in front of someone or on an unloaded floor.
  if current.is_empty() or not cat.extra.has("rare_original_home"):return false
  var origin:Vector3=cat.extra.rare_original_home
  if not grove._near(eyes,origin,72.,18.) or grove._seen_at(origin,eyes,views):return false
  var support:Vector3=grove._clear_at(origin,.90)
  if not support.is_finite():return false
  if cat.has_visual():cat.release_visual()
  cat.home=origin;cat.target=origin;cat.global_position=support;cat.velocity=Vector3.ZERO;cat.state="idle"
  cat.extra.erase("rare_grove_visit");cat.extra.erase("rare_original_home")
  cat.extra["next_steal"]=cat.clock+12.
  state.cat_visit_after=state.clock+100.
  cat_previous.clear()
  return true
 candidates.sort_custom(func(a,b):return str(a.id)<str(b.id))
 var rng:=RandomNumberGenerator.new();rng.seed=hash("%d:cat_visit:%d"%[state.seed_,state.cat_visits])
 var chosen:Dictionary=candidates[rng.randi_range(0,candidates.size()-1)]
 if cat.has_visual():cat.release_visual()
 if not cat.extra.has("rare_original_home"):cat.extra["rare_original_home"]=cat.home
 var at:Vector3=chosen.points[0]
 cat.extra["rare_grove_visit"]={"id":chosen.id,"grove":grove,"points":chosen.points,"leg":1,"pause_until":0.}
 cat.extra.erase("stuck_at");cat.extra.erase("stuck_check")
 cat.home=at;cat.target=at;cat.global_position=at;cat.velocity=Vector3.ZERO;cat.state="idle"
 state.cat_visits+=1;state.cat_visit_after=state.clock+160.
 cat_previous.clear()
 return true
func _observe_cats(dt:float)->void:
 var next:Dictionary={}
 var folk=main.get("folk")
 var grove=_grove()
 if not is_instance_valid(folk) or not is_instance_valid(grove):cat_previous.clear();return
 for key in CATS:
  var cat=folk.by_name.get(CATS[key])
  if not is_instance_valid(cat) or not cat is Npc or cat.role!="cat" or cat.puppet or cat.hidden_for_player:continue
  _maybe_visit(grove,cat)
  if not cat.visible or not cat.has_visual() or not _near(cat.global_position,18.) or not _bush_near(grove,cat.global_position):continue
  var at:Vector3=cat.global_position
  next[key]={"id":cat.get_instance_id(),"at":at}
  var prior:Dictionary=cat_previous.get(key,{})
  if prior.get("id")!=cat.get_instance_id() or not cat.is_on_floor():continue
  var move:Vector3=(at-prior.at).slide(Vector3.UP)
  if move.length()<.35 or move.length()>3. or Vector2(cat.velocity.x,cat.velocity.z).length()<.9 or cat.state in ["down","flung"]:continue
  var r:RandomNumberGenerator=Game.rare_gold.ready_rng(key,dt)
  if r==null:continue
  if (qa_force or r.randf()<STATE.CAT_CHANCE) and Game.rare_gold.may_offer(key):
   _cat_offer(key,cat,move.normalized(),r)
 cat_previous=next
func _exclude()->Array[RID]:
 var out:Array[RID]=[]
 for seat in main.players:
  if is_instance_valid(seat.pet):out.append(seat.pet.get_rid())
 return out
func _cat_ground(at:Vector3,extra:Array[RID]=[])->Dictionary:
 var exclusions:=_exclude();exclusions.append_array(extra)
 var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.85,at-Vector3.UP*1.05,1,exclusions)
 var hit:=get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y<.88 or absf(float(hit.position.y)-at.y)>.55:return {}
 var s:=SphereShape3D.new();s.radius=.28
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=s;query.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*.39);query.collision_mask=1;query.exclude=exclusions
 if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return {}
 return hit
func _cat_offer(key:String,cat:Npc,forward:Vector3,r:RandomNumberGenerator)->bool:
 var at:=cat.global_position
 var side:=forward.cross(Vector3.UP)*(-1. if r.randf()<.5 else 1.)
 var from:=at+Vector3.UP*(cat.height*.55)+side*.18
 for lateral in [side,-side]:
  var probe:Vector3=at-forward*.80+lateral*.44
  var exclude:Array[RID]=[cat.get_rid()]
  var hit:=_cat_ground(probe,exclude)
  if hit.is_empty():continue
  var spot:Vector3=hit.position+Vector3.UP*.025
  if not _bush_near(_grove(),spot):continue
  var q:=PhysicsRayQueryParameters3D.create(from,spot+Vector3.UP*.22,1,[cat.get_rid()])
  if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():continue
  if Game.rare_gold.offer(key,spot,from):
   Sfx.play("bell",from,-16.,1.6)
   return true
 return false
func _still_supported(key:String,at:Vector3)->bool:
 if key.begins_with("cat_"):
  return _bush_near(_grove(),at) and not _cat_ground(at).is_empty()
 if not is_instance_valid(snow):return false
 var valid:=false
 for window in snow.available_stretches.get(key,[]):
  if window.bounds.has_point(Vector2(at.x,at.z)):valid=true;break
 if not valid:return false
 var hit:Dictionary=snow._surface_near(at)
 return not hit.is_empty() and absf(float(hit.position.y)-at.y)<.22 and snow._away_from_checkpoint(at)
func _mount(key:String,r:Dictionary,now:float,replica:bool)->void:
 var n:=GoldNugget.new().build(r.at)
 n.name="RareGold_"+key
 n.remove_from_group("gold") # never authored cooldown persistence/respawn
 n.body_entered.disconnect(n._on_body)
 n.monitoring=false
 if not replica:n.body_entered.connect(_claim.bind(key,int(r.serial),n))
 else:n.collision_layer=0;n.collision_mask=0;n.monitorable=false
 add_child(n)
 n.set_meta("serial",int(r.serial));n.set_meta("replica",replica)
 visuals[key]=n
 _pose(n,r,now)
func _pose(n:GoldNugget,r:Dictionary,now:float)->void:
 var moving:bool=r.from.distance_squared_to(r.at)>.05
 var k:=clampf((now-float(r.born))/CAT_ARC,0.,1.) if moving else 1.
 n.global_position=r.from.lerp(r.at,k)+Vector3.UP*(sin(PI*k)*.40 if moving else 0.)
 if not bool(n.get_meta("replica",false)) and k>=1. and not n.monitoring:
  n.set_deferred("monitoring",true)
func _claim(body:Node,key:String,serial:int,n:GoldNugget)->void:
 if not _active() or not _eligible(body) or not is_instance_valid(n) or visuals.get(key)!=n or bool(n.get_meta("replica",false)):return
 if not Game.rare_gold.pending.has(key) or not _still_supported(key,n.global_position):return
 if not Game.rare_gold.claim(key,serial):return
 Game.add_gold(1,Game.wallet_owner(body))
 Sfx.play("bell",n.global_position,-4.,1.9)
 body.event.emit("gold")
 _remove(key)
func _remove(key:String)->void:
 var n=visuals.get(key)
 visuals.erase(key)
 if is_instance_valid(n):
  n.hide();n.set_deferred("monitoring",false);n.queue_free()
func _clear_visuals()->void:
 for key in visuals.keys():_remove(key)
func network_rows_for(p:Node3D)->Array:
 var rows:Array=[]
 if not _active() or not is_instance_valid(p):return rows
 for key in Game.rare_gold.pending:
  var r:Dictionary=Game.rare_gold.pending[key]
  if p.global_position.distance_to(r.at)<=VIEW_RADIUS:
   rows.append([key,r.serial,r.at,r.from,clampf(Game.rare_gold.clock-r.born,0.,CAT_ARC)])
 return rows
func apply_remote(rows:Array)->void:
 if not is_instance_valid(main) or not main.guest or rows.size()>STATE.MAX_PENDING:return
 var wanted:Dictionary={}
 for row in rows:
  if not row is Array or row.size()!=5:continue
  var key:=str(row[0])
  if key not in STATE.KEYS or not row[1] is int or int(row[1])<=0 or not row[2] is Vector3 or not row[3] is Vector3 or not STATE.valid_point(row[2]) or not STATE.valid_point(row[3]) or row[2].distance_to(row[3])>3.:continue
  var age:=clampf(float(row[4]),0.,CAT_ARC)
  var r:Dictionary={"serial":int(row[1]),"at":row[2],"from":row[3],"born":0.}
  wanted[key]=true
  if visuals.has(key) and int(visuals[key].get_meta("serial",0))!=r.serial:_remove(key)
  if not visuals.has(key):_mount(key,r,age,true)
  else:_pose(visuals[key],r,age)
 for key in visuals.keys():
  if not wanted.has(key):_remove(key)
