# Summit Camp east wall: localized cliff relief

The east face above the new waystation used to read as a single smooth,
stretched grey wall. This pass adds one continuous finer bedrock surface,
sampled against the actual visible native terrain on a 29 cm grid. Warped
bedding, erosion seams and smaller fractured facets change the silhouette
and give the wall physical depth. No detached snow-capped boulder props are
pasted onto the slope.

The patch sits entirely beyond the existing x=12 traversal guard. Its
perimeter tapers back into the existing draw mesh on all four sides. A
geographically bounded shader pass reuses the existing regional headwall
scan and relief texture, with rotated world-aligned wall projections and
snow limited to upward ledges. There is no new texture file, collision body,
walk path, checkpoint, or global terrain subdivision. The additional
mesh is a single static visual with the existing distance fade.

## Evidence

- `tests/summit_cliff_relief_qa.gd`: 3,420 native surface samples,
  6,586 connected triangles, minimum x=13.20 beyond the camp guard;
  maximum seam deviation 0.000002 m, maximum vertical relief 3.0 m,
  and 1,565 raised samples. No added physics bodies. A scoped software
  native build took 1.25 seconds to assemble the mesh (not a device
  startup or frame-rate benchmark).
- `tests/summit_camp_foot_qa.gd -- --sample --waystation --cliff`:
  both real local heroes walked the 48 native floor waypoints from
  the old landing through the camp and first switchback, and back
  without jumping or respawning. Existing 5-seat checkpoint, waystation
  foot support, actual map discovery and integrated relief checked.
  The actual native terrain heightfield and original visual-vertex dump
  is byte-identical to the preceding verified version.
- `tests/summit_cliff_relief_views.gd`: matched Godot Compatibility camera
  views with the local mesh and scan treatment disabled/enabled. Uses
  actual terrain sample, camp slab, authored trees and waystation; this
  is a local visual QA crop, not a full-world or hardware capture.

The draft of individual large scanned rock props was discarded after
rendering because it resembled disconnected boulders stuck on the face.
The final approach is continuous relief with the native scanned finish.
The opposite cliff, wider terrain, vegetation and final hardware fidelity
still need more work; this is not an entire-area 10/10 grade.
