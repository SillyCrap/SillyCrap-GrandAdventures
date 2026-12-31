# Region cache dependency identities (phase 1)

Steps 2 and 3 of the existing chunking plan now scope the reusable source proof for the six existing region caches. Each source proof identifies its own generation scripts, shared land/building tools, land shader/texture source, relevant neighbour plan scripts, and only intersecting lower-slope height cells (24 grid squares, shared boundaries and one-sample halo). The height and written mask arrays are hashed exactly, in deterministic row-major cell order; the live Works plan, material/scatter/quality fingerprints are still separately required. Changing dialogue and other non-land scripts, or a remote-only lower-slope cell, does not force this region source payload to be regenerated.

The authoring command still requires the current complete lower file SHA. The final shipped manifest still authenticates the complete lower file, its size, all required regional and building payloads, and the full physical host compatibility certificate. Source schema 2 rejects schema 1 artifacts; rebake the six regions once during the next verified package preparation. Thereafter unaffected region artifacts can be reused instead of rebuilding them after unrelated script or lower-cell edits. A new package still requires its own final signed complete-world proof. No verification gate, physical support or gameplay collision has been relaxed.

Run the current exact-source identity QA:
```
godot --headless --path . --script res://tests/region_cache_identity_qa.gd
```

This change does not yet split the slope payload files or enable neighborhood streaming, add Pass/Canyon cache replay, defer canyon buildings, or validate a shipped package on Android/Windows/Steam Deck. Source IDs migrate without changing any authored world positions, current saves, or LAN authority.
