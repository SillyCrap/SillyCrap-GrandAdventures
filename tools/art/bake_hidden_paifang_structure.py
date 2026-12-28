"""Create a visual-only GLB from the darker packed authoring master.
Original master unchanged. Only static physical architecture is exported;
portal plane, vfx, floor, fog and lights are excluded. Actual source
procedural albedo/normal/roughness are baked to a new nonoverlapping UV atlas.
Use: blender -b <dark master.blend> --python ... -- <out_dir> [resolution]
"""
import bpy, sys, pathlib, json, hashlib, time, array
from mathutils import Vector
argv=sys.argv[sys.argv.index("--")+1:]
out=pathlib.Path(argv[0]); out.mkdir(parents=True,exist_ok=True)
resolution=int(argv[1]) if len(argv)>1 else 4096
scene=bpy.context.scene
scene.render.engine="CYCLES"; scene.cycles.device="CPU"; scene.cycles.samples=8; scene.cycles.use_denoising=False
scene.render.bake.margin=8;scene.render.bake.use_clear=True
# Structural selection is identical to the previously native-tested geometry review,
# augmented with explicit exclusion of the darker master's volume objects.
keep=[]
for ob in list(scene.objects):
 if ob.type not in ("MESH","CURVE"): continue
 if ob.name.startswith(("Floating weathered","Neutral snow review","Weathered rubble review","Framed violet","Local rolling shadow")): continue
 names=[m.name for m in ob.data.materials if m]
 if any("lightning" in n.lower() or "spectral" in n.lower() or "core" in n.lower() for n in names): continue
 keep.append(ob)
print("selected",len(keep),"physical architecture objects",flush=True)
bpy.ops.object.select_all(action="DESELECT")
for ob in keep: ob.select_set(True)
bpy.context.view_layer.objects.active=keep[0]
bpy.ops.object.convert(target="MESH")
# Name source UV layer the same before joining; preserve actual original donor
# per-loop coordinates. Generated geometry with no UVs gets an inactive layer.
source_roof_objects=[]
for ob in bpy.context.selected_objects:
 if ob.type!="MESH": continue
 uv=ob.data.uv_layers
 if uv:
  uv[0].name="SourceUV"
  if "roof" in ob.name.lower(): source_roof_objects.append((ob.name,len(uv[0].data)))
 else:uv.new(name="SourceUV")
bpy.ops.object.join()
ob=bpy.context.object;ob.name="HiddenPaifang_StoneStructure"
bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
mesh=ob.data
mesh.uv_layers.new(name="BakeUV");mesh.uv_layers.active=mesh.uv_layers["BakeUV"];mesh.uv_layers["BakeUV"].active_render=True
# Bake UV never overwrites SourceUV; original source-packed masters are retained.
bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=1.15192,island_margin=.002,area_weight=.6,correct_aspect=True,scale_to_bounds=True)
bpy.ops.object.mode_set(mode="OBJECT")
print("atlas created",len(mesh.vertices),len(mesh.polygons),len(mesh.uv_layers["BakeUV"].data),flush=True)
materials=[m for m in mesh.materials if m]
# Keep original full geometry and real source material graphs on a separate
# working checkpoint, so partial bakes can be resumed if interrupted.
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(out/"GeometryAndUV-Working.blend"))
bake_specs=[("BaseColor","DIFFUSE","sRGB"),("Roughness","ROUGHNESS","Non-Color"),("Normal","NORMAL","Non-Color")]
images={}
for name,btype,color in bake_specs:
 path=out/("HiddenPaifang_"+name+".png")
 im=bpy.data.images.new("Bake_"+name,width=resolution,height=resolution,alpha=False,float_buffer=False)
 im.colorspace_settings.name=color
 targets=[]
 for mat in materials:
  node=mat.node_tree.nodes.new("ShaderNodeTexImage");node.image=im;node.name="BakeTarget_"+name
  for n in mat.node_tree.nodes:n.select=False
  node.select=True;mat.node_tree.nodes.active=node
  targets.append((mat,node))
 t=time.monotonic()
 args={"type":btype,"use_clear":True,"margin":8}
 if btype=="DIFFUSE":args["pass_filter"]={"COLOR"}
 if btype=="NORMAL":args.update(normal_space="TANGENT",normal_r="POS_X",normal_g="POS_Y",normal_b="POS_Z")
 bpy.ops.object.bake(**args)
 im.filepath_raw=str(path);im.file_format="PNG";im.save();im.pack()
 images[name]=im
 for mat,node in targets:mat.node_tree.nodes.remove(node)
 print("bake",name,"elapsed",round(time.monotonic()-t,2),"bytes",path.stat().st_size,flush=True)
# One standard glTF PBR material, embeds all maps. UV lookup is explicit.
mat=bpy.data.materials.new("HiddenPaifang_BakedStoneSnow");mat.use_nodes=True
n=mat.node_tree.nodes;l=mat.node_tree.links;n.clear()
p=n.new("ShaderNodeBsdfPrincipled");p.inputs["Metallic"].default_value=0.
o=n.new("ShaderNodeOutputMaterial");l.new(p.outputs["BSDF"],o.inputs["Surface"])
uv=n.new("ShaderNodeUVMap");uv.uv_map="BakeUV"
for name in images:
 tex=n.new("ShaderNodeTexImage");tex.image=images[name];tex.label=name;l.new(uv.outputs["UV"],tex.inputs["Vector"])
 if name=="BaseColor":l.new(tex.outputs["Color"],p.inputs["Base Color"])
 elif name=="Roughness":l.new(tex.outputs["Color"],p.inputs["Roughness"])
 else:
  normal=n.new("ShaderNodeNormalMap");normal.uv_map="BakeUV";l.new(tex.outputs["Color"],normal.inputs["Color"]);l.new(normal.outputs["Normal"],p.inputs["Normal"])
ob.data.materials.clear();ob.data.materials.append(mat)
for f in ob.data.polygons:f.material_index=0
# Keep both UV sets; glTF/Godot standard PBR expects the primary atlas at TEXCOORD_0.
old=mesh.uv_layers["SourceUV"];coords=array.array("f",[0.0])*(len(mesh.loops)*2);old.data.foreach_get("uv",coords)
mesh.uv_layers.remove(old);src=mesh.uv_layers.new(name="SourceUV");src.data.foreach_set("uv",coords)
mesh.uv_layers.active=mesh.uv_layers["BakeUV"];mesh.uv_layers["BakeUV"].active_render=True
assert [u.name for u in mesh.uv_layers]==["BakeUV","SourceUV"]
# Keep both UV sets and source geometry on export. BakeUV is the primary UV.
glb=out/"HiddenPaifang_StoneStructure.glb"
bpy.ops.export_scene.gltf(filepath=str(glb),export_format="GLB",use_selection=True,export_materials="EXPORT",export_animations=False,export_texcoords=True,export_normals=True,export_tangents=True)
world=[ob.matrix_world@Vector(v) for v in ob.bound_box]
report={"scope":"Visual-only static structure; no VFX/placement/activation or production collision", "resolution":resolution,"vertices":len(mesh.vertices),"polygons":len(mesh.polygons),"source_uv_roof_objects":source_roof_objects,"uv_layers":[x.name for x in mesh.uv_layers],"bounds_min_m":[min(v[k] for v in world) for k in range(3)],"bounds_max_m":[max(v[k] for v in world) for k in range(3)],"sha256":{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in [glb,*out.glob("HiddenPaifang_*.png")]}}
(out/"bake-report.json").write_text(json.dumps(report,indent=2)+"\n")
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(out/"HiddenPaifang_BakedReview.blend"))
print(json.dumps(report),flush=True)
