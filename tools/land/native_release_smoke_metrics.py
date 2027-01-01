#!/usr/bin/env python3
"""Source-only Linux packaged native smoke measurement; no FPS inference.

Runs one explicitly selected executable in a new disposable XDG profile.
Preserves native exit status (including signal/segfault), line-buffered output,
durable in-game smoke evidence, and real OS peak RSS. No user save or profile
is read or used. A positive check log cannot override a native failure.
"""
import argparse
import hashlib
import json
import os
import pathlib
import re
import resource
import secrets
import shutil
import subprocess
import time

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("binary", type=pathlib.Path)
    ap.add_argument("output", type=pathlib.Path, help="new empty disposable output folder")
    ap.add_argument("--timeout", type=float, default=600.0)
    ap.add_argument("--require-physical-stream", action="store_true")
    ap.add_argument("--seats", choices=[1, 2], type=int, default=2)
    ap.add_argument("--arg", action="append", default=[], help="additional explicit game user flag")
    args = ap.parse_args()
    binary = args.binary.resolve(strict=True)
    out = args.output.resolve()
    if out.exists():
        raise SystemExit("refusing existing output folder")
    out.mkdir(parents=True)
    profile = out / "xdg"
    profile.mkdir()
    env = dict(os.environ)
    env["XDG_DATA_HOME"] = str(profile)
    nonce = secrets.token_hex(16)
    (profile / ".gad_cache_release_smoke").write_text(nonce)
    env["GAD_SMOKE_DISPOSABLE_DATA"] = str(profile)
    env["GAD_SMOKE_NONCE"] = nonce
    env["XDG_CONFIG_HOME"] = str(out / "config")
    env["XDG_CACHE_HOME"] = str(out / "cache")
    env.pop("GAD_REGION_CACHE_PROOF", None)
    cmd = [str(binary), "--headless", "--", "--cache-release-smoke", "--startup-profile", *args.arg]
    if args.require_physical_stream:
        cmd += ["--cache-release-smoke-require-physical", f"--cache-release-smoke-seats={args.seats}"]
    if shutil.which("stdbuf"):
        cmd = ["stdbuf", "-oL", "-eL", *cmd]
    with binary.open("rb") as f:
        artifact_sha = hashlib.file_digest(f, "sha256").hexdigest()
    start = time.monotonic()
    timed_out = False
    with (out / "native_stdout.log").open("wb") as log:
        proc = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT, env=env)
        try:
            ret = proc.wait(timeout=max(1.0, args.timeout))
        except subprocess.TimeoutExpired:
            timed_out = True
            # Only this explicitly started child; no name-based process killing.
            proc.terminate()
            try:
                ret = proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                proc.kill()
                ret = proc.wait()
    elapsed = time.monotonic() - start
    peak_kib = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    evidence_paths = list(profile.glob("godot/app_userdata/*/packaged_cache_smoke_evidence.log"))
    evidence = evidence_paths[0].read_text(errors="replace") if len(evidence_paths) == 1 else ""
    stdout = (out / "native_stdout.log").read_text(errors="replace")
    summaries = re.findall(r"SHIPPED_CACHE_SMOKE (\d+)/(\d+)", evidence)
    smoke_pass = bool(summaries and summaries[-1][0] == summaries[-1][1] and int(summaries[-1][1]) > 0)
    physical = re.findall(r"SHIPPED_PHYSICAL_STREAM_SMOKE (\d+)/(\d+)", evidence)
    physical_pass = bool(physical and physical[-1][0] == physical[-1][1] and int(physical[-1][1]) > 0)
    select_paths = list(profile.glob("godot/app_userdata/*/packaged_cache_smoke_selection.log"))
    select_text = select_paths[0].read_text(errors="replace") if len(select_paths) == 1 else ""
    selected = f"SHIPPED_SMOKE_SELECTION_QUEUED seats={args.seats} " in select_text
    native_errors = [line for line in stdout.splitlines() if re.search(r"SCRIPT ERROR|^ERROR:|Segmentation fault|RID allocations.*leaked|ObjectDB instances?.*leaked|pages in use", line, re.I)]
    result = {
        "binary": binary.name,
        "artifact_sha": artifact_sha,
        "bytes": binary.stat().st_size,
        "exit_code": ret,
        "timed_out": timed_out,
        "native_errors": native_errors,
        "termination_signal": -ret if ret < 0 else None,
        "elapsed_seconds_including_teardown": elapsed,
        "native_peak_rss_kib": peak_kib,
        "durable_evidence_found": len(evidence_paths) == 1,
        "check_summary": summaries[-1] if summaries else None,
        "physical_check_summary": physical[-1] if physical else None,
        "physical_required": args.require_physical_stream,
        "physical_selection_evidence": selected,
        "accepted": ret == 0 and not timed_out and not native_errors and len(evidence_paths) == 1 and smoke_pass and (not args.require_physical_stream or physical_pass and selected),
        "startup_profile_lines": [line for line in stdout.splitlines() if "STARTUP PROFILE" in line or "STARTUP_PROFILE" in line],
    }
    (out / "metrics.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    return 0 if result["accepted"] else 1

if __name__ == "__main__":
    raise SystemExit(main())
