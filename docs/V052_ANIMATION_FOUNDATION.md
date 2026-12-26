# v0.5.2 animation foundation — owner direction Dec 25

Owner: “Once all animations are in place we are going to post it as v0.5.2.” Follow-up: “I'm going to have Astra go crazy with it tomorrow. Today is get the basics in place.”

## Owner clarification — Dec 25
Tarot bosses and their corrupted/alternate-dimensional variants are a separate roster, not substitutes for ordinary playable characters, townsfolk, or capture beasts. Keep source, rig profiles, review previews, runtime selectors, progression and combat actions separate. A similarly named or visually related Tarot variant (including corrupted Mayor #16, Feral Honey-Thief #18, Tarot Larry and others) must never fill a missing ordinary-role asset. Keep unidentified variants unassigned until their identity is verified. Separate reviews do not imply ordinary gameplay enrollment.

## Scope for today
- Basic authentic rig, natural idle/grounded walk or appropriate airborne/coil locomotion, visible leg/arm articulation, whole-foot support and basic prop attachment. Preserve original source art/texture, all original attacks/run/sprint/flight/salute/shadow and gameplay rules.
- Review derivatives remain separate from production until actual compatible integration. Existing Godot runtime overrides may replace generic walk resources; inspect final authored animation selection for each rig. Use Blender native exports and native Godot animation resource/import API, never hand-write bone/skin/key data into GLB/TS(A)CN/TRES.
- Cover the entire actual roster, including variants and nonhumanoid creatures. Reuse safe native rig/anatomy work; do not force generic walking onto swimmers, flyers, serpents, legless creatures or specialized poses.
- Portrait and animation source cleanup is real work: some scans/sculpts have welded surfaces. If genuinely missing geometry cannot be repaired without visible distortion, preserve original and use a neutral-pose source when supplied. The cat lowered-paw source needs this. Do not fake a clean result.

## Release gate (v0.5.2)
1. Finish basic viable native animation authoring; track each source, candidate, review/compatibility and remaining blockers. User’s feedback on actual previews takes precedence over numerical gates. Ralph's full webbed-sole correction delivered; Badger upright stance and free-arm cat corrections in progress.
2. Integrate compatible verified animation resources in the actual Godot runtime, using the final effective per-character selection/override; preserve all other original actions, gameplay identities, saved progress and controls. Validate some real representative walks/idle/hover and controller/split-player paths; avoid redundant exhaustive tests.
3. Recheck the release checklist, accurate version label v0.5.2, build the actual requested desktop/Deck/Android distribution artifacts locally, attach and verify on GitHub using the established free-tier/no CI-minutes workflow. Do not move or publish existing tags early or label a report-only candidate as runtime finished. Explicit owner direction is publication once basics are in place; physical hardware tests can follow.
4. Hand off exact source/profile/rig/animation mappings, verified runtime integration and explicit visual/model blockers for Astra Dec 26. Astra owns elaborate personality, attacks, character acting, story and full visual animation polish beyond today's foundation. Do not roll those into today's release gate.

See [native Blender workflow](BLENDER_RIG_CHARACTER_WORKFLOW.md), [owner character direction](CHARACTER_BIBLE.md), and [work checklist](WORK_CHECKLIST.md).
