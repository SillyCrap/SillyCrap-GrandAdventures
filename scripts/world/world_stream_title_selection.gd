extends RefCounted
## Read-only title decision before any partial world construction.
## A caller must supply an independently verified immutable package/source
## host certificate and the actual original checkpoint owner registry.
## Unsupported mode/seat/save selects ordinary full; no "best" guessed pad.
const VACANT:=-2
const FRESH:="offline_fresh"
const CONTINUE:="offline_continue"
const CONTRACT:="physical_xyz_terrain_scatter_transport_and_checkpoint_v1"
const MODE_SCOPE=preload("res://scripts/world/stream_mode_scope.gd")
static func _full(reason:String)->Dictionary:return {"stream":false,"reason":reason,"config":{}}
static func _owner_known(owner:Variant)->bool:
 return owner is String and (owner in ["lower","high"] or String(owner).begins_with("independent:") and String(owner).length()>12)

static func decide(request:Dictionary,certificate:Dictionary,registry:Dictionary,base:Dictionary,game,verified:bool)->Dictionary:
 if not verified or certificate.get("schema",0)!=1 or certificate.get("host_contract","")!=CONTRACT:return _full("unverified_source_host_certificate")
 if not request.get("data") is Dictionary:return _full("unsupported_network_or_title_request")
 var joining:bool=request.get("kind")=="join"
 if not joining and request.get("kind")!="adventure":return _full("unsupported_network_or_title_request")
 var r:Dictionary=request.data.duplicate(true)
 if joining:r={"fresh":true,"devices":[-1],"slot_id":"","host":false}
 elif not r.get("host") is bool:return _full("invalid_title_request")
 if not r.get("fresh") is bool:return _full("invalid_title_request")
 if not r.get("devices") is Array or r.devices.is_empty() or r.devices.size()>5:return _full("invalid_local_roster")
 var seats:Array=[]
 var devices:={}
 for i in r.devices.size():
  var d:Variant=r.devices[i]
  if not d is int:return _full("invalid_input_device")
  if d==VACANT:continue
  if d< -1 or devices.has(d):return _full("invalid_input_device")
  seats.append(i+1);devices[d]=true
 if seats.is_empty() or seats[0]!=1:return _full("missing_primary_seat")
 var counts:Variant=certificate.get("tested_seats",[])
 if not counts is Array or not seats.size() in counts:return _full("uncertified_seat_count")
 # Sparse roster topology is independent of count. Require the exact
 # certified contiguous roster unless separately enumerated.
 var contiguous:=true
 for i in seats.size():contiguous=contiguous and seats[i]==i+1
 if not contiguous and not seats in certificate.get("tested_rosters",[]):return _full("uncertified_sparse_roster")
 var arrival_mode:String=FRESH if r.fresh else CONTINUE
 var mode:String="lan_guest" if joining else ("lan_host" if r.host else arrival_mode)
 if mode.begins_with("lan_") and not certificate.has("tested_mode_seats"):return _full("uncertified_lan_mode")
 var modes:Variant=certificate.get("supported_modes",[])
 if not modes is Array or not mode in modes:return _full("uncertified_adventure_mode")
 # Independent sets would incorrectly authorize their Cartesian product.
 # Signed package authority always carries the shared exact typed matrix.
 # Legacy explicit source QA may omit it, never compiled package authority.
 if certificate.has("tested_mode_seats"):
  if not MODE_SCOPE.valid(certificate):return _full("invalid_mode_seat_matrix")
  if not MODE_SCOPE.permits(certificate,mode,seats.size()):return _full("uncertified_mode_seat_count")
 if registry.get("schema",0)!=1 or not registry.get("pads") is Dictionary or not registry.get("owners") is Dictionary:return _full("unknown_checkpoint_registry")
 if not base.has_all(["lower_plan","lower_active","high_plan","high_active","prepared_path"]) or not base.lower_active is Dictionary or not base.high_active is Dictionary:return _full("incomplete_provider_configuration")
 var save=load("res://scripts/save_game.gd")
 if not joining and (not r.get("slot_id") is String or r.slot_id!=save.active_slot()):return _full("selected_save_changed")
 var positions:Array=[]
 var source_sha:=""
 var companion:Dictionary={}
 if arrival_mode==FRESH:
  if not joining and save.exists():return _full("fresh_slot_already_contains_progress")
  var home:Variant=registry.get("home_points")
  var owners:Variant=registry.get("home_owners")
  if not home is PackedVector3Array or not owners is Array or home.size()!=5 or owners.size()!=5:return _full("unknown_exact_home_registry")
  for seat in seats:
   if not home[seat-1].is_finite() or not _owner_known(owners[seat-1]):return _full("uncertified_home_owner")
   positions.append({"seat":seat,"at":home[seat-1],"owner":owners[seat-1]})
  if seats.size()==1:
   if not home[1].is_finite() or not _owner_known(owners[1]):return _full("uncertified_original_solo_companion_home")
   companion={"at":home[1],"owner":owners[1],"reason":"actual original solo companion second bunk"}
 else:
  var preview:Dictionary=load("res://scripts/world/save_arrival_preview.gd").selected(r.slot_id,seats,game,Vector3.INF,registry.pads)
  if not preview.ok or not preview.all_have_survey:return _full("unknown_or_invalid_saved_checkpoint")
  source_sha=preview.save_sha256
  for row in preview.rows:
   var owners:Variant=registry.owners.get(row.center_key)
   if not owners is Array or owners.size()!=5 or not _owner_known(owners[row.seat-1]):return _full("uncertified_saved_owner")
   positions.append({"seat":row.seat,"at":row.pad_candidate,"owner":owners[row.seat-1],"center_key":row.center_key})
  if seats.size()==1:
   var original:Vector3=preview.rows[0].checkpoint_center+Vector3(-1.5,.5,1.98)
   var returns:Variant=registry.get("companion_returns",{})
   var row:Variant=returns.get(preview.rows[0].center_key,{}) if returns is Dictionary else {}
   if row is Dictionary and row.get("at") is Vector3 and row.at.is_equal_approx(original) and _owner_known(row.get("owner")):
    companion={"at":row.at,"owner":row.owner,"reason":"actual original solo companion return"}
   elif certificate.has("bound_region_owners") and base.get("verified_package")!=null and OS.has_feature("template") and row is Dictionary and row.get("kind")=="surveyed_pad" and row.get("pad_index")==2:
    var key:Vector3i=preview.rows[0].center_key
    var pads:Variant=registry.pads.get(key);var owners:Variant=registry.owners.get(key)
    if not pads is PackedVector3Array or pads.size()!=5 or not owners is Array or owners.size()!=5 or row.get("at")!=pads[2] or row.get("owner")!=owners[2] or not _owner_known(row.owner):return _full("uncertified_original_solo_companion_return")
    companion={"at":row.at,"owner":row.owner,"reason":"actual original surveyed solo companion pad","center_key":key,"pad_index":2}
   elif mode==CONTINUE and OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-world-main" in OS.get_cmdline_user_args() and base.get("bound_source_qa",false) and registry.get("actual_native_host_verified")==false and registry.get("source_commit") is String and registry.source_commit.length()==40:
    # The existing ordinary Main already uses this exact original
    # surveyed unused pad (index 2) when its old approximate solo
    # offset is unsafe. Source-only: independently observed five native
    # pads/owners, then actual registered and live body proof before play.
    var key:Vector3i=preview.rows[0].center_key
    var pads:Variant=registry.pads.get(key)
    var owners:Variant=registry.owners.get(key)
    if not pads is PackedVector3Array or pads.size()!=5 or not pads[2].is_finite() or not owners is Array or owners.size()!=5 or not _owner_known(owners[2]):return _full("uncertified_original_solo_companion_return")
    companion={"at":pads[2],"owner":owners[2],"reason":"actual original surveyed solo companion pad","center_key":key,"pad_index":2}
   else:return _full("uncertified_original_solo_companion_return")
 var config:=base.duplicate(true)
 for name in ["lower","high"]:
  var active:Dictionary=config[name+"_active"]
  active.seats=[]
  for row in positions:
   active.seats.append({"slot":row.seat,"at":row.at,"requires_here":row.owner==name})
  if not companion.is_empty():active.pins.append({"reason":companion.reason,"at":companion.at,"requires_here":companion.owner==name})
  config[name+"_active"]=active
 return {"stream":true,"reason":"certified_selected_mode","config":config,"slot_id":r.slot_id,"mode":mode,"arrival_mode":arrival_mode,"seats":seats,"positions":positions,"save_sha256":source_sha,"companion":companion}

## Recheck selected bytes without loading or mutating Game. A changed save
## after starting the one physical build must never be dispatched into this
## partially resident world. Caller rejects and offers a new ordinary load.
static func still_selected(decision:Dictionary,game,registry:Dictionary)->bool:
 if not decision.get("stream",false):return true
 var save=load("res://scripts/save_game.gd")
 if decision.mode=="lan_guest":return true # guest never selects or loads a local save
 if save.active_slot()!=decision.slot_id:return false
 if decision.get("arrival_mode",decision.mode)==FRESH:return not save.exists()
 var current:Dictionary=load("res://scripts/world/save_arrival_preview.gd").selected(decision.slot_id,decision.seats,game,Vector3.INF,registry.pads)
 if not current.ok or not current.all_have_survey or current.save_sha256!=decision.save_sha256 or current.rows.size()!=decision.positions.size():return false
 for i in current.rows.size():
  var row:Dictionary=current.rows[i];var prior:Dictionary=decision.positions[i]
  if row.seat!=prior.seat or row.center_key!=prior.center_key or not row.pad_candidate.is_equal_approx(prior.at):return false
 return true
