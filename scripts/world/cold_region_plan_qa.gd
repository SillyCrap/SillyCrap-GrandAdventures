extends RefCounted
## Source-only standard Godot native worker for data-only procedural plan
## computation. Public height calls continue from exact compact query.
## Never instantiate nodes, mutate the scene tree, or publish a collider
## from this worker; adoption and exact comparison are main-thread only.
const QUERY=preload("res://scripts/world/cold_region_query_qa.gd")
const MAKER=preload("res://scripts/land/land_maker.gd")
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
var task:=-1
var region:=""
var piece:Script
var order:Dictionary={}
var result
var elapsed_ms:=0
var _done:=false

func start(who:String,script:Script)->bool:
 if not QUERY.allowed():return false
 return _start(who,script)

func start_certified(who:String,script:Script,permit:RefCounted)->bool:
 return AUTHORITY.compiled(permit) and _start_context(who,script,permit)
func start_review(who:String,script:Script,ctx:RefCounted)->bool:
 return AUTHORITY.review(ctx) and _start_context(who,script,ctx)
func _start_context(who:String,script:Script,ctx:RefCounted)->bool:
 if not AUTHORITY.accepts(ctx) or ctx.bound_region_binding(who).is_empty() or not QUERY.runtime_allowed(who):return false
 return _start(who,script)

func _start(who:String,script:Script)->bool:
 if not who in ["bog","jade"] or not is_instance_valid(script) or script._land!=null or task>=0 or OS.get_thread_caller_id()!=OS.get_main_thread_id():return false
 if not is_finite(QUERY.height(who,script.BOX.position.x,script.BOX.position.y)):return false
 region=who;piece=script;order=script.order()
 task=WorkerThreadPool.add_task(_prepare,false,"Exact source QA "+who+" data plan")
 return task>=0

func _prepare():
 var start_ms:=Time.get_ticks_msec()
 result=MAKER.plan(order)
 elapsed_ms=Time.get_ticks_msec()-start_ms

func ready()->bool:return task>=0 and WorkerThreadPool.is_task_completed(task)

func adopt()->bool:
 if not ready() or OS.get_thread_caller_id()!=OS.get_main_thread_id():return false
 WorkerThreadPool.wait_for_task_completion(task);task=-1;_done=true
 if result==null or piece._land!=null or not QUERY.exact(region,result):return false
 piece._land=result;result=null;order={}
 return true

func close()->void:
 if task>=0:WorkerThreadPool.wait_for_task_completion(task);task=-1
 result=null;order={}
