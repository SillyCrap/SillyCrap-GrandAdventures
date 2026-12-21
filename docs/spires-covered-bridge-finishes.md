# The Spires: Covered East Windbridge finish

- The roofed crossing between Walter’s Flight Lookout and East Cliff Homes
  uses the existing timber texture and normal bank. The tread grain follows
  the individual crosswise boards; rails, posts and braces follow their
  long axes. The red rail paint retains worn timber relief.
- The east and west support bands use the existing scanned footing stone
  and normal. The upper snow strips retain their silhouette and now use
  the existing photographed powder albedo, normal and roughness.
- Existing planks, guard volumes, roof segments and stone geometry are
  unchanged. The change replaces material bindings on six existing
  batches, with no extra meshes, instances, texture imports, or collision.
  The two open rope bridges and west wind launch are not modified.

## Verification

- `tests/spires_covered_finish_views.gd`: live bridge and district builders
  on a crop of the actual high mountain terrain in Godot Compatibility.
  Identical camera and lighting for the timber-relief on/off pair.
- `tests/spires_covered_east_bridge_qa.gd -- --scoped`: exact bridge/district
  builders; six material bindings, 36 floor and guard shapes, 303 floor ray
  samples and 42 guard rays. These checks passed.
- Without `--scoped`, the same test uses the full level, checks the older
  ropes and wind launch, and has both local avatars walk pad to pad and
  back. The full boot reached the material checks; that run did not
  finish the round trips. Physical device performance untested.
