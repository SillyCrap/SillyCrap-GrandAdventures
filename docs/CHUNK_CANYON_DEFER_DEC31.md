# Canyon settlement ordinary mobile cold construction

The Ice Canyon and Chasm Settlements no longer need to assemble every nearby settlement support at the start of an ordinary local mobile adventure if all verified initial seat/companion positions are far away. This change covers only the original chasm bridges, needle and both banks as one coupled group. The canyon terrain, river, seven sculpted model collision bodies, existing cave log and all save-keyed honey/ice/boulder/gold objects remain eagerly present. No coordinate, item key, save format or world route has changed.

A small (1.69 MB compressed) visual-only PackedScene is an authentic extraction of the original mobile-quality settlement geometry, with 160 original medium/far mesh instances and their original transforms/LOD/materials. It does not contain colliders, NPCs or gameplay authority. The runtime checks its exact file hash, the current whole lower input hash, source needle solid hash, exact canyon height grid and mobile quality profile; absent, changed, corrupted or mismatched views fail to the original eager construction. Other graphics profiles and certified physical streaming continue to use the original eager path.

The whole group publishes together before the next physics frame when any seat or companion approaches. Three actual cold checkpoint sites are installed only after the real support is attached and their original five pads have passed the original survey. LAN destination admission waits for this same resident path when it is needed; cold state never changes a saved location. The original entity roster is enrolled once after support publication. There is no unloading of this group during the current adventure.

## Native Godot 4.8 scoped evidence
- `tests/canyon_settlement_deferred_qa.gd`: 54/54. Each of the five saved centres individually forces eager nearby construction. A fifth live seat alone wakes the actual MountainLevel-built cold cluster. All seven original sculpted solids and original saved objects keep their object IDs. Fifteen actual pads across the three original checkpoint locations pass; group/folk install is idempotent.
- Mobile-quality cold path: 1,008 nodes and 206 collision shapes vs 1,992 nodes and 790 collision shapes after hydration. Cold construction 8.17s and deferred group wake 3.03s on this isolated native run (not Android timings, no whole-game memory or FPS estimate). The deferred step is synchronous for support continuity and can still take a frame longer than normal; the lead is deliberately large. Physical Android traversal needs retest.

The derived vista is not a new authored world asset. Regenerate it when the original canyon settlement source geometry/materials change, after current scoped native terrain proofs:
```
godot --headless --path . --script res://tools/land/canyon_settlement_vista.gd -- user://canyon_settlement_mobile_vista.res
```
Copy the successful new resource into the isolated final export checkout, update the exact vista SHA pin in CanyonPlace and re-run the native fixture plus visual review. Original source masters stay in the repository.

This local-startup improvement is independent from the separate, strictly verified physical streaming package. Whole-file slope decode and safe resident cell eviction remain separate future work.
