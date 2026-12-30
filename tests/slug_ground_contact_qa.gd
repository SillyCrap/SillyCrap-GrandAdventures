extends SceneTree
const C:=preload("res://scripts/visual/slug_ground_contact.gd")
class HeroBody extends CharacterBody3D:
	var slug:Node3D
class Probe extends SkeletonModifier3D:
	var feet:C
	var before:Array=[]
	func _process_modification_with_delta(_dt:float)->void:
		before.clear()
		var sk:=get_skeleton()
		for side in 2:
			var leg:Vector3i=feet._legs[side]
			before.append([sk.get_bone_global_pose(leg.x),sk.get_bone_global_pose(leg.y),sk.get_bone_global_pose(leg.z),sk.get_bone_global_pose(feet._toes[side]),sk.get_bone_global_pose(sk.find_bone("tailTip"))])
var a:HeroBody
var b:HeroBody
var ada:C
var adb:C
var probe:Probe
var deck_a:StaticBody3D
var deck_b:StaticBody3D
var failures:=0
var checks:=0
var mode:="static"
var measuring:=false
var samples:=0
var solved:=0
var contact_frames:=0
var before_error:=0.0
var after_error:=0.0
var swing_before:=0.0
var swing_after:=0.0
var max_link:=0.0
var min_pole:=1.0
var antenna:=0.0
var ankle_axes:=0.0
var toe_axes:=0.0
var states:Dictionary={}
var max_hoof_link:=0.0
var hoof_basis:=0.0
var local_offset_error:=0.0
var max_bend:=0.0
var authored_max_bend:=0.0
var excess_bend:=0.0
var tail_shift:=0.0
var tail_penetration:=0.0
var max_root_shift:=0.0
var max_root_tilt:=0.0
var max_contact_tilt:=0.0
var moving_receipts:=0
var swing_loss:=0.0
var roots:=0.0
var vels:=0.0
func _initialize():call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;printerr("FAIL ",label)
func make_body(at:Vector3)->HeroBody:
	var p:=HeroBody.new()
	var box:=BoxShape3D.new();box.size=Vector3(.60,1.0*.9,.93)
	var c:=CollisionShape3D.new();c.shape=box;c.position.y=1.0*.45;p.add_child(c)
	root.add_child(p);p.global_position=at
	var model=load("res://scripts/honey_slug.gd").new().build(true)
	p.slug=model
	p.add_child(model);model.scale=Vector3.ONE*1.0
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var bounds:Array=[null]
	aabb(model,Transform3D.IDENTITY,bounds,true)
	var shape:AABB=bounds[0]
	model.position=-Vector3(shape.position.x+shape.size.x*.5,shape.position.y,shape.position.z+shape.size.z*.5)*1.0
	box.size.y=shape.size.y*1.0*.9;c.position.y=shape.size.y*1.0*.45
	check(sk.find_child("Runtime",false,false).mesh.surface_get_array_len(0)==145383,"authentic Super Slug body retained")
	p.slug.pose(0.,0.,0.,false,0.,false)
	var foot=C.new()
	check(foot.setup(sk,null),"authentic weighted boots and trailing foot")
	foot.visual_root=p.slug.actual
	sk.add_child(foot)
	p.set_meta("contact",foot)
	return p
func make_deck(at:Vector3)->StaticBody3D:
	var deck:StaticBody3D=AnimatableBody3D.new() if mode=="moving" else StaticBody3D.new()
	var c:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(3,.16,3);c.shape=box
	c.position.y=-.08;deck.add_child(c);deck.position=at;deck.rotation.z=.12 if mode=="static" else 0.0;root.add_child(deck)
	return deck
func run()->void:
	mode=OS.get_environment("CONTACT_MODE")
	deck_a=make_deck(Vector3.ZERO);deck_b=make_deck(Vector3(5,0,0))
	a=make_body(Vector3(0,.3,0));b=make_body(Vector3(5,.3,0))
	ada=a.get_meta("contact");adb=b.get_meta("contact")
	if ada._samples.size()!=2 or adb._samples.size()!=2:quit(1);return
	adb.active=false;adb.visual_root=null
	probe=Probe.new();probe.feet=ada
	var sk:=ada.get_skeleton();sk.add_child(probe);sk.move_child(probe,ada.get_index())
	ada.modification_processed.connect(measure)
	for tick in 380:
		if mode=="moving":
			var t:=maxf(0.,(tick-45.)/60.)
			var amount:=clampf(t/.6,0.,1.)
			var tilt:=.12*sin(t*1.0)*amount
			var rise:=.025*sin(t*.9)*amount
			deck_a.transform=Transform3D(Basis(Vector3.BACK,tilt),Vector3(0,rise,0));deck_b.transform=Transform3D(Basis(Vector3.BACK,tilt),Vector3(5,rise,0))
		await physics_frame
		for p in [a,b]:
			var contact:C=p.get_meta("contact")
			contact.begin_tick()
			p.velocity.y=-1.0
			p.move_and_slide()
			var speed:=0. if tick<100 or tick>=310 else (.45 if tick<225 else 1.)
			p.slug.pose(1./60.,speed,0.,false,0.,false)
			contact.physics_sample(p,1./60.,true)
		if ada._leases.all(func(c):return not c.read().is_empty()):contact_frames+=1
		roots=maxf(roots,(a.global_position-b.global_position+Vector3(5,0,0)).length())
		vels=maxf(vels,a.velocity.distance_to(b.velocity))
		measuring=tick>45
		if mode=="moving" and tick%90==0:print("bodies ",tick," ",a.global_position," ",b.global_position," floor ",a.is_on_floor()," ",b.is_on_floor())
	measuring=false
	print("pose ",mode," tilt ",max_contact_tilt," moving_receipts ",moving_receipts," hoof link ",max_hoof_link," hoof basis ",hoof_basis," toe axis error ",toe_axes," ankle axis error ",ankle_axes," states ",states," local toe local offset error ",local_offset_error," max bend ",max_bend," authored max bend ",authored_max_bend," excess over per-sample bound ",excess_bend," tail ",tail_shift," tail penetration ",tail_penetration," visual shift ",max_root_shift," visual tilt ",max_root_tilt," swing_loss ",swing_loss," samples ",samples," solved ",solved," contact ",contact_frames," stance error ",before_error," -> ",after_error," swing contact ",swing_before," -> ",swing_after," link ",max_link," pole ",min_pole," ankle ",antenna," body ",roots," vel ",vels)
	check(contact_frames>200 and a.is_on_floor() and b.is_on_floor(),"authenticated real grounded deck samples")
	if mode=="moving":check(max_contact_tilt>.08 and moving_receipts>400,"real moving collider contact normal tilts while translating")
	check(states.get("walk",0)>50 and states.get("run",0)>50 and states.get("idle",0)>50,"actual procedural idle/walk/run support sampled")
	if mode=="flat":
		check(solved==0 and absf(after_error-before_error)<.001 and max_root_shift==0. and max_root_tilt==0.,"original continuous flat procedural support untouched")
	else:
		check(solved>100,"automatic visual foot corrections across Super Slug gait blends")
		check(after_error<before_error*.8,"actual toe pad measured stance clearance improved")
		check(swing_after<=swing_before+.06 and swing_loss<.045,"authored opposing swings not pulled below source")
		check(max_hoof_link<.00001 and toe_axes<.00001 and local_offset_error<.00001,"authored sibling toe-pad offset and basis preserved")
		check(tail_shift<.000001,"unchanged tail pose through adaptive leg correction")
		check(tail_penetration<.004 and max_root_shift<=.07001 and max_root_tilt>.08 and max_root_tilt<=.18001,"actual trailing weighted pad remains supported with bounded visual tilt and no physics movement")
		check(max_link<.00001 and min_pole>.99 and ankle_axes<.00001 and excess_bend<.02,"authored leg bend, link lengths and ankle rotation preserved")

	check(roots<.005 and vels<.0001,"actual body position and velocity unaffected")
	var authored:=ada._base_transform
	var had_root:=ada._root_adjusted
	ada.begin_tick()
	check(not ada._root_adjusted and (not had_root or a.slug.actual.transform.is_equal_approx(authored)),"visual root restoration is exact before new pose")
	await physics_frame;await process_frame
	check(ada._leases.all(func(c):return c.read().is_empty()),"missed physics step clears both leases")
	a.queue_free();b.queue_free();deck_a.queue_free();deck_b.queue_free()
	await process_frame
	print("RESULT ",checks-failures,"/",checks);quit(0 if failures==0 else 1)
func measure()->void:
	if not measuring or probe.before.size()!=2:return
	var sa:=ada.get_skeleton();var sb:=adb.get_skeleton()
	var tail_lease:Dictionary=ada._tail_lease.read()
	if not tail_lease.is_empty() and ada._root_adjusted:
		var tp:Plane=tail_lease.plane
		for j in ada._tail_samples.size():tail_penetration=maxf(tail_penetration,maxf(0.,-tp.distance_to(sa.to_global(ada.tail_point(sa,j)))/tp.normal.y))
		max_root_shift=maxf(max_root_shift,absf(ada.visual_shift));max_root_tilt=maxf(max_root_tilt,ada.visual_tilt)
	var mood:="idle" if a.slug._stride<.05 else ("walk" if a.slug._stride<.65 else "run")
	states[mood]=int(states.get(mood,0))+1
	for side in 2:
		var x:Dictionary=ada._leases[side].read()
		var y:Dictionary=adb._leases[side].read()
		if x.is_empty() or y.is_empty():continue
		max_contact_tilt=maxf(max_contact_tilt,acos(clampf(x.normal.y,-1.,1.)))
		if ada._leases[side].moving:moving_receipts+=1
		var aplane:Plane=x.plane;var bplane:Plane=y.plane
		var g0:=INF;var g1:=INF;var source_height:=INF
		for i in ada._samples[side].size():
			var point=sb.to_global(adb.skin_point(sb,side,i))
			source_height=minf(source_height,point.y-b.global_position.y)
			g0=minf(g0,bplane.distance_to(point)/bplane.normal.y)
			g1=minf(g1,aplane.distance_to(sa.to_global(ada.skin_point(sa,side,i)))/aplane.normal.y)
		if ada.in_stance(side) and source_height<.030*1.0:
			var wanted=maxf(.002*1.0,source_height)
			samples+=1;before_error+=absf(g0-wanted);after_error+=absf(g1-wanted)
		else:
			swing_before+=maxf(0.,-g0);swing_after+=maxf(0.,-g1);swing_loss=maxf(swing_loss,g0-g1)
		if not ada.applied[side]:continue
		solved+=1
		pass
		var chain:Vector3i=ada._legs[side]
		var old:Array=probe.before[side]
		var h:=sa.get_bone_global_pose(chain.x);var k:=sa.get_bone_global_pose(chain.y);var f:=sa.get_bone_global_pose(chain.z)
		var oa:Vector3=old[1].origin-old[0].origin;var ob:Vector3=old[2].origin-old[1].origin
		var na:=k.origin-h.origin;var nb:=f.origin-k.origin
		var axis:Vector3=(na+nb).normalized()
		var op:Vector3=oa.slide((oa+ob).normalized()).slide(axis);var np:Vector3=na.slide(axis)
		if op.length_squared()>.00000001 and np.length_squared()>.00000001:min_pole=minf(min_pole,op.normalized().dot(np.normalized()))
		max_link=maxf(max_link,maxf(absf(oa.length()-na.length()),absf(ob.length()-nb.length())))
		antenna=maxf(antenna,old[2].basis.get_rotation_quaternion().angle_to(f.basis.get_rotation_quaternion()))
		for i in 3:ankle_axes=maxf(ankle_axes,old[2].basis[i].distance_to(f.basis[i]))

		var hoof:=sa.get_bone_global_pose(ada._toes[side])
		max_hoof_link=maxf(max_hoof_link,absf((hoof.origin-f.origin).length()-(old[3].origin-old[2].origin).length()))
		hoof_basis=maxf(hoof_basis,old[3].basis.get_rotation_quaternion().angle_to(hoof.basis.get_rotation_quaternion()))
		for i in 3:toe_axes=maxf(toe_axes,old[3].basis[i].distance_to(hoof.basis[i]))
		var old_k:Transform3D=old[2]
		local_offset_error=maxf(local_offset_error,(old_k.basis.inverse()*(old[3].origin-old_k.origin)).distance_to(f.basis.inverse()*(hoof.origin-f.origin)))
		var old_bend:=rad_to_deg(oa.angle_to(ob))
		var new_bend:=rad_to_deg(na.angle_to(nb))
		authored_max_bend=maxf(authored_max_bend,old_bend)
		max_bend=maxf(max_bend,new_bend)
		excess_bend=maxf(excess_bend,new_bend-maxf(50.,old_bend))
		var cane:=sa.get_bone_global_pose(sa.find_bone("tailTip"))
		tail_shift=maxf(tail_shift,cane.origin.distance_to(old[4].origin))

func aabb(n:Node,xf:Transform3D,acc:Array,top:=false)->void:
	var t:=xf
	if n is Node3D and not top:t=xf*(n as Node3D).transform
	if n is MeshInstance3D:
		var b:AABB=t*(n as MeshInstance3D).get_aabb()
		acc[0]=b if acc[0]==null else (acc[0] as AABB).merge(b)
	for child in n.get_children():aabb(child,t,acc)
