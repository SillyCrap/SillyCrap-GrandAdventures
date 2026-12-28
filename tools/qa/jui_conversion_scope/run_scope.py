"""Copy only exact production scripts into a temporary, clearly stubbed QA scope."""
from pathlib import Path
import os, shutil, subprocess, sys, tempfile, time
root = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(__file__).resolve().parents[3]
here=Path(__file__).resolve().parent
godot=os.environ.get("GODOT","godot")
with tempfile.TemporaryDirectory(prefix="jui-qa-") as td:
    work=Path(td)/"project"
    shutil.copytree(here/"fixture",work)
    for p in ("scripts/game.gd","scripts/jui_conversion_runtime.gd","scripts/jui_conversion_state.gd","scripts/rider_waite_guide_plan.gd","scripts/props/power_up.gd","tests/jui_conversion_state_qa.gd"):
        dest=work/p
        dest.parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(root/p,dest)
    net=(root/"scripts/net_coop.gd").read_text()
    declarations=net[net.index("const JUI_CONVERSION"):net.index("var _last_pressed")]
    declarations=declarations[:declarations.index("var _jui_request_ack:=0")+len("var _jui_request_ack:=0")]
    methods=net[net.index("# Per-seat private crafted inventory"):]
    # The methods are actual production text, not a duplicate substitute;
    # this header supplies only the unrelated NetCoop host/seat shell.
    header="""extends Node
enum Mode {OFF,HOST,GUEST}
var mode:=Mode.OFF
var main
var guests:Dictionary={}
var my_slot:=0
func is_guest()->bool:return mode==Mode.GUEST
func quest_remote_owner(slot:int,pet:Node)->bool:
	var pl=main.player(slot)
	if not pl or not pl.remote or pl.pet!=pet:return false
	for g in guests.values():
		if int(g.slot)==slot:return true
	return false
"""
    (work/"scripts/jui_net_fixture.gd").write_text(header+declarations+"\n"+methods)
    env=os.environ.copy()
    for setting,name in (("XDG_CONFIG_HOME","config"),("XDG_CACHE_HOME","cache"),("XDG_DATA_HOME","data")):
        p=Path(td)/name;p.mkdir();env[setting]=str(p)
    common=[godot,"--headless","--path",str(work)]
    subprocess.run(common+["--editor","--import","--quit"],env=env,check=True,timeout=60)
    for name in ("jui_conversion_state_qa","runtime_qa","pickup_qa"):
        cp=subprocess.run(common+["--script","tests/"+name+".gd"],env=env,timeout=25)
        if cp.returncode:raise SystemExit(cp.returncode)
    host=subprocess.Popen(common+["--script","tests/net_qa.gd","--","host"],env=env)
    try:
        time.sleep(1)
        guest=subprocess.run(common+["--script","tests/net_qa.gd","--","guest"],env=env,timeout=20)
        host_rc=host.wait(timeout=20)
        if host_rc or guest.returncode:raise SystemExit(host_rc or guest.returncode)
    finally:
        if host.poll() is None:host.terminate()
