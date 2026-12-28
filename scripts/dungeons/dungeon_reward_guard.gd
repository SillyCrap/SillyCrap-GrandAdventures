extends RefCounted
## Physical pickup guard shared by all five actual interior scripts.
## A legacy standalone room is explicitly a preview and does not authorize
## a campaign wallet. Once a campaign owner arms the guard, the room can
## never silently downgrade to preview, even if its encounter disappears.
const ENCOUNTER_PATH:="res://scripts/dungeons/dungeon_enemy_encounter.gd"
var _campaign_required:=false
var _preview_only:=true
var _bound:WeakRef
var _bound_visit:=""
var _expected_visit:=""

func require_campaign(expected_visit:String="",room:Node3D=null,id:String="")->void:
 _campaign_required=true;_preview_only=false
 if not expected_visit.is_empty() and expected_visit!=_expected_visit:
  _expected_visit=expected_visit
  if not _bound_visit.is_empty() and _bound_visit!=_expected_visit:_release(room,id)

## Clear visit-specific entitlement on actual room begin/end, but never
## downgrade an already armed campaign room. Coordinator must bind the
## same admitted visit after begin; a lost/stale binding fails closed.
func reset_visit(room:Node3D,id:String)->void:
 _release(room,id);_expected_visit=""

func _release(room:Node3D,id:String)->void:
 if _bound!=null:
  var previous:=_bound.get_ref() as Node
  if _actual_encounter(previous,room,id) and String(previous.visit_key)==_bound_visit:previous.end_visit()
 _bound=null;_bound_visit=""

func _actual_encounter(encounter:Node,room:Node3D,id:String)->bool:
 if not is_instance_valid(encounter) or not is_instance_valid(room) or not encounter.is_inside_tree() or not room.is_inside_tree() or not room.is_ancestor_of(encounter):return false
 # Dynamic resource check: isolated legacy previews do not need to import
 # the enemy package. A lookalike node with an identically named method is
 # not trusted. Only the actual original adapter script is accepted.
 var implementation:=load(ENCOUNTER_PATH) as Script
 if implementation==null or encounter.get_script()!=implementation:return false
 return encounter.room==room and encounter.profile_id==id and encounter.active and encounter.authority and not String(encounter.visit_key).is_empty()

func bind(encounter:Node,room:Node3D,id:String,required:bool=true)->bool:
 if not required:
  # Explicit preview is permitted only on a never-armed isolated review.
  # A campaign visit cannot opt out by providing null or required=false.
  if _campaign_required:return false
  _preview_only=true;_bound=null;_bound_visit="";return true
 require_campaign()
 if _bound!=null and _bound.get_ref()!=encounter:_release(room,id)
 _bound=null;_bound_visit=""
 if not _actual_encounter(encounter,room,id):return false
 var key:=String(encounter.visit_key)
 if _expected_visit.is_empty() or key!=_expected_visit:return false
 _bound=weakref(encounter);_bound_visit=key
 return true

func _current(room:Node3D,id:String)->Node:
 if _bound==null:return null
 var encounter:=_bound.get_ref() as Node
 if not _actual_encounter(encounter,room,id) or String(encounter.visit_key)!=_bound_visit:return null
 if not _expected_visit.is_empty() and _bound_visit!=_expected_visit:return null
 return encounter

func _admitted(encounter:Node,seat:int,actor:Node3D)->bool:
 if seat<=0 or not is_instance_valid(actor) or not actor is CharacterBody3D:return false
 return encounter.seats.get(seat)==actor and not encounter.dead_seats.has(seat) and encounter._eligible(actor)

func reward_ready(room:Node3D,id:String,seat:int=0,actor:Node3D=null)->bool:
 if _preview_only and not _campaign_required:return true
 var encounter:=_current(room,id)
 if encounter==null or not encounter.may_claim_reward():return false
 if seat==0:return actor==null
 return _admitted(encounter,seat,actor)

## Wallet/controller gate. Never true for an isolated preview receipt.
## The caller must derive the exact key from the current authenticated
## ledger enter token, dungeon, and approved site, not guest packet input.
func campaign_ready(room:Node3D,id:String,seat:int,actor:Node3D,key:String)->bool:
 if not _campaign_required or _preview_only or key.is_empty() or key!=_expected_visit or key!=_bound_visit:return false
 var encounter:=_current(room,id)
 return encounter!=null and _admitted(encounter,seat,actor) and encounter.may_claim_reward()

## Invoke only after the original room has authenticated the owner and
## detected its actual native fall/hazard threshold. A recent legitimate
## guard hit returns through ordinary Pet.die rather than the puzzle-reset
## entry/last-safe island. No checkpoint creation, no arbitrary teleport.
func combat_fall(room:Node3D,id:String,seat:int,actor:Node3D)->bool:
 if not _campaign_required:return false
 var encounter:=_current(room,id)
 if encounter==null or not is_instance_valid(actor) or encounter.seats.get(seat)!=actor:return false
 return encounter.handle_fall(actor,true)
