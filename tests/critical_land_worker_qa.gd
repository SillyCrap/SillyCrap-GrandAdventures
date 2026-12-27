extends SceneTree
const BAKE=preload("res://tools/land/region_bake_cache.gd")
const DRESS=preload("res://scripts/land/dress.gd")
func _initialize():call_deferred("run")
func digest(v:Variant)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(v));return h.finish().hex_encode()
func run():
 var budgets={1:1,2:1,4:2,8:6,9:7,16:14,32:28,64:56,128:112}
 for cpu in budgets:
  if DRESS.critical_worker_budget(200,cpu)!=budgets[cpu] or DRESS.critical_worker_budget(2,cpu)!=mini(2,budgets[cpu]) or DRESS.critical_worker_budget(0,cpu)!=0:
   push_error("Invalid adaptive budget for "+str(cpu));quit(1);return
 print("ADAPTIVE_WORKER_BUDGET PASS ",budgets)
 var land=BAKE.new().fresh_live_plan("lantern",FileAccess.get_sha256("res://assets/land/lower_slopes.res"))
 if land==null:push_error("No actual Lantern plan");quit(1);return
 # Warm identical inputs before timing, then alternate old/new scheduler.
 var warm=DRESS.sow(land,false);var hash0=digest(warm)
 var old:Array[float]=[];var new:Array[float]=[];var good=true
 for i in 3:
  for high in [i%2==1,i%2==0]:
   var begin=Time.get_ticks_usec()
   var value=DRESS.sow(land,high)
   var ms=float(Time.get_ticks_usec()-begin)/1000.
   if high:new.append(ms)
   else:old.append(ms)
   good=good and digest(value)==hash0
   print("SCATTER critical=",high," ms=",ms," exact=",digest(value)==hash0)
 old.sort();new.sort()
 print("CRITICAL_LAND_WORKER actual Lantern exact=",good," cells_worker_budget=",DRESS.critical_worker_count(100)," logical=",OS.get_processor_count()," old_median_ms=",old[1]," new_median_ms=",new[1]," digest=",hash0)
 var sfx=root.get_node_or_null("Sfx")
 if sfx!=null:sfx.wind.stop();sfx.storm.stop();sfx.wind.stream=null;sfx.storm.stream=null
 await create_timer(.25).timeout
 quit(int(not good))
