# Two Spoons Ice Cream: Honey Bog approach

The first station is on the existing side yard on the Jade Valley approach to Honey Bog, at `(-162,-31.15,-40)`. Walk off the existing trail onto its short stone spur. The main boardwalk is untouched. There is a solid shop shell, separate lit approach sign, owner's wagon, parked draft animal, scenic station attendant, and torn “Where is Karlson” notice behind the shop.

This is the Bog-side location only. The snowy village, kids rebuilding a snowman, cop's patrol loop, and purchase/arrest gameplay remain open. The game does not yet allow players to purchase or refuel at this counter.

Validation: `godot --headless --rendering-method gl_compatibility --fixed-fps 60 --script tests/two_spoons_qa.gd` mounts through normal `MountainLevel` assembly, checks model and lit poster imports, a shop wall ray, trail separation/no snowy skit, and walks Stiffles and Larry out and back without jumping in the desktop Godot fixture. Android/Windows end-user performance not verified.
