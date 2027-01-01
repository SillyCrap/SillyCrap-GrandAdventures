extends RefCounted
## Explicit in-process native QA identity only. Never permits a shipped
## stream package, changes RPC authority, or verifies a source artifact.
const FLAG="--qa-bound-lan-region-owners"
static func selected(main:Node)->bool:
 if OS.has_feature("template"):
  if not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd":return false
  var permit:RefCounted=main._world_stream_package;var decision:Dictionary=main.world_stream_decision
  return permit!=null and permit.get_script()!=null and permit.get_script().resource_path=="res://scripts/world/verified_world_stream_package.gd" and permit.claims_bound_split() and decision.get("stream",false) and decision.get("mode") in ["lan_host","lan_guest"] and permit.permits_mode(decision.mode,decision.seats.size()) and permit.bound_region_selection().get("mode")==decision.mode
 if not OS.is_debug_build() or OS.has_feature("template") or FLAG not in OS.get_cmdline_user_args() or "--qa-bound-world-main" not in OS.get_cmdline_user_args() or "--qa-bound-slope-runtime" not in OS.get_cmdline_user_args():return false
 if not is_instance_valid(main) or main.get_script().resource_path!="res://scripts/main.gd" or main._world_stream_package!=null:return false
 return main.world_stream_candidate.get("bound_source_qa",false) and main.world_stream_selection.get("source_qa_only",false) and main.world_stream_decision.get("stream",false) and main.world_stream_decision.get("mode") in ["lan_host","lan_guest"]
static func admitted(main:Node)->bool:
 if not selected(main) or not is_instance_valid(main.world_stream_host) or not main.world_stream_host.admitted:return false
 return main.world_stream_host.verified_package==main._world_stream_package if OS.has_feature("template") else main.world_stream_host.verified_package==null
static func terrain(main:Node,owner:Node)->bool:
 if not admitted(main) or not is_instance_valid(owner) or not main.world_stream_host.runtimes.has(owner) or owner.get_script().resource_path!="res://scripts/land/bound_baked_runtime.gd":return false
 var parent=owner.get_parent()
 if not is_instance_valid(parent) or parent.get_meta("cell_stream")!=owner or owner._bound==null or owner._bound.get_script().resource_path!="res://scripts/land/bound_slope_data.gd":return false
 if OS.has_feature("template"):
  var permit:RefCounted=main._world_stream_package
  return owner._certified_permit==permit and permit.valid_split_runtime(owner._certified_owner,owner._bound._record)
 return parent.get_meta("source_qa_only",false)
static func connected(main:Node)->bool:
 if not admitted(main):return false
 var net=main.net
 if not is_instance_valid(net) or net.get_script().resource_path!="res://scripts/net_coop.gd" or not is_instance_valid(net.peer):return false
 if main.guest:return main.world_stream_decision.mode=="lan_guest" and net.is_guest() and net.my_slot>=2 and net.my_slot<=5 and net.multiplayer.get_peers().has(1)
 return main.world_stream_decision.mode=="lan_host" and net.mode==net.Mode.HOST
static func target(main:Node,at:Vector3,request:bool)->bool:
 if not connected(main) or not at.is_finite():return false
 var h=main.world_stream_host;var ready:=true
 var box:=AABB(at-Vector3(.65,1.45,.65),Vector3(1.30,4.0,1.30))
 if request:
  for owner in [h.cold_bog_qa,h.cold_jade_qa,h.cold_fixed_high_qa,h.cold_highlake_qa,h.cold_mine_qa]:
   if is_instance_valid(owner) and not owner.direct_ready(at):ready=false
 else:
  for owner in [h.cold_bog_qa,h.cold_jade_qa]:
   if is_instance_valid(owner) and owner.state!=owner.State.READY and owner.requires_arrival(at):ready=false
  var fixed=h.cold_fixed_high_qa
  if is_instance_valid(fixed):
   for row in fixed.records.values():
    if row.state!=fixed.State.READY and row.box.grow(fixed.ADMIT_GUARD).intersects(box):ready=false
  var lake=h.cold_highlake_qa
  if is_instance_valid(lake) and lake.state!=lake.State.READY and lake.BOX.grow(lake.GUARD).intersects(box):ready=false
  var mine=h.cold_mine_qa
  if is_instance_valid(mine) and mine.state!=mine.State.READY and mine._intersects(box,mine.cells):ready=false
 var named=h.cold_named_checkpoint_qa
 if is_instance_valid(named):
  for site in named.cold_ids():
   if named.rows[site].bounds.intersects(box):
    ready=false
    if request:named._request(site)
  if request:named._pump()
 var bowl=h.cold_bowl_qa
 if is_instance_valid(bowl) and bowl.state!=bowl.State.READY:
  for row in bowl.records.values():
   if row.bounds.grow(4.).intersects(box):
    ready=false
    if request:bowl._request()
    break
 return ready
