extends SceneTree
## Source-only author predicates. Synthetic prior SHA rows test the audit
## structure, never write an approved review/certificate or authorize play.
const WRITER=preload("res://tools/land/shipped_windows_preview.gd")
var good:=0
var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func run():
	var w=WRITER.new()
	var actual=w._actual_runtime()
	var prior=actual.duplicate(true)
	prior.erase("scripts/world/windows_preview_scope.gd")
	prior["scripts/main.gd"]="a".repeat(64)
	prior["scripts/world/verified_world_stream_package.gd"]="b".repeat(64)
	var paths=prior.keys();paths.sort();var rows=[]
	for path in paths:rows.append([path,prior[path]])
	var changes=[]
	for path in w.RUNTIME_PATHS+w.AUTHOR_PATHS:
		changes.append({"path":path,"reference_sha256":prior.get(path,""),"target_sha256":FileAccess.get_sha256("res://"+path)})
	var target="2".repeat(40)
	var spec={"schema":1,"root_reviewed":true,"reference_source_commit":"1".repeat(40),"target_source_commit":target,"reference_host_sha":"c".repeat(64),"reference_building_sha":"d".repeat(64),"reference_runtime_rows":rows,"changed_files":changes}
	check(not actual.is_empty() and w._audit_delta(spec,target,actual),"complete synthetic reference-vs-actual runtime delta predicate")
	var x=spec.duplicate(true);x.root_reviewed=false
	check(not w._audit_delta(x,target,actual),"false review cannot admit portability")
	x=spec.duplicate(true);x.target_source_commit="3".repeat(40)
	check(not w._audit_delta(x,target,actual),"different target rejected")
	x=spec.duplicate(true);x.reference_source_commit=target
	check(not w._audit_delta(x,target,actual),"same ref and target rejected")
	x=spec.duplicate(true);x.reference_host_sha="fake"
	check(not w._audit_delta(x,target,actual),"invalid original cert SHA rejected")
	x=spec.duplicate(true);x.changed_files.remove_at(0)
	check(not w._audit_delta(x,target,actual),"missing runtime delta rejected")
	x=spec.duplicate(true);x.changed_files[0].target_sha256="0".repeat(64)
	check(not w._audit_delta(x,target,actual),"actual changed source hash mismatch rejected")
	x=spec.duplicate(true);x.changed_files.append(x.changed_files[0])
	check(not w._audit_delta(x,target,actual),"duplicate changed path rejected")
	x=spec.duplicate(true);x.changed_files.append({"path":"assets/land/lower_slopes.res","reference_sha256":"","target_sha256":FileAccess.get_sha256("res://assets/land/lower_slopes.res")})
	check(not w._audit_delta(x,target,actual),"asset/terrain source changes refused")
	var unknown=actual.duplicate(true);unknown["scripts/world/unknown_geometry.gd"]="e".repeat(64)
	check(not w._audit_delta(spec,target,unknown),"unlisted new runtime source rejected")
	var removed=actual.duplicate(true);removed.erase("scripts/main.gd")
	check(not w._audit_delta(spec,target,removed),"runtime source deletion rejected")
	x=spec.duplicate(true);x.reference_runtime_rows.reverse()
	check(not w._audit_delta(x,target,actual),"noncanonical reference runtime inventory rejected")
	x=spec.duplicate(true);x.changed_files[0].reference_sha256="f".repeat(64)
	check(not w._audit_delta(x,target,actual),"reference runtime hash mismatch rejected")
	check(w._review_spec("user://untrusted.json","0".repeat(64),target).is_empty(),"unapproved local review path cannot authorize")
	check(not w.add_to_manifest({},"",Callable(),"",""),"incomplete manifest/copy cannot authorize")
	print("WINDOWS_PREVIEW_AUTHOR_QA ",good,"/",good+bad)
	var sfx=root.get_node_or_null("Sfx")
	if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
	await create_timer(.5).timeout
	quit(int(bad!=0))
