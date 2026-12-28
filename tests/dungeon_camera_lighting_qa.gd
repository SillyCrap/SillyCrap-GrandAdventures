extends SceneTree
const LEASE=preload("res://scripts/dungeons/dungeon_camera_lighting.gd")
var checks:=0
var fail:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:fail+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var global_world=WorldEnvironment.new();var global_env=Environment.new();global_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;global_env.ambient_light_energy=.9;global_world.environment=global_env;root.add_child(global_world)
	var ca=Camera3D.new();var cb=Camera3D.new();var cc=Camera3D.new();root.add_child(ca);root.add_child(cb);root.add_child(cc)
	var prior_a=Environment.new();prior_a.ambient_light_energy=.72;ca.environment=prior_a
	var prior_b=Environment.new();prior_b.ambient_light_energy=1.25;cb.environment=prior_b
	var l=DirectionalLight3D.new();root.add_child(l)
	var slot=1<<12;ca.cull_mask|=slot;cb.cull_mask|=slot
	var lease=LEASE.new()
	ck(not lease.acquire(ca,null,slot,[l]),"outdoor sun overlap blocks lease")
	ck(ca.environment==prior_a,"failed isolation leaves camera intact")
	l.light_cull_mask &= ~slot
	ck(LEASE.exterior_isolation_valid(slot,[l]),"dedicated layer excluded from actual exterior sun")
	ck(not LEASE.exterior_isolation_valid(3,[l]),"invalid combined layer refused")
	ck(lease.acquire(ca,prior_a,slot,[l]),"seat A distinct lease")
	ck(ca.environment!=prior_a and ca.environment.ambient_light_source==Environment.AMBIENT_SOURCE_DISABLED and ca.environment.ambient_light_energy==0.,"dark view no ambient light")
	ck(ca.environment.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED,"no fake sky reflection fill")
	ck(ca.environment.fog_light_energy==0. and ca.environment.volumetric_fog_ambient_inject==0. and ca.environment.volumetric_fog_emission_energy==0.,"no broad fog emission or ambient injection")
	ck(ca.environment.background_color==Color.BLACK and ca.environment.background_energy_multiplier==0.,"dark background")
	ck(is_equal_approx(prior_a.ambient_light_energy,.72) and cb.environment==prior_b and global_world.environment==global_env,"outside view and global WorldEnvironment untouched")
	ck(not lease.acquire(ca,prior_a,slot,[l]),"no duplicate active lease")
	ck(lease.acquire(cb,prior_a,slot,[l]),"seat B separate dark lease")
	ck(ca.environment!=cb.environment,"per-camera distinct environment resources")
	ck(lease.release(ca) and ca.environment==prior_a,"seat A exact original restored")
	ck(cb.environment!=prior_b,"seat B still inside dark lease")
	var later=Environment.new();cb.environment=later
	ck(lease.release(cb) and cb.environment==later,"don't overwrite newer camera system environment")
	ck(not lease.release(cb),"release idempotent no lease")
	cc.cull_mask &= ~slot
	ck(not lease.acquire(cc,null,slot,[l]),"camera doesn't render isolated layer refused")
	cc.cull_mask|=slot
	ck(lease.acquire(cc,null,slot,[l]),"prior null valid")
	lease.release_all();ck(cc.environment==null,"restore exact null prior")
	ck(is_equal_approx(global_env.ambient_light_energy,.9),"ordinary world lighting remains unchanged")
	print("DUNGEON CAMERA LIGHTING QA ",checks-fail,"/",checks);quit(0 if fail==0 else 1)
