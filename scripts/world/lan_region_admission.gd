extends RefCounted
## Request the original local-first provider for an authenticated destination.
## Wait for its actual deferred build and checkpoint installation, not its proxy.
const INTEREST=preload("res://scripts/world/spawn_region_interest.gd")
static func request(main:Node,at:Vector3,authenticated_source:=false)->bool:
 if not at.is_finite():return false
 if main.get_script().resource_path!="res://scripts/main.gd":return true # scoped native source fixtures lack region shells
 var level=main.level
 if not is_instance_valid(level):return false
 var ready:=true
 var source=load("res://scripts/world/bound_lan_region_qa.gd")
 var bound:bool=source.selected(main)
 if bound:
  if not authenticated_source:return false
  ready=source.target(main,at,true)
 var ordinary_city=level.high.get_node_or_null("Three Lantern City")
 if bound and is_instance_valid(main.world_stream_host.cold_fixed_high_qa):ordinary_city=null
 for region in [level.farm,level.ridge,level.canyon,ordinary_city]:
  if not is_instance_valid(region) or not region.point_near(at):continue
  if region._building:ready=false
  elif not region.is_resident():
   region._building=true;region._hydrate.call_deferred(main);ready=false
 if is_instance_valid(level.passenger_network):
  for stop in INTEREST.required(PackedVector3Array([at])):
   if not level.passenger_network.is_port_ready(stop):
    level.passenger_network._request_port(stop);ready=false
 return ready
