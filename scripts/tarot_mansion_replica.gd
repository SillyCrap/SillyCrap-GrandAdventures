extends "res://scripts/tarot_mansion_boss.gd"
## Remote visual only: no capsule, damage, progression, physics or authority.
var remote_markers:Dictionary={}
var last_revision:=-1
var ready_visual:=false
func setup_replica()->bool:
 var source:Dictionary=CATALOG.source_for(1)
 var packed:=load(source.path) as PackedScene
 if packed==null:return false
 model=packed.instantiate() as Node3D
 if model==null:return false
 add_child(model);anim=_find_anim(model)
 if anim==null:return false
 _install_motion(1)
 var bounds:=_bounds(model,Transform3D.IDENTITY)
 if bounds.size.y<.25 or not bounds.size.is_finite():return false
 model.position.y-=bounds.position.y
 body_radius=clampf(minf(bounds.size.x,bounds.size.z)*.40,.40,1.1);body_height=clampf(bounds.size.y*.94,1.,4.5)
 collision_layer=0;collision_mask=0;card_id=1
 label=Label3D.new();label.font_size=52;label.outline_size=12;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.modulate=Color("#e7c9ff");label.position=Vector3(0,bounds.size.y+.45,0);add_child(label)
 hit_popup=Label3D.new();hit_popup.position=Vector3(0,bounds.size.y*.82,0);hit_popup.font_size=64;hit_popup.outline_size=14;hit_popup.billboard=BaseMaterial3D.BILLBOARD_ENABLED;hit_popup.modulate=Color("#ffd975");hit_popup.hide();add_child(hit_popup)
 name="MoldfangNetworkReplica";ready_visual=true
 set_physics_process(false)
 return true

func _ready()->void:set_physics_process(false)
func _physics_process(_dt:float)->void:pass
func _process(delta:float)->void:
 if hit_time<=0.:return
 hit_time=maxf(0.,hit_time-delta)
 hit_popup.modulate.a=hit_time/.27
 if hit_time<=0.:hit_popup.hide()

func accept_player_ram(_source:Node3D,_direction:Vector3,_force:float,_epoch:int)->bool:return false
func get_hit(_direction:Vector3,_force:float,_source:Node)->void:pass
func _finite(v)->bool:return (v is int or v is float) and is_finite(float(v))

func apply_row(row:Array,revision:int)->bool:
 if not ready_visual or revision<=last_revision or row.size()!=18:return false
 if not row[0] is int or row[0]<=0 or not row[1] is int or row[1]<1 or row[1]>5 or not row[2] is Vector3 or not row[2].is_finite() or not _finite(row[3]):return false
 if not row[4] is String or not anim.has_animation(row[4]) or not _finite(row[5]) or not _finite(row[6]) or not row[7] is bool:return false
 if not row[8] is Vector3 or not row[8].is_finite() or row[8].length()>8. or not _finite(row[9]) or row[9]<0 or row[9]>100 or not row[10] is int or row[10]<-1 or row[10]>3:return false
 if not _finite(row[11]) or not _finite(row[12]) or not row[13] is Vector3 or not row[13].is_finite() or not row[14] is bool or not row[15] is Array or row[15].size()>6 or not row[16] is String or row[16].length()>20 or not _finite(row[17]):return false
 if wire_id>0 and wire_id!=row[0]:return false
 var live:Dictionary={}
 for fx in row[15]:
  if not fx is Array or fx.size()!=7 or not fx[0] is int or fx[0]<=0 or fx[1] not in [0,1] or not fx[2] is Vector2 or not fx[2].is_finite() or not fx[3] is Vector2 or not fx[3].is_finite() or not _finite(fx[4]) or fx[4]<=0. or fx[4]>5. or not fx[5] is Color or not _finite(fx[6]) or fx[6]<=0. or fx[6]>5.:return false
  live[fx[0]]=fx
 var turn:=last_revision>=0 and absf(angle_difference(model.rotation.y,float(row[3])))>.002
 last_revision=revision;wire_id=row[0];slot=row[1];global_position=row[2];model.scale=row[8]
 var clip:String=row[4]
 var seek:=clampf(float(row[5]),0.,anim.get_animation(clip).length)
 var rate:=clampf(float(row[6]),0.,5.)
 if str(anim.assigned_animation)!=clip:
  anim.play(clip,.08);anim.seek(seek,true)
 elif absf(anim.current_animation_position-seek)>.14:anim.seek(seek,true)
 anim.speed_scale=rate
 if row[7] and not anim.is_playing():anim.play(clip);anim.seek(seek,true)
 elif not row[7] and anim.is_playing():anim.seek(seek,true);anim.pause()
 # Sparse snapshots can start halfway into a windup. Use the actual
 # source time. A first snapshot has no previous facing to blend from.
 if turn and not row[14]:_face_bearing(float(row[3]))
 else:model.rotation.y=row[3]
 defeated=row[14]
 label.text="MOLDFANG • Spore Rot Alchemist\n%d / 100"%int(row[9])
 if row[10]>=0:label.text+="    |    ♥ %d/3"%row[10]
 if defeated:
  label.text="MOLDFANG DEFEATED"
  if clip=="Duel/Ascension":_begin_ascent()
 hit_time=clampf(float(row[17]),0.,.27) if not row[16].is_empty() else 0.
 hit_popup.text=row[16]
 hit_popup.modulate=Color("#b9d7ff") if row[16]=="BLOCKED" else Color("#ffd975")
 hit_popup.modulate.a=hit_time/.27;hit_popup.visible=hit_time>0.
 if row[11]>0.:
  if not is_instance_valid(rift):_rift()
  var t:=1.-clampf(float(row[11])/1.25,0.,1.)
  rift.scale=Vector3.ONE*(1.+t*.45);rift_mat.albedo_color.a=.84*(1.-t);rift_light.light_energy=1.3*(1.-t)
 elif is_instance_valid(rift):rift.queue_free();rift_light.queue_free();rift=null;rift_light=null
 var age:float=row[12]
 if age>=0.:
  if not is_instance_valid(guard_mesh):
   guard_axis=row[13];_build_guard_visual()
  _guard_light(age)
  label.text+="\nRAISING GUARD" if age<GUARD_TELL else ("\nGUARD • FLANK HIM" if age<GUARD_TELL+GUARD_ACTIVE else "\nEXPOSED")
 elif is_instance_valid(guard_mesh):guard_mesh.queue_free();guard_mesh=null
 for id in remote_markers.keys():
  if not live.has(id):
   var marker=remote_markers[id]
   if is_instance_valid(marker):marker.queue_free()
   remote_markers.erase(id)
 for id in live:
  if remote_markers.has(id):continue
  var fx:Array=live[id]
  var old_count:=markers.size()
  if fx[1]==0:_marker(fx[2],float(fx[4]),float(fx[6]),fx[5])
  else:_cone_marker(fx[2],fx[3],float(fx[4]),float(fx[6]))
  if markers.size()>old_count:
   remote_markers[id]=markers[-1];markers.pop_back();marker_times.pop_back()
 return true
