"""Scoped native regression; no whole Main, no game/save or release changes."""
import argparse, os, shutil, subprocess, tempfile
from pathlib import Path
P=Path(__file__).resolve().parent
source_paths=[
 "scripts/narrator.gd","scripts/narrator_lines.gd","scripts/story/voice_scene_gate.gd",
 "scripts/opening_chapter_state.gd","scripts/opening_chapter_route.gd",
 "scripts/ui_theme.gd","scripts/narration_visibility.gd","assets/narrator/honey1.ogg",
]
def main():
 ap=argparse.ArgumentParser()
 ap.add_argument("--source",type=Path,default=P.parents[2])
 ap.add_argument("--godot",default="godot")
 args=ap.parse_args()
 src=args.source.resolve()
 with tempfile.TemporaryDirectory(prefix="opening-narration-scope-") as tmp:
  r=Path(tmp); f=r/"fixture"; shutil.copytree(P/"template",f)
  (f/".gdignore").unlink()
  for rel in source_paths:
   p=f/rel; p.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src/rel,p)
  net=(src/"scripts/net_coop.gd").read_text()
  start=net.index('@rpc("authority","reliable")\nfunc _opening_state(')
  end=net.index('# All chunks of a bounded monotonic frame',start)
  rpc=net[start:end]
  fixture_net=(P/"net_scaffold.gd.txt").read_text()
  (f/"fixture_net.gd").write_text(fixture_net+rpc)
  env=dict(os.environ,XDG_DATA_HOME=str(r/"data"),XDG_CONFIG_HOME=str(r/"config"),XDG_CACHE_HOME=str(r/"cache"))
  subprocess.run([args.godot,"--headless","--path",str(f),"--editor","--import"],env=env,check=True,timeout=120)
  subprocess.run([args.godot,"--headless","--path",str(f),"res://qa.tscn"],env=env,check=True,timeout=90)
if __name__=="__main__":main()
