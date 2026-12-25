extends SceneTree
## Pure policy fixture, not an actual certificate or positive package proof.
const S=preload("res://scripts/world/stream_mode_scope.gd")
var good:=0;var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+msg)
func run():
	var policy={"supported_modes":["offline_fresh","offline_continue"],"unsupported_modes":["lan_host","lan_guest","unknown_checkpoint"],"tested_seats":[1,2],"tested_mode_seats":{"offline_fresh":[1,2],"offline_continue":[1]}}
	check(S.valid(policy),"pure canonical mode-seat scope format")
	check(S.permits(policy,"offline_fresh",1) and S.permits(policy,"offline_fresh",2) and S.permits(policy,"offline_continue",1),"only individually listed mode-seat pairs permitted by policy")
	check(not S.permits(policy,"offline_continue",2) and not S.permits(policy,"offline_fresh",3) and not S.permits(policy,"lan_host",1),"no untested Cartesian product or unknown mode")
	var invalid=policy.duplicate(true);invalid.erase("tested_mode_seats")
	check(not S.valid(invalid),"legacy independent mode and seat lists alone fail closed")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.offline_continue=[1,1]
	check(not S.valid(invalid),"duplicate seat count rejected")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.offline_fresh=[2,1]
	check(not S.valid(invalid),"noncanonical unsorted counts rejected")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.offline_continue=[1.0]
	check(not S.valid(invalid),"typed certificate must contain integer seats not float lookalikes")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.offline_continue=[true]
	check(not S.valid(invalid),"typed certificate bool is not integer seat")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.offline_continue=[0]
	check(not S.valid(invalid),"seat count outside actual one-to-five range rejected")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.offline_continue=[]
	check(not S.valid(invalid),"supported mode cannot have empty approvals")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.lan_guest=[1]
	check(not S.valid(invalid),"unknown/extra mode key rejected")
	invalid=policy.duplicate(true);invalid.tested_mode_seats.erase("offline_continue")
	check(not S.valid(invalid),"missing mode key rejected")
	invalid=policy.duplicate(true);invalid.tested_seats=[1,2,3]
	check(not S.valid(invalid),"independent seat union cannot add an untested count")
	invalid=policy.duplicate(true);invalid.tested_seats=[2,1]
	check(not S.valid(invalid),"seat union must be canonical")
	invalid=policy.duplicate(true);invalid.supported_modes=["offline_continue","offline_fresh"]
	check(not S.valid(invalid),"supported mode ordering must be canonical")
	invalid=policy.duplicate(true);invalid.unsupported_modes.erase("lan_guest")
	check(not S.valid(invalid),"required unsupported network or unknown-checkpoint class cannot be omitted")
	invalid=policy.duplicate(true);invalid.tested_rosters=[[1,3]]
	check(not S.valid(invalid),"no cross-mode sparse roster certification")
	var manifest=JSON.parse_string(JSON.stringify(policy,"",true,true))
	check(S.matches_manifest(policy,manifest),"actual JSON numeric roundtrip matches sealed typed integer matrix")
	manifest.tested_mode_seats.offline_continue=[1.,2.]
	check(not S.matches_manifest(policy,manifest),"manifest cannot expand Continue2 even when union unchanged")
	manifest=JSON.parse_string(JSON.stringify(policy));manifest.tested_mode_seats.offline_continue=["1"]
	check(not S.matches_manifest(policy,manifest),"JSON seat strings rejected")
	manifest=JSON.parse_string(JSON.stringify(policy));manifest.tested_mode_seats.offline_continue=[1.01]
	check(not S.matches_manifest(policy,manifest),"JSON seat number cannot round to a valid count")
	manifest=JSON.parse_string(JSON.stringify(policy));manifest.erase("tested_mode_seats")
	check(not S.matches_manifest(policy,manifest),"missing signed JSON matrix rejected")
	print("STREAM_MODE_SCOPE_QA ",good,"/",good+bad)
	await process_frame
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.75).timeout
	quit(int(bad>0))
