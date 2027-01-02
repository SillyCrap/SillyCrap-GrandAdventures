# GPU relief / silhouette parallax research (author only)

Not active in the game, not an approved visual change, not a release candidate.
This folder preserves exact scoped source and experiments without changing
runtime materials, physics, terrain/cache identities, or player settings.
The proposed integration patch is inert text; DO NOT apply until full native
certification and user visual review. The stronger Ultra appearance is unreviewed.

## Native authored fixtures

Requires the actual game checkout and Godot 4.8 native binary. The helper
restore_fixture.py copies the current genuine game-owned textures/import
settings and exact native rock/Mats shader into a new isolated project outside
the checkout. No asset binaries are stored here. The generated JSON records
actual source SHA256s; it is NOT a release/cache certificate. Templates have .gd.txt suffix deliberately: the game editor must never scan, preload or compile these author-only snippets; the restorer removes the final .txt in the isolated project.

Example:

    python tools/qa/spom_pilot/restore_fixture.py --repo . --out /tmp/spom-native-review --fixture native
    godot --headless --path /tmp/spom-native-review --editor --import
    godot --headless --path /tmp/spom-native-review -s tests/spom_native_strong_review.gd
    godot --path /tmp/spom-native-review --rendering-method forward_plus --rendering-driver vulkan -s tests/spom_native_strong_review.gd

    python tools/qa/spom_pilot/restore_fixture.py --repo . --out /tmp/spom-painted-review --fixture painted
    godot --headless --path /tmp/spom-painted-review --editor --import
    godot --headless --path /tmp/spom-painted-review -s tests/spom_painted_strong_review.gd
    godot --path /tmp/spom-painted-review --rendering-method forward_plus --rendering-driver vulkan -s tests/spom_painted_strong_review.gd
    godot --path /tmp/spom-painted-review --rendering-method forward_plus --rendering-driver vulkan -s tests/spom_strong_global_review.gd

Native rock fixture uses the real procedural Rocks.crag(2,false,false) and
original land_rock shader/texture arrays. The six painted-material fixture uses
actual authored ordinary color/height/normal textures and actual Mats.SNOWY
triplanar/roof/wood/masonry logic on a controlled native box surface. It is a
material fixture, not a fully inhabited town or gameplay screenshot.
Earlier RTX 4090 fixture measured native crag close baseline .218 ms
vs prior Ultra .493 ms; no shader stderr and 46/46 structure. Earlier six painted
fixtures measured .073/.318/.362 ms baseline/High/Ultra, 389/389 checks and no
shader stderr. Stronger candidates: native 38/38 headless and painted 198/198,
actual stronger appearance/performance not yet approved. Fresh archived/restored native and painted fixtures independently reran 38/38 and 198/198; strong global structure 339/339 on Godot 4.8 headless. No claim that these
numbers represent the whole game's frame time.

Global policy test compares exact same independent duplicate materials in
Standard→High→Ultra→Standard, captures images and checks pixel identity on
return. Without a GPU display it verifies source and parameter structure only;
it cannot certify actual GPU pixel identity.

## Visual direction
Increase natural-looking depth and recessed seams, not UV stretching or shadow
overkill. Material-specific scales, bounded grazing ray, original PBR and snow
masks, no geometry changes. No silhouette cut on paths, walls, tiles, timber,
snow, foliage or gameplay/collision geometry. Native solid crag POM only;
silhouette shader separate, explicit closed noncollidable decorative proof.
The next visual decision should use matched actual rock/environment shots,
inspecting grain direction, snowline and camera motion; don't increase depth
blindly from board samples. Stronger Ultra is a candidate, not a claim
that it looks better. High and Standard retain prior behavior.

## Integration is not applied
See proposed_integration.patch and RECERTIFICATION.md. The proposed runtime
files were matched against exact current GitHub main blobs when this archive
was prepared; check again before applying. Strict cache guard identities and
all runtime source certification must be regenerated with actual native owner,
building and region authority. Never bypass or restamp proofs.


## Scope-specific source factory and cache check

The follow-up fixed an unsafe conversion of an unset shader parameter (Nil)
to bool: exact eligibility now requires has_hmap and has_normal_map each equal
true. Actual Mats/Rocks source factory checks are 58/58 on headless Forward+
and 46/46 on headless Compatibility, with no script/shader errors, including
procedural and unset-map fallback. Neither result proves real GPU rendering.

The actual source tests under fixtures/actual_source remain .gd.txt inert.
Only copy to a disposable current-source QA checkout to run Godot. The region
parity fixture assumes matching freshly generated candidate/baseline user
roots and runs the original reader. It does not confer native host authority.
Bog and Stump full/mobile achieved 20/20 per profile, 74 total cells, four
current pack accepts and four stale old pack rejects. Source dependency hashes
unchanged after the helper-only nil correction. See VALIDATION.json.
