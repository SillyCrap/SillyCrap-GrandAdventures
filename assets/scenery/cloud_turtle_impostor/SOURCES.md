# Cloud turtle sprite
Eight 1024 × 1024 transparent studio renders of the project's weathered
`assets/models/props/turtle.glb`, using its original material, 1K Ultra
normal and authored shell/cloth response. Baked with Godot into one 4096 ×
2048 layout by `tools/bake_cloud_turtle_views.gd`. No resampling up from
small artwork and no outside photo or generated substitute.

Game rendering selects a facing view per camera, shades it in the live
valley atmosphere, and masks the belly against the existing cloud bank.
The shell remains opaque in the normal viewing area. The playable cave
turtle, terrain, and physics are not affected.
