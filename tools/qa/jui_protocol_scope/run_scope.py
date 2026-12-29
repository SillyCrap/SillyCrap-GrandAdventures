"""Native mixed-build direct-IP admission and streamed reservation scope."""
from pathlib import Path
import os, shutil, subprocess, sys, tempfile, time

here=Path(__file__).resolve().parent
root=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else here.parents[2]
godot=os.environ.get("GODOT","godot")
s=(root/"scripts/net_coop.gd").read_text()
def blk(a,b):return s[s.index(a):s.index(b,s.index(a))]
def generate():
    # The legacy fixture header provides only unrelated controller stubs.
    old=(here/"fixture/scripts/old_net.gd").read_text()
    fields=old[:old.index("func _ready()")]
    start=fields.index("const PROTO :=")
    end=fields.index("var mode:=",start)
    fields=fields[:start]+blk("const PROTO :=","const MAX_GUESTS :=")+fields[end:]
    methods=blk("func _ready()","\n\n# ------------------------------------------------------------------")
    methods+=blk("func _install_protocol_auth()","# ------------------------------------------------------------------ hosting")
    methods+=blk("func host()","func my_address()")
    methods+=blk("func _on_peer_connected","func _neutral_input")
    methods+=blk("func _neutral_input","## (on the host) A guest's controls")
    methods+=blk("func join(address","func stop_looking")
    methods+=blk('@rpc("authority", "reliable")\nfunc _welcome',"## (on a guest) The host's world")
    stop=old[old.index("func stop()->void:"):old.index("func is_guest()->bool:")]
    methods+=stop.replace("func stop()->void:\n","func stop()->void:\n\t_release_protocol_auth()\n")
    methods+='''func is_guest()->bool:return mode==Mode.CLIENT and my_slot>0
@rpc("authority","reliable")
func _jui_inventory_state(_slot:int,_revision:int,_view:Array,_ack:int,_result:String)->void:pass
@rpc("any_peer","reliable")
func _jui_inventory_request(_serial:int,_kind:String,_action:String)->void:pass
'''
    # Literal pending stream admission block from production _process.
    start=s.index("\t\t\tfor id in _pending_stream_guests.keys():",s.index("func _process(dt: float)"))
    end=s.index("\t\t\tfor g in guests.values():",start)
    pending="\n".join(line[2:] if line.startswith("\t\t") else line for line in s[start:end].splitlines())+"\n"
    return fields+methods+"\nfunc poll_stream_fixture()->void:\n"+pending
with tempfile.TemporaryDirectory(prefix="jui-protocol-qa-") as td:
    work=Path(td)/"project"
    shutil.copytree(here/"fixture",work)
    new=generate()
    (work/"scripts/new_net.gd").write_text(new)
    # Reuse exact unchanged admission/auth methods with previous v8 token.
    assert "const PROTO := 9" in new
    (work/"scripts/v8_net.gd").write_text(new.replace("const PROTO := 9","const PROTO := 8"))
    env=os.environ.copy()
    for setting,name in (("XDG_CONFIG_HOME","config"),("XDG_CACHE_HOME","cache"),("XDG_DATA_HOME","data")):
        p=Path(td)/name;p.mkdir();env[setting]=str(p)
    common=[godot,"--headless","--path",str(work),"--script","tests/protocol_qa.gd","--"]
    cases=[("newhost","newguest","accept"),("newhost","oldguest","reject"),
           ("oldhost","newguest","reject"),("newstreamhost","newstreamguest","accept"),
           ("newstreamhost","oldguest","reject"),
           ("newhost","v8guest","reject"),("v8host","newguest","reject")]
    for h,g,expected in cases:
        print(f"\nQA {h} / {g}: {expected}",flush=True)
        host=subprocess.Popen(common+[h,expected],env=env)
        try:
            time.sleep(.4)
            guest=subprocess.run(common+[g,expected],env=env,timeout=13)
            host_rc=host.wait(timeout=13)
            if host_rc or guest.returncode:raise SystemExit(host_rc or guest.returncode)
        finally:
            if host.poll() is None:host.terminate()
