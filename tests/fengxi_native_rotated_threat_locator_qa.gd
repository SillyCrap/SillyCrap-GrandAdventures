extends "res://tests/fengxi_native_tusk_contact_review_qa.gd"
## Detached authentic copied-city source at the actual first full Main's
## observed phase-relative position/orientation, same test-only locator.
func run():
 seed(42)
 scope=ReviewScope.new();scope.name="FengxiNativeReviewScope";root.add_child(scope)
 high=load("res://scripts/high_mountain.gd").new();high.name="ActualOriginalHighMountainSource";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 print("FENGXI ROTATED AUTHENTIC RESOURCE CONSTANT ",ROCK.FILE)
 high.rock=ResourceLoader.load("res://assets/land/high_mountain.res","",ResourceLoader.CACHE_MODE_IGNORE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 print("FENGXI ROTATED SOURCE NATIVE HEIGHT ARRAY path=",high.rock.resource_path," size=",high.fine.size()," rock=",high.rock.h.size()," dims=",high.rock.w,"x",high.rock.d," from=",high.rock.from," xz=",high.fine_x,",",high.fine_z)
 if high.fine.size()!=high.rock.w*high.rock.d or high.fine_x<0 or high.fine_z<0 or high.fine_x+261>=high.rock.w or high.fine_z+381>=high.rock.d:
  check(false,"actual original full baked source height array missing");await finish();return
 check(absf(high.land_face_y(128.,-368.)-48.73757)<.02,"exact current real original eastern city floor source height")
 site=load("res://scripts/story/fengxi_tabletop_mirror_review.gd").new();scope.add_child(site)
 check(site.build(high) and root.get_node_or_null("Main")==null and not is_instance_valid(scope.get_node_or_null("ActualNativeFengxiLiveBattleReview")),"actual original native copied-city source, detached review")
 if not is_instance_valid(site.native_arena):await finish();return
 await frames(6);space=site.get_world_3d().direct_space_state
 var center=site.native_arena.global_position
 owner=make_pet("stiffles",1,center+Vector3(4.996,0,-5.245))
 await frames(20)
 lease=RefCounted.new()
 actor=load("res://scripts/story/fengxi_native_tusk_contact_review.gd").new();site.add_child(actor);actor.global_position=center+Vector3(3.166,0,-3.32)
 var ok=actor.setup_review(scope,site,owner,1,lease,valid_lease)
 check(ok,"native real observed phase-relative source footing/lease fits")
 if not ok:await finish();return
 actor.rotation.y=actor.native_heading_for(owner.global_position,actor.global_position)
 actor._pose(actor.READY,0.)
 check(actor._seat_native_hooves(),"actual rotated source's four weighted hoof contacts")
 var locator=load("res://tests/fengxi_native_threat_locator.gd")
 var m=locator.read(actor,owner,space,site.native_ground)
 print("FENGXI ROTATED NATIVE ASSIGNED LOCATOR ",m)
 check(not m.is_empty() and m.restored and m.current=="" and m.assigned==actor.READY and m.candidate_count>0,"assigned paused actual native original source restored, genuine rotated clear weighted threat")
 if m.is_empty() or m.threat.is_empty():await finish();return
 check(await walk(owner,m.threat.at),"actual original Stiffles body walks observed rotated source into true threat")
 check(locator.actual_projected_overlap(owner,m.threat.surface,space),"actual future native tusk sample overlaps actual grounded hero native body")
 check(actor.begin_review_attack(owner,lease),"actual original rotated tusk attack source")
 await complete_attack()
 check(actor.actual_strikes==1 and actor.player_health==2,"actual weighted rotated-source physical tusk hit")
 await frames(12)
 var second=locator.read(actor,owner,space,site.native_ground)
 print("FENGXI ROTATED NATIVE SECOND ASSIGNED ",second)
 check(not second.is_empty() and second.restored and second.candidate_count>0,"actual paused attack source final clip/time restored")
 if second.is_empty() or second.threat.is_empty():await finish();return
 check(await walk(owner,second.threat.at),"actual mapped approach to second measured rotated native threat")
 check(actor.begin_review_attack(owner,lease),"actual second native original tusk attack")
 await until_age(.70)
 check(locator.actual_projected_overlap(owner,second.threat.surface,space),"actual native weighted future contact body witness before jump")
 owner.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 await until_age(.94)
 check(not owner.is_on_floor() and owner.global_position.y-actor.global_position.y>.65,"actual original mapped jump during rotated source contact window")
 await until_age(1.18);owner.forced={"move":Vector3.ZERO}
 await complete_attack()
 check(actor.actual_strikes==1 and actor.player_health==2,"actual native rotated source jump evades real tusk, no fake hit")
 await finish()
