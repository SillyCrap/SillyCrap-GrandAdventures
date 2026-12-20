# Jadeite Mine incline

Walk through the timber arch and jump into the green-lit wagon to descend to the Exchange. On the return trip, follow the surface sign at the back of the shaft. Either platform calls the wagon. The player can get off at the end without a forced return. The 894 m rail uses the same moving floor and wheel contact as the other ore carts. Speed builds on the straight drops and eases off before curves. The original five cart indices stay in order for network snapshots.

The tunnel follows the surveyed track through the mountain. The ground mesh and solid heightfield have matching cutouts with the shoulder triangles rebuilt. The route uses ordinary player collision, gravity and camera throughout. No transition trigger, cabin overlay or forced ride at the main entrance.

Run `godot --headless --fixed-fps 60 --script tests/jade_incline_qa.gd` for the station approaches and append `-- --ride` for the two-way ride. The second fixture starts on the deck and releases the arrival lock to exercise the return run with the same passenger. The outside branches, split-screen frame times on phones and LAN need separate verification.
