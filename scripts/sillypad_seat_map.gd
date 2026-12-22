extends Node
## Read-only, nonblocking identity lookup from the local SillyPad bridge.
## Windows XInput mapping only. A legacy/missing bridge or unresolved controller
## returns UNKNOWN and leaves ordinary controller behavior intact.
const PORT := 47809
const UNKNOWN := 0
const IDLE := -1
const MAX_RESPONSE := 8192
const TTL := 2.5
var endpoint_port := PORT
var _peer: StreamPeerTCP
var _phase := 0
var _wait := 0.0
var _next := 0.0
var _age := INF
var _response := PackedByteArray()
var _pads: Dictionary = {}
var supported := false
var test_force_poll := false
var test_infos: Dictionary = {} # explicit fixtures only, empty in production

func _ready() -> void:
 name="SillyPadSeatMap"
 process_mode=Node.PROCESS_MODE_ALWAYS
 set_process(OS.get_name()=="Windows" or test_force_poll)

func _process(dt: float) -> void:
 _age+=dt
 if _age>TTL:
  _pads.clear()
  supported=false
 if _phase==0:
  _next-=dt
  if _next>0.:return
  _peer=StreamPeerTCP.new()
  if _peer.connect_to_host("127.0.0.1",endpoint_port)!=OK:
   _finish();return
  _phase=1
  _wait=.50
  _response.clear()
  return
 _wait-=dt
 if _wait<=0.:
  _finish();return
 _peer.poll()
 var status:=_peer.get_status()
 if status==StreamPeerTCP.STATUS_ERROR:
  _finish();return
 if _phase==1:
  if status==StreamPeerTCP.STATUS_CONNECTED:
   if _peer.put_data("PADMAP\n".to_utf8_buffer())!=OK:
    _finish();return
   _phase=2
  elif status==StreamPeerTCP.STATUS_NONE:
   _finish()
  return
 var available:=_peer.get_available_bytes()
 if available>0:
  if _response.size()+available>MAX_RESPONSE:
   _finish();return
  var got:=_peer.get_data(available)
  if got[0]!=OK:
   _finish();return
  _response.append_array(got[1])
  var line:=_response.get_string_from_utf8()
  if line.contains("\n"):
   accept_response(line.get_slice("\n",0))
   _finish()
 elif status==StreamPeerTCP.STATUS_NONE:
  _finish()

func _finish() -> void:
 if _peer!=null:_peer.disconnect_from_host()
 _peer=null
 _phase=0
 _next=.60

func accept_response(line: String) -> bool:
 var parser:=JSON.new()
 var parsed: Variant=null
 if parser.parse(line)==OK:parsed=parser.data
 if not parsed is Dictionary or parsed.get("schema")!=1 or parsed.get("platform")!="windows" or not parsed.get("pads") is Array:
  _pads.clear();supported=false;_age=INF
  return false
 var by_index:Dictionary={}
 var slots:Dictionary={}
 for row in parsed.pads:
  if not row is Dictionary or row.get("kind")!="x360" or not row.get("connected") is bool:continue
  var ix:Variant=row.get("xinput_index")
  var slot:Variant=row.get("slot")
  if not _whole(ix,0,3) or not _whole(slot,1,4):continue
  ix=int(ix);slot=int(slot)
  # Ambiguous snapshots cannot assign a controller to the wrong player.
  if by_index.has(ix) or slots.has(slot):
   _pads.clear();supported=false;_age=INF
   return false
  slots[slot]=true
  by_index[ix]={"slot":slot,"connected":row.connected}
 _pads=by_index
 supported=true
 _age=0.
 return true

func _whole(v:Variant,low:int,high:int)->bool:
 return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and v>=low and v<=high

func slot_for_device(device:int)->int:
 if not supported or _age>TTL or device<0:return UNKNOWN
 var info:Dictionary={}
 if test_infos.has(device):info=test_infos[device]
 elif Input.get_connected_joypads().has(device):info=Input.get_joy_info(device)
 else:return UNKNOWN
 var ix:Variant=info.get("xinput_index")
 if not _whole(ix,0,3) or not _pads.has(int(ix)):return UNKNOWN
 var row:Dictionary=_pads[int(ix)]
 return int(row.slot) if row.connected else IDLE

func slot_connected(slot:int)->bool:
 if not supported or _age>TTL:return false
 for row:Dictionary in _pads.values():
  if row.slot==slot and row.connected:return true
 return false
