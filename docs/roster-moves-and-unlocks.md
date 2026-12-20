# Playable roster: moves and unlocks

Design draft, not implemented unless marked. The [current roster](../scripts/characters.gd) has 11 selectable characters. They're currently available without earning them. Characters share goat or llama movement presets, and on certain moves a missing or unavailable special falls through to the borrowed attack. The design goal is a different play style, not different particles on identical actions.

**On main:** The five characters who inherited a disabled second jump now get the normal second jump. Existing first-hop heights, movement speed, X actions and Walter’s powered flap stay unchanged. The Main roster regression landed all 11 characters on a 2.30 m test ledge, with one midair boost, reset on landing and the other local seat undisturbed. This is not coverage of every map ledge, a native hardware test or a new download.

## Controls and route rules

- Everyone must be able to traverse required routes: a baseline second jump, a walkable alternate when a tall ledge still favors one rig, and no required character swap. Walter keeps his distinctive second-press flap. Character abilities can open optional shortcuts and toys, not lock progression. Test actual routes on the weakest jumper and in both split-screen seats; do not infer that every ledge passes from an arena test.
- Keep A jump, X main action, B interact, Y swap, RT/L3 sprint and existing menu controls. Prototype RB for a named character signature, with keyboard and touch equivalents. Keep LB/LT/R3 free for now. A signature on cooldown should not trigger a borrowed move. Audit device ownership, menu/transport behavior, join/rejoin, digital and analog bindings, remaps and online host authority before making a new action generally available.
- Keep the full roster available until onboarding, the new-game progression version, 5-seat auto-join, and old saves are handled. Reward one unlock once and share it with local seats in the same world, never overwrite a guest’s profile. Preserve earned results on save/reload. Plan a free trial or practice aid if the activity teaches the locked character's skill. Never require gold or premium items to fill a seat; offer Sandbox or preserve existing access on old saves.

| Character | Distinct move to keep or prototype | Draft unlock (not live) |
| --- | --- | --- |
| **Stiffles** | Keep the charge and headbutt for ice and stubborn props. Try a short planted horn vault as a different movement rhythm from Larry. | Starter. Leave the discovery of his home for a later adventure. |
| **Larry** | Keep the low butt-scoot and steerable fart glide. Try a deliberate drift kick to turn out of a scoot. | Starter. Leave his home reveal separate from Part I. |
| **Carl** | Hoof brace to shove a heavy prop without charging; share honey milk to help a nearby teammate recover at camp. | Take a honey-milk basket to Carl’s Quiet Terrace and help open the pasture gate. |
| **Belton** | Timed short hammer swings on tagged salvage and fittings, instead of a long headbutt; steady a load for a friend. | Bring freight ore to the Brassworks. Help make the replacement hoist fitting and see the crane work. |
| **Alf** | Keep the rear-up guitar and use a longer calming song to move a crowd out of the way or settle a quarrel. No fallback fart glide. | Retrieve a basket of honeyweed at Plateau Farm and help settle a squabble with his music. |
| **Casey** | Keep the jug swig. Give him the requested overdrive sprint: back legs blur, front legs drag, smoke trails; timed with deliberate braking. | Rescue his runaway rope jug near Tumbledown Tavern, then try a short barrel slalom. |
| **Cheeks** | Direct the existing chick squad at a flagged prop or character. Keep his own movement nimble instead of using the goat’s long charge. | Marshal the existing Chick Camp squad through its drills and earn a badge. |
| **Walter** | Keep his steerable second-A flipper flight. Try a low belly slide on snow and ice instead of borrowed scoot/glide. | Cross the practice gap at The Spires with a free loaner or launch assist; the return rope stays usable. |
| **Granny Ram** | Sure-footed horn brace on steep or slippery terrain; a short targeted charm rather than a long charge. | Return the loose chime clapper and ring it with her in upper Lantern Town. |
| **Ralph** | Frog spring or a short tongue grab for marked pickups; keep the flip/weed behavior bounded. Nothing that pulls another player out of their run. | Bring a reed float or honey jar back along Honey Bog’s dry trail. |
| **Gomez** | Toast chestnuts at marked fires and share a short warm-up boost. Any spark only works on tagged braziers, not other players. | Deliver warm chestnuts from Lantern Pass to a traveler by a checkpoint fire. |

**On main: Cheeks’s first signature.** When the original squad is in the fenced drill yard, select Cheeks there and press the existing Action button (X on a controller) to put the visiting chicks on their parade marks. No borrowed headbutt on a drill press or cooldown. Normal action outside the yard is unchanged. The test staged the same ten actors in the real camp, used split-screen Action, and checked expiration and the hidden NPC. No online change. The camp badge is still a proposed unlock.

**Newest playtest direction:** Keep player-versus-player hijinks, with a distinctive prank for each character. Add playable Chef Cat. Allow players to deliberately pick matching characters with independent bodies, inputs, cameras, cooldowns and checkpoint state. NPC visibility must follow all seats, not just the latest seat. Do not enable same-character LAN picks before the snapshot identity stops being keyed by character name.

**Separate future characters:** Bear is currently an NPC; preserve his gym/map gate without treating it as a character unlock. Super Slug is the existing secret design: one cumulative occupied hour in the ring room, grounded cave character, playable form with flight and honey milk after transformation. Do not substitute an easy town unlock for that reveal.
