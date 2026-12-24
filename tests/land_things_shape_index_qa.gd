extends SceneTree
const THINGS:=preload("res://scripts/land/things.gd")
const COUNT:=600
func _initialize():run.call_deferred()
func worker(use_old:bool)->Dictionary:
	var node:=THINGS.new()
	var shape:=BoxShape3D.new()
	var start:=Time.get_ticks_usec()
	for i in COUNT:
		var at:=Transform3D(Basis.IDENTITY,Vector3(i,2.0,float(i%13)))
		if use_old:
			node._by_shape[PhysicsServer3D.body_get_shape_count(node.get_rid())]=i*2
			PhysicsServer3D.body_add_shape(node.get_rid(),shape.get_rid(),at)
		else:
			node._put(i*2,shape,at)
	var elapsed:=Time.get_ticks_usec()-start
	return {"node":node,"shape":shape,"us":elapsed}
func run()->void:
	var result:Array=[]
	for old in [true,false]:
		var thread:=Thread.new()
		thread.start(worker.bind(old))
		while thread.is_alive():
			await process_frame
		result.append(thread.wait_to_finish())
	for row in result:
		var node:StaticBody3D=row.node
		var n:=PhysicsServer3D.body_get_shape_count(node.get_rid())
		if n!=COUNT:
			push_error("wrong shape count %d"%n);quit(1);return
		for i in COUNT:
			if node._by_shape[i]!=i*2 or PhysicsServer3D.body_get_shape(node.get_rid(),i)!=row.shape.get_rid() or PhysicsServer3D.body_get_shape_transform(node.get_rid(),i).origin!=Vector3(i,2.0,float(i%13)):
				push_error("shape mapping or transform differs at %d"%i);quit(1);return
		node.free()
	print("SHAPE INDEX PASS exact ",COUNT," shape RIDs/transforms/index mappings twice, legacy worker_us=",result[0].us," local worker_us=",result[1].us)
	quit()
