# Passenger fare confirmation

A real passenger ferry presents its boarding player's six-gold choice centered in that player's view. Other split seats keep their own game/camera input. The default selection is Decline, and held inputs at opening cannot confirm accidentally; left/up select Accept, right/down select Decline, and the ordinary Jump/Confirm action chooses that selection. Interact/Back declines. On phones the existing gameplay controls hide while the modal is shown; the two buttons are native clickable Controls. All gameplay inputs and camera gestures for the affected seat are neutral until the modal closes and input is released. This does not freeze the Pet or the world. Acceptance is consent only; the ferry authority reserves the transport and debits the proper wallet just before genuine departure. Decline has the ferry's voluntary dismount grace and existing denial choreography.

A LAN host sends the fare token, cost, and exact seat wallet only to the entitled guest. A reliable reply is checked against the sender's authoritative Pet, current ferry, and current opaque offer token. An acknowledged cumulative edge watermark and the existing host/guest input guards prevent a late gameplay packet replay. The guest keeps its card in Waiting state until the host snapshot closes it. Neither modal nor reply RPC debits gold.

## Source tests

- `godot --headless --fixed-fps 60 --path . --script tests/ferry_modal_qa.gd`: 11/11, actual Main wrapper, actual Pet input, actual DolphinFerry and host wallet on synthetic flat ports. Keyboard presses open/choose independently, held confirm ignored, forced edges blocked, actual departure only admits the consenting payer.
- `sh tests/ferry_modal_lan_qa.sh godot`: native ENet loopback, host 11/11 and guest 8/8, production NetCoop/Gate/Panel and a narrow fare authority fixture. Stale token rejected; one private offer; actual guest input; validated single host reply; guest closure only on host snapshot. See ferry authority fixture for additional native charge/gag and real route behavior checks.

Controller mapping uses each seat's existing action prefix; Android pointer controls use native GUI touch emulation. Neither physical gamepad nor physical touchscreen hardware was available in this cloud fixture. No performance or final device-render claim is made.
