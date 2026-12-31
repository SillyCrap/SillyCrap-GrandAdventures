# Follow-up: bounded immediate high-slope CPU retention

Supersedes only the aggregate scratch/headroom estimate in `CHUNK_SLOPE_SCATTER_RETENTION_DEC31.md`. The ordinary Android export compaction still happens after exact full publication, never on a certified or unverified partial stream. Source tools still explicitly opt in. No source masters, world, collision, scene, or prior repeat-build fix changed.

Before each kind, validate the actual original scalar/array/Transform3D row schema and conservative serialized bound (192B per placement, 64B per batch, 128KiB margin; original serialization uses 152/28B). Check current traced allocation headroom against the previously achieved process peak at each serialization, compression and decompression step; previously retained packs count against current allocation. The original dictionary is retained whole until all kinds pass. Authenticate exact internal decompression by SHA-256 with the original serialized byte array released before verification; native tests independently compare restored original source bytes. If a prior peak is unavailable/invalid, an exact decode check fails, the peak is exceeded, free memory is too low, or any bound fails, retain the original source dictionary. No guessing mobile headroom. OS available memory floor remains 64MiB.

Final true-immediate native test calls compaction directly after ordinary full slope construction, before any scene digest or auxiliary QA allocation expands the high-water mark:

| Scope | Current before | Current after | Prior and after process traced peak | Sampled temporary extra |
|---|---:|---:|---:|---:|
| Lower | 203,653,782B | 202,307,993B | 208,451,746B (unchanged) | 1,171,646B |
| High | 315,827,850B | 311,851,264B | 320,669,470B (unchanged) | 3,743,203B |

Both now admit this genuine immediate native post-build case. Lower 1.346MB and high 3.977MB retained static reductions. Across scoped runs lower pack ~27–31ms, high ~84–283ms (largest with concurrent fixture), restoration ~5–24ms; work is startup-only, not gameplay per-frame. Actual Android process/GPU/native malloc/device peak behavior remains unverified; if counters/headroom are insufficient, it retains raw source. These are modest memory savings, no claim Android crashes are fixed.

`godot --headless --path . --script res://tests/slope_scatter_retention_qa.gd -- lower immediate` and `... -- high immediate`: 3/3 and 4/4. The existing complete scene checks re-run 11/11 lower, 14/14 high; exact baseline first high source heights/meshes/rows, repeated original LOD/record/shape registration signatures, 5 real physical ground support probes per slope, original lite/full Bowl append identity, and original Dragon/Weaver tread flags unchanged. No full case actual five-character, device or LAN session claimed. Existing signed cache admission unchanged and existing source-based certification must still be regenerated for any new code fingerprint.
