extends SceneTree
## Pure marker/inventory tests on the actual native source host. A passing
## synthetic metadata case is not Windows runtime admission or certification.
const W=preload("res://scripts/world/windows_preview_scope.gd")
const A=preload("res://scripts/world/verified_world_stream_package.gd")
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 good+=int(ok);bad+=int(not ok);printerr("WINDOWS PREVIEW ", "PASS " if ok else "FAIL ",label)
func profile(platform:String)->Dictionary:
 return {"engine_hash":"1".repeat(40),"engine_string":"4.8.stable","game_version":"0.5.1","os":platform,"arch":"x86_64","features":["windows"] if platform=="Windows" else [],"lite":false,"plain":false,"handheld":-1}
func example()->Dictionary:
 var target="a".repeat(40);var reference="b".repeat(40);var host="c".repeat(64);var building="d".repeat(64)
 var m={"source_commit":target,"profile":profile("Windows"),"imports":{"res://.godot/imported/example":{"sha256":"e".repeat(64),"bytes":3}},"artifacts":{W.HOST_PATH:{"sha256":host,"bytes":4},W.BUILDING_PATH:{"sha256":building,"bytes":5}}}
 var nested={"source_commit":reference,"profile":profile("Linux"),"terrain_stream":{"source_commit":reference,"host_certified":true},"physical_stream_profile":{"source_commit":reference},"building_proxy_owners":{"host_certified":true},"cave_owners":{"queen_hall":{"host_certified":true}}}
 m[W.MARKER]={"schema":1,"contract":W.CONTRACT,"native_windows_verified":false,"actual_native_host_verified":false,"source_commit":target,"reference_source_commit":reference,"reference_host_sha":host,"reference_building_sha":building,"source_delta_digest":"f".repeat(64),"target_payload_digest":W.payload_digest(m),"linux_source_evidence":nested}
 return m
func run()->void:
 var m=example()
 check(not W.inspect(m).is_empty(),"pure structurally valid provisional marker, not runtime permission")
 var json=JSON.parse_string(JSON.stringify(m))
 check(W.payload_digest(json)==W.payload_digest(m) and not W.inspect(json).is_empty(),"canonical target inventory survives JSON numeric representation")
 check(not W.requested() and not W.distribution_hint() and not A.new().open(false,false,-1),"actual non-Windows/non-template path cannot grant preview permit")
 for key in ["native_windows_verified","actual_native_host_verified"]:
  var q=m.duplicate(true);q[W.MARKER][key]=true
  check(W.inspect(q).is_empty(),"false Windows native claim required: "+key)
 var q=m.duplicate(true);q["terrain_stream"]={"host_certified":true}
 check(W.inspect(q).is_empty(),"top-level certified Windows metadata prohibited")
 q=m.duplicate(true);q.imports.values()[0].bytes=4
 check(W.inspect(q).is_empty(),"changed target import bytes rejected")
 q=m.duplicate(true);q.artifacts[W.HOST_PATH].sha256="9".repeat(64);q[W.MARKER].target_payload_digest=W.payload_digest(q)
 check(W.inspect(q).is_empty(),"changed Linux reference certificate digest rejected even with recomputed target inventory")
 q=m.duplicate(true);q[W.MARKER].reference_source_commit=q.source_commit
 check(W.inspect(q).is_empty(),"target/reference source identity must be distinct")
 q=m.duplicate(true);q[W.MARKER].linux_source_evidence.profile.os="Windows"
 check(W.inspect(q).is_empty(),"Linux certificate relabeled Windows rejected")
 q=m.duplicate(true);q[W.MARKER].linux_source_evidence.profile.handheld=1
 check(W.inspect(q).is_empty(),"reference quality mismatch rejected")
 q=m.duplicate(true);q.profile.features=["linux"];q[W.MARKER].target_payload_digest=W.payload_digest(q)
 check(W.inspect(q).is_empty(),"target feature mismatch rejected")
 q=m.duplicate(true);q[W.MARKER].linux_source_evidence.cave_owners.queen_hall=7
 check(W.inspect(q).is_empty(),"malformed nested owner row rejected safely")
 q=m.duplicate(true);q[W.MARKER].unknown_extra=true
 check(W.inspect(q).is_empty(),"unexpected preview authority key rejected")
 q=m.duplicate(true);q.imports["bad"]={"bytes":1.5,"sha256":"e".repeat(64)}
 check(W.payload_digest(q).is_empty(),"fractional target byte count rejected")
 check(load("res://scripts/main.gd").can_instantiate(),"actual Main source compiles with preview UI path")
 printerr("WINDOWS PREVIEW SCOPE ",good,"/",good+bad)
 quit(int(bad!=0))
