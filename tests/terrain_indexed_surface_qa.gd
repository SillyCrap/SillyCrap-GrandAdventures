extends SceneTree
## Terrain-only, same grid dimensions and cell splitter as the full mountain.
## Authored terrain world assembly and route/collider are separate QA.
var passed:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,desc:String):
	if ok:passed+=1;print("PASS ",desc)
	else:failed+=1;push_error(desc)
func run():
	var terrain=load("res://scripts/terrain.gd")
	var v:=PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.BACK,Vector3(1,0,1),Vector3(2,0,0)])
	var color:=PackedColorArray([Color.RED,Color.GREEN,Color.BLUE,Color.WHITE,Color.BLACK])
	var ii:=PackedInt32Array([0,1,2,1,3,2])
	var a=terrain._indexed_render_arrays(v,color,ii)
	check(a[Mesh.ARRAY_VERTEX]==v and a[Mesh.ARRAY_COLOR]==color and a[Mesh.ARRAY_INDEX]==ii,"Indexed positions, palette and triangle winding unchanged")
	check(a[Mesh.ARRAY_NORMAL]==PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP]),"Clockwise land faces and unused cave sample have valid upward normals")
	var rw:int=int((terrain.X1-terrain.X0)/terrain.STEP)*terrain.SUB+1
	var rd:int=int((terrain.Z1-terrain.Z0)/terrain.STEP)*terrain.SUB+1
	var vs:=PackedVector3Array();vs.resize(rw*rd)
	var cs:=PackedColorArray();cs.resize(vs.size())
	var ix:=PackedInt32Array();ix.resize((rw-1)*(rd-1)*6);var cursor:=0
	for j in rd:
		for i in rw:
			var x:float=terrain.X0+i*terrain.STEP/terrain.SUB
			var z:float=terrain.Z0+j*terrain.STEP/terrain.SUB
			var at:int=j*rw+i
			vs[at]=Vector3(x,8.*sin(x*.026)*cos(z*.022),z)
			cs[at]=Color(.1+.2*absf(sin(x*.1)),0.,.3,.5)
	for j in rd-1:
		for i in rw-1:
			# Representative omitted land/cave holes exercise the same sparse topology.
			if i>=40 and i<82 and j>=50 and j<120:continue
			var at:int=j*rw+i
			ix[cursor]=at;ix[cursor+1]=at+1;ix[cursor+2]=at+rw
			ix[cursor+3]=at+1;ix[cursor+4]=at+rw+1;ix[cursor+5]=at+rw
			cursor+=6
	ix.resize(cursor)
	var before:=Time.get_ticks_usec()
	var source=terrain._indexed_render_arrays(vs,cs,ix)
	var elapsed:=float(Time.get_ticks_usec()-before)/1000.
	check(vs.size()==85705 and (vs.size()%3)!=0 and ix.size()%3==0,"Actual terrain grid size is not a multiple of three, valid indices are")
	check(source[Mesh.ARRAY_VERTEX]==vs and source[Mesh.ARRAY_COLOR]==cs and source[Mesh.ARRAY_INDEX]==ix,"Full-size authored-format grid retains every vertex, index and color")
	var valid:=true
	for normal in source[Mesh.ARRAY_NORMAL]:
		if not normal.is_finite() or absf(normal.length()-1.)>.00005 or normal.y<.5:valid=false;break
	check(valid and source[Mesh.ARRAY_NORMAL].size()==vs.size(),"Full indexed surface has finite normalized smooth normals")
	var cells:Array=terrain._split_render_surface(source)
	var total:=0;var duplicates:=0;var seam_ok:=true
	var seam:Dictionary={}
	for mesh in cells:
		var cell:Array=mesh.surface_get_arrays(0)
		total+=cell[Mesh.ARRAY_INDEX].size()
		var cp:PackedVector3Array=cell[Mesh.ARRAY_VERTEX]
		var cn:PackedVector3Array=cell[Mesh.ARRAY_NORMAL]
		if cp.size()!=cn.size():seam_ok=false
		for i in cp.size():
			if seam.has(cp[i]):
				duplicates+=1
				if seam[cp[i]].dot(cn[i])<.9999:seam_ok=false
			else:seam[cp[i]]=cn[i]
	check(cells.size()>20 and total==ix.size(),"Full-size cell splitter retains every triangle; no giant mesh fallback")
	check(seam_ok and duplicates>0,"Cell borders duplicate the same smooth normal rather than creating seams")
	if "--actual-terrain" in OS.get_cmdline_user_args():
		# Real _make path and authored lower/bog/cave masks, with only a
		# terrain floor fixture rather than an entire assembled level.
		var mountain=terrain.new()
		mountain.floors=[[-18.0,-14.0,18.0,16.0,0.0],[-14.0,-92.0,14.0,-44.0,8.4],[-12.0,-190.0,12.0,-166.0,13.0]]
		mountain.noise=FastNoiseLite.new();mountain.noise.seed=9;mountain.noise.frequency=.018;mountain.noise.fractal_octaves=4
		var started:=Time.get_ticks_usec()
		var data:Array=mountain._make()
		var real_surface:Array=data[0]
		if real_surface.is_empty():
			check(data[4].size()==85705 and terrain.SET_IN.back().there(),"Actual baked lower mountain skips redundant hidden render field but keeps visual grid")
			var all_masked:=true
			for j in rd-1:
				for i in rw-1:
					if terrain.set_in(terrain.X0+(i+.5)*terrain.STEP/terrain.SUB,terrain.Z0+(j+.5)*terrain.STEP/terrain.SUB)==null:all_masked=false;break
				if not all_masked:break
			check(all_masked,"No visible terrain face was omitted; every old cell is covered by baked replacement")
		else:
			var real_cells:Array=terrain._split_render_surface(real_surface)
			var real_total:=0
			for cell in real_cells:real_total+=cell.surface_get_array_index_len(0)
			check(real_surface[Mesh.ARRAY_VERTEX]==data[4] and real_surface[Mesh.ARRAY_NORMAL].size()==data[4].size(),"Actual terrain method retains authored source grid and valid normals")
			check(real_cells.size()>1 and real_total==real_surface[Mesh.ARRAY_INDEX].size(),"Actual masked terrain partitions without a single mesh fallback")
		check(data[1].size()==data[2]*data[3],"Heightfield collision dimensions unchanged")
		print("ACTUAL TERRAIN render field empty=",real_surface.is_empty()," elapsed_ms=",float(Time.get_ticks_usec()-started)/1000.)
		mountain.free()
	var painted=load("res://scripts/visual/painted_mesh.gd")
	var empty=painted.new().finish()
	check(empty!=null and empty.get_surface_count()==0,"Empty scenic trim batch is safe without invalid surface write")
	var solid=painted.new();solid.box(Vector3.ZERO,Vector3.ONE,Color.RED)
	var mesh=solid.finish()
	check(mesh.get_surface_count()==1 and mesh.surface_get_material(0)!=null,"Nonempty painted trim keeps exactly its material")
	print("TERRAIN INDEXED ",passed,"/",passed+failed," cells=",cells.size()," indices=",total," normal_ms=",elapsed)
	quit(1 if failed else 0)
