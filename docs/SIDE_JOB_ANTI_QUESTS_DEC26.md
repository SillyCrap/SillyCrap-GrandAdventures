# Optional side jobs: timed offers, private journal and three anti-quests

Owner decisions: existing side jobs are optional, character-specific, modest
1–4 gold; new anti-quests are deliberate exceptions. The ordinary named
Alf (not farm duplicate or Tarot) charges 3 gold at actual busking and
hands over the original fictional honey blunt asset. He returns 1 gold
only when at his real smoke stop. Net cost 2. Purrcy is the existing
ordinary honey-thief cat (Chef Purrcy, cat_frantic, not playable Chef
or Tarot). While visiting a genuinely mounted Jui grove he requests one
actual native plain berry; the player carries it rather than receiving
a berry power. First errand is unpaid; second steals up to 2 available
gold once and uses Purrcy's real grounded running actor, not a clone.
Both use their original species banks (alpaca/cat), caption dialogue,
native animations and anime reactions. No cat reward popup or reward
gold. No real-world substance mechanic is introduced.

All existing Quests.JOBS use the same saved active-adventure clock and
seed. Each character has deterministic independent 300–420 second
offer cycles, with 120–220 second variable expiry and a gap until
another offer window. Chance remains per existing job; when more than
one available job, the next window rotates its choice rather than
rerolling every frame. One genuine available offer per giver; no
offer if the actual required context/prop is missing. Offers are never
listed in the journal. Accepted jobs last 600 active seconds of their
actual owning seat; globally paused, cinematic, disconnected/fainted,
or input-blocked seats do not run their claim timer. A timer is saved
exactly (including fraction), not based on real-world time. On expiry,
the accepted claim and owned cargo disappear, no reward/refund and
10-minute cooldown. Ordinary repeatable completion history remains
clearly Completed until the owner explicitly accepts a repeat. Repeat
cooldown is 600 active host seconds. Rocco's longer special one-shot
summit job remains separate and untimed, but its unaccepted offer is
seeded and timed like other givers.

The animated world-space ! is a local-only camera-layer billboard
with outlined yellow anime art, bob/wiggle and fitted head anchor when
the native rig exposes a head joint. It follows real nearby NPCs and
never forces a rig load. The host projects only vetted nearby offers
to the relevant authenticated guest. It disappears on acceptance,
expiry, actor unload, cinematic, pause, or loss of eligibility. No
arrows or UI/HUD/map clutter. The optional physical Map Fragment
compass supports manual selection of the genuine current live anti-job
target only; unavailable/streamed-out targets return no coordinate.
No automatic compass choice or free fragment.

Host owns all claim, money, berry consume, cargo and run behavior.
Guest has only the authenticated private journal/cargo/clock minutes,
original art and NPC replication. Save/restore never reconstructs a
reward from transient props; the same real owner seat must finish an
anti-job. A completed claim cannot be replayed; a new repeat is a new
explicit paid acceptance. An Alf expiry keeps the original upfront
cost (no refund and no additional debit).

## Native evidence

- tests/side_job_schedule_qa.gd: 33/33, including 30/60 fps deterministic
  windows, randomized bounded independent expiry, rotation, save/load,
  exact 599/600 owner active seconds, disconnected owner's timer not
  decremented by another active seat, no expired award.
- tests/anti_job_lan_qa.sh: real two-process localhost ENet, host 29/29,
  guest 14/14, actual imported Alf/Purrcy/Pets, authentic supported
  Jui grove native collision and original item graphics, actual
  host-controlled remote B edge, remote wallet/cargo/journal/marker,
  explicit native guest map fragment selection, private seat guide,
  complete history, repeated purchase and near-deadline save/load,
  no reward/refund and removal from guest journal/cargo on timeout.
  Scoped test uses an actual surveyed Jui site with a compact native
  floor instead of the full authored world. No physical device/rendered
  camera quality or entire-world playthrough claimed.
