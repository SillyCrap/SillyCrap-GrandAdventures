#!/usr/bin/env python3
"""Small native PackageCache diagnostic check. No world, signed release or device."""
from pathlib import Path
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
PACKAGE = ROOT / "scripts/land/cache/package_cache.gd"
MAIN = ROOT / "scripts/main.gd"
VERIFIED = ROOT / "scripts/world/verified_world_stream_package.gd"

DRIVER = """extends SceneTree
const Gate=preload("res://scripts/land/cache/package_cache.gd")
var total:=0
var bad:=0
func check(ok:bool, label:String):
	total+=1
	bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func _initialize():
	var proof="--packaged-cache-proof" in OS.get_cmdline_user_args()
	var editor_probe="--packaged-cache-editor-qa" in OS.get_cmdline_user_args()
	check(not OS.has_feature("template"),"fixture is source, not shipping executable")
	check(Gate.request_absence_reason()=="source runtime does not require a packaged cache","source absence is intentional")
	check(Gate.requested()==proof,"existing explicit request gate unchanged")
	check(Gate.shared(false,false,-1)==null,"cache rejected/absent, no ordinary promotion")
	if proof:
		var expected="manifest digest mismatch" if editor_probe else "not an actual packed runtime"
		check(Gate.shared_rejection_reason(false,false,-1)==expected,"exact immutable gate rejection")
		check(Gate.shared_rejection_reason(false,false,0)=="immutable package gate rejected","other profile not misattributed")
		check(Gate.shared(false,false,0)==null,"equivalent profile retry stays refused")
		check(Gate.shared_rejection_reason(false,false,0)==expected,"alternate profile rejection retained")
		check(Gate.shared_rejection_reason(false,false,-1)=="immutable package gate rejected","old profile no longer attributed")
		Gate.report_startup_fallback(expected)
		Gate.report_startup_fallback("must not duplicate")
		check(Gate._startup_fallback_reported,"single process startup report state")
	else:
		check(not Gate._startup_fallback_reported,"source default emits no startup fallback")
	print("CHUNK_STARTUP_DIAGNOSTICS %d/%d"%[total-bad,total])
	quit(int(bad>0))
"""

def test_source():
    main = MAIN.read_text()
    verified = VERIFIED.read_text()
    assert 'if OS.has_feature("template") and not packaged and not WORLD_STREAM_HOST.package_suppressed_for_session:' in main
    assert 'STREAM_PACKAGE.report_startup_fallback(candidate.error if not candidate.error.is_empty() else "package verification worker could not start")' in main
    assert main.count("STREAM_PACKAGE.report_startup_fallback(") == 2
    assert 'print("WORLD STREAM PACKAGED TITLE decision ",world_stream_decision.get("reason","")," partial=",world_stream_decision.get("stream",false))' in main
    assert 'push_error("World stream refused: "+reason)' in main
    assert 'gate_error=PACKAGE.shared_rejection_reason(lite,plain,handheld)' in verified
    assert 'PACKAGE.shared(lite,plain,alternate)' in verified
    assert 'if _gate==null or not _gate.ready():return _reject(' in verified
    print("SOURCE 8/8 startup-only wiring; existing selected/native refusal logs retained")

def main():
    test_source()
    with tempfile.TemporaryDirectory(prefix="chunk-startup-scope-") as d:
        p=Path(d)
        target=p / "scripts/land/cache/package_cache.gd"
        target.parent.mkdir(parents=True)
        target.write_bytes(PACKAGE.read_bytes())
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Chunk Startup Diagnostic Scope"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        (p/"test.gd").write_text(DRIVER)
        env=dict(os.environ, XDG_DATA_HOME=str(p/"data"), XDG_CONFIG_HOME=str(p/"config"), XDG_CACHE_HOME=str(p/"cache"))
        for sub in ("data","config","cache"):
            (p/sub).mkdir()
        for mode,args in (
          ("ordinary development source", []),
          ("unpacked explicit proof", ["--packaged-cache-proof"]),
          ("explicit editor-probe bad digest", ["--packaged-cache-proof","--packaged-cache-editor-qa"]),
        ):
            if "--packaged-cache-editor-qa" in args:
                # Deliberately invalid fixture only: the explicit editor QA
                # gate permits reaching the signature check without template.
                (p/"project.binary").write_bytes(b"ECFG\x00\x00\x00\x00")
                assets=p/"assets/prebaked_cache"; assets.mkdir(parents=True)
                (assets/"manifest.json").write_text("{}")
                (assets/"signature.gd").write_text('extends RefCounted\nconst MANIFEST_SHA="'+("0"*64)+'"\n')
            result=subprocess.run(["godot","--headless","--path",d,"--script","res://test.gd","--",*args],capture_output=True,text=True,env=env,timeout=30)
            print("MODE",mode,"EXIT",result.returncode)
            print(result.stdout,end="")
            if result.stderr:
                print(result.stderr,end="")
            assert result.returncode==0
            assert "SCRIPT ERROR" not in result.stdout+result.stderr
            reports=[line for line in result.stdout.splitlines() if line.startswith("WORLD STREAM STARTUP OFF:")]
            assert len(reports)==int(bool(args)),reports
            if args:assert "must not duplicate" not in reports[0]
        print("NATIVE 25/25; log cardinality 3/3")
if __name__=="__main__":
    main()
