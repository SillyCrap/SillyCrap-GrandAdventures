# Dedicated combat: Carl, Alf and Belton (Dec 31)
These extra attacks retain the original normal X moves, the original rig
and native dodge clips. Deliberately hold Dodge/RB and tap X when enrolled
in a real fight or reacting to a real PvP hit. No exploration override,
power override, attack authority change, or network protocol change.

- Carl: forward right forehoof snap; three original planted hooves.
- Alf: backward left haunch kick; three original planted hooves. Existing
  guitar performance retains priority.
- Belton: left southpaw hook with planted feet and opposite guard hoof.

The offline Godot author generates dedicated native AnimationLibrary
resources, uses each imported bone chain and native bend pole, holds the
support contacts, and returns to the original idle pose. Measured contact
bone fore/aft travel and largest support error in native skeleton units:
Carl 0.31849/0.0001473, Alf 0.29976/0.000000254,
Belton 0.18367/0.015784. Actual weighted bone contact is swept between
physics samples; the existing enemy and PvP acceptance code owns damage.
No changes to original Meshy model, joints, authored primary moves or
world geometry.

Scoped native Godot QA: 30/30 (original physical Pet, actual floor,
three new native resources, original bone track endpoints, no exploration
chord leak, real live button input, exact native authoritative SnowEnemy
single-hit damage, bounded motion and natural recovery).
Not a physical Android/desktop playtest. Online input uses the already
verified held-Dodge + action edge protocol 23.

Regression after installation: original roster moves 1419/1419;
original hero strike and recovery fixture 28/28, both native exit 0.
