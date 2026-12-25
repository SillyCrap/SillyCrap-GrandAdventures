extends SceneTree
var passed := 0
var failed := 0
func _initialize():
	run.call_deferred()
func expect(ok: bool, label: String):
	if ok:
		passed += 1
		print("PASS ",label)
	else:
		failed += 1
		push_error(label)
func run():
	var a=preload("res://scripts/visual/asset_physics.gd")
	var f=preload("res://scripts/visual/snow_footprints.gd")
	var t=preload("res://tree_scope.gd").new()
	root.add_child(t)
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	t.add_child(c)
	var fx=preload("res://snow_scope.gd").new()
	root.add_child(fx)
	expect(not a.enabled() and not f.enabled(),"backend defaults off")
	fx.footprint(Vector3.ZERO,Vector3.FORWARD)
	expect(fx.mark_times.size()==0 and fx.marks.visible_instance_count==0 and not fx.is_processing(),"default-off no mark queue or rendered instances")
	f.apply(self,true)
	fx.footprint(Vector3.ZERO,Vector3.FORWARD)
	fx.groove(Vector3(1,0,0),Vector3.FORWARD)
	expect(fx.mark_times.size()==2 and fx.marks.visible_instance_count==2 and fx.is_processing(),"on allocates real MultiMesh footprint and groove")
	expect(not a.enabled(),"footprint switch independent")
	a.apply(self,true)
	t.lean=Vector2(0.4,0.5)
	t.lean_v=Vector2(0.3,0.2)
	t.top.rotation=Vector3(0.1,0,0.2)
	a.apply(self,false)
	expect(t.lean==Vector2.ZERO and t.lean_v==Vector2.ZERO and t.top.rotation==Vector3.ZERO,"off restores true neutral tree top")
	expect(not c.disabled and t.get_child_count()==2 and c.shape is BoxShape3D,"collision untouched")
	expect(f.enabled() and fx.marks.visible_instance_count==2,"asset switch leaves footprints unchanged")
	f.apply(self,false)
	expect(fx.mark_times.is_empty() and fx.mark_xf.is_empty() and fx.marks.visible_instance_count==0 and not fx.is_processing(),"off clears cosmetic marks and stops processing")
	f.apply(self,true)
	expect(fx.marks.visible_instance_count==0,"re-enable does not restore stale decal marks")
	fx.footprint(Vector3.ZERO,Vector3.FORWARD)
	expect(fx.marks.visible_instance_count==1,"re-enable new real mark")
	print("DECORATIVE QA ",passed," passed / ",failed," failed")
	quit(failed)
