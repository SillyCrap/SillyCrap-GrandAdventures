# Tarot acquisition presentation

The encounter authority must only call
`preload("res://scripts/tarot_reward_popup.gd").show_for(main, slot, card_id)`
after an actual successful Tarot acquisition, not on every frame, repeat defeat,
save restoration, or inventory refresh. This call never awards a card or changes
story/battle progress. It returns true if the requested seat has a live, visible
local view, valid art, and no other active Tarot popup. Suppression/expiry is
presentation-only; lack of a local view must never prevent an authoritative award.
LAN authority should route a one-time notification to the receiving seat's local
client; the UI rejects remote views on the host. No broadcast overlay.

The reward is centered on the existing Main.Player.view seat rectangle (including
the compact fifth view), using the authentic current deck's full face and back.
Card 2 is Venom Coil Medusa, res://assets/ui/tarot/face_02.webp (1536x2048), with
res://assets/ui/tarot/back.jpg (864x1152). The animation is intentionally 4.35s:
a warm circular seal/god-ray bloom fades in, the back flips through 1.5 rotations,
the authentic face settles, a diagonal sheen sweeps across the visible card,
gold star flecks and captions appear, then the entire reward leaves. There is no
opaque full-screen mask, sound/music, input grab, gameplay freeze, camera shake,
or texture alteration. It uses one transient Control and simple CanvasItem draw
geometry; no lights, 3D particle rigs, postprocess, or persistent process loop.
On view removal, the node and its texture references are freed with the view.
The presenter supports the authentic deck art but doesn't unlock any boss.

## QA
Godot 4.8 compact native QA:
`godot --headless --path . --script res://tests/tarot_reward_popup_qa.gd`

20/20 assertions, exit 0. Actual Main.Player records, Main.layout_rects,
PlayerViewPanel/SubViewport, real deck art, local seat 2/fifth independent rects,
non-capture and clipping, duplicate suppression, invalid, remote, and leaving
seats, dynamic resize, projected card-edge width, UV-band clipping, real 4.35s
lifetime, and freeing a view mid-presentation. Fixture intentionally does not
start the entire mountain world. Two ObjectDB leak warnings on detached Main
fixture teardown; no runtime script errors. This environment lacks a graphical
display/Xvfb, so final pixel/render fidelity, guest-device notification
integration, and real boss-defeat flow require the integrated playtest.
