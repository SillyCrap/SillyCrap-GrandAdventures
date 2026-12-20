# Spires skyline pilot

The two 1536×1024 cutouts are original Godot terrain bakes, not images from
the old regional preview or private reference art. Both use the existing
[CC0 natural rock finish](../../textures/cloud_dock_stone/SOURCES.md).
The peaks, snow shading, and silhouette geometry come from
`tools/bake_spires_parallax.gd`; colors, depth, and fades are authored
independently of Cloud Dock's two distant ridges.

Bake from a Compatibility window at 1536×1024 with an existing destination
set in `SHOT_DIR`, then save both transparent PNGs as WebP with alpha.
Keep mipmaps on import. The card positions and camera boundaries are in
`scripts/spires_parallax.gd`. Do not replace playable mountain meshes, sky
ferries or fog with these images. Android/iOS skip both textures and retain
the original view.
