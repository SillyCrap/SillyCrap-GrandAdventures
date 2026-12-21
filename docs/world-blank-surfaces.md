# Blank world surfaces

This is the material coverage pass, not a request to change terrain, collision,
light levels, or every intentional accent. A painted or procedural finish is
not blank just because it is not a photograph.

## Coverage snapshot

The desktop Godot audit loaded the playable scene with the mobile world budget
and inspected 8,211 visible, sizeable mesh instances. It found no unassigned
material slots among those instances. It flagged 1,563 solid-color slots for
triage, not 1,563 defects: the count includes deliberate accents, atmosphere,
and repeated small parts in large batches. Custom shaders are reported
separately and still need visual review. Small meshes and objects loaded only
later or at different quality settings are not covered by this snapshot.

| Area | Confirmed or candidate |
|---|---|
| Cloud Dock | Rail ropes on the original decks, east cargo edges, and long pier now sag as round, three-lobed meshes. The smaller fibre normal follows the cylindrical UVs instead of cutting across the flat bars. The hemp is darkened with uneven dock grime and lighter worn fibers, using the same geometry and normal texture. Rail guards and boarding paths are unchanged. [Matched Godot close-up](../tests/cloud_rope_qa.gd); crane lines are not part of the rail mesh pass. |
| Bear Wharf and summit crag | Confirmed flat rail/deck snow strips and empty stone shading on the giant snout and insets. Reused the shared powder and rock bank; retained the intentionally dark mouth, the cliff outline, and both ferry stops. |
| Jade River Guild House / ceremonial gate | Next: isolate the large low-detail gables and trim from the already textured stone and timber. |
| Jadeite Exchange / Cliffworks | Next: walk the exchange and distinguish bare rock banks or timber fittings from dark cavities, hardware, and effects. |
| Lantern Town / Town Extension market batches | Review the flagged slots individually; main wall/timber finishes already exist, so paper, paint and gold accent swatches should not trigger a blanket swap. |

## Reproduce

Run `tests/world_blank_surface_audit.gd` using desktop Compatibility and an
isolated test save. It prints engine-resolved material categories, coarse
world sectors and example scene paths. Counts are prioritization clues, not
screenshots or gameplay validation.

`tests/harbor_blank_finishes_qa.gd` tests the five bound color/normal slots,
powder roughness, the intentionally unlit Bear Crag cavity, and the presence
of existing dock colliders. With a display and an absolute output directory
after `--`, it captures native close-ups of the actual builders in a neutral
fixture. It is not a full-map traversal or GPU benchmark.
