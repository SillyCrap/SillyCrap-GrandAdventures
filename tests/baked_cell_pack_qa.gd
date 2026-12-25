extends SceneTree
const PACK = preload("res://tools/land/baked_cell_pack.gd")
const SOURCE = preload("res://tests/baked_cell_pack_source.gd")
var passed := 0
var failed := 0
var folder := ""
var source_path := ""
var out_path := ""
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ",label)

func _mesh(x: int,z: int, resolution: int, material: Material) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ids := PackedInt32Array()
	for j in resolution+1:
		for i in resolution+1:
			var u := float(i)/resolution
			var t := float(j)/resolution
			var px := float(x)*48.0+u*48.0
			var pz := float(z)*48.0+t*48.0
			var y := sin(px*.023)*4.0+cos(pz*.017)*6.0+pz*.0625
			v.append(Vector3(px,y,pz))
			n.append(Vector3.UP)
			c.append(Color(u,t,.7,1.0))
			uv.append(Vector2(u,t))
			uv2.append(Vector2(px*.004,pz*.004))
	for j in resolution:
		for i in resolution:
			var k := j*(resolution+1)+i
			var l := k+resolution+1
			ids.append_array(PackedInt32Array([k,l,k+1,k+1,l,l+1]))
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_INDEX]=ids
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{4.0:ids.slice(0,6)},Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	m.surface_set_name(0,"snow rock")
	m.set_meta("cell_tag",Vector2i(x,z))
	m.surface_set_material(0,material)
	# A second named surface preserves its own material, vertex array and
	# primitive metadata as well as the near/flat source collision faces.
	var second := BoxMesh.new()
	second.size=Vector3(.2,.2,.2)
	var second_arrays := second.get_mesh_arrays()
	var second_vertices: PackedVector3Array = second_arrays[Mesh.ARRAY_VERTEX]
	for idx in second_vertices.size():
		second_vertices[idx] += Vector3(float(x)*48.0+24.0,float(z)*3.0+2.0,float(z)*48.0+24.0)
	second_arrays[Mesh.ARRAY_VERTEX] = second_vertices
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,second_arrays)
	m.surface_set_name(1,"small test feature")
	var accent := StandardMaterial3D.new()
	accent.albedo_color=Color("#8e634c")
	accent.roughness=.68
	m.surface_set_material(1,accent)
	return m

func make_source() -> Resource:
	var s := SOURCE.new()
	s.w=145
	s.d=145
	s.step=2.0
	s.from=Vector2.ZERO
	s.h.resize(s.w*s.d)
	var snow := PackedFloat32Array()
	snow.resize(s.h.size())
	for k in s.h.size():
		var px := float(k%s.w)*s.step
		var pz := floorf(float(k)/s.w)*s.step
		s.h[k]=sin(px*.023)*4.0+cos(pz*.017)*6.0+pz*.0625
		snow[k]=float(k%5)*.2
	s.lies={"snow":snow}
	s.maps={"edge":PackedFloat32Array([.1,.4,.9])}
	s.order={"seed":23,"place":{"snow":.9}}
	s.strewn={"pine":[[Vector2i(1,2),PackedFloat32Array([0.,1.,2.,3.]),[Vector3(4,5,6)]]]}
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("#c0a58c")
	mat.roughness=.91
	var grad := Gradient.new()
	grad.colors=PackedColorArray([Color.RED,Color.BLUE])
	var tex := GradientTexture2D.new()
	tex.gradient=grad
	tex.width=32
	tex.height=32
	mat.albedo_texture=tex
	var ext_path := folder.path_join("source_material.res")
	check(ResourceSaver.save(mat,ext_path,ResourceSaver.FLAG_COMPRESS)==OK,"external material saved")
	mat = ResourceLoader.load(ext_path,"",ResourceLoader.CACHE_MODE_IGNORE) as StandardMaterial3D
	for iz in 6:
		for ix in 6:
			var near := _mesh(ix,iz,18,mat)
			var plain := _mesh(ix,iz,6,mat)
			s.cells.append([near,plain])
	s.notes={"open":PackedByteArray([0,1,3]),"mouths":_mesh(0,0,4,mat),"written":PackedFloat32Array([1,2,3])}
	return s

func _run() -> void:
	folder="user://land_cell_packs/qa_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	source_path=folder.path_join("author_source.res")
	out_path=folder.path_join("candidate")
	var baked := make_source()
	check(ResourceSaver.save(baked,source_path,ResourceSaver.FLAG_COMPRESS)==OK,"native same-layout source saved")
	baked=null
	var sha := FileAccess.get_sha256(source_path)
	var packer := PACK.new()
	check(not packer.pack(source_path,"0".repeat(64),out_path).ok,"wrong source hash fails closed")
	check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(out_path)),"bad hash creates no output")
	var start := Time.get_ticks_usec()
	var result := packer.pack(source_path,sha,out_path)
	print("AUTHOR_RESULT ",result)
	check(result.ok,"offline actual resource packs")
	if not result.ok:
		quit(1)
		return
	print("PACK_USEC ",Time.get_ticks_usec()-start)
	check(FileAccess.get_sha256(source_path)==sha,"authored source unchanged")
	check(not packer.pack(source_path,sha,out_path).ok,"existing output cannot be overwritten")
	check(not FileAccess.file_exists(source_path+".stream.res"),"no admission sidecar")
	var reader := PACK.new()
	start=Time.get_ticks_usec()
	check(reader.open_index(source_path,out_path),"lazy index native open")
	var index_usec := Time.get_ticks_usec()-start
	check(reader.read_cells==0 and reader.read_header==0,"index decodes no cell/header payload")
	check(reader.manifest.grid_keys.size()==36 and reader.manifest.rows.size()==36,"complete compact cell coverage")
	var detached_index := reader.manifest
	detached_index.rows[17].path = "tampered.res"
	check(reader.manifest.rows[17].path == "cell_00017.res","detached manifest snapshot cannot modify verified reader")
	check(reader.manifest.native_route_certificate==false and reader.manifest.admission_owner_verified==false,"no runtime route admission")
	var index_file := FileAccess.open(out_path.path_join(PACK.INDEX),FileAccess.READ)
	var index_bytes := index_file.get_length()
	index_file=null
	start=Time.get_ticks_usec()
	var pair := reader.load_cell(17)
	var one_usec := Time.get_ticks_usec()-start
	check(pair.size()==2 and reader.read_cells==1 and reader.read_header==0,"one pair only, no other payload reads")
	var chosen_bytes := int(reader.manifest.rows[17].size_bytes)
	check(reader.load_cell(-1).is_empty() and reader.load_cell(36).is_empty() and reader.read_cells==1,"out-of-range lookup refused")
	# Decode the source monolith separately solely for actual roundtrip compare.
	start=Time.get_ticks_usec()
	var original := ResourceLoader.load(source_path,"",ResourceLoader.CACHE_MODE_IGNORE)
	var whole_usec := Time.get_ticks_usec()-start
	check(packer.exact_mesh(original.cells[17][0],pair[0]) and packer.exact_mesh(original.cells[17][1],pair[1]),"exact native requested pair including materials, arrays and faces")
	var header := reader.load_header()
	check(reader.read_header==1 and reader.read_cells==1,"separate header loads no additional cell")
	for field in PACK.HEADER_FIELDS:
		check(packer._stored_equal(original.get(field),header[field]),"exact header "+field)
	var all_start:=Time.get_ticks_usec()
	var all_pairs: Array = []
	for i in 36:
		var loaded := reader.load_cell(i)
		check(loaded.size()==2 and reader.manifest.rows[i].shape_index == i,"ordered load "+str(i))
		if loaded.size()==2:
			check(packer.exact_mesh(original.cells[i][0],loaded[0]) and packer.exact_mesh(original.cells[i][1],loaded[1]),"exact full roundtrip "+str(i))
			var old_shape := ConcavePolygonShape3D.new()
			old_shape.set_faces(original.cells[i][0].get_faces())
			var new_shape := ConcavePolygonShape3D.new()
			new_shape.set_faces(loaded[0].get_faces())
			check(old_shape.get_faces()==new_shape.get_faces(),"exact near collision "+str(i))
		all_pairs.append(loaded)
	check(reader.read_cells==37,"actual requested pair read count")
	var total_pack_bytes := int(reader.manifest.header_size_bytes)+index_bytes
	for row in reader.manifest.rows:
		total_pack_bytes += int(row.size_bytes)
	print("PACK_STORAGE header ",reader.manifest.header_size_bytes," bytes; full independent package ",total_pack_bytes," bytes")
	print("LAZY native index ",index_usec,"us; one pair ",one_usec,"us; source monolith load ",whole_usec,"us; full verified sweep ",Time.get_ticks_usec()-all_start,"us; decoded file sizes: index ",index_bytes," bytes, one pair ",chosen_bytes," bytes, full source ",reader.manifest.source_size_bytes," bytes")
	# Corrupt one independent file; reader must not silently admit it.
	# A requested independent pack remains readable after an external source
	# material disappears; re-opening the index would fail certification.
	var external_path := folder.path_join("source_material.res")
	var hold_path := external_path + ".hold"
	check(DirAccess.rename_absolute(ProjectSettings.globalize_path(external_path),ProjectSettings.globalize_path(hold_path))==OK,"temporarily remove source material")
	check(reader.load_cell(7).size()==2,"cell pack independently decodes without source material")
	check(not PACK.new().open_index(source_path,out_path),"fresh index rejects missing external dependency")
	check(DirAccess.rename_absolute(ProjectSettings.globalize_path(hold_path),ProjectSettings.globalize_path(external_path))==OK,"restore source material")
	# Malformed index may not substitute duplicate paths or omit a source dependency.
	var index_path := out_path.path_join(PACK.INDEX)
	var original_index := FileAccess.get_file_as_bytes(index_path)
	var malformed := ResourceLoader.load(index_path,"",ResourceLoader.CACHE_MODE_IGNORE)
	var malformed_plan: Dictionary = malformed.get_meta("pack_index")
	malformed_plan.rows[2].path=malformed_plan.rows[3].path
	malformed.set_meta("pack_index",malformed_plan)
	check(ResourceSaver.save(malformed,index_path,ResourceSaver.FLAG_COMPRESS)==OK,"synthetic alias index created")
	check(not PACK.new().open_index(source_path,out_path),"duplicate/mismatched pack path rejected")
	var restore_index := FileAccess.open(index_path,FileAccess.WRITE)
	restore_index.store_buffer(original_index)
	restore_index=null
	malformed = ResourceLoader.load(index_path,"",ResourceLoader.CACHE_MODE_IGNORE)
	malformed_plan=malformed.get_meta("pack_index")
	malformed_plan.dependency_sha256={}
	malformed.set_meta("pack_index",malformed_plan)
	check(ResourceSaver.save(malformed,index_path,ResourceSaver.FLAG_COMPRESS)==OK,"synthetic incomplete dependency index created")
	check(not PACK.new().open_index(source_path,out_path),"omitted source dependency fingerprint rejected")
	restore_index=FileAccess.open(index_path,FileAccess.WRITE)
	restore_index.store_buffer(original_index)
	restore_index=null
	var damaged := out_path.path_join(reader.manifest.rows[5].path)
	var f := FileAccess.open(damaged,FileAccess.READ_WRITE)
	f.seek_end()
	f.store_8(0x7f)
	f=null
	check(reader.load_cell(5).is_empty(),"altered cell rejected by exact hash/size")
	check(reader.load_cell(6).size()==2,"unaffected neighbor remains independently loadable")
	# Source change must reject even index open before reading any payload.
	# Index open also refuses externally altered source material.
	var ext := folder.path_join("source_material.res")
	check(reader.manifest.dependency_sha256.has(ext),"external material hash present in index")
	var original_external := FileAccess.get_file_as_bytes(ext)
	var ef := FileAccess.open(ext,FileAccess.READ_WRITE)
	ef.seek_end()
	ef.store_8(0x66)
	ef=null
	var dep_stale := PACK.new()
	check(not dep_stale.open_index(source_path,out_path),"changed external material invalidates index")
	check(dep_stale.read_cells==0,"dependency mismatch decoded no cells")
	var restore := FileAccess.open(ext,FileAccess.WRITE)
	restore.store_buffer(original_external)
	restore=null
	var source_ok := PACK.new()
	check(source_ok.open_index(source_path,out_path),"restored dependency restores index verification")
	var source_original := FileAccess.get_file_as_bytes(source_path)
	var sf := FileAccess.open(source_path,FileAccess.READ_WRITE)
	sf.seek_end()
	sf.store_8(0x55)
	sf=null
	var stale := PACK.new()
	check(not stale.open_index(source_path,out_path),"stale source hash rejects index before payload")
	check(stale.read_cells==0 and stale.read_header==0,"failed stale open decoded no payload")
	var restore_source := FileAccess.open(source_path,FileAccess.WRITE)
	restore_source.store_buffer(source_original)
	restore_source=null
	check(FileAccess.get_sha256(source_path)==sha,"synthetic source restored after negative tests")
	print("BAKED CELL PACK QA ",passed,"/",passed+failed)
	quit(1 if failed else 0)
