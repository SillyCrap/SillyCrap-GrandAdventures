extends SceneTree
const S=preload("res://scripts/world/windows_portable_stream_scope.gd")
var n:=0
var failed:=0
func _initialize():
 call_deferred("run")
func check(ok:bool,label:String):
 n+=1
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed+=1
func fixture()->Dictionary:
 var source="a".repeat(40)
 var host="b".repeat(64)
 var building="c".repeat(64)
 var profile={"engine_hash":"d".repeat(40),"engine_string":"4.8.stable","game_version":"0.5.8.2","os":"Windows","arch":"x86_64","features":["windows","windows_portable_stream"],"lite":false,"plain":false,"handheld":-1}
 var linux=profile.duplicate(true)
 linux.os="Linux";linux.arch="x86_64";linux.features=[]
 var scope={"source_commit":source,"scope_digest":"e".repeat(64),"supported_modes":["offline_fresh","offline_continue","lan_host"],"unsupported_modes":["unknown_checkpoint","lan_guest"],"tested_seats":[1,2],"tested_mode_seats":{"offline_fresh":[1,2],"offline_continue":[1],"lan_host":[1]},"tested_lan_host_rosters":[[1,2]]}
 var combined=scope.duplicate(true)
 var terrain=scope.duplicate(true)
 terrain.host_certified=true
 terrain.bound_split_author_scope={"schema":1,"source_author_only":true,"scope_digest":"f".repeat(64),"artifacts":6}
 terrain.bound_region_author_scope={"schema":1,"source_author_only":true,"scope_digest":"9".repeat(64),"artifacts":7}
 var nested={"source_commit":source,"profile":linux,"terrain_stream":terrain,"physical_stream_profile":combined,"building_proxy_owners":{"host_certified":true},"cave_owners":{"queen_hall":{"host_certified":true}}}
 var m={"schema":1,"source_commit":source,"profile":profile,"imports":{"res://.godot/imported/a.s3tc.ctex":{"sha256":"0".repeat(64),"bytes":20}},"artifacts":{S.HOST_PATH:{"sha256":host,"bytes":40},S.BUILDING_PATH:{"sha256":building,"bytes":30}}}
 for owner in ["lower","high"]:
  for tail in ["split/index.res","plain/index.res","scatter_footprints.res"]:
   m.artifacts["terrain_split/"+owner+"/"+tail]={"sha256":"1".repeat(64),"bytes":10}
 for owner in ["named_checkpoints","bowl","bog","jade","fixed_high","highlake","mine"]:
  m.artifacts["region_owners/"+owner+"/owner.res"]={"sha256":"1".repeat(64),"bytes":10}
 m[S.MARKER]={"schema":1,"contract":S.CONTRACT,"native_windows_verified":false,"actual_native_host_verified":false,"source_commit":source,"reference_source_commit":source,"reference_host_sha":host,"reference_building_sha":building,"target_payload_digest":S.payload_digest(m),"linux_source_evidence":nested}
 return m
func resign(m:Dictionary):
 m[S.MARKER].target_payload_digest=S.payload_digest(m)
func reject(mut:Callable,label:String,rebind:=false):
 var m=fixture()
 mut.call(m)
 if rebind:resign(m)
 check(S.inspect(m).is_empty(),label)
func run():
 var m=fixture()
 var result=S.inspect(m)
 check(not result.is_empty(),"exact complete reference")
 check(result.profile.os=="Linux" and m[S.MARKER].native_windows_verified==false and m[S.MARKER].actual_native_host_verified==false,"reference is still Linux; target unverified")
 result.profile.os="changed"
 check(m[S.MARKER].linux_source_evidence.profile.os=="Linux","returned view isolated")
 var json=JSON.parse_string(JSON.stringify(m))
 check(not S.inspect(json).is_empty(),"JSON integral numeric normalization")
 var full_zero=fixture()
 full_zero.profile.handheld=0
 full_zero[S.MARKER].linux_source_evidence.profile.handheld=0
 resign(full_zero)
 check(not S.inspect(full_zero).is_empty(),"exact Full 0/0 reference")
 reject(func(x):x.profile.handheld=0,"Full 0 target does not relabel Full -1 reference",true)
 reject(func(x):x[S.MARKER].linux_source_evidence.profile.handheld=0,"Full -1 target does not relabel Full 0 reference",true)
 check(not S.requested() and not S.runtime_target_allowed(true,true,1),"source process cannot activate runtime")
 reject(func(x):x[S.MARKER].native_windows_verified=true,"invented Windows hardware verification")
 reject(func(x):x[S.MARKER].actual_native_host_verified=true,"invented target native host proof")
 reject(func(x):x[S.MARKER].reference_source_commit="0".repeat(40),"cross-commit reference")
 reject(func(x):x[S.MARKER].linux_source_evidence.source_commit="0".repeat(40),"cross-commit nested reference")
 reject(func(x):x.profile.os="Linux","non-Windows target",true)
 reject(func(x):x.profile.arch="arm64","non-x86_64 target",true)
 reject(func(x):x.profile.features=["windows","windows_physical_preview"],"preview feature substitution",true)
 reject(func(x):x.profile.plain=true,"unsupported material profile",true)
 reject(func(x):x.profile.handheld=1.5,"non-integer profile",true)
 reject(func(x):x[S.MARKER].linux_source_evidence.profile.engine_hash="0".repeat(40),"reference engine mismatch")
 reject(func(x):x[S.MARKER].linux_source_evidence.profile.game_version="0.5.8.1","reference version mismatch")
 reject(func(x):x[S.MARKER].linux_source_evidence.profile.plain=true,"reference material mismatch")
 reject(func(x):x[S.MARKER].linux_source_evidence.profile.os="Windows","spoofed source host OS")
 reject(func(x):x[S.MARKER].linux_source_evidence.terrain_stream.host_certified=false,"uncertified source terrain")
 reject(func(x):x[S.MARKER].linux_source_evidence.cave_owners.queen_hall.host_certified=false,"uncertified source cave")
 reject(func(x):x[S.MARKER].linux_source_evidence.building_proxy_owners.host_certified=false,"uncertified source buildings")
 reject(func(x):x.artifacts[S.HOST_PATH].bytes=41,"mutated immutable target inventory")
 reject(func(x):x.artifacts[S.HOST_PATH].sha256="2".repeat(64),"wrong Linux host certificate",true)
 reject(func(x):x.artifacts[S.BUILDING_PATH].sha256="2".repeat(64),"wrong Linux building certificate",true)
 reject(func(x):x.imports["res://.godot/imported/a.etc2.ctex"]={"sha256":"0".repeat(64),"bytes":20},"mobile import",true)
 reject(func(x):x.imports["user://untrusted.res"]={"sha256":"0".repeat(64),"bytes":20},"user import",true)
 reject(func(x):x.artifacts["../untrusted.res"]={"sha256":"0".repeat(64),"bytes":20},"traversal artifact",true)
 reject(func(x):x.artifacts["extra.res"]={"sha256":"0".repeat(64),"bytes":1.5},"nonintegral artifact length",true)
 reject(func(x):x[S.MARKER].linux_source_evidence.terrain_stream.erase("bound_split_author_scope"),"missing split claim")
 reject(func(x):x[S.MARKER].linux_source_evidence.terrain_stream.bound_split_author_scope.source_author_only=false,"invalid split marker")
 reject(func(x):x[S.MARKER].linux_source_evidence.terrain_stream.bound_split_author_scope.artifacts=7,"wrong split count")
 reject(func(x):x.artifacts.erase("terrain_split/high/scatter_footprints.res"),"incomplete high typed reference",true)
 reject(func(x):x[S.MARKER].linux_source_evidence.physical_stream_profile.scope_digest="0".repeat(64),"scope digest mismatch")
 reject(func(x):x[S.MARKER].linux_source_evidence.physical_stream_profile.tested_mode_seats.lan_host=[2],"mode matrix mismatch")
 reject(func(x):x[S.MARKER].linux_source_evidence.terrain_stream.tested_lan_host_rosters=[[1,5]],"LAN topology mismatch")
 reject(func(x):x["physical_stream_profile"]={},"top-level Windows native authority prohibited")
 reject(func(x):x["android_physical_preview"]={},"mixed preview and portable package")
 reject(func(x):x["windows_physical_preview"]={},"mixed Windows preview and portable package")
 reject(func(x):x[S.MARKER].linux_source_evidence.terrain_stream.erase("bound_region_author_scope"),"missing region claim")
 reject(func(x):x.artifacts.erase("region_owners/mine/owner.res"),"missing Mine owner",true)
 reject(func(x):x.artifacts["region_owners/unknown/owner.res"]={"sha256":"1".repeat(64),"bytes":10},"unknown regional owner",true)
 reject(func(x):x[S.MARKER].linux_source_evidence.terrain_stream.bound_region_author_scope.artifacts=8,"wrong regional artifact count")
 reject(func(x):x["android_portable_stream"]={},"mixed portable targets")
 print("PORTABLE_SCOPE_METADATA ",n-failed,"/",n," passed; actual hardware not verified")
 quit(0 if failed==0 else 1)
