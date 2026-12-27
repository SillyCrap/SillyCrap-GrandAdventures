# Playable attacks and dodges

ANIM-CAST and ROSTER-01 · Dec 26, 2026

The 12 starters and the unlocked Super Slug each have a movement pattern and attack tied to their own model. Pace and bounce still come from the old kit. A missed special or a cooldown no longer starts a different animal’s move.

## Controls

Use **X** for Action and **RB** for Signature. Keyboard Signature is **C** for P1 or **keypad 7** for P2. Point sideways to choose a dodge direction. Without a side input the character alternates. Casey, Cheeks and Super Slug keep their stationary Signature actions, so move the stick when dodging as one of those three. The touch button changes with stick input. Gloves still occupy Action for everyone.

| Character | Action | Dodge | Other controls |
| --- | --- | --- | --- |
| Stiffles | Tap to headbutt or hold and release to charge | Short backward skip | Charge breaks stubborn rocks |
| Larry | Hold for seated scooting or tap for fart flight | Lateral shuffle | Brake with reverse input. All four hooves point forward. Gloves give him a forehoof jab |
| Carl | Plant the front hooves and kick behind him | Swing his hindquarters to the side | Jump to buck, jump again to flip |
| Belton | Dip into a rising cross with the opposite hoof guarding | Slip sideways and come back inside | Gloves remain a pickup |
| Alf | Play the upside-down guitar while stationary or sweep a forehoof while moving | Two measured steps back | Moving stows the instrument |
| Casey | Swing the tethered bottle locally or stomp with both front hooves on network seats | Stagger out and weave back | Still RB takes a swig locally. Sprint drags his chin through the snow |
| Cheeks | Clap wings or command the squad inside the drill yard | Wing-assisted skip | Still RB honks. Second jump calls Baby Cheeks |
| Walter | Slide on his belly with alternating foot kicks | Paddle through a turn | Second jump starts his flipper climb |
| Granny Ram | Wind up slowly and sweep the cane across the front | Plant and pivot away | The chime trails the turn |
| Ralph | Spring forward with a taunt | High sideways hop | Hold X for the honey haze |
| Gomez | Spin through a full circle | Cut outward and double back | The tail follows the turn |
| Chef Whiskers | Swipe with a paw or slap a nearby local friend sideways | Diagonal pounce | The friendly slap takes no honey |
| Super Slug | Body-check in an eligible encounter | Bank with tucked eyestalks and trailing cape | Hold jump to fly. Still RB drinks honey milk |

## Integration notes

- [Larry’s rig, smoke and physics](LARRY_ACTIONS.md) are included. Use the existing model import and native animation libraries. The other new clips are stored per character in `animations/moves`. The slug uses its existing procedural skeleton.
- The player controller still applies acceleration, terrain, walls and gravity. Dodging grants no immunity. Damage checks use resolved contacts and one hit per target per move. The ordinary roster only supplies the attack signal to the existing encounter controllers. Their authority, health, unlock, cooldown and reward decisions stay separate.
- Keep the LAN host’s seat ownership checks for Cheeks. The local Casey rope stays local. Quest tracking, shop inventory, voice work and guest presentation follow the upstream implementation.
- Regenerate individual libraries with `godot --headless --path . -s tools/rig/author_roster_moves.gd -- belton`. Omit the model argument to rebuild every library in sequence. The runtime loads the selected library without baking poses each frame.
- Run `godot --headless --path . --fixed-fps 60 -s tests/roster_moves_qa.gd` and repeat with `LIGHT_WORLD=1` and `--rendering-method gl_compatibility`. Other fixtures include Larry’s actions and shoulder stress, death ragdolls, smoke, coats and basic motion.
- The fixtures drive live player rigs on an isolated floor. Check the on-device touch layout, real guest and host, multiplayer camera views and frame pacing in a full build before hardware sign-off. Keep Android adventure-loading diagnostics separate.
