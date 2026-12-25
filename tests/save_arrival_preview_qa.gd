extends SceneTree
## Native actual Game checkpoint parity/read-only selected save. Run only in disposable data directory:
## XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/save_arrival_preview_qa.gd
var n:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,title:String):
	n+=1;bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+title)
func write_json(path:String,data:Dictionary)->void:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data));f.close()
func pads_at(center:Vector3,g) -> PackedVector3Array:
	var pads:=PackedVector3Array()
	for offset:Vector3 in g.CHECKPOINT_PADS:pads.append(center+offset+Vector3(.08,.04,-.12))
	return pads
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://save.json"):
		print("Use disposable XDG_DATA_HOME");quit(2);return
	var g=root.get_node("Game")
	var save=load("res://scripts/save_game.gd")
	var p=load("res://scripts/world/save_arrival_preview.gd")
	var migrate=load("res://scripts/chick_camp_landform.gd")
	g.reset()
	var sentinel:=Vector3(7,0,9)
	g.set_checkpoint(sentinel)
	g.set_checkpoint(Vector3(11,15,23),2)
	var notified:=[0]
	g.seat_checkpoint_changed.connect(func(_slot,_pos):notified[0]+=1)
	var low:=Vector3(-12,-205,-110);var high:=Vector3(-12,154,-110)
	var data:={"checkpoint":[low.x,low.y,low.z],"seat_checkpoints":{"2":[high.x,high.y,high.z],"3":"bad"},"gold":51}
	var primary_pads:=pads_at(low,g)
	var high_pads:=pads_at(high,g)
	g.register_checkpoint_pads(low,primary_pads)
	g.register_checkpoint_pads(high,high_pads)
	var low_key:=Vector3i((low*10.0).round())
	var high_key:=Vector3i((high*10.0).round())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://adventures"))
	var named:="slot_0011223344556677"
	var legacy_path:="user://save.json"
	var named_path:="user://adventures/"+named+".json"
	write_json(legacy_path,data)
	var old:Vector3=migrate.OLD_CHECKPOINT
	var fixed:Vector3=migrate.NEW_CHECKPOINT
	var named_data:={"checkpoint":[old.x,old.y,old.z],"seat_checkpoints":{"4":[low.x,low.y,low.z]}}
	write_json(named_path,{"schema":1,"name":"Other Adventure","progress":named_data})
	save.activate_slot(named)
	var digest:=FileAccess.get_sha256(legacy_path)
	var view:Dictionary=p.selected("legacy",[1,2,3,5],g)
	check(view.ok and view.rows.size()==4 and view.all_have_survey,"selected legacy metadata uses four existing certified pad candidates")
	check(view.rows[0].checkpoint_center==low and view.rows[1].checkpoint_center==high and view.rows[0].center_key!=view.rows[1].center_key,"same horizontal footprint preserves separate elevation strata")
	check(view.rows[0].pad_candidate==primary_pads[0] and view.rows[1].pad_candidate==high_pads[1],"own surveyed pad by numeric seat")
	check(view.rows[2].source=="inherited_primary" and view.rows[2].pad_candidate==primary_pads[2] and view.rows[3].pad_candidate==primary_pads[4],"missing invalid secondary inherits primary center with distinct seat pad")
	check(view.requires_physical_admission and view.rows.all(func(row):return row.requires_physical_admission),"coordinates never claim resident/collidable terrain")
	check(view.slot_id=="legacy" and view.save_sha256==digest,"stable selected file fingerprint")
	check(save.active_slot()==named and g.checkpoint_for(1)==sentinel and g.checkpoint_for(2)==Vector3(11,15,23) and notified[0]==0 and FileAccess.get_sha256(legacy_path)==digest,"preview neither activates slot nor mutates Game/save nor emits signals")
	g.restore_checkpoints(data.checkpoint,data.seat_checkpoints)
	check(view.rows.all(func(row):return g.checkpoint_spawn_for(row.seat).is_equal_approx(row.pad_candidate)),"every preview pad equals real Game restore and spawn")
	var fixed_pads:=pads_at(fixed,g);g.register_checkpoint_pads(fixed,fixed_pads)
	var named_view:Dictionary=p.selected(named,PackedInt32Array([1,4]),g)
	check(named_view.ok and named_view.rows[0].checkpoint_center.is_equal_approx(fixed) and named_view.rows[0].pad_candidate.is_equal_approx(fixed_pads[0]),"named selected save mirrors actual Cheeks checkpoint migration")
	g.restore_checkpoints(named_data.checkpoint,named_data.seat_checkpoints)
	check(named_view.rows.all(func(row):return g.checkpoint_spawn_for(row.seat).is_equal_approx(row.pad_candidate)),"named sparse seat actual restore parity")
	var no_pad:=Vector3(72,33,-41)
	var raw:Dictionary=p.from_progress({"checkpoint":[no_pad.x,no_pad.y,no_pad.z]},[1,2],g)
	check(raw.ok and not raw.all_have_survey and raw.rows[0].pad_candidate==no_pad+g.CHECKPOINT_PADS[0] and raw.rows[1].requires_physical_admission,"unsurveyed fallback points explicit and never arrival-certified")
	check(not p.from_progress({},[1],g).ok,"missing primary fails without explicit audited default")
	var fallback:Dictionary=p.from_progress({},[1,5],g,low)
	check(fallback.ok and fallback.rows[0].source=="explicit_default" and fallback.rows[1].pad_candidate==primary_pads[4],"explicit legacy default parity")
	check(not p.selected("../save.json",[1],g).ok,"unsafe arbitrary path rejected")
	check(not p.selected("slot_ffffffffffffffff",[1],g).ok,"unknown named save rejected")
	var empty_id:="slot_fedcba9876543210"
	write_json("user://adventures/"+empty_id+".json",{"schema":1,"name":"Empty","progress":null})
	check(not p.selected(empty_id,[1],g).ok,"empty adventure not considered continue")
	check(not p.from_progress(data,[1,1],g).ok and not p.from_progress(data,[0],g).ok and not p.from_progress(data,["1"],g).ok and not p.from_progress(data,[6],g).ok,"invalid seat list rejected")
	check(not p.from_progress(data,[1],g,Vector3.INF,{low_key:PackedVector3Array([low])}).ok,"malformed sidecar pad registry fails closed")
	check(not p.from_progress({"checkpoint":[1e30,0,0]},[1],g).ok,"overflowing decimeter key rejected")
	var old_digest: String=named_view.save_sha256
	write_json(named_path,{"schema":1,"name":"Other Adventure","progress":{"checkpoint":[17,0,19]}})
	var again:Dictionary=p.selected(named,[1],g)
	check(again.ok and again.save_sha256!=old_digest,"changed save detectable before actual admission dispatch")
	print("SELECTED SAVE ARRIVAL PREVIEW ",n-bad,"/",n)
	quit(int(bad>0))

