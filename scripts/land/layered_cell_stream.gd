extends "res://scripts/land/cell_stream.gd"
## Independent authored 3D volumes (caves, interiors, stacked streets,
## bridge decks, vertical transit landings). Do NOT use this to cut a
## sloping heightfield into altitude bands: ordinary baked terrain cells
## retain their entire original near/plain mesh and collision.
## No production caller. Requires the same explicit cell-stream opt-in.

var _volumes := {}
var _edges := {}
var _layer_ready := false
var _pins := {}


# One true authored XYZ volume per mesh pair. It contains all of the pair's
# geometry, with a layer label and stable ID. An independent cave/roof
# may share XZ with another volume, but not the same authoritative layer.
# Edges describe actual authored gates (stairs/lifts/ferries/mines), with
# explicit transit cells. No adjacency inferred merely from distance/Y.
func configure_layers(generation: String, cells: Array, material: Material,
		side: float, volumes: Array, edges: Array) -> bool:
	if not OPT_IN in OS.get_cmdline_user_args() or _layer_ready or cells.size()!=volumes.size():
		return false
	var keys:=PackedStringArray()
	var staged:={}
	for i in volumes.size():
		var row:Variant=volumes[i]
		if not row is Dictionary or not row.get("bounds") is AABB:return false
		var suffix:=String(row.get("id",""))
		var layer:=String(row.get("layer",""))
		var box:AABB=row.bounds
		var pair:Variant=cells[i]
		if suffix.is_empty() or layer.is_empty() or suffix in keys or not box.position.is_finite() or not box.end.is_finite() \
				or box.size.x<=0. or box.size.y<=0. or box.size.z<=0.:return false
		if not pair is Array or pair.size()!=2 or not pair[0] is ArrayMesh or not pair[1] is ArrayMesh:return false
		var geometry:AABB=pair[0].get_aabb().merge(pair[1].get_aabb())
		if not box.grow(.001).encloses(geometry):return false
		keys.append(suffix)
		staged[suffix]={"bounds":box,"layer":layer}
	var routes:={}
	for edge:Variant in edges:
		if not edge is Dictionary:return false
		var name_:=String(edge.get("id",""))
		var source:=String(edge.get("from",""))
		var target:=String(edge.get("to",""))
		var a:Variant=edge.get("entry")
		var b:Variant=edge.get("exit")
		var corridor:Variant=edge.get("transit",[])
		if name_.is_empty() or routes.has(name_) or source==target or not staged.has(source) or not staged.has(target):return false
		if not a is Vector3 or not b is Vector3 or not a.is_finite() or not b.is_finite():return false
		if not staged[source].bounds.grow(.001).has_point(a) or not staged[target].bounds.grow(.001).has_point(b):return false
		if not corridor is Array:return false
		for id in corridor:
			if not staged.has(id):return false
		routes[name_]={"from":source,"to":target,"entry":a,"exit":b,"transit":corridor.duplicate()}
	if not configure(generation,cells,material,side,keys):return false
	_volumes=staged
	_edges=routes
	_layer_ready=true
	return true


func _id(suffix:String)->String:return _generation+":"+suffix


func _xyz_inside(box:AABB,point:Vector3)->bool:
	# Inclusive boundaries: shared same-layer seams require both owners.
	return point.x>=box.position.x and point.x<=box.end.x and point.y>=box.position.y and point.y<=box.end.y \
		and point.z>=box.position.z and point.z<=box.end.z


func containing(point:Vector3, layer: String) -> PackedStringArray:
	var result:=PackedStringArray()
	if not _layer_ready or not point.is_finite() or layer.is_empty():return result
	for suffix in _volumes:
		var v:Dictionary=_volumes[suffix]
		if v.layer==layer and _xyz_inside(v.bounds,point):result.append(_id(suffix))
	result.sort()
	return result


# Caller supplies actual authoritative actor layer from current certified
# region/portal token, NOT a client-selected layer. Visual camera work may
# request another layer separately; it never admits a physical arrival.
func interests(point:Vector3, layer:String, horizontal_radius:float, vertical_radius:float) -> PackedStringArray:
	var out:=PackedStringArray()
	if not _layer_ready or not point.is_finite() or layer.is_empty() or not is_finite(horizontal_radius) or not is_finite(vertical_radius) or minf(horizontal_radius,vertical_radius)<0.:return out
	for suffix in _volumes:
		var v:Dictionary=_volumes[suffix]
		if v.layer!=layer:continue
		var box:AABB=v.bounds
		var dx:=maxf(0.,maxf(box.position.x-point.x,point.x-box.end.x))
		var dy:=maxf(0.,maxf(box.position.y-point.y,point.y-box.end.y))
		var dz:=maxf(0.,maxf(box.position.z-point.z,point.z-box.end.z))
		if dx*dx+dz*dz<=horizontal_radius*horizontal_radius and dy<=vertical_radius:out.append(_id(suffix))
	out.sort()
	return out


# Union of local/remote seat footprints, their velocity corridor and verified
# camera-layer interest. Actor and camera entries use the same shape:
# {"at":Vector3,"velocity":Vector3,"layer":String}. Portal pins retain
# origin+destination+explicit vertical/transit dependencies.
func interest_union(seats:Array, horizontal_radius:float,vertical_radius:float,seconds:=4.)->PackedStringArray:
	var out:=PackedStringArray()
	if not is_finite(seconds) or seconds<0. or seconds>30.:return out
	for seat:Variant in seats:
		if not seat is Dictionary or not seat.get("at") is Vector3 or not seat.get("velocity",Vector3.ZERO) is Vector3:continue
		var p:Vector3=seat.at
		var v:Vector3=seat.get("velocity",Vector3.ZERO)
		if not p.is_finite() or not v.is_finite():continue
		for i in 5:
			for id in interests(p+v*seconds*float(i)*.25,String(seat.get("layer","")),horizontal_radius,vertical_radius):
				if not out.has(id):out.append(id)
	for ids_:PackedStringArray in _pins.values():
		for id in ids_:
			if not out.has(id):out.append(id)
	out.sort()
	return out


# Reserve a real edge only while its known source layer/gate contains
# the actor within entry radius. Do not use this for arbitrary teleport.
func reserve_edge(owner:String, edge:String, at:Vector3, layer:String, radius:=3.)->bool:
	if owner.is_empty() or not _edges.has(edge) or not at.is_finite() or not is_finite(radius) or radius<0.:return false
	var e:Dictionary=_edges[edge]
	if not containing(at,layer).has(_id(e.from)) or at.distance_to(e.entry)>radius:return false
	var ids_:=PackedStringArray([_id(e.from),_id(e.to)])
	for suffix in e.transit:
		var key:=_id(suffix)
		if not ids_.has(key):ids_.append(key)
	_pins[owner]=ids_
	return true


func edge_ready(owner:String)->bool:
	if not _pins.has(owner):return false
	for id in _pins[owner]:
		if state(id)!=CellState.READY:return false
	return true


func release_edge(owner:String)->void:_pins.erase(owner)


func layer_arrival_ready(point:Vector3,layer:String)->bool:
	var owners:=containing(point,layer)
	if owners.is_empty():return false
	for id in owners:
		if state(id)!=CellState.READY:return false
		var body:StaticBody3D=_entries[id].body
		if not is_instance_valid(body) or not body.is_inside_tree() or body.is_queued_for_deletion():return false
	return true


# Generic x/z query is intentionally disabled: every physical caller must
# name the authoritative layer, or reserve an authored transit edge.
func can_arrive(_at:Vector3,_required:PackedStringArray=PackedStringArray())->bool:
	return false
