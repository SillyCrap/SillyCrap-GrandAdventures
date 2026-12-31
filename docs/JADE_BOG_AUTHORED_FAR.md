# Jade Valley and Honey Bog authored far building assembly
This is the same original-author far-only contract introduced for Harbour, applied to all 19 standard Jade houses and all 6 standard Bog houses. It is construction-time reuse at the ordinary mobile/lite/plain profile; it is not a new physical streaming certificate or a claim of lower terrain residency. Near geometry, door state, springs, bodies, colliders, textures and sockets still come from the original live assembly. All original route/support and settlement ownership remains live, including Jade's opening preflight and Bog's retail/docks. Frog-specific hut assembly is unchanged.

The native source tool `tools/land/pack_jade_bog_far.gd` uses each actual production house order and actual terrain ground callback; the asset contains 25 original far render mesh records with no additional node or collision authority. Its immutable SHA-256, source assembly identity, engine hash, graphics profile, exact chosen source piece registry, near plan and final-order validation fail closed to ordinary procedural assembly. Consumed packed rows are discarded after decoded native mesh ownership is passed to the live builder. The source master and fallback remain unchanged. Signed assembly and building stream admission is untouched.

Native source proof on Windows Godot 4.8 Compatibility/headless, isolated user data:
- Actual full Jade/Bog ordinary town loops in separate native processes: reference 3/3, cached 59/59.
- All 25 native far meshes were admitted; zero misses. Exact native near and far arrays, material roles, body state, door geometry/state, collision descriptors, placement, LOD bounds/ranges, sockets and actual original settlement ownership all matched.
- All 25 native bodies registered the original exact shape counts; at least five independent original bodies supplied physical support rays.
- GateStreet and five original named opening buildings remain present; Bog retail/boardwalk/dock route owner names and sockets are unchanged.
- Other profile retains ordinary procedural assembly; used packed rows are no longer retained.

Reproduce with a disposable profile, never a player save:
```
godot --headless --path . --script res://tools/land/pack_jade_bog_far.gd -- user://jade_bog_far_trial.res
godot --headless --path . --script res://tests/jade_bog_far_bake_qa.gd -- --qa-jade-bog-far-reference
godot --headless --path . --script res://tests/jade_bog_far_bake_qa.gd -- --qa-jade-bog-far-source
```
Authoring requires updating the immutable identities in the provider if source inputs change. The exported resource is selected only at the ordinary eligible native graphics profile, and missing or mismatching assets use original generation. Physical Android/export runtime remains unverified; combined startup benchmarking is reserved for the final applied round.