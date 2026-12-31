extends Resource
## A land that's been worked out beforehand and saved: too big to be made while somebody waits. It holds the numbers, the ground's meshes
## and where everything strewn about on it goes; build() only has to put them up.
##
##   var it = BAKED.of(land)                       from a planned land (LandMaker.plan, or works.gd on numbers of your own)
##   ResourceSaver.save(it, "res://assets/land/my_land.res", ResourceSaver.FLAG_COMPRESS)
##   add_child(load("res://assets/land/my_land.res").build())
##
## The high mountain's made like this: tools/land/mountain.sh, scripts/world/mountain_rock.gd.

const SKIN := preload("res://scripts/land/skin.gd")
const DRESS := preload("res://scripts/land/dress.gd")
const GROUND := preload("res://scripts/land/ground.gd")

@export var w := 0
@export var d := 0
@export var step := 2.0
@export var from := Vector2.ZERO
@export var h := PackedFloat32Array()
@export var lies := {}                    # what's on it: a layer's name -> 0..1 at each point
@export var maps := {}                    # what dress.gd works out from that (how steep, the foot of a cliff...)
@export var order := {}                   # what doesn't fit in a file (functions) is left out of it
@export var cells: Array[Array] = []      # [near mesh, plain mesh] each
# Mobile ordinary builds may compact this CPU-only author payload after
# the full scene is published. Every source access transparently restores
# the exact same Variant dictionary (including all source row ordering).
# It is never a substitute for an actual streaming package.
var _scatter_packs:Dictionary={}
var _scatter_raw_bytes:=0
var _scatter_packed_bytes:=0
var _scatter_pack_us:=0
var _scatter_pack_peak:=0
@export var strewn := {}:                 # kind -> original variant, buffer, placements
	get:
		if not _scatter_packs.is_empty():
			var restored:Dictionary={}
			for kind in _scatter_packs:
				var entry:Array=_scatter_packs[kind]
				var raw:PackedByteArray=entry[1].decompress(entry[0],FileAccess.COMPRESSION_ZSTD)
				var rows:Variant=bytes_to_var(raw) if not raw.is_empty() else null
				if not rows is Array:
					push_error("In-memory original slope scatter restore failed: "+String(kind))
					return strewn
				restored[kind]=rows
			strewn=restored
			_scatter_packs={};_scatter_raw_bytes=0;_scatter_packed_bytes=0
		return strewn
	set(value):
		strewn=value
		_scatter_packs={};_scatter_raw_bytes=0;_scatter_packed_bytes=0
@export var notes := {}                   # whatever else the one who made it wants kept
var _land
var _stream_geometry_changed := false
const STREAM_RUNTIME := preload("res://scripts/land/baked_stream_runtime.gd")
const SCATTER_STREAM := preload("res://scripts/land/scatter_batch_stream.gd")


## [land] as a file. [with]: things for skin.points() to know ("grain"). Uses all the threads it can get.
static func of(land, with := {}, strew := true) -> Resource:
	var it = load("res://scripts/land/baked_land.gd").new(); var g = land.g; it.w = g.w; it.d = g.d; it.step = g.step; it.from = g.from; it.h = g.h; it.order = land.order.duplicate(); it.order["seed"] = land.seed_
	for k in it.order.keys(): if it.order[k] is Callable or k == "with": it.order.erase(k)
	var all := SKIN.points(land); all.merge(with, true); var where := []; for cz in range(0, g.d - 1, SKIN.CELL): for cx in range(0, g.w - 1, SKIN.CELL): where.append(Vector2i(cx, cz))
	var made := []; made.resize(where.size()); var job := WorkerThreadPool.add_group_task(func(i): made[i] = SKIN.cell(land, all, where[i].x, where[i].y), where.size()); WorkerThreadPool.wait_for_group_task_completion(job)
	for q in made: if not q.is_empty(): it.cells.append([small(q[0]), small(q[1])])
	for n in g.lies: it.lies[n] = fewer(g.lies[n])
	if strew: it.maps = DRESS.look(land).duplicate(); for n in it.maps: it.maps[n] = fewer(it.maps[n])
	if strew: it.strewn = DRESS.sow(land)
	return it


## What was done to it (rivers, lakes, roads), to keep with it: notes["works"] = kept_works(land). A land that has that gets its water and what stands beside its roads when
## it's put up, and answers for them like one that's just been planned.
static func kept_works(land) -> Dictionary:
	var out := {"flats": land.flats}
	for n in ["rivers", "lakes", "roads"]:
		out[n] = []
		for q: Dictionary in land.get(n):
			var r := q.duplicate(); out[n].append(r)
			if r.has("line"): r["line"] = [r.line.at, r.line.y, r.line._reach]
	return out


static func _worked(land, was: Dictionary) -> void:
	land.flats = was.flats
	for n in ["rivers", "lakes", "roads"]:
		var all := []
		for q: Dictionary in was[n]:
			var r := q.duplicate(); all.append(r)
			if not r.has("line"): continue
			var line = load("res://scripts/land/path.gd").new(); line.at = r.line[0]; line.y = r.line[1]; line._measure(); line.ready(r.line[2]); r["line"] = line
		land.set(n, all)


## Steps of 1/250: nobody can tell, and it packs far smaller.
static func fewer(a: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate(); for i in out.size(): out[i] = roundf(out[i] * 250.0) / 250.0
	return out


## The same mesh, at half the size on the card.
static func small(m: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); return out


## The land itself, for anything that asks it questions: height(), g.layer(), place.
func land():
	if _land: return _land
	var g = GROUND.new(from, Vector2(w - 1, d - 1) * step, step); g.h = h; g.lies = lies.duplicate(); _land = load("res://scripts/land/works.gd").new(g, order)
	if not maps.is_empty(): _land.set_meta("maps", maps.duplicate())
	if notes.has("open"): _land.set_meta("open", notes.open)
	if notes.has("works"): _worked(_land, notes.works)
	return _land


## Cuts a bay out of it, before build(): something stands here that the land wasn't made for. [lows]: [[a, b, out], ...] in the land's own metres. Within [out] of the line a-b
## the rock stays [under] below it; from there it goes up like a cliff, [steep] metres a metre. What was strewn there goes. Only the cells it touches are made again, so a small
## cut costs a fraction of a second and the file stays as it is. (A big change wants a new bake.)
func press(lows: Array, under := 1.7, steep := 2.6) -> void:
	var all := AABB(lows[0][0], Vector3.ZERO); for l in lows: all = all.expand(l[0]).expand(l[1])
	var most := 0.0; for l in lows: most = maxf(most, l[2])
	all = all.grow(most + 14.0); var lid := func(x: float, z: float) -> float:
		var least := INF
		for l in lows:
			var a := Vector2(l[0].x, l[0].z); var b := Vector2(l[1].x, l[1].z); var p := Vector2(x, z); var t: float = 0.0 if a.is_equal_approx(b) else clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
			var off := maxf(p.distance_to(a.lerp(b, t)) - l[2] - 0.9 * sin(x * 0.61 + z * 0.23) * sin(z * 0.47 - x * 0.19), 0.0); least = minf(least, lerpf(l[0].y, l[1].y, t) - under + off * steep + (1.5 * sin(x * 0.83) * sin(z * 0.71 + 1.0) if off > 1.0 else 0.0))
		return least
	var now := h.duplicate(); var hit := Rect2(); var any := false                # (only where the rock's really too high)
	for j in range(maxi(int((all.position.z - from.y) / step), 0), mini(int((all.end.z - from.y) / step) + 2, d)):
		for i in range(maxi(int((all.position.x - from.x) / step), 0), mini(int((all.end.x - from.x) / step) + 2, w)):
			var x := from.x + i * step; var z := from.y + j * step; var top: float = lid.call(x, z); if now[j * w + i] <= top - 0.4: continue
			now[j * w + i] = minf(now[j * w + i], top); hit = hit.expand(Vector2(x, z)) if any else Rect2(x, z, 0, 0); any = true
	if not any: return
	_stream_geometry_changed = true # runtime cut invalidates an authored sidecar
	h = now; _land = null; hit = hit.grow(step * 1.5); var out: Array[Array] = []
	for q in cells:
		var box: AABB = q[0].get_aabb(); if not hit.intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)): out.append(q); continue
		out.append([_lower(q[0], lid, hit), _lower(q[1], lid, hit)])
	cells = out; var left := {}
	for n in strewn:
		var some := []
		for q in strewn[n]:
			var where: Array = q[2]; var each: int = q[1].size() / where.size(); var stay := PackedInt32Array()
			for i in where.size(): var at := Vector3(q[1][i * each + 3], q[1][i * each + 7], q[1][i * each + 11]); if not hit.has_point(Vector2(at.x, at.z)) or at.y < lid.call(at.x, at.z) + 0.6: stay.append(i)
			if stay.size() == where.size(): some.append(q); continue
			if stay.is_empty(): continue
			var row := PackedFloat32Array(); var spots := []; for i in stay: row.append_array(q[1].slice(i * each, (i + 1) * each)); spots.append(where[i])
			some.append([q[0], row, spots])
		left[n] = some
	strewn = left


static func _lower(m: ArrayMesh, lid: Callable, hit: Rect2) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ink: PackedColorArray = a[Mesh.ARRAY_COLOR]; var any := false
	for k in v.size():
		if not hit.has_point(Vector2(v[k].x, v[k].z)): continue
		var top: float = lid.call(v[k].x, v[k].z); if v[k].y <= top: continue
		any = true; v[k].y = top; nor[k] = Vector3(lid.call(v[k].x - 0.5, v[k].z) - lid.call(v[k].x + 0.5, v[k].z), 1.0, lid.call(v[k].x, v[k].z - 0.5) - lid.call(v[k].x, v[k].z + 0.5)).normalized()
		ink[k].b *= smoothstep(0.55, 0.9, nor[k].y); ink[k].a = minf(ink[k].a, 0.2)                    # (snow doesn't stay on a cliff)
	if not any: return m
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nor; a[Mesh.ARRAY_COLOR] = ink; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); return out


## Nothing's strewn where there's no ground of this land's (another land lies there: see "open" in skin.gd). A file baked before dress.gd knew that still has things there,
## and they'd hang in the air over whatever the other land is now.
func ours() -> void:
	if not notes.has("open") or has_meta("ours"): return
	var gone: PackedByteArray = notes.open; set_meta("ours", true)
	for n in strewn:
		var some := []
		for q in strewn[n]:
			var where: Array = q[2]; if where.is_empty(): some.append(q); continue
			var each: int = q[1].size() / where.size(); var stay := PackedInt32Array()
			for i in where.size():
				var x := int((q[1][i * each + 3] - from.x) / step); var z := int((q[1][i * each + 11] - from.y) / step)
				if x < 0 or z < 0 or x >= w or z >= d or gone[z * w + x] != 3: stay.append(i)
			if stay.size() == where.size(): some.append(q); continue
			if stay.is_empty(): continue
			var row := PackedFloat32Array(); var spots := []; for i in stay: row.append_array(q[1].slice(i * each, (i + 1) * each)); spots.append(where[i])
			some.append([q[0], row, spots])
		strewn[n] = some


func build() -> Node3D:
	ours(); var it = land(); var root := Node3D.new(); root.name = "Land"; var body := StaticBody3D.new(); body.name = "Ground"; body.add_to_group("land"); root.add_child(body); var skin: Material = it.skin()
	for q in cells: SKIN.show(root, body, q, skin, SKIN.CELL * step)
	if not strewn.is_empty(): DRESS.dress(it, root, strewn,resource_path=="res://assets/land/high_mountain.res")
	if notes.has("works"): load("res://scripts/land/features/water.gd").surface(it, root); load("res://scripts/land/wayside.gd").build(it, root)
	root.set_meta("land", it)
	if OS.has_feature("android") and OS.has_feature("template"): compact_published_scatter(root)
	return root


## Only the exact ordinary full slope scene qualifies. Things owns the
## physical and interaction records, MultiMesh owns the render buffers,
## and Lawn keeps its live land/maps. Keep authored masters untouched.
## Source tools retain the original dictionary unless explicitly testing.
func compact_published_scatter(root:Node3D, source_test:=false)->bool:
	if not (OS.has_feature("android") and OS.has_feature("template")) and not (source_test and OS.is_debug_build() and not OS.has_feature("template")):return false
	if not resource_path in ["res://assets/land/high_mountain.res","res://assets/land/lower_slopes.res"] or not is_instance_valid(root) or root.has_meta("cell_stream") or root.get_meta("land",null)!=_land:return false
	if not _scatter_packs.is_empty():return true
	if strewn.is_empty():return false
	var things=root.get_node_or_null("Things");var lawn=root.get_node_or_null("Lawn")
	if not is_instance_valid(things) or not is_instance_valid(lawn) or things.land!=_land or lawn.land!=_land:return false
	var expected:Dictionary={}
	for k in DRESS.chosen(_land):
		if k.get("near",false) or not strewn.has(k.name):continue
		var n:=0
		for row in strewn[k.name]:
			if row.size()!=3 or row[1].size()!=20*row[2].size():return false
			n+=row[2].size()
		if n>0:expected[k.name]=n
	var actual:Dictionary={}
	for item in things.list:
		var name:String=item[0].name
		actual[name]=actual.get(name,0)+1
	if expected!=actual or expected.is_empty():return false
	# Keep the real previous high-water mark. Check each individual kind's
	# conservative serialization and compression/decompression budgets
	# against current headroom; earlier packed kinds are already counted
	# by the memory monitor. No aggregate whole-mountain scratch guess.
	var available:=int(OS.get_memory_info().get("available",-1))
	if available>=0 and available<64*1024*1024:return false
	var previous_peak:=int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX))
	# If the export does not expose usable traced allocation counters,
	# retention is safer than guessing that a temporary copy fits.
	if previous_peak<=0 or int(Performance.get_monitor(Performance.MEMORY_STATIC))<=0:return false
	# Local only, no disk/cache writes or external object decode. The
	# original dictionary remains authoritative until every pack succeeds.
	var packed:Dictionary={};var raw_total:=0;var packed_total:=0
	var start:=Time.get_ticks_usec();var before:=int(Performance.get_monitor(Performance.MEMORY_STATIC));var peak:=before
	for kind in strewn:
		var rows:Variant=strewn[kind]
		if not rows is Array:return false
		var count:=0
		for row in rows:
			if not row is Array or row.size()!=3 or not row[0] is int or not row[1] is PackedFloat32Array or not row[2] is Array or row[1].size()!=20*row[2].size():return false
			for item in row[2]:if not item is Array or item.size()!=2 or not item[0] is Transform3D or not (item[1] is float or item[1] is int):return false
			count+=row[2].size()
		# Known scalar/array/Transform3D source schema: native serialized
		# rows use 152B per placement plus 28B per batch. Reserve 192/64,
		# twice the estimated array for serializer scratch, and 128KiB.
		var bound:int=192*count+64*rows.size()+128*1024
		if bound>16*1024*1024 or not _scatter_static_room(previous_peak,2*bound):return false
		var raw:=var_to_bytes(rows)
		if raw.is_empty() or raw.size()>bound:return false
		peak=maxi(peak,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		var size:=raw.size()
		if not _scatter_static_room(previous_peak,size+128*1024):return false
		# Exact round-trip is authenticated by SHA-256 after the original
		# bytes have been released. Avoid keeping two raw copies at once.
		var raw_digest:=_scatter_digest(raw)
		if raw_digest.size()!=32:return false
		var bytes:=raw.compress(FileAccess.COMPRESSION_ZSTD)
		if bytes.is_empty():return false
		peak=maxi(peak,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		raw=PackedByteArray()
		if not _scatter_static_room(previous_peak,size+128*1024):return false
		var verified:=bytes.decompress(size,FileAccess.COMPRESSION_ZSTD)
		peak=maxi(peak,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		if verified.size()!=size or _scatter_digest(verified)!=raw_digest:return false
		verified=PackedByteArray()
		if previous_peak>0 and int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX))>previous_peak:return false
		packed[kind]=[size,bytes];raw_total+=size;packed_total+=bytes.size()
	# Don't spend mobile residency on a pack without meaningful savings.
	if packed_total>=raw_total*0.75:return false
	strewn={}
	_scatter_raw_bytes=raw_total;_scatter_packed_bytes=packed_total;_scatter_packs=packed
	_scatter_pack_us=Time.get_ticks_usec()-start;_scatter_pack_peak=peak-before
	return true


static func _scatter_static_room(previous_peak:int,extra:int)->bool:
	var used:=int(Performance.get_monitor(Performance.MEMORY_STATIC))
	return previous_peak>0 and used>0 and previous_peak-used>=extra


static func _scatter_digest(bytes:PackedByteArray)->PackedByteArray:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish()


func compact_scatter_stats()->Dictionary:
	return {"raw_bytes":_scatter_raw_bytes,"packed_bytes":_scatter_packed_bytes,"compacted":not _scatter_packs.is_empty(),"pack_us":_scatter_pack_us,"sampled_peak_extra":_scatter_pack_peak}


## Real LowerSlopes / HighMountain entry point. Absent/stale sidecar or
## missing admission proof => unchanged complete build, before partial work.
## An authored sidecar is independent from the .res whose hash it certifies.
func build_streamed_or_full(source: String, admission_ready := false, active_interest: Dictionary = {}) -> Node3D:
	# Main must explicitly wire an authority that checks movement/transport
	# readiness before allowing this on a real game. An asset-side boolean
	# alone cannot activate a partial stage.
	if not admission_ready or resource_path!=source or not STREAM_RUNTIME.OPT_IN in OS.get_cmdline_user_args() or _stream_geometry_changed:
		return build()
	var sidecar := source + ".stream.res"
	if not ResourceLoader.exists(sidecar) or not FileAccess.file_exists(source):
		return build()
	var manifest: Resource = ResourceLoader.load(sidecar,"",ResourceLoader.CACHE_MODE_IGNORE)
	if not is_instance_valid(manifest) or not manifest.has_meta("plan"):
		return build()
	var plan: Variant = manifest.get_meta("plan")
	if not plan is Dictionary or String(plan.get("source_sha",""))!=FileAccess.get_sha256(source):
		return build()
	var streamed := build_stream_candidate(plan,active_interest)
	return streamed if is_instance_valid(streamed) else build()


## Explicit candidate constructor, also used by a tiny native fixture.
## All eligibility/probe/coverage checks happen before adding actual mesh
## nodes. When admitted, pinned cells are constructed on this detached build
## and then joined once. Decor and original distant LOD stay available.
func build_stream_candidate(plan: Dictionary, active_interest: Dictionary = {}, permit:RefCounted=null) -> Node3D:
	if not STREAM_RUNTIME.stream_allowed(permit) or _stream_geometry_changed:
		return null
	ours()
	var it = land()
	var runtime := STREAM_RUNTIME.new()
	if not runtime.configure_plan(plan,cells,it.skin(),SKIN.CELL*step,active_interest,permit):
		runtime.free()
		return null
	var scatter:Node3D=null
	if not strewn.is_empty():
		scatter=SCATTER_STREAM.new()
		if not scatter.configure(it,strewn,runtime,DRESS.chosen(it)) or not runtime.pin_initial(scatter.admission_dependencies(runtime._admission)):
			scatter.free();runtime.free();return null
	if not runtime.prepare_manifest():
		if scatter!=null:scatter.free()
		runtime.free()
		return null
	var root := Node3D.new()
	root.name = "Land"
	runtime.name = "BakedCellStream"
	root.add_child(runtime)
	if scatter!=null:
		scatter.name="BakedScatterStream"
		root.add_child(scatter)
		runtime.scatter_stream=scatter
		scatter.prepare(root,runtime.initial_focus)
	root.set_meta("land",it)
	root.set_meta("cell_stream",runtime)
	return root
