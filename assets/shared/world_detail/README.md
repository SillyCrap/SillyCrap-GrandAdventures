# World detail kit (CC0)

See the [shortlist and handoff](../../../docs/world-asset-shortlist.md) for source URLs and first uses. This kit is not loaded globally.

- Poly Haven Snow 01, 02, 04 and Stony Dirt Path, plus ambientCG Fabric 016: 512px color, OpenGL normal and roughness maps. Sources resampled, WebP encoded, Godot VRAM imports/mipmaps; no displacement meshes.
- Poly Haven Wooden Crate 02 and Wooden Bucket 02: original silhouette simplified to 1,934 and 1,930 triangles, respectively, with 256px color and simplified materials. No gameplay collider or animation bundled.
- Freesound SamsterBirdies Hammering on Anvil: CC0 public HQ preview transcoded to mono 32 kHz Ogg Vorbis. Use individual strikes or trim further for the forge, not a looping global effect.

Run `godot --headless --path . --script tests/world_detail_assets_qa.gd` after importing the checkout.
