extends "res://scripts/dev_tarot_test_actor.gd"
## Live, authentic Moldfang. Shares only verified contact and native motion
## presentation with practice actor; progression and real death are distinct.
const ENCOUNTER:=preload("res://scripts/tarot_boss_encounter.gd")
const ENTRANCE:="rider_waite"
const SPAWN:=Vector3(0,.06,2.)
var director:Node
var encounter
var elapsed:=0.
var finished_at:=-1.
var hit_after:=0.
var settled:=false
var emerge_left:=1.25
var base_model_scale:=Vector3.ONE
var rift:MeshInstance3D
var rift_mat:StandardMaterial3D
var rift_light:OmniLight3D
var wire_id:=0
var marker_serial:=0
var clean_hits:=0
var next_damage_at:=0.
var guard_age:=-1.
var guard_after:=0.
var guard_pending:=false
var guard_axis:=Vector3.BACK
var guard_mesh:MeshInstance3D
var guard_mat:StandardMaterial3D
const GUARD_TELL:=.32
const GUARD_ACTIVE:=.75
const GUARD_RECOVERY:=.42
const GUARD_COOLDOWN:=4.6
const DAMAGE_GAP:=.24
const SPORE_SMOKE=preload("res://assets/textures/weather/smoke_billow.png")

func setup_live(owner:Node,seat:int,pet:Pet,controller:Node)->bool:
 director=controller
 if not super.setup(owner,seat,1,pet):return false
 encounter=ENCOUNTER.new()
 if not encounter.begin(owner,seat,1,ENTRANCE):return false
 battle=encounter.battle_model()
 wire_id=encounter.identity()
 name="MoldfangMansionBoss"
 base_model_scale=model.scale
 model.scale=base_model_scale*.06
 collision_layer=0;collision_mask=0
 _rift()
 _label()
 return true

func _rift()->void:
 rift=MeshInstance3D.new();rift.name="DimensionalEmergence"
 var ring:=TorusMesh.new();ring.inner_radius=1.15;ring.outer_radius=1.48;ring.rings=48;ring.ring_segments=16
 rift.mesh=ring;rift.position.y=.09
 rift_mat=StandardMaterial3D.new();rift_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;rift_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 rift_mat.albedo_color=Color(.73,.31,1.,.84);rift_mat.emission_enabled=true;rift_mat.emission=Color(.65,.15,1.);rift_mat.emission_energy_multiplier=1.6
 rift.material_override=rift_mat;add_child(rift)
 rift_light=OmniLight3D.new();rift_light.light_color=Color("#b854ff");rift_light.light_energy=1.3;rift_light.omni_range=4.0;rift_light.position.y=.6;add_child(rift_light)
 var motes:=CPUParticles3D.new();motes.one_shot=true;motes.amount=36;motes.lifetime=1.25;motes.explosiveness=.85
 motes.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE;motes.emission_sphere_radius=1.0;motes.gravity=Vector3(0,1.8,0);motes.initial_velocity_min=.4;motes.initial_velocity_max=1.8;motes.direction=Vector3.UP;motes.spread=50.;motes.scale_amount_min=.5;motes.scale_amount_max=1.4
 var dot:=SphereMesh.new();dot.radius=.065;dot.height=.13;dot.radial_segments=6;dot.rings=4;dot.material=rift_mat;motes.mesh=dot
 add_child(motes);motes.emitting=true

func accept_player_ram(source:Node3D,direction:Vector3,force:float,epoch:int)->bool:
 if emerge_left>0. or elapsed<next_damage_at or not _remote_ready():return false
 var hp_before:float=battle.snapshot().health if battle else 0.
 var accepted:bool=super.accept_player_ram(source,direction,force,epoch)
 if accepted and battle.snapshot().health<hp_before:
  clean_hits+=1;next_damage_at=elapsed+DAMAGE_GAP
  if clean_hits%3==0 and elapsed>=guard_after:guard_pending=true
 if accepted and defeated and finished_at<0.:
  finished_at=elapsed
  set_deferred("collision_layer",0);set_deferred("collision_mask",0)
  _play("Idle")
  director.boss_victory(self)
 return accepted

func _ram_damage(_force:float)->float:
 # Ten clean ordinary contacts for every playable attack kit. Existing
 # earned temporary powers still matter, rather than changing enemy HP.
 match player.power:
  "giant":return 18.
  "gloves":return 16.
  "honey":return 13.
 return 10.

func _guard_contact(source:Node3D,_direction:Vector3,_force:float)->bool:
 if guard_age<GUARD_TELL or guard_age>=GUARD_TELL+GUARD_ACTIVE:return false
 var offset:= (source.global_position-global_position).slide(Vector3.UP).normalized()
 if offset.dot(guard_axis)<=.25:return false
 hit_time=.27;hit_popup.text="BLOCKED";hit_popup.modulate=Color("#b9d7ff");hit_popup.show()
 if is_instance_valid(guard_mat):guard_mat.emission_energy_multiplier=2.8
 # A real contact against the raised guard consumes the attack epoch
 # and rebounds lightly but does not remove one of the player's lives.
 player.velocity=offset*2.7+Vector3.UP*1.1
 return true

func _begin_guard()->void:
 guard_pending=false;guard_age=0.;guard_after=elapsed+GUARD_COOLDOWN
 guard_axis=(player.global_position-global_position).slide(Vector3.UP).normalized()
 if guard_axis.is_zero_approx():guard_axis=Vector3.BACK
 model.rotation.y=atan2(guard_axis.x,guard_axis.z)
 _play("Caustic_Fumigation_Preview")
 anim.seek(.19,true);anim.pause()
 _build_guard_visual()
 _label()

func _build_guard_visual()->void:
 var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var angle:=atan2(guard_axis.x,guard_axis.z);var half:=acos(.25);var radius:=body_radius+.6
 for i in 24:
  var alpha:=angle-half+2.*half*float(i)/24.
  var beta:=angle-half+2.*half*float(i+1)/24.
  var a:=Vector3(sin(alpha)*radius,.16,cos(alpha)*radius)
  var b:=Vector3(sin(beta)*radius,.16,cos(beta)*radius)
  var top:=Vector3.UP*minf(2.4,body_height)
  for v in [a,b,b+top,a,b+top,a+top]:tool.add_vertex(v)
 guard_mesh=MeshInstance3D.new();guard_mesh.name="MoldfangFrontGuard";guard_mesh.mesh=tool.commit()
 guard_mat=StandardMaterial3D.new();guard_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;guard_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 guard_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;guard_mat.emission_enabled=true;guard_mat.emission=Color("#72baff")
 guard_mat.albedo_color=Color(.47,.72,1.,.17);guard_mesh.material_override=guard_mat;add_child(guard_mesh)

func _guard_step(dt:float)->bool:
 if guard_age<0.:return false
 guard_age+=dt
 if guard_age<GUARD_TELL:
  guard_mat.albedo_color.a=lerpf(.15,.48,guard_age/GUARD_TELL)
 elif guard_age<GUARD_TELL+GUARD_ACTIVE:
  guard_mat.albedo_color.a=.48;guard_mat.emission_energy_multiplier=1.1+sin(guard_age*18.)*.25
 else:
  guard_mat.albedo_color.a=.45*(1.-clampf((guard_age-GUARD_TELL-GUARD_ACTIVE)/GUARD_RECOVERY,0.,1.))
 if guard_age>=GUARD_TELL+GUARD_ACTIVE+GUARD_RECOVERY:
  guard_age=-1.;guard_mesh.queue_free();guard_mesh=null;_play("Idle")
 _label()
 return true

func _marker(point:Vector2,radius:float,duration:float,color:Color)->void:
 super._marker(point,radius,duration,color)
 if markers.is_empty():return
 marker_serial+=1
 markers[-1].set_meta("tarot_wire",[marker_serial,0,point,Vector2.ZERO,radius,color])
 if color.g<=color.r:return
 # Original world smoke texture, rendered as low-count soft billboards;
 # the floor marker remains the exact damaging radius, not a giant hitbox.
 var cloud:=CPUParticles3D.new();cloud.name="LiveSporeCloud"
 cloud.amount=42;cloud.lifetime=1.9;cloud.preprocess=.35;cloud.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
 cloud.emission_sphere_radius=radius*.68;cloud.direction=Vector3.UP;cloud.spread=68.;cloud.gravity=Vector3(0,.18,0)
 cloud.initial_velocity_min=.12;cloud.initial_velocity_max=.48;cloud.scale_amount_min=.65;cloud.scale_amount_max=1.35
 var puff:=QuadMesh.new();puff.size=Vector2(radius*.96,radius*.96)
 var mat:=StandardMaterial3D.new();mat.albedo_texture=SPORE_SMOKE;mat.albedo_color=Color(.36,.77,.20,.64);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;puff.material=mat;cloud.mesh=puff
 markers[-1].add_child(cloud);cloud.position.y=.78
 var spores:=CPUParticles3D.new();spores.name="LuminousSporeMotes";spores.amount=30;spores.lifetime=1.5
 spores.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE;spores.emission_sphere_radius=radius*.72;spores.direction=Vector3.UP;spores.spread=75.;spores.gravity=Vector3(0,.2,0);spores.initial_velocity_min=.25;spores.initial_velocity_max=.75
 var dot:=SphereMesh.new();dot.radius=.045;dot.height=.09;dot.radial_segments=6;dot.rings=4
 var dm:=StandardMaterial3D.new();dm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;dm.albedo_color=Color("#a4ff55");dm.emission_enabled=true;dm.emission=Color("#75f526");dot.material=dm;spores.mesh=dot
 markers[-1].add_child(spores);spores.position.y=.6

func _cone_marker(point:Vector2,direction:Vector2,radius:float,duration:float)->void:
 var previous:=markers.size()
 super._cone_marker(point,direction,radius,duration)
 if markers.size()>previous:
  marker_serial+=1
  markers[-1].set_meta("tarot_wire",[marker_serial,1,point,direction,radius,Color(1,.36,.1,.36)])

## Small visual-only, per-interest snapshot. No attack claim travels from peer.
func network_row(viewer_slot:int)->Array:
 var fx:Array=[]
 for i in mini(markers.size(),6):
  if is_instance_valid(markers[i]) and markers[i].has_meta("tarot_wire"):
   var row:Array=markers[i].get_meta("tarot_wire").duplicate()
   row.append(marker_times[i]);fx.append(row)
 var st:Dictionary=battle.snapshot()
 return [wire_id,slot,global_position,model.rotation.y,str(anim.assigned_animation),anim.current_animation_position,anim.speed_scale,anim.is_playing(),model.scale,st.health,player_hits if viewer_slot==slot else -1,emerge_left,guard_age,guard_axis,defeated,fx,hit_popup.text if hit_time>0. else "",hit_time]
 
func _authority_context()->bool:
 return is_instance_valid(director) and director.active_boss==self and is_instance_valid(main) and main.is_playing() and not main.guest

func _remote_owner()->bool:
 var net=main.get("net")
 return is_instance_valid(net) and net.has_method("tarot_remote_owner") and net.tarot_remote_owner(slot,player)

func _remote_ready()->bool:
 var seat=main.player(slot) if is_instance_valid(main) else null
 if seat==null:return false
 if not seat.remote:return true
 return _remote_owner() and main.net.tarot_actor_ready(slot,self)

func _valid_player()->bool:
 if not is_instance_valid(main) or not is_instance_valid(player) or not player.can_return_to_checkpoint() or main.guest:return false
 var seat=main.player(slot)
 var game=main.get_node_or_null("/root/Game")
 return seat!=null and not seat.leaving and (not seat.remote or _remote_owner()) and seat.pet==player and game!=null and game.wallet_owner(player)==slot

func _label()->void:
 if not is_instance_valid(label) or battle==null:return
 var st:Dictionary=battle.snapshot()
 label.text="MOLDFANG • Spore Rot Alchemist\n%d / %d    |    ♥ %d/3"%[int(st.health),int(st.max_health),player_hits]
 if defeated:label.text="MOLDFANG DEFEATED"
 elif guard_age>=0.:
  label.text+="\nRAISING GUARD" if guard_age<GUARD_TELL else ("\nGUARD • FLANK HIM" if guard_age<GUARD_TELL+GUARD_ACTIVE else "\nEXPOSED")

func _apply_verified_hit(amount:float)->bool:
 if encounter==null:return false
 return encounter.hit_from_authoritative_collision(player,amount)

func _hazard_contact_allowed()->bool:
 return absf(player.global_position.y-global_position.y)<=2.5

func _player_hit(event:Dictionary)->void:
 if defeated or not _valid_player() or not _authority_context() or elapsed<hit_after:return
 # Height and masonry matter. A gallery above a ground pool or a player
 # behind a solid wall is not hit by a planar request.
 if not _hazard_contact_allowed() or (event.attack!="toxic_brew" and not _clear_sight()):return
 hit_after=elapsed+.85
 player_hits-=1
 player.set_injury_health(maxi(0,player_hits),&"tarot_mansion")
 var push:Vector3=(player.global_position-global_position).slide(Vector3.UP).normalized()
 if push.length_squared()<.1:push=-player.facing
 if player_hits<=0:
  if player.die(push*.9,false,"rider_waite"):
   director.boss_lost(self)
 else:
  player.knocked(push*(1.05 if event.attack=="caustic_fumigation" else .7),false)
 _label()

func _physics_process(dt:float)->void:
 if not _authority_context():return
 if not defeated and not _remote_ready():return
 elapsed+=dt
 if emerge_left>0.:
  emerge_left=maxf(0.,emerge_left-dt)
  var t:=1.-emerge_left/1.25
  model.scale=base_model_scale*lerpf(.06,1.,smoothstep(0.,1.,t))
  rift.scale=Vector3.ONE*(1.+t*.45);rift_mat.albedo_color.a=.84*(1.-t);rift_light.light_energy=1.3*(1.-t)
  if emerge_left<=0.:
   model.scale=base_model_scale
   rift.queue_free();rift_light.queue_free()
   set_deferred("collision_layer",1);set_deferred("collision_mask",1)
  return
 if defeated:
  _tick_hit_feedback(dt)
  # No authored defeat clip for this source: dissipate the authentic
  # model rather than inventing another rig. Reward was settled at contact.
  var fade:=clampf((elapsed-finished_at)/1.2,0.,1.)
  if is_instance_valid(model):model.scale=base_model_scale*(1.-fade*.65)
  if fade>=1.:director.boss_finished(self)
  return
 if not _valid_player() or player.menu_input_blocked:return
 if guard_age>=0.:
  _tick_hit_feedback(dt)
  # A committed Brew cloud still expires, physically hits once, and remains
  # visibly timed while the owner raises his separate shield.
  for i in range(markers.size()-1,-1,-1):
   marker_times[i]-=dt
   if marker_times[i]<=0.:markers[i].queue_free();markers.remove_at(i);marker_times.remove_at(i)
  var obs:Dictionary={"boss_pos":Vector2(global_position.x,global_position.z),"player_pos":Vector2(player.global_position.x,player.global_position.z),"player_facing":Vector2(player.facing.x,player.facing.z),"clear_sight":_clear_sight(),"ground_contact":_hazard_contact_allowed()}
  for event in battle.step_persistent(minf(dt,.25),obs):_player_hit(event)
  if is_queued_for_deletion():return
 if _guard_step(dt):return
 if guard_pending and elapsed>=guard_after and battle.snapshot().phase!="windup":
  _begin_guard();return
 super._physics_process(dt)

func _clear_live_injury()->void:
 if is_instance_valid(player):player.clear_injury_health(&"tarot_mansion")
 if is_instance_valid(main) and main.has_method("player"):
  var seat=main.player(slot)
  if seat!=null and is_instance_valid(seat.pet) and seat.pet!=player:seat.pet.clear_injury_health(&"tarot_mansion")

func abandon_live()->void:
 _clear_live_injury()
 if encounter!=null:encounter.abandon()
 _clear_markers()

func seal_live()->bool:
 if settled or encounter==null or not defeated:return false
 settled=encounter.seal(player)
 if settled:_clear_live_injury()
 return settled

func _hit_feedback(amount:int)->void:
 super._hit_feedback(amount)
 hit_popup.modulate=Color("#ffd975")
 if defeated and is_instance_valid(hit_popup):hit_popup.text="SEALED"
