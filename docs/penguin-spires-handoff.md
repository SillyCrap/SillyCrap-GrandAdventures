# Walter's Penguin Town: frozen first-pass candidate

This candidate branch is a handoff to Astra, not a change on main. It already includes the one-line hook in `scripts/climb_towns.gd` and retains Lantern Pass walking snow. It uses existing materials; there are no texture or model downloads. Keep the original trail, two ropes, pad heights and lookout.

- West: honey market and sheltered counters on gold roofs.
- Middle: roofed cliff galleries around the original lookout and a short,
  guarded flight-practice overlook. No unlock, fly requirement or launch logic.
- East: taller covered houses and lower residential shelves.
- Both sides of each upper pad have a dry ramp and guarded gallery, now bedded
  into the original slope to avoid a tiny toe that stopped Stiffles.
- Visible low shelf shells do not yet have stairs. Homes are shell-only; build
  real at-grade doors/interiors next, with no teleport. No penguin residents,
  honeyfalls, or upper covered bridge are implemented. Leave the existing bridge
  routes usable before adding any upper connection.

The isolated native baseline confirmed 306 ground and 306 walk-height samples
before the final extended-toe refinements. Initial movement found a tiny arrival
lip and then confirmed the longer toe resolved it on the west and center slopes.
A companion Larry interrupted one solo verification; the corrected test parks
him at the hub using actual split-screen. Full through-route confidence is
separate: root independently reproduced an original west rope approach stall
without this patch. No alterations to old bridge collision are proposed here.
