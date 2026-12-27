extends Node
## Local opt-in experiment. Does not configure Godot graphics or live frames.
signal changed
const PROTOCOL:=1
const MAX_REPLY:=65536
const MAX_SECONDS:=45.
# Fixed installed files only. Do not launch a sidecar or accept assets
# from an arbitrary user-selected executable or response path.
const INSTALL_FILES:={
 "assets/capture_00.bin": [
  180000,
  "cc384cadb9fe0694143071bde90db720a35de031ab23875d899e5bce7757c10e"
 ],
 "assets/capture_01.bin": [
  180000,
  "87b2c245f07ddb932783a7629fff515339a18fb234bf90ebdfe7b26304af8d53"
 ],
 "assets/capture_02.bin": [
  180000,
  "7757d50bd93f8fa6a7834c4b5727e3c69ba3dc641dced5330500f85cf57a874c"
 ],
 "assets/capture_03.bin": [
  180000,
  "24de17e048b1804fc94144e45a9e70d005423865264da78450fdf7bc5f4a79db"
 ],
 "assets/capture_04.bin": [
  180000,
  "9b16ce1f3c0d9bf1c1c08646b9de18bf97c874b131bb8064fb9ed6756391ce55"
 ],
 "assets/capture_05.bin": [
  180000,
  "97fe3623ee3e122f1f78f130dfa7f331396422d3ec89910360e1bd128b234849"
 ],
 "assets/capture_06.bin": [
  180000,
  "d178ad9b4c106c604f637884194efc5b3e5885f14d4b024d02fb96efa5bbb7ff"
 ],
 "assets/capture_07.bin": [
  177826,
  "4caeed2e46a45293c38a51b9b960d0bdde6abde63d9c9da5f51efbd1c1d3287e"
 ],
 "assets/capture_meta.json": [
  355,
  "b70e264af50be75888fbd5b0e1d6d247ecfbc0fca12a30abf5b9024cd8460029"
 ],
 "assets/weights.npz": [
  12139,
  "47f325b783f17b6dd95400ef9f5f2e665b3f50b2a01d4db72c52722fafefded5"
 ],
 "sidecar/backend.py": [
  22714,
  "8689fc1436fa55118498d235c01a29b54c666deede7acaee92a0febbf4639ad3"
 ],
 "sidecar/bridge.py": [
  5130,
  "144fec9b82c983823ac321351641524a0c721783d3ce21169c5c3a7a5e9fb9a3"
 ]
}
var python_path: String
var sidecar_path: String
var job_dir: String
var nonce: String
var command: String
var request: Dictionary={}
var device_rows: Array=[]
var discovery_notes: Array=[]
var result: Dictionary={}
var preview: Image
var optical:=PackedFloat32Array()
var state:="idle"
var detail:="Not probed. No sidecar running."
var pid:=-1
var started:=0
var sample_meta: Dictionary
var asset_root: String
var runtime_root: String
var install_ok:=false
var setup_note:="Optional local sidecar is not installed."

func _ready()->void:
 process_mode=Node.PROCESS_MODE_ALWAYS
 set_process(false)
 if OS.get_name() not in ["Windows","Linux","FreeBSD","NetBSD","OpenBSD","macOS"]:
  setup_note="External inference sidecar unavailable on this platform; graphics unchanged."
  return
 # Source checkout is physical. Exported games require the separately
 # installed, exact sibling folder (tools are excluded from export).
 var source:=ProjectSettings.globalize_path("res://tools/neural_device/runtime")
 runtime_root=source if FileAccess.file_exists(source.path_join("sidecar/bridge.py")) else OS.get_executable_path().get_base_dir().path_join("neural-device-sidecar")
 if not _verify_install():
  setup_note="Optional sidecar not installed or its fingerprints differ. See docs/NEURAL_DEVICE_TEST.md."
  return
 sidecar_path=runtime_root.path_join("sidecar/bridge.py")
 asset_root=runtime_root.path_join("assets")
 # Fixed private install interpreter. No shell, PATH search, executable
 # supplied by a response, or arbitrary environment-variable override.
 if python_path.is_empty():
  python_path=runtime_root.path_join(".venv/Scripts/python.exe" if OS.get_name()=="Windows" else ".venv/bin/python")
 var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(asset_root.path_join("capture_meta.json")))
 if parsed is Dictionary:sample_meta=parsed
 install_ok=not sample_meta.is_empty()
 setup_note="Install Python/NumPy in the sidecar's fixed .venv; see docs/NEURAL_DEVICE_TEST.md."

func _verify_install()->bool:
 if runtime_root.is_empty():return false
 for relative in INSTALL_FILES:
  var f:=FileAccess.open(runtime_root.path_join(relative),FileAccess.READ)
  if f==null:return false
  var expected:Array=INSTALL_FILES[relative]
  if f.get_length()!=expected[0]:
   f.close();return false
  var bytes:=f.get_buffer(int(expected[0]));f.close()
  if _sha(bytes)!=expected[1]:return false
 return true

func supported()->bool:
 return install_ok and FileAccess.file_exists(python_path)
func busy()->bool:return pid>0

func _fail(message:String)->void:
 state="error";detail=message;result={};preview=null;optical=PackedFloat32Array();changed.emit()

func start_probe()->bool:
 if busy():return false
 device_rows=[];discovery_notes=[]
 return _start("probe",[],0,false,2048,1)

func start_infer(ids:Array,gpu_count:int=0,fallback:bool=false,batch:int=2048,cpu_workers:int=1)->bool:
 if busy():return false
 if device_rows.is_empty():_fail("Probe real devices first.");return false
 if ids.size()>8 or gpu_count<0 or gpu_count>8 or batch<1 or batch>65536 or cpu_workers<1 or cpu_workers>32:
  _fail("Selection or batch count is out of range.");return false
 var seen:Dictionary={}
 for id in ids:
  if not id is String or seen.has(id) or not device_rows.any(func(row):return row.id==id):
   _fail("Unknown or duplicate device identity.");return false
  seen[id]=true
 if gpu_count>0 and not ids.is_empty():
  if ids.size()!=gpu_count or ids.any(func(id):return not device_rows.any(func(row):return row.id==id and row.physical_gpu)):
   _fail("Requested count must match selected physical GPUs, not CPU or software.");return false
 return _start("infer",ids,gpu_count,fallback,batch,cpu_workers)

func _start(which:String,ids:Array,count:int,fallback:bool,batch:int,cpu_workers:int)->bool:
 if not supported() or not _verify_install():
  _fail(setup_note+" Gameplay graphics unchanged.");return false
 result={};preview=null;optical=PackedFloat32Array()
 nonce=Crypto.new().generate_random_bytes(16).hex_encode()
 if nonce.length()!=32:_fail("Could not allocate unique local job.");return false
 command=which
 var base:=ProjectSettings.globalize_path("user://neural_device_lab")
 if DirAccess.make_dir_recursive_absolute(base)!=OK and not DirAccess.dir_exists_absolute(base):
  _fail("Cannot create private local job directory.");return false
 job_dir=base.path_join("job_"+nonce)
 if DirAccess.make_dir_absolute(job_dir)!=OK:_fail("Cannot create unique local job directory.");return false
 request={"protocol":PROTOCOL,"nonce":nonce,"command":which,"devices":ids,"gpu_count":count if count>0 else null,"fallback":fallback,"batch":batch,"cpu_workers":cpu_workers}
 var file:=FileAccess.open(job_dir.path_join("request.json"),FileAccess.WRITE)
 if file==null:
  _cleanup();_fail("Cannot write local inference request.");return false
 file.store_string(JSON.stringify(request));file.close()
 # Never a shell, and only the fixed installed sidecar path. No network.
 pid=OS.create_process(python_path,PackedStringArray([sidecar_path,"--job-dir",job_dir]),false)
 if pid<=0:
  pid=-1;_cleanup();_fail("Python sidecar could not launch. Configure an installed Python/NumPy runtime.");return false
 started=Time.get_ticks_msec();state="running";detail="Probing installed devices…" if which=="probe" else "Computing frozen captured feature batch…"
 set_process(true);changed.emit();return true

func _process(_dt:float)->void:
 if not busy():set_process(false);return
 if Time.get_ticks_msec()-started>MAX_SECONDS*1000:
  cancel("Sidecar timed out; no result accepted.");return
 if OS.is_process_running(pid):return
 pid=-1;set_process(false)
 var reply_path:=job_dir.path_join("reply.json")
 var f:=FileAccess.open(reply_path,FileAccess.READ)
 if f==null:
  _cleanup();_fail("Sidecar exited without a response.");return
 if f.get_length()>MAX_REPLY:
  f.close();_cleanup();_fail("Reply exceeds protocol bound.");return
 var response:Variant=JSON.parse_string(f.get_as_text());f.close()
 var validation:=validate_reply(response,job_dir)
 _cleanup()
 if not validation.is_empty():_fail(validation);return
 state="ready";detail="Devices enumerated. Choose explicit IDs or a physical GPU count." if command=="probe" else "Captured sample inference complete. This is not live gameplay rendering."
 if command=="infer" and result.get("fallback_reason")!=null:detail+=" "+str(result.fallback_reason)
 changed.emit()

func _valid_rows(rows:Variant)->bool:
 if not rows is Array or rows.is_empty() or rows.size()>64:return false
 var seen:Dictionary={}
 for row in rows:
  if not row is Dictionary or not row.has_all(["id","backend","name","physical_gpu","physical_key"]):return false
  if not row.id is String or row.id.is_empty() or row.id.length()>256 or seen.has(row.id):return false
  if not row.name is String or row.name.length()>512 or not row.backend is String or not row.physical_gpu is bool:return false
  if row.backend not in ["numpy","egl-compute","cuda","hip","torch-cuda"]:return false
  if row.physical_gpu and (not row.physical_key is String or row.physical_key.is_empty() or row.backend=="numpy"):return false
  if row.id.begins_with("egl:software:") and row.physical_gpu:return false
  seen[row.id]=true
 return true

func validate_reply(response:Variant,dir:String)->String:
 if not response is Dictionary or not response.has_all(["protocol","nonce","command","ok","payload","error"]):
  return "Malformed response."
 if response.protocol!=PROTOCOL or response.nonce!=nonce or response.command!=command:
  return "Stale or unrelated response rejected."
 if not response.ok is bool or not response.payload is Dictionary or not response.error is String:return "Malformed response fields."
 if not response.ok:return "Sidecar rejected: "+response.error.left(1000)
 var data:Dictionary=response.payload
 if command=="probe":
  if not _valid_rows(data.get("devices")) or not data.get("issues") is Array:return "Malformed enumerated devices."
  if data.issues.size()>128 or not data.issues.all(func(x):return x is String and x.length()<2000):return "Malformed discovery notes."
  device_rows=data.devices;discovery_notes=data.issues;return ""
 if not data.has_all(["selected","fallback_reason","audit","width","height","model_sha256","sample_sha256","optical_sha256","preview_sha256"]):return "Malformed inference result."
 if not _valid_rows(data.selected) or not data.audit is Dictionary:return "Malformed selected devices or audit."
 if data.width!=sample_meta.get("width") or data.height!=sample_meta.get("height") or data.model_sha256!=sample_meta.get("model_sha256") or data.sample_sha256!=sample_meta.get("sample_sha256"):
  return "Unexpected capture/model identity or dimensions."
 var actual:Array=data.selected.map(func(row):return row.id)
 if not request.devices.is_empty() and actual!=request.devices:return "Result used different devices than selected."
 if request.gpu_count!=null and (actual.size()!=request.gpu_count or not data.selected.all(func(row):return row.physical_gpu)):
  return "Result did not use requested number of physical GPUs."
 if data.fallback_reason!=null:
  if not request.fallback or not request.devices.is_empty() or request.gpu_count!=null or actual!=["cpu:local"] or not data.fallback_reason is String:return "Unapproved fallback result."
 elif request.devices.is_empty() and not data.selected.all(func(row):return row.physical_gpu):return "Automatic result did not use physical GPU and did not disclose fallback."
 # No unverifiable ghost device. Device registry can change after probe;
 # require a new probe instead of silently accepting an unknown ID.
 for row in data.selected:
  if not device_rows.any(func(original):return original.id==row.id and original.backend==row.backend and original.physical_gpu==row.physical_gpu):return "Device registry changed. Probe again."
 var n:int=int(data.width)*int(data.height)
 var audit:Dictionary=data.audit
 if n<=0 or n>1000000 or audit.get("samples")!=n or audit.get("batch_size")!=request.batch or not audit.get("tiles_per_lane") is Dictionary:return "Malformed tile audit."
 var expected_tiles:=ceili(float(n)/float(request.batch))
 var expected_lanes:=0
 var lane_names:Array=[]
 for row in data.selected:
  var lanes:int=int(request.cpu_workers) if row.backend=="numpy" else 1
  expected_lanes+=lanes
  for j in lanes:lane_names.append(str(row.id)+"#"+str(j))
 var tile_map:Dictionary=audit.tiles_per_lane
 if tile_map.size()!=expected_lanes or audit.get("max_inflight")!=mini(expected_lanes,expected_tiles) or audit.get("total_tiles")!=expected_tiles:return "Tile audit did not match bounded selected workers."
 var count:=0
 for lane in lane_names:
  var value:Variant=tile_map.get(lane)
  if not (value is float or value is int) or not is_finite(float(value)) or value<0 or value!=floorf(float(value)):return "Incorrect tile counts."
  count+=int(value)
 if count!=expected_tiles:return "Incomplete or duplicated tile accounting."
 var op:=dir.path_join("optical.bin");var rgba:=dir.path_join("preview.rgba")
 var fo:=FileAccess.open(op,FileAccess.READ);var fr:=FileAccess.open(rgba,FileAccess.READ)
 if fo==null or fr==null:return "Missing optical/preview output."
 if fo.get_length()!=n*8 or fr.get_length()!=n*4:return "Unexpected optical/preview byte count."
 var ob:=fo.get_buffer(n*8);var rb:=fr.get_buffer(n*4);fo.close();fr.close()
 if _sha(ob)!=data.optical_sha256 or _sha(rb)!=data.preview_sha256:return "Optical/preview fingerprint mismatch."
 var samples:=ob.to_float32_array()
 if samples.size()!=n*2:return "Malformed optical tensor."
 for i in range(0,samples.size(),2):
  if not is_finite(samples[i]) or not is_finite(samples[i+1]) or samples[i]<0. or samples[i]>1. or samples[i+1]<0. or samples[i+1]>samples[i]:return "Invalid optical values."
 var im:=Image.create_from_data(int(data.width),int(data.height),false,Image.FORMAT_RGBA8,rb)
 if im==null or im.is_empty():return "Invalid display image."
 result=data;preview=im;optical=samples
 return ""

func _sha(value:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(value);return h.finish().hex_encode()

func cancel(message:="Cancelled. No result accepted.")->void:
 if pid>0:
  OS.kill(pid);pid=-1
 set_process(false);_cleanup();_fail(message)

func _cleanup()->void:
 if job_dir.is_empty():return
 # Delete only own uniquely named protocol files; never recursive or
 # caller-chosen arbitrary paths.
 for name in ["request.json","reply.json","reply.json.tmp","optical.bin","optical.bin.tmp","preview.rgba","preview.rgba.tmp"]:
  if FileAccess.file_exists(job_dir.path_join(name)):DirAccess.remove_absolute(job_dir.path_join(name))
 DirAccess.remove_absolute(job_dir);job_dir=""

func _exit_tree()->void:
 if pid>0:OS.kill(pid);pid=-1
 _cleanup()
