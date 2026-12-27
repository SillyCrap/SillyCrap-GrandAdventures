extends "res://tools/land/prepare_shipped_cache.gd"
const SCOPE=preload("res://scripts/world/android_preview_scope.gd")
var good:=0
var bad:=0
func check(ok:bool,why:String):
 good+=int(ok);bad+=int(not ok);print("ANDROID PREVIEW ","PASS " if ok else "FAIL ",why)
func marker()->Dictionary:
 var h="a".repeat(64);var source="b".repeat(40)
 var target={"engine_hash":"c".repeat(40),"engine_string":"4.8-stable","game_version":"0.5.1","os":"Android","arch":"arm64","features":["android",SCOPE.FEATURE],"lite":true,"plain":true,"handheld":1}
 var original=target.duplicate(true);original.os="Linux";original.arch="x86_64";original.features=[]
 var reference={"profile":original,"source_commit":source,"terrain_stream":{"source_commit":source,"host_certified":true,"tested_mode_seats":{"offline_fresh":[1,2]}},"physical_stream_profile":{"source_commit":source,"tested_mode_seats":{"offline_fresh":[1,2]}},"building_proxy_owners":{"host_certified":true},"cave_owners":{"queen_hall":{"host_certified":true}}}
 var m={"source_commit":source,"profile":target,"imports":{"res://.godot/imported/a.etc2.ctex":{"bytes":123,"sha256":h}},"artifacts":{SCOPE.HOST_PATH:{"bytes":1,"sha256":h},SCOPE.BUILDING_PATH:{"bytes":1,"sha256":h}}}
 m[SCOPE.MARKER]={"schema":1,"contract":SCOPE.CONTRACT,"native_android_verified":false,"actual_native_host_verified":false,"source_commit":source,"reference_source_commit":source,"reference_host_sha":h,"reference_building_sha":h,"target_payload_digest":SCOPE.payload_digest(m),"linux_source_evidence":reference}
 return m
func _run():
 check(not SCOPE.requested(),"Linux editor cannot opt in to Android")
 var m=marker()
 check(not SCOPE.inspect(m).is_empty(),"pure structural same-source Linux mobile evidence view only")
 var wrong=m.duplicate(true);wrong[SCOPE.MARKER].native_android_verified=true
 check(SCOPE.inspect(wrong).is_empty(),"refuse false device native flag")
 wrong=m.duplicate(true);wrong[SCOPE.MARKER].actual_native_host_verified=true
 check(SCOPE.inspect(wrong).is_empty(),"refuse outer actual-native host flag")
 wrong=m.duplicate(true);wrong[SCOPE.MARKER].reference_source_commit="d".repeat(40)
 check(SCOPE.inspect(wrong).is_empty(),"refuse any source delta")
 wrong=m.duplicate(true);wrong.profile.arch="x86_64"
 check(SCOPE.inspect(wrong).is_empty(),"refuse desktop architecture")
 wrong=m.duplicate(true);wrong.profile.plain=false
 check(SCOPE.inspect(wrong).is_empty(),"refuse full materials")
 wrong=m.duplicate(true);wrong.profile.features=["android"]
 check(SCOPE.inspect(wrong).is_empty(),"refuse ordinary Android export without explicit feature")
 wrong=m.duplicate(true);wrong.imports["res://.godot/imported/desktop.s3tc.ctex"]={"bytes":123,"sha256":"a".repeat(64)}
 check(SCOPE.payload_digest(wrong).is_empty(),"refuse desktop import family inside Android inventory")
 wrong=m.duplicate(true);wrong.imports["res://.godot/imported/a.etc2.ctex"].bytes=124
 check(SCOPE.inspect(wrong).is_empty(),"refuse altered target payload inventory")
 wrong=m.duplicate(true);wrong[SCOPE.MARKER].linux_source_evidence.terrain_stream.tested_mode_seats={"offline_fresh":[1,3]}
 wrong[SCOPE.MARKER].linux_source_evidence.physical_stream_profile.tested_mode_seats={"offline_fresh":[1,3]}
 check(SCOPE.inspect(wrong).is_empty(),"refuse untested three-seat matrix")
 wrong=m.duplicate(true);wrong[SCOPE.MARKER].linux_source_evidence.terrain_stream.tested_mode_seats={"offline_continue":[1]}
 wrong[SCOPE.MARKER].linux_source_evidence.physical_stream_profile.tested_mode_seats={"offline_continue":[1]}
 check(SCOPE.inspect(wrong).is_empty(),"refuse untested Continue")
 wrong=m.duplicate(true);wrong[SCOPE.MARKER].linux_source_evidence.terrain_stream.tested_mode_seats={"offline_fresh":[2]}
 wrong[SCOPE.MARKER].linux_source_evidence.physical_stream_profile.tested_mode_seats={"offline_fresh":[2]}
 check(not SCOPE.inspect(wrong).is_empty(),"allow only observed fresh pair without fabricating solo")
 wrong=m.duplicate(true);wrong.physical_stream_profile={}
 check(SCOPE.inspect(wrong).is_empty(),"refuse native-certified outer manifest fields")
 check(load("res://scripts/world/verified_world_stream_package.gd")!=null and load("res://scripts/main.gd")!=null and load("res://tools/land/shipped_android_preview.gd")!=null and load("res://tools/land/shipped_cave_artifact.gd")!=null,"actual runtime/Main/author scripts parse")
 check(load("res://tests/android_reference_pair_qa.gd")!=null and load("res://tests/android_reference_solo_qa.gd")!=null and load("res://tests/android_reference_writer_qa.gd")!=null,"actual mobile reference writer and both route wrappers parse")
 # Portable schema only; actual package/certificate bytes still required.
 var lan=m.duplicate(true)
 var scope={"supported_modes":["offline_fresh","lan_host","lan_guest"],"unsupported_modes":["unknown_checkpoint"],"tested_seats":[1,2],"tested_mode_seats":{"offline_fresh":[1,2],"lan_host":[1],"lan_guest":[1]},"tested_lan_host_rosters":[[1,2]]}
 for key in scope:
  lan[SCOPE.MARKER].linux_source_evidence.terrain_stream[key]=scope[key]
  lan[SCOPE.MARKER].linux_source_evidence.physical_stream_profile[key]=scope[key]
 check(not SCOPE.inspect(lan).is_empty(),"explicit tested host/guest matrix may appear in immutable portable reference")
 var wire=JSON.parse_string(JSON.stringify(lan))
 check(not SCOPE.inspect(wire).is_empty(),"exact portable LAN matrix survives JSON numeric conversion")
 wrong=lan.duplicate(true);wrong[SCOPE.MARKER].linux_source_evidence.physical_stream_profile.tested_mode_seats.lan_guest=[1,2]
 check(SCOPE.inspect(wrong).is_empty(),"reject mismatch of exact guest count")
 wrong=lan.duplicate(true);wrong[SCOPE.MARKER].linux_source_evidence.terrain_stream.unsupported_modes.append("lan_host");wrong[SCOPE.MARKER].linux_source_evidence.physical_stream_profile.unsupported_modes.append("lan_host")
 check(SCOPE.inspect(wrong).is_empty(),"reject contradictory LAN host classification")
 wrong=lan.duplicate(true);wrong[SCOPE.MARKER].linux_source_evidence.terrain_stream.erase("tested_seats")
 check(SCOPE.inspect(wrong).is_empty(),"reject incomplete LAN reference matrix")
 var bake=load("res://scripts/buildings/assembly_bake.gd")
 var imports=_imports(bake,true)
 var mobile_count:=0
 var desktop_count:=0
 var astc_count:=0
 for path in imports:
  if path.contains(".etc2."):mobile_count+=1
  if path.contains(".astc."):astc_count+=1
  if path.contains(".s3tc.") or path.contains(".bptc."):desktop_count+=1
 print("ANDROID PREVIEW actual source selected import closure total=",imports.size()," ETC2=",mobile_count," ASTC=",astc_count," desktop=",desktop_count)
 check(not imports.is_empty() and mobile_count+astc_count>0 and desktop_count==0,"actual mobile imported bytes and SHA/size closure, no desktop compression variant")
 print("ANDROID PREVIEW scope ",good,"/",good+bad)
 quit(int(bad>0))
