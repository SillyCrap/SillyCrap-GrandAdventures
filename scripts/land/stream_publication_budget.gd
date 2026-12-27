extends RefCounted
## One shared optional publication token per category per rendered frame.
## Exact swept collisions, authored support and reserved destinations
## retain their old owner-local caps. Certification always continues.
var _providers:Array[WeakRef]=[]
var _frame:=-1
var _used:Dictionary={}
var _last:Dictionary={}
func bind(providers:Array)->void:
	_providers.clear()
	for rt in providers:
		if not is_instance_valid(rt):continue
		_providers.append(weakref(rt))
		rt.publication_budget=self

func allow(rt:Node,kind:String,mandatory:bool)->bool:
	if mandatory:return true
	var frame:=Engine.get_process_frames()
	if frame!=_frame:
		_frame=frame;_used.clear()
	if _used.has(kind):return false
	# Round robin only when another provider really has an eligible
	# optional candidate this frame. Never wait for a blocked dependency.
	var id:=rt.get_instance_id()
	if _last.get(kind,0)==id:
		for ref in _providers:
			var other=ref.get_ref()
			if is_instance_valid(other) and other!=rt and other.pending_optional(kind):return false
	_used[kind]=id;_last[kind]=id
	return true
