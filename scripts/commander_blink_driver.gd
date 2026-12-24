extends Node
## Commander source has four fitted eyelid morph stages. Occasional
## locomotion blinking is independent of stride loops, while authored
## emerge/attack/hit/defeat clips retain complete morph-track authority.
const NAMES=["blink_quarter","blink_half","blink_three_quarter","blink_closed"]
var actor:Node3D
var eyelids:MeshInstance3D
var morph_indices:=PackedInt32Array()
var enabled:=false
var blink_enabled:=true
var closure:=0.
var blink_elapsed:=-1.
var blink_wait:=4.0
var transition_hold:=0.
var random:=RandomNumberGenerator.new()

func setup(owner_:Node3D, model_root:Node3D)->void:
 actor=owner_
 for node in model_root.find_children("*","MeshInstance3D",true,false):
  if node.name!="PomKai_CyclopsEyelids" or node.mesh==null:continue
  var found:=PackedInt32Array()
  for shape_name in NAMES:
   var idx:=-1
   for i in node.mesh.get_blend_shape_count():
    if str(node.mesh.get_blend_shape_name(i))==shape_name:idx=i;break
   if idx<0:break
   found.append(idx)
  if found.size()==4:
   eyelids=node as MeshInstance3D
   morph_indices=found
   break
 if not is_instance_valid(eyelids):return
 random.randomize();blink_wait=random.randf_range(3.,6.)
 enabled=true

func set_closure(value:float)->void:
 closure=clampf(value,0.,1.)
 if not enabled:return
 var f:=closure*4.
 for i in 4:
  var weight:=maxf(0.,1.-absf(f-float(i+1)))
  eyelids.set_blend_shape_value(morph_indices[i],weight)

func before_source_clip(clip:String)->void:
 if not enabled:return
 var old:=str(actor.anim.assigned_animation)
 var old_loop:=old in ["idle","walk","run"]
 var new_loop:=clip in ["idle","walk","run"]
 if old_loop and new_loop:return
 # The animation begins after this callback; never zero a nonloop
 # authored eyelid pose after its source player is already advancing.
 if old_loop or new_loop:set_closure(0.)
 blink_elapsed=-1.
 if new_loop:
  transition_hold=.15
  blink_wait=random.randf_range(3.,6.)

func force_blink()->void:
 if blink_elapsed<0.:blink_elapsed=0.

func _process(dt:float)->void:
 if not enabled or not blink_enabled or not is_instance_valid(actor):return
 if actor.life<=0 or actor.emerge_left>0. or not str(actor.anim.assigned_animation) in ["idle","walk","run"]:return
 if transition_hold>0.:
  transition_hold=maxf(0.,transition_hold-dt)
  if transition_hold==0.:set_closure(0.)
  return
 if blink_elapsed<0.:
  blink_wait-=dt
  if blink_wait<=0.:force_blink()
 if blink_elapsed<0.:return
 blink_elapsed+=dt
 if blink_elapsed<.075:set_closure(smoothstep(0.,.075,blink_elapsed))
 elif blink_elapsed<.105:set_closure(1.)
 elif blink_elapsed<.235:set_closure(1.-smoothstep(.105,.235,blink_elapsed))
 else:
  set_closure(0.);blink_elapsed=-1.
  blink_wait=random.randf_range(3.,6.)
