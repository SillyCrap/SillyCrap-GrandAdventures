# Jui jui consumption and Ja-Wu stick foley

Owner requested a little more life with berry eating and Ja-Wu hitting sounds. Exact source base verified on `23ea9dee156fa303b2af8ac6682c04bbd583b219`. This is an audio/presentation-only change; original Astra animations, shapes, seeds, item cost, HP, guard routes, cooldowns, quest permissions and protocol 14 are untouched.

## Actual cue ownership

- The plain player berry that enters storage still only has the original pickup pop. Plain anti-job cargo is not eaten. Only existing actual `Pet.chew(true)` or `Npc.chew(true)` (wild consumed fruit, NPC berries including the actual confiscation/chase, charged fruit after successful converted-item spend) arms a small reusable mouth observer on that eater if it has a real active FacePose chew. Non-fruit chewing does not trigger berry sounds.
- The observer reads the real Astra action age and species bite count, not another animation or gameplay timer. Bite at the native .31s contact, brief muffled munches at the existing per-species jaw peaks, swallow at native 1.13s. Spicy's actual `SpicyJui.start` uses the same timed bite, with a brief heat hiss at .47s, cuts munching off at .73s aim, does not play a swallow, and only its actual created physical seed uses the distinct mouth spit at launch. The new spit replaces the generic launch whoosh when available; actual downstream seed impact pop and damage remain untouched. Missing new spit uses its original whoosh. Spicy still has its original offline-only admission.
- No audio if the actual mouth action is cancelled, hidden, unposed/protected or completed before a cue; no delayed barrage if a frame skips multiple munch peaks. One dormant reusable observer per eater, short spatial SFX on existing bounded player pool. NPCs/unsupported models without an active FacePose are not claimed to have a complete timed mouth performance.
- The original authentic Ja-Wu `_herder` selects his target. The wooden swish is at the genuine `play_act`/cooldown commitment immediately before the unchanged .42s delay. Wood impact is only inside existing `_whack` range/grove validation. The recorded hit replaces the redundant generic punch if available; if missing, original punch/bass remains. Actual victim hit, knock, receipt, sound/emote and source combat logic stay untouched. The existing guest whack row already deduplicates, and gets the same wooden impact. No speculative guest swing or new packet.
- Wild guest actual consumption retains existing `jui_power_lan._consume_fx` path (stored and plain anti cargo still only pickup-pop). Converted charge use is a private reliable result: the presentation helper records the exact pending `request_jui("","use")` serial and local presented body's ObjectID. Only the existing new matching successful use ACK on the same body outside a cutscene calls the original `chew(true)`. Failed/duplicate/stale/non-use/wrong-seat/changed-body/disconnect have no new chew. No new protocol fields or server authority, no broadcast invented to other guest devices.
- Existing camera normal framing is 1.6–6.2m (ordinary adventure speed 3–5.6m); mouth reach 9m, wooden/seed reach 14m, unit 1.6m. Gains bite -7, munch -10, swallow -11, hiss -11, spit -7, swing -7, hit -5 dB, positive slight pitch variation (.96–1.07), normal SFX bus and no additional Sub rumble. Does not change audio settings or weather/lens behavior.

## Exact clips

All seven 48k mono short OGG clips are supplied in a separate asset/licensing slice. The integration optionally resolves them at `res://assets/sfx/ambient/`; missing clips never change native hit or fruit consumption.

| Clip | Exact final git blob |
|---|---|
| jui_bite.ogg | a22b6bfa7d4523e4f9af95941629a6c33be0d11b |
| jui_munch.ogg | ec6a1db8d1b22b31efa722be694f30794f583460 |
| jui_swallow.ogg | 39ca51e0872e125e10e0f21dce1cc7ff63389e08 |
| jui_spicy_hiss.ogg | f8d4602459d2cec3e15a3c76c8614c1d9bf7b93f |
| jui_seed_spit.ogg | f69fb9886dffab226acbe1bd3bc665e8404820ee |
| ja_wu_stick_swing.ogg | a0ae8b2271da71af4864c073548e7c7c71c58c6e |
| ja_wu_stick_impact.ogg | 5625847b8c9c5e975428a5bcf63788e310fe8197 |

## Scoped native evidence

Godot 4.8 **37/37**, source integration **13/13**, clean final teardown. Run `python3 tools/qa/jui_foley_scope.py` from actual checkout containing all clips. Uses final exact audio clips and real Godot import/decode plus the actual production Sfx pooled spatial play method; production JuiFoley timing observer; actual extracted Pet/Npc consumption hooks, original Ja-Wu commitment and whack validation, actual existing guest projection/dedup, exact physical seed launch, and reliable guest ACK method. Native test uses isolated physical actors with lightweight mouth age/host validation/receipt stubs, not original rig animation or an ENet connection. Exact source checks verify real wild/stored/cargo/converted callers and unchanged protocol. No change to gameplay or real animation. Actual expanded world, physical speakers/gameplay loudness, and real network sockets not retested. See `qa_evidence/jui_foley_native_37_of_37.log`.

All seven tested OGG Git blob hashes were independently verified on the exact base above after the asset merge. The existing Ja-Wu Perimeter Test scope was retaken after supplying only a no-op audio boundary to its extracted NPC fixture (the actual audio path is covered separately here): **31/31 native**, **16/16 source**, clean output; unchanged personal quest rules and 24-ID vocabularies. See `qa_evidence/jui_foley_perimeter_retake_31_of_31.log`. Changed source names: NAMES OK.
