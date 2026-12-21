"""Bake portable beveled title lettering. Run with Blender --background --python."""
import base64, bpy, math, os, re, struct, sys, zlib
from pathlib import Path
FONT = Path("/usr/share/fonts/truetype/artifacts/montserrat/Montserrat_700Bold.ttf")
if "--" in sys.argv:
    FONT = Path(sys.argv[sys.argv.index("--")+1])
if not FONT.is_file():
    raise RuntimeError("Pass the unmodified OFL Montserrat Bold TTF after --")
bpy.ops.wm.read_factory_settings(use_empty=True)
text = bpy.data.curves.new("Summit wordmark", "FONT")
lower = os.environ.get("TITLE_BAKE_LOWER") == "1"
text.body = "GRAND ADVENTURES" if lower else "STIFFLES & LARRY"
text.font = bpy.data.fonts.load(str(FONT))
text.align_x = "CENTER"
text.space_character = 1.20 if lower else 1.16
text.size = 1.0
text.extrude = .19
text.bevel_depth = .026 if lower else .037
text.bevel_resolution = 2
text.resolution_u = 4
text.fill_mode = 'BOTH'
obj = bpy.data.objects.new("Summit wordmark", text)
bpy.context.collection.objects.link(obj)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.convert(target='MESH')
m = obj.data
m.calc_loop_triangles()
mins = [min(v.co[i] for v in m.vertices) for i in range(3)]
maxs = [max(v.co[i] for v in m.vertices) for i in range(3)]
sx, sy, sz = ((6.70 if lower else 6.65)/(maxs[0]-mins[0]), (.62 if lower else .90)/(maxs[1]-mins[1]), (.49 if lower else .82)/(maxs[2]-mins[2]))
cx, cz = ((mins[0]+maxs[0])/2, (mins[2]+maxs[2])/2)
keys = {}
vertices, surfaces = [], [[],[],[]]
for tri in m.loop_triangles:
    # Godot's front face winding is clockwise in view space.
    cap = abs(tri.normal.z) > .999
    side = abs(tri.normal.z) < .075
    material = 0 if cap else (2 if side else 1)
    for li in reversed(list(tri.loops)):
        q=m.vertices[m.loops[li].vertex_index].co
        n=tri.normal if material == 0 else m.corner_normals[li].vector
        pos=((q.x-cx)*sx,(q.y-mins[1])*sy,(q.z-cz)*sz)
        transform_normal=(n.x/sx,n.y/sy,n.z/sz)
        magn=math.sqrt(sum(v*v for v in transform_normal))
        quant = tuple(int(round(a*4000)) for a in pos) + tuple(int(round(a/magn*32767)) for a in transform_normal)
        slot=keys.get(quant)
        if slot is None:
            slot=keys[quant]=len(vertices)
            vertices.append(quant)
        surfaces[material].append(slot)
assert len(vertices) < 65536
parts=[struct.pack("<4I",len(vertices),*[len(i) for i in surfaces])]
parts += [struct.pack("<6h",*v) for v in vertices]
parts += [struct.pack(f"<{len(ids)}H",*ids) for ids in surfaces]
buf=b"".join(parts)
payload=base64.b64encode(zlib.compress(buf,9)).decode()
header='''extends RefCounted
## Normalized Montserrat Bold summit wordmark with true bevels.
## Baked contours only: no runtime font, no bitmap. Regenerator: tools/title/bake_summit_wordmark.py.
## Montserrat is distributed under the SIL Open Font License 1.1.
'''
source=header + f"const MESH_BYTES := {len(buf)}\nconst DATA: Array[String] = [\n" + ''.join(f'\t"{r}",\n' for r in re.findall(r'.{1,110}',payload))+'\n]\n\n'
source+="""
static func make() -> ArrayMesh:
	var d := Marshalls.base64_to_raw("".join(DATA)).decompress(MESH_BYTES,FileAccess.COMPRESSION_DEFLATE)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var count := d.decode_u32(0)
	vertices.resize(count)
	normals.resize(count)
	var o := 16
	for i in count:
		vertices[i] = Vector3(d.decode_s16(o),d.decode_s16(o+2),d.decode_s16(o+4))/4000.
		normals[i] = Vector3(d.decode_s16(o+6),d.decode_s16(o+8),d.decode_s16(o+10)).normalized()
		o += 12
	var mesh := ArrayMesh.new()
	for surface in 3:
		count = d.decode_u32((surface+1)*4)
		var indices := PackedInt32Array()
		indices.resize(count)
		for i in count:
			indices[i] = d.decode_u16(o)
			o += 2
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vertices
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh
"""
Path("scripts/title_lower_wordmark.gd" if lower else "scripts/title_beveled_wordmark.gd").write_text(source)
print(f"TITLE WORDMARK: {len(vertices)} vertices, {[len(x)//3 for x in surfaces]} face/bevel/side triangles; generated {len(source)} bytes")
