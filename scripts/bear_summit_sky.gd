extends Node3D
## Summit wildlife is only scenery: no actors, ferry logic, storm hooks, contacts,
## particles, or shadow casters. Local, shared world-space paths leave both views free.
##
## The distant dolphin is a compact silhouette baked from the shipped
## dolphin_seraphic.glb (not a second rig, texture set, or runtime import).
## The penguins reuse SkyLife's existing low-poly Walter and flipper material.

const DOLPHINS := 2
const WALTERS := 5
const DOLPHIN_BOX := AABB(Vector3(-397.0,135.0,-390.0),Vector3(698.0,92.0,362.0))
const WALTER_BOX := AABB(Vector3(-330.0,110.0,-300.0),Vector3(564.0,62.0,252.0))

var _dolphins: MultiMeshInstance3D
var _walters: MultiMeshInstance3D
var _clock := 0.0
static var _serial_lod: ArrayMesh


static func attach(summit_root: Node3D) -> Node3D:
	var sky := new()
	sky.name = "BearSummitSkyWildlife"
	summit_root.add_child(sky)
	return sky


func _ready() -> void:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DOLPHIN_SKIN
	m.shader = sh
	_dolphins = _flock("GlacierDolphinPair", _dolphin_lod(), DOLPHINS, m, DOLPHIN_BOX)
	_walters = _flock("WinterWalters", SkyLife.penguin_mesh(), WALTERS, SkyLife.bird_material(), WALTER_BOX)
	for i in DOLPHINS:
		_dolphins.multimesh.set_instance_custom_data(i,Color(0.29+i*0.47,1.0-i*0.13,0,0))
	for i in WALTERS:
		_walters.multimesh.set_instance_custom_data(i,Color(fposmod(0.19+i*0.273,1.0),0.66+i*0.07,0,0))
	_place()


func _flock(label: String, mesh: Mesh, count: int, mat: Material, bound: AABB) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = count
	var inst := MultiMeshInstance3D.new()
	inst.name = label
	inst.multimesh = batch
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.custom_aabb = bound
	add_child(inst)
	return inst


func _process(dt: float) -> void:
	# Only seven small transforms per frame, no per-camera simulation.
	_clock += dt
	_place()


static func dolphin_course(a: float, i: int) -> Vector3:
	var lateral := sin(a)
	# Stretch only the distant western flank toward the Watch Terrace sight line.
	var west := smoothstep(0.17,0.94,-lateral)
	return Vector3(225.0*lateral-100.0*west,174.0+14.0*sin(a+0.60)+float(i)*12.0,
		-268.0-68.0*cos(a)+160.0*west)


static func walter_course(a: float) -> Vector3:
	var lateral := sin(a)
	var west := smoothstep(0.17,0.94,-lateral)
	return Vector3(181.0*lateral-105.0*west,129.0+8.0*sin(a+0.85),-220.0-43.0*cos(a)+101.0*west)


static func dolphin_xform(clock: float, i: int) -> Transform3D:
	var a := fposmod(clock*0.040+0.31,TAU)-float(i)*0.205
	var p := dolphin_course(a,i)
	var fwd := (dolphin_course(a+0.003,i)-p).normalized()
	p += fwd.cross(Vector3.UP)*float(i)*28.0
	var bank := -0.15-0.085*sin(a*2.0)
	var course := Basis.looking_at(fwd,Vector3.UP).rotated(fwd,bank)
	# The original Seraphic nose is +Z, not the proxy's negative Z.
	var orientation := course * Basis(Vector3.UP,PI)
	return Transform3D(orientation.scaled(Vector3.ONE*(22.0-float(i)*2.4)),p)


static func walter_leader(clock: float) -> Transform3D:
	var a := fposmod(-clock*0.046+2.10,TAU)
	var p := walter_course(a)
	var fwd := (walter_course(a-0.005)-p).normalized()
	return Transform3D(Basis.looking_at(fwd,Vector3.UP).rotated(fwd,0.13+0.045*sin(a*2.0)),p)


static func walter_xform(lead: Transform3D, clock: float, i: int) -> Transform3D:
	# Offset direction, rhythm and height keep the chevron distinct. Widen the
	# rows more than the town flock so silhouettes don't overlap at distance.
	var row := float((i+1)>>1)
	var side := 0.0 if i==0 else (1.0 if i%2==1 else -1.0)
	var p := lead.origin+lead.basis.z*row*6.2+lead.basis.x*row*side*5.4
	p.y += sin(clock*0.73+i*1.17)*0.66-row*1.24
	return Transform3D(lead.basis.scaled(Vector3.ONE*(4.1-float(i)*0.15)),p)


func _place() -> void:
	for i in DOLPHINS:
		_dolphins.multimesh.set_instance_transform(i,dolphin_xform(_clock,i))
	var lead := walter_leader(_clock)
	for i in WALTERS:
		_walters.multimesh.set_instance_transform(i,walter_xform(lead,_clock,i))


static func _dolphin_lod() -> ArrayMesh:
	if _serial_lod != null:
		return _serial_lod
	var bytes := Marshalls.base64_to_raw(DOLPHIN_BAKE).decompress(BAKE_BYTES,FileAccess.COMPRESSION_DEFLATE)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	vertices.resize(BAKE_VERTICES)
	normals.resize(BAKE_VERTICES)
	indices.resize(BAKE_TRIANGLES*3)
	for i in BAKE_VERTICES:
		var byte := i*12
		vertices[i] = Vector3(bytes.decode_s16(byte),bytes.decode_s16(byte+2),bytes.decode_s16(byte+4))/32700.0
		vertices[i].y -= 0.43
		normals[i] = (Vector3(bytes.decode_s16(byte+6),bytes.decode_s16(byte+8),bytes.decode_s16(byte+10))/32700.0).normalized()
	for i in BAKE_TRIANGLES*3:
		indices[i] = bytes.decode_u16(12*BAKE_VERTICES+i*2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	_serial_lod = ArrayMesh.new()
	_serial_lod.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return _serial_lod


const DOLPHIN_SKIN := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
varying float skin_t;
varying float wing;
varying float dist;
void vertex() {
	wing=smoothstep(0.16, 0.73, abs(VERTEX.x));
	float phase=INSTANCE_CUSTOM.x*6.283;
	float beat=sin(TIME*1.28+phase);
	// Slow bank-and-glide cadence, with flex concentrated towards the wing tips.
	float wave=(beat+0.20*sin(TIME*2.56+phase))*0.16;
	float x=VERTEX.x;
	VERTEX.y += wave*wing*wing*x*sign(x);
	NORMAL=normalize(NORMAL-vec3(wave*wing*x*1.9,0.0,0.0));
	skin_t=VERTEX.y;
	dist=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
}
void fragment() {
	vec3 dorsal=vec3(0.16,0.31,0.45);
	vec3 belly=vec3(0.59,0.69,0.70);
	vec3 body=mix(belly,dorsal,smoothstep(-0.32,0.20,skin_t));
	body=mix(body,vec3(0.42,0.58,0.69),wing*0.27);
	ALBEDO=mix(body,vec3(0.63,0.71,0.76),smoothstep(105.0,450.0,dist)*0.24);
	ROUGHNESS=0.87;
}
"""

const BAKE_VERTICES := 734
const BAKE_TRIANGLES := 2088
const BAKE_BYTES := 21336
const DOLPHIN_BAKE := (
	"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" +
	"O76p1UieuztKOvngsc4H7tbDdUUmITW+wp2/XK42FJ/YPSrM26NT1S9Qon3DR5lSuVMds0JcpZZeKTbd5Hew02XGt8GB7SVGz+Qvd8SrZUrKuH" +
	"bHKlee6lD3TKv5+DAzUuRDWEfQtDBevCLdJNuo1VnrXlPZczTCU71aqPObh2v17wvj85/dc+nc7ehE7vx4rvhg5ZzORzPvijy49C1UQ+FbR5Tj" +
	"PjIYNi/bRbG345Hzncbmtlv1WhtjOvXchonDp1MyFiuSOw9btn6vGtGmJpym2mURVMxTr1ix5MPngK4jYWMErR6O8wzOvdD53tKxSi9J9qtc8f" +
	"euSqcMmpXhbNOm+LvT2aq+6tjnT8kb6bbuU17RqgJZ3ROm+v3o/O6mTP+bdLYyPMaQ3Jus9cVudOKUrFMxXSFeIXU6TGlJuKVet4rzqsY8/Yhz" +
	"l26M6wuZ9Uy65ddizXcr4rvOWd2sOjNX10bng0BjtOPxr2UXPSS3nO/o1re1rH5puXNw7M4vXTpuuo2f7Ap0eg6G9gwEXqTDH0oltm7T6nGxda" +
	"5e1j6xumfjjN53tsd/z7x6/EJgeUl/qk+qUG+OS37k9Ut9V8I30c7X+8N+uT3veTXbsqsjs95Z2yGxT3E27+/kC2ljfLMndK8POdjamJU57Wpx" +
	"Trf8HAuRMU/2Jibworq/OG5pXKSXk9wsOHKgIOST9C8BHwPvrbf/VprkuEbfyY8pVxvqs4q4KhTWdfhR7d7jAyHG9oHndgvq3jKMpl+MfoSMUC" +
	"v7rpF8pl8wqkXokvKUxI22dUPLfX/K1rzSiBB1WNN/1r2eJ170JDrKXmp4ysSNfo9EEte6U6sBgzAtXnfPCrf0/W/6ZWauZMpp+lL5owQHlCen" +
	"CeSfLJv2SsJmQH/WWsmX6v7pR8cvH8icbC9YscPQQl08YviN3xWWRfUPkHsd/TrTC4Zvnh/RtezixwGNGffZPMEVXy5tbuhvnyZIwvaYFCiPvD" +
	"VgHSQoe295h+I4PZ1hqTkmYjrqbcHtwR39U4xPO1HPOrPVoYqDFUFnZc+bu1jNinEenjCrslGizNtp/ZHegZFeF2j8Tep2+/q3QYs59kJ3/lsy" +
	"9Pmw2GCyu47AkaR9kvk2XQN7Zwt2dhzfK9qU+33QwjuGHO3Nepu1VH747Gz11uKmA8v3ljoOPQycM6zc9kL9/SapofPB3yRT5A8uPmI2jRcxO+" +
	"fvpSa3xqUbP/HcJ43mjQ/UeL34mgZ1mGJRO2ZowvI5Ex1ZkFcemy5utaj7xTXxj/7rGzy90o2Uz3UMr48YLeLc+bVibMpEauV2suG+4ttkx8oi" +
	"NsPbhFgbXJGUWuFNrs34WPdH3MREO30z5YU/638qdClVuuH0sLzvxFF3/kWviDacxWJnX2n/LHZ6jX5nlMARMy+H6Mluz0YE3R7+Et4pdMV/aJ" +
	"LPg930aISO6OXPn6JGu/3jhQWekI0cDJlkMd+EPZid2mFx+IZL3XcVgYGQ80yt00p41PqUfyqmnsG6lRElaouD2GyvNWSOVu3Z+X4d7HdoQ0+e" +
	"xMakqnzKK5q9s2NP0o7+qudWbHV4bOtejV3JVb8seZdD63t2XVK+senNFN670JKeK2K7VfJWp/GaJw3xeoc0lha/zhkoDDVnK31Sq1iE5fDhaU" +
	"pkXHfF4T1eKTxzZ6lG36H488MhagKTfF3l84dyBwPXmdFMhXXSiYJC699KbKXJDg7Tjsgrh9HpKUOnx157u3R4zNP3GYaCJcEt0r3/tO/ePVAq" +
	"sMwnXWTXwPxU47oZIlWzKntE4rvdn/9NFzf01FFO9I6dmTOhW+SXUzM5NSE7aqzTN7G50/t5icn6Y7fXZwlG+RQKjpZqUgrYqCbcazvit+Xh2Z" +
	"Xyjz6LRLmkNuwL2TbDT2GniK1dXG3DsqH3ZYMuIqW2cX/GhKh8H8zyF5/r3NRw6tuL/M/7RcXTgkOGXy8eZdyl6iCyyqaoosZK6sBG3VAJVXeN" +
	"YUlXdX+XyZkKgR7vqkv9/4Vvkf4jutV2R7XI85Y9fxX6R7Q7HJJbsnCdMRu3QyLDo6b+TdCNsCfUTfxfQJXg4wWlz1NrnMT3hw0JbTWrXlw+Yk" +
	"jUwqdQYI2l2d5zlb3iGVN3CyxpMRN5tH5Y/Nz0j0I5S5SlhcxMJHf7DAqbmazcKaNaJP4mOE7yyXSd6ZF6neLJ1hP/fA5sm32z+7x0n46f/tC0" +
	"n7c9XLKlq51baX10po+SzAgpD9cQtfJ8x/nuYzslqn3LBMclK33pkbku4eqa1/BC5tzo0JQg8WyPp3+2sQV7ah2DJLY61zb+NHWau7twurjolK" +
	"VCNuK6pbu27pWY7v1KNsPHd86lSm3JIr+N/67a9MTt1Y2UvO0x8l/kXIFXbcZHpZPUs2QejunqFEs5Jamu3in971u55IuVQjK6fo4CXYtUewWt" +
	"GyR/e4T8U59j8mb9oy7JYHUx6cKVoWN8pVdJ/vS4NzSovDpHIzxCZpLPu7//Fp+w7B9+I9WiXi15tLjsTfKBi1J/nGNGvRmnskJCJUVSdWrIsO" +
	"nl4LPrJO2l25zS1G6mptGo+lXSfq4Dw4rd+gOGaz9INnl21NA7gbGTa3bLymgmSUvJ67b8Wm0iPd45dNTpheW2ia3PZM46umjesv3yQWruLukI" +
	"F4vRVjMtfZ4bbZaxsjZr7gjxu/nptZTkh0mJJFJp86qYeh8ZD/sHI8VTi0UNlP1lvtg5a+4pnbXspMpk6fKRv8WXmEy4Lp21WGaB3QHN8V9Ph1" +
	"n7zpFd53R2pNWKOO0tqi9ldjgoKJ1ZMqp4r0q/0nG7Ub3PEx44vWmZrmBpd3n4zMJL0op2C2V22ilqjrSaEJ9aOkP2yOhVElfj1H7aPT4mWzV6" +
	"osTkxaNf5gg8llV1PNI4TuzdoNdaqRFRmh/E807H90Zd+S272ia7q3i1aPVU3g6532MUJWR5U6St1+9ViLFcNnCyxe3s4OUdCl1O1sPGlrNfd8" +
	"aoywdYWstv7DcwuLdCXP7jWBuJX2If6io2HJJ3tn7ZZp+3U+3FSRUFH+tj/a9aglJ2VE3Qao7yFK398i/KbFKYYojxrEHHyPCcQ2Sq/EGbU+2j" +
	"7u886KqwRf67tpuEk3SDWtqmYvnt465LFAnaixWtU1QgNjmiU1f2f5nYm6M4zXLm8LWKsdWvVixTmKDrKalc+SehyUpNscDsnMJXg+634xOeyo" +
	"83PyM/3739d3HsPoUg+/mNJxP1HDf0LFZ8bGLPO2T62vJqrIcSc55R/yJu9dC+yZ0KabZiDebGi7Irsl2VQs3v9eVvOEO+10xWnGWxl64wDaw2" +
	"3DVK6YRLXc2UpP/+Ln+urqhooyuZl9PzbPoUfaXztsLCuivDdUJF6xWcnKdXLHb1FTi+b4bCGQuVBj2r7/u7Py9Xumw2RSQsctfXU7dDlEYZ/h" +
	"BeGlqcGT9cpSBnodH2dJdVQZhEuGKORWPHyWnXg5yNTijGmmewrYsT9FLLPyvO1xkj7W+U8eR+9FjleMv+f8pSZnmB0ccUO213109cuJn8cLim" +
	"OGybVv9xZZNgu/ZuxQOmQoLFGWX5NxvKFDNNLwzHrchUidd+orTASIaXY2Uy0mThe8UaW4n6NRZaxosOmSl12kwWFE4W6er/lK5UaOHTWWp4qO" +
	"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"
)
