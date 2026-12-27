extends SceneTree
## Source-only negative/compiled parser fixture: deliberately no fabricated
## approved host certificate or mutable manifest accepted.
const ADAPTER=preload("res://scripts/world/verified_world_stream_package.gd")
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func run():
	var a=ADAPTER.new()
	check(not a.open(false,false,-1),"source checkout cannot activate compiled physical package")
	check(not a.is_verified_for_stream() and a.base_config().is_empty() and a.registry().is_empty(),"no partial world config or registry without immutable gate")
	check(a.building_source().is_empty() and a.building_proxy("0".repeat(64))==null and a.building_payload("0".repeat(64),3,"0".repeat(64)).is_empty(),"no unchecked deferred building payload")
	check(not a.verify_prepared(Resource.new()),"unverified loaded prepared resource cannot authorize runtime cut")
	check(not a.selection({},null).stream,"unverified title request chooses original ordinary world")
	check(not a.permits_mode("lan_host",1) and not a.permits_mode("lan_guest",1) and not a.permits_lan_host_roster(1,2),"schema support alone cannot activate unverified LAN package")
	var typed={"engine_hash":Engine.get_version_info().hash,"engine_string":Engine.get_version_info().string,"game_version":"0.5.1","os":"Linux","arch":"x86_64","features":[],"lite":false,"plain":false,"handheld":-1}
	var decoded=JSON.parse_string(JSON.stringify(typed))
	check(typed.handheld is int and decoded.handheld is float and typed!=decoded,"actual JSON roundtrip reproduces native dictionary profile mismatch")
	check(a._profile_matches(typed,decoded) and a._profile_matches(typed,typed),"exact typed certificate and JSON numeric profile match")
	for v in [-0.5,0,-2,"-1",true,INF,NAN,null]:
		var bad_profile=decoded.duplicate(true);bad_profile.handheld=v
		check(not a._profile_matches(typed,bad_profile),"reject incompatible or invalid handheld "+str(v))
	var bad_typed=typed.duplicate(true);bad_typed.handheld=-1.0
	check(not a._profile_matches(bad_typed,decoded),"certificate handheld must be typed native integer")
	for key in ["engine_hash","engine_string","game_version","os","arch","features","lite","plain"]:
		var bad_profile=decoded.duplicate(true);bad_profile[key]=1
		check(not a._profile_matches(typed,bad_profile),"reject profile field wrong type "+key)
	for pair in [["os","Windows"],["features",["linux"]],["lite",true],["plain",true]]:
		var bad_profile=decoded.duplicate(true);bad_profile[pair[0]]=pair[1]
		check(not a._profile_matches(typed,bad_profile),"reject different profile field "+pair[0])
	var extra=decoded.duplicate(true);extra.other=true
	var missing=decoded.duplicate(true);missing.erase("arch")
	check(not a._profile_matches(typed,extra) and not a._profile_matches(typed,missing),"reject additional and missing exact profile keys")
	# Profile helper only; never toggles actual gate or claims host approval.
	a._profile={"lite":false,"plain":false,"handheld":-1}
	check(a.profile_compatible(false,false,-1) and a.profile_compatible(false,false,0),"same effective desktop full material Auto to explicit Full retains captured build profile")
	check(not a.profile_compatible(false,true,1) and not a.profile_compatible(true,false,0),"true changed quality profile fails closed")
	check(not a.is_verified_for_stream() and a.base_config().is_empty(),"matching profile alone cannot manufacture authority")
	check(not a._scope_ok({}, {}, {}),"missing actual combined certificate rejected")
	check(not a._registry_ok({},"0".repeat(40)),"missing original native checkpoint registry rejected")
	check(not a.verify_live_owners(null,[],[]),"no actual attached Level owner registry cannot authorize dispatch")
	check(not a._owner_ok("independent:@Node3D@4") and not a._owner_ok("independent:../unknown"),"anonymous or path traversal provider identity rejected")
	print("VERIFIED_WORLD_STREAM_PACKAGE_QA ",good,"/",good+bad)
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.25).timeout
	quit(int(bad>0))
