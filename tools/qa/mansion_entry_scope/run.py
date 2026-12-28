"""Actual Mansion native geometry/door/ENet scope, not assembled Main."""
import argparse,os,shutil,subprocess,tempfile
from pathlib import Path
P=Path(__file__).resolve().parent
PATHS=[
 "scripts/scary_mansion.gd","scripts/scary_mansion_plan.gd",
 "scripts/story/mansion_entry.gd","scripts/story/mansion_entry_state.gd",
 "scripts/story/mansion_door_leaf.gd","scripts/story/mansion_workbench.gd",
 "scripts/story/voice_scene_gate.gd","scripts/opening_chapter_state.gd",
 "scripts/opening_chapter_route.gd","scripts/rider_waite_guide_plan.gd",
 "scripts/visual/closed_room.gd","scripts/visual/painted_mesh.gd","scripts/visual/window_rooms.gd",
 "scripts/rider_waite_anomalies.gd","scripts/rider_waite_boundary.gd",
 "shaders/closed_room_glass.gdshader","shaders/closed_room_interior.gdshader",
 "shaders/jade_window_room.gdshader","shaders/rider_waite_boundary.gdshader","shaders/rider_waite_cracked_earth.gdshader",
 "assets/textures/window_room_bakes.webp","assets/textures/window_occupant_bakes.webp",
 "assets/textures/painted/cobbles.png","assets/textures/painted/cobbles_n.png",
 "assets/textures/painted/rock_n.png","assets/textures/painted/timber.png",
 "assets/textures/painted/timber_n.png","assets/textures/painted/tiles.png",
 "assets/textures/painted/tiles_n.png",
 "assets/shared/world_detail/stony_dirt_path_color.webp","assets/shared/world_detail/stony_dirt_path_normal.webp",
 "assets/models/kit/bamboo.glb","assets/models/kit/bamboo_k_sunny_garden.jpg",
 "assets/models/kit/rocks_b.glb","assets/models/kit/rocks_b_Meshy_AI_Snowbound_Village_Terrain_Set_20261216_texture.jpg",
]
def main():
 ap=argparse.ArgumentParser();ap.add_argument("--source",type=Path,default=P.parents[2]);ap.add_argument("--godot",default="godot")
 args=ap.parse_args();src=args.source.resolve()
 with tempfile.TemporaryDirectory(prefix="mansion-entry-scope-") as tmp:
  r=Path(tmp);f=r/"fixture";shutil.copytree(P/"template",f);(f/".gdignore").unlink()
  for rel in PATHS:
   dst=f/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src/rel,dst)
  net=(src/"scripts/net_coop.gd").read_text()
  start=net.index("func _mansion_entry_controller()->Node:")
  stop=net.index("func _sync_tarot_mansion()->void:",start)
  (f/"fixture_net.gd").write_text((P/"net_scaffold.gd.txt").read_text()+net[start:stop])
  env=dict(os.environ,XDG_DATA_HOME=str(r/"data"),XDG_CONFIG_HOME=str(r/"config"),XDG_CACHE_HOME=str(r/"cache"))
  subprocess.run([args.godot,"--headless","--editor","--path",str(f),"--import"],env=env,check=True,timeout=120)
  subprocess.run([args.godot,"--headless","--fixed-fps","60","--path",str(f),"res://qa.tscn"],env=env,check=True,timeout=90)
if __name__=="__main__":main()
