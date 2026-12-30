extends RefCounted
## One urgent, immediate warning from the game's existing narrator voice.
## Called only by the real local encounter after JinxBadLuckState.warning_once
## accepts an actual path crossing. Never queue a future/stale warning.
const GATE = preload("res://scripts/story/voice_scene_gate.gd")
const BEAT := "jinx_warning"
const CLIP := "res://assets/narrator/jinx_warning.ogg"

## The encounter director should ask before presenting a rare crossing,
## so a critical story line/cutscene never competes with the panic warning.
static func available(n: Node) -> bool:
 if not is_instance_valid(n) or not is_instance_valid(n.main) or not n.main.is_playing():
  return false
 if n._opening_voice_owner!=null or GATE.cinematic(n.main):
  return false
 if not is_instance_valid(n.bar) or not is_instance_valid(n.label):
  return false
 if n.clock<n.busy_until and n._active_beat!=BEAT and (n._story_gated(n._active_beat) or n._active_beat in n.PARTY_BEATS):
  return false
 return true

static func present(n: Node, pet: Node3D) -> bool:
 if not available(n) or not is_instance_valid(pet):return false
 if ("roster_dormant" in pet and pet.roster_dormant) or ("fainted" in pet and pet.fainted):return false
 var seat = null
 for pl in n.main.players:
  if not pl.remote and not pl.leaving and pl.pet==pet and not n.main.menu_for(pl.slot):
   seat=pl
   break
 if seat==null:return false
 var split:bool=n.main.local_split_menu_mode()
 if split and not is_instance_valid(seat.view):return false
 var line:String=n.LINES[BEAT][0]
 # Multiple local affected seats may see the same immediate warning;
 # the single real speaker is never restarted while already saying it.
 if n._active_beat==BEAT and n.clock<n.busy_until:
  if split:n._caption(seat,line,maxf(.12,n.busy_until-n.clock),BEAT)
  return true
 if is_instance_valid(n.player):
  n.player.stop()
  n.player.stream=null
 n._answer_generation+=1
 # Optional old ambient quips go stale on urgency; the real queued story
 # and discovery lines remain in their original order.
 n.queue=n.queue.filter(func(row):return not n.QUIPS.has(row[4]))
 n.local_queue=n.local_queue.filter(func(row):return not n.QUIPS.has(row.beat))
 if n._pending_dolphin!=null:
  n.said.erase("dolphin");n.voiced.erase("dolphin")
  n.local_said.erase("%d:dolphin"%n._pending_dolphin_slot)
  n._pending_dolphin=null
 n._active_beat=BEAT
 var duration:float=maxf(2.2,n._speak(BEAT)+.40)
 n.busy_until=n.clock+duration
 n.ambient_next=maxf(n.ambient_next,n.busy_until+n.AMBIENT_GAP)
 if split:
  n.bar.hide()
  n._caption(seat,line,duration,BEAT)
 else:
  n.label.text=line
  n.shown=1.0
  n.label.visible_ratio=1.0
  n.bar.show()
 return true
