# Boxing gloves are equipment

Larry and Stiffles have bare hooves in the imported base models. Their
authored gloves are separate prop scenes under `assets/models/props`.
`Powers` mounts a pair on the front-hoof bones only while the timed
boxing power is active. All other selectable characters use separately
fitted cuffs on their wrist, flipper or hoof bones; Super Slug uses his
articulated forearms. Crowd NPCs keep their lightweight visual fallback.
Refreshing the power replaces the pair, switching
powers or expiring removes it immediately, and equipment is per pet.

To regenerate the props, use the hero GLBs from commit
`e5012c14cc150888c0e194fd9f75f5fc6f31453c` with
`python tools/rig/split_boxing_gloves.py SOURCE.glb BARE.glb EQUIPMENT.glb`.
The split preserves the remaining body meshes, skeleton, skin weights,
animations and attachments, including Larry's separate scarf. Godot's
ordinary glTF scene import handles the separate equipment props.

`tests/boxing_gloves_power_qa.gd` exercises the live grant and expiry
logic in Main across five local seats, plus the articulated Super Slug.
