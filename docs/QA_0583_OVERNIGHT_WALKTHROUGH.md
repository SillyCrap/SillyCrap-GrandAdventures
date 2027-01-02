# 0.5.8.3 overnight gameplay walkthrough — Jan 1–2, 2027

## Release boundary

This is a source QA/polish pass while the owner waits for the opening video from Grok. The official downloadable release remains 0.5.8.2. The 0.5.8.3 source is **not** an all-platform exported, signed or physical-device verified release. Do not infer a 4090, Linux/Deck, or OnePlus framerate result from native headless tests. Do not replace Grok's opening film or infer completion from branch activity.

## Completed production changes

| Main commit | User-facing correction | Evidence scope |
| --- | --- | --- |
| `b2363cb3` | Keyboard E is camera-only, touch input ownership/pause/focus cleanup, correct separate P2 sprint. | 115 scoped native input/camera/combat/switch/context/controller checks. |
| `feeb8078` | Nearby idle player cannot steal resident conversation; actual arcade and police interactions show own mapped control, patrol waiting cue. | 15 new native interaction, 30 existing context, 39 shop discovery, 11 ferry, police custody/wallet, combined touch check. |
| `396a563b` | Spires snow encounter's authored route window no longer overlaps protected approach margins. | 183/183 on each normal and mobile profile; original support/clearance/safety and difficulty unchanged. |
| `c5400331` | Readable scrolling journal, active jobs first, paid guide ownership follows real substitute carrier without another debit. | 24 guide, 10 journal, 15 save and 79 atlas checks. |
| `85b6125f` | Cart call can retry, jumping in stopped carriage does not release arrival lock; roster changes require stepping off, clear station signs. | 23 native transport/UI, 17 switch, 22 roster checks. |
| `d400b3d8` | Losing pad does not fire held charge or short-release flight; persistent seat-specific reconnect. | 16 native gesture/HUD and 13 five-seat paused recovery checks. |
| `9a109a1c` | Actual Doc dungeon/recipe availability, keyboard/controller/touch Jui labels and no-charge/use rejection feedback. | 12 inventory, 17 Doc journal, 30 context, 26 Jui state checks. |
| `e109d4e4` | Delayed SillyPad identity cannot unbind a usable fallback before unavailable streamed-seat admission refuses. | 11 native assignment and 13 existing paused recovery checks. |
| `bae47bfc` | Physical dock wooden board coplanar corner trim removed; previously eliminated Bog indoor trees cannot recur from a stale cache. | 39 board geometry, 21 berth/ferry, 13 Bog/cache; no physical GPU flicker claim. |
| `4ed81c7d` | Prevent checkpoint Bears from interrupting the opening escort at Jade market, Bog junction and Bee cave mouth. | 41 native escort-stage and 35 home/transit checks. Actual Mayor and cave route 12/12 from genuine saved post-Queen stage; see below. |
| `6510bc28` | Refused committed town attacks no longer bypass real contact/cooldown/protection via generic fallback ragdolls, shoves or effects. | 52 native checks; valid hits, lethal attacks, normal Pet knocks, NPC comedy and auth regional staff interactions preserved. |

## Opening campaign — actual assembled native game

A real fresh-source walkthrough beat the original snow ambush with native headbutt input, played the full Queen scene and wrote a genuine `meet_mayor` save. The first attempt at Mayor returned Stiffles to the hut: the diagnostic native GDScript call stack showed `checkpoint_bear.gd:450` on two knocks and `checkpoint_bear.gd:449` on the lethal third hit, on solid Jade market floor. This was a real overlapping story/checkpoint challenge, not a graphics setting problem.

The correction reserves the three original kettle trigger footprints the opening escort crosses only while the enrolled opening chapter remains unfinished. Existing completed rewards and other sites remain normal; the old unresolved receipt remains available; no reward or checkpoint is granted by the reservation. Once the opening completes all 57 mandatory public kettle rewards are still required and the existing full-health Bear rules return. Legacy/unenrolled campaigns are unchanged.

Using that genuine post-Queen save and test-only placement on the previously achieved surveyed market shoulder, the candidate executed the actual Mayor scene, walked the authored route through the Bog, reached the cave overlook, waited for the authentic cast, completed the actual cave reveal and wrote `opening_complete` to disk (12/12). Both scenes restored the camera, control and companion; P2 could not skip P1's scene. It was two native segments, not an uninterrupted fresh hardware playthrough.

A new actual `opening_complete` Continue run placed the players outside the original Jade market kettle trigger and drove the real foot entrance, approach and mapped attack controls. The original full-health Bear landed, no checkpoint moved before victory, the single Jade pot receipt was earned, the original kettle ignited/saved and the real completed-story save was written (8/8). Regression fixture on main `11e50e00`. No cheat damage, invulnerability or artificial receipt in that battle.

Native reproduction scripts: `opening_story_actual_play_qa.gd` (fixture no longer injects forced motion while cinematic controls are held), `opening_story_mayor_checkpoint_walkthrough_qa.gd`, `opening_escort_checkpoint_bear_qa.gd`, and `post_opening_jade_bear_walkthrough_qa.gd`. Run the resume fixtures only in disposable XDG data with their genuine predecessor QA save copied into legacy `save.json`.

## Other systems audited, not rewritten

- Checkpoint/audio recheck: home and transit Bear 35/35; real-time native mixer 25/25 quiet kettle, 13/13 local split audio (P2 Larry's actual voice, camera panning and 5-seat mix do not amplify). Audio measurement uses real-time simulation, not `--fixed-fps`.
- Moldfang: 29/29 actual native scoped manor battle, including Stiffles and Larry separate legitimate seal/drop/reclaim/victory. Two real localhost ENet runs host26/26 and guest28/28 on current protocol24 (test-only stale protocol7 hardcode corrected on `483abd52`), incompatible old version refused, private inventory and reconnect. The later Tarot chain is still held; do not grant Fire Goat completion skin or fabricate later encounters.
- Actual Hall/Doc workshop: 80/80 — surveyed native approach, both heroes enter, four mirrors solve, original two guardians defeated, each authentic tool collected, actual entry exit and Doc menu delivery, native machine permission and SaveGame reload. Ordinary checkpoints intact. No new recipe mapping inferred.
- Later authored rooms: 102/102 scoped — Knives 34 physical hazards/route and one preview receipt plus 11 native guardian-spawn/receipt-guard checks; Cauldron 18, Dragon 17, Weaver 22 actual mechanisms/guardian combat/guarded tool signals and safe physical reverse routes. Not full-world gateway/campaign delivery proof for all four rooms.
- Rare Jinx: currently enabled approved owner-directional sprite manifest and native service; frequency improvement already present 45–130m → 32–96m, matched 256 seeds mean 87.8m → 64.2m per opportunity, unchanged admitted cooldown 125–175s. 19 path/cadence, 23 timed state and actual scoped West Pass terrain/sprite P2-only hit/90s curse passed. No duplicate tuning.
- Later local side jobs: 35/35 scoped actual offer/owner/cargo/reload/return and marker anchor checks; Pip, Casey and Ralph. Completing owner wallet only. No new jobs or reward changes.

## Remaining verification / owner constraints

- Grok's opening movie handoff was not finished when this pass began; no release or external media fetch. Preserve exact approved film and native playback/fallback/skip later.
- Final source-bound streaming package authority and export/signing tests must be rerun on the final combined source after video handoff. Preserve existing Android update signer/package identity, do not silently substitute a new signer.
- Physical Windows/4090, Linux/Steam Deck, Android/OnePlus and real network/hardware playtests are separate. The native source pass cannot establish all frame hitches or texture/asset pop-ins are fixed. Later Tarot encounters remain intentionally incomplete and need real authoring/approval before progression rewards.

### Fresh home-to-Bog navigation

A separate fresh native ordinary Main run on runtime `11e50e00` used actual title dispatch and mapped wake, then physically walked all 16 authored home/hidden-track/Bog approach waypoints. No bridge hop, death or respawn; the opening ambush objective remained available (6/6). This is an ordinary headless navigation test, **not** the selected streamed export or a hardware frame-pacing benchmark. The native route is retained in a dedicated test fixture for future regressions.

### Additional input-label polish

`438e5126`: corrected first-minute navigation and roster move labels for actual keyboard, controller family, touch and alternate strike bindings. Unavailable solo swaps are no longer advertised; real character selection and controller recovery refresh the displayed controls. 15 native label, 22 roster and 16 hotplug checks (53/53); no bindings or story changed.

### Latest cinematic handoff observation

Separate branch `cursor/cinematic-overhaul-5556` advanced to `4ec08a36` with the actual 15.21-second 1080p/720p Theora trailers, stereo Vorbis 48 kHz. Both exact repository files decoded end-to-end with FFmpeg; this validates the media containers, not the native launch integration. The branch document still identifies it as a source candidate. No merge, physical playback, or release claimed by this audit. Confirm Grok's completed handoff and independently review the exact approved trailer integration before final packaging.

Final combined UI regression on exact main 80d5e992 (all overnight runtime changes): contextual resident/arcade 15/15, original contextual interactions 30/30, readable journal 10/10, inventory guidance 12/12. All four exited successfully.
