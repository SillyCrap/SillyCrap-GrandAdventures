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
	# Pure schema tests only: these dictionaries grant no actual authority.
	var lan=policy.duplicate(true)
	lan.supported_modes.append_array(["lan_host","lan_guest"])
	lan.unsupported_modes=["unknown_checkpoint"]
	lan.tested_mode_seats["lan_host"]=[1,2]
	lan.tested_mode_seats["lan_guest"]=[1]
	lan["tested_lan_host_rosters"]=[[1,2],[2,3]]
	check(S.valid(lan),"explicit canonical separately tested LAN host and guest rows")
	check(S.permits(lan,"lan_host",2) and S.permits(lan,"lan_guest",1),"mode-specific LAN rows accepted by schema")
	check(not S.permits(lan,"lan_guest",2) and not S.permits(lan,"lan_host",3),"LAN matrix never infers missing seat counts")
	invalid=lan.duplicate(true);invalid.unsupported_modes.append("lan_guest")
	check(not S.valid(invalid),"contradictory supported and rejected LAN guest refused")
	invalid=lan.duplicate(true);invalid.supported_modes.erase("lan_guest");invalid.tested_mode_seats.erase("lan_guest")
	check(not S.valid(invalid),"missing explicit classification of LAN guest refused")
	invalid=lan.duplicate(true);invalid.unsupported_modes.erase("unknown_checkpoint")
	check(not S.valid(invalid),"unknown checkpoint remains explicitly unsupported")
	invalid=lan.duplicate(true);invalid.tested_mode_seats.lan_host=[1,1]
	check(not S.valid(invalid),"LAN duplicate count refused")
	invalid=lan.duplicate(true);invalid.supported_modes=["offline_fresh","offline_continue","lan_guest","lan_host"]
	check(not S.valid(invalid),"noncanonical mode order refused")
	var lan_view=JSON.parse_string(JSON.stringify(lan))
	check(S.matches_manifest(lan,lan_view),"exact LAN typed matrix survives signed JSON representation")
	lan_view.tested_mode_seats.lan_guest=[1.,2.]
	check(not S.matches_manifest(lan,lan_view),"strict manifest rejects additional guest seats")
	check(not S.permits(policy,"lan_host",1) and not S.permits(policy,"lan_guest",1),"legacy offline-only signature never authorizes LAN")
	check(S.permits_lan_host_roster(lan,1,2) and S.permits_lan_host_roster(lan,2,3),"exact connected host roster pairs authorized")
	check(not S.permits_lan_host_roster(lan,1,3) and not S.permits_lan_host_roster(lan,2,2),"local count is not total network count")
	invalid=lan.duplicate(true);invalid.erase("tested_lan_host_rosters")
	check(not S.valid(invalid),"LAN host without actual roster proof refused")
	invalid=lan.duplicate(true);invalid.tested_lan_host_rosters=[[2,3],[1,2]]
	check(not S.valid(invalid),"noncanonical or duplicate LAN pairs refused")
	invalid=lan.duplicate(true);invalid.tested_lan_host_rosters=[[1,2],[2,6]]
	check(not S.valid(invalid),"total outside seat capacity refused")
	invalid=lan.duplicate(true);invalid.tested_lan_host_rosters=[[1,2]]
	check(not S.valid(invalid),"each tested local host seat count has actual roster evidence")
	lan_view=JSON.parse_string(JSON.stringify(lan))
	check(S.matches_manifest(lan,lan_view),"exact local/total pairs survive signed JSON")
	lan_view.tested_lan_host_rosters[0]=[1,3]
	check(not S.matches_manifest(lan,lan_view),"changed total roster pair rejected")
	print("STREAM_MODE_SCOPE_QA ",good,"/",good+bad)
	await process_frame
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.75).timeout
	quit(int(bad>0))
