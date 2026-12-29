extends Node3D
## Deterministic, bounded, original-geometry breakaway for a copied local
## mirror building only. No game-world damage, player damage, networking,
## capture or persistent destruction. Future host combat must own invocation.
const LIFE:=4.6
var pieces:Array[MeshInstance3D]=[]
var bases:Array[Transform3D]=[]
var velocities:Array[Vector3]=[]
var age:=0.
var source_triangles:=0
var fragment_triangles:=0

func prepare(source:Node3D)->bool:
	if not is_instance_valid(source) or not source.is_inside_tree():return false
	var near=source.get_node_or_null("Near") as MeshInstance3D
	if near==null or not near.mesh is ArrayMesh:return false
	var original=near.mesh
	var pivot=original.get_aabb().get_center()
	# Four fragment regions of actual source triangles. No box substitutes.
	for id in 4:
		var out=ArrayMesh.new()
		var at=pivot+Vector3(-.8 if id&1==0 else .8,0.,-.8 if id&2==0 else .8)
		for si in original.get_surface_count():
			if original.surface_get_primitive_type(si)!=Mesh.PRIMITIVE_TRIANGLES:continue
			var arr=original.surface_get_arrays(si)
			var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var inds:PackedInt32Array=arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
			if inds.is_empty():
				inds.resize(verts.size())
				for i in inds.size():inds[i]=i
			if id==0:source_triangles+=inds.size()/3
			var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
			var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
			var uv2:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2]!=null else PackedVector2Array()
			var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR]!=null else PackedColorArray()
			var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var count=0
			for i in range(0,inds.size()-2,3):
				var mid=(verts[inds[i]]+verts[inds[i+1]]+verts[inds[i+2]])/3.
				var chosen=int(mid.x>=pivot.x)+int(mid.z>=pivot.z)*2
				if chosen!=id:continue
				for j in 3:
					var v=inds[i+j]
					if not normals.is_empty():st.set_normal(normals[v])
					if not uv.is_empty():st.set_uv(uv[v])
					if not uv2.is_empty():st.set_uv2(uv2[v])
					if not colors.is_empty():st.set_color(colors[v])
					st.add_vertex(verts[v]-at)
				count+=1
			if count==0:continue
			fragment_triangles+=count
			st.index();st.commit(out);out.surface_set_material(out.get_surface_count()-1,original.surface_get_material(si))
		if out.get_surface_count()==0:continue
		var n=MeshInstance3D.new();n.name="OriginalBuildingFragment%d"%id;n.mesh=out
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var basis=source.transform*near.transform*Transform3D(Basis.IDENTITY,at)
		n.transform=basis;pieces.append(n);bases.append(basis)
		velocities.append(source.basis*Vector3(-1.5 if id&1==0 else 1.5,2.8+float(id)*.4,-1.3 if id&2==0 else 1.3))
		add_child(n)
	if pieces.size()!=4 or source_triangles!=fragment_triangles:return false
	return true

func _process(dt:float)->void:
	age=minf(LIFE,age+dt)
	for i in pieces.size():
		var t=age
		var n=pieces[i]
		var pos=bases[i].origin+velocities[i]*t+Vector3.DOWN*2.2*t*t
		var spin=Basis.from_euler(Vector3(.3,-.18,.25)*t*float(1 if i%2==0 else -1))
		n.transform=Transform3D(bases[i].basis*spin,pos)
		# Shrink after the visible collapse, not physical debris traps.
		n.scale*=1.-smoothstep(LIFE-.7,LIFE,t)
	if age>=LIFE:queue_free()
