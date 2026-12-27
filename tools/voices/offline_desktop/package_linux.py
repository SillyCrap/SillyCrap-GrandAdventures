#!/usr/bin/env python3
"""Copy only audited local speech files alongside Linux Godot executable.
No downloads, shell, installer or network. Run during authorized packaging.
"""
from pathlib import Path
import argparse,hashlib,json,shutil,subprocess
SRC=Path(__file__).resolve().parent/"linux_x86_64"
def main():
 p=argparse.ArgumentParser()
 p.add_argument("export_dir",type=Path)
 args=p.parse_args()
 dest=args.export_dir/"voice"
 ledger=json.loads((SRC/"manifest.json").read_text())
 assert ledger["library"]=="PocketSphinx 5.0.4" and ledger["arch"]=="linux-x86_64"
 expected=ledger["files"]
 assert set(expected)=={str(f.relative_to(SRC)) for f in SRC.rglob("*") if f.is_file() and f.name!="manifest.json"}
 for rel,sha in expected.items():
  f=SRC/rel
  assert not f.is_symlink() and hashlib.sha256(f.read_bytes()).hexdigest()==sha,rel
 if dest.exists():
  assert dest.is_dir() and not dest.is_symlink()
 dest.mkdir(parents=True,exist_ok=True)
 for rel,sha in expected.items():
  f=dest/rel;f.parent.mkdir(parents=True,exist_ok=True)
  shutil.copyfile(SRC/rel,f);assert hashlib.sha256(f.read_bytes()).hexdigest()==sha
 shutil.copyfile(SRC/"manifest.json",dest/"manifest.json")
 exe=dest/"daughter-stt";exe.chmod(0o755)
 # real executable smoke with silence, no audio capture and no test files.
 result=subprocess.run([str(exe.resolve()),str(dest.resolve()),"32000"],input=bytes(32000),capture_output=True,timeout=10,check=True)
 assert result.stdout.strip()==b"OK|",result.stdout
 print("Verified and packaged",len(expected),"offline voice components")
if __name__=="__main__":main()
