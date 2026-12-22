# Honey Bog — working wax & honey stall

The existing **Wax Weigh House** in Willow Bank Hamlet now has real local
life rather than an empty counter. Preserve its authored architecture,
public sloped bank ramp, original six frogs, private neighboring house,
honey pools and dry checkpoint. The only new player collision is the
previously solid-looking countertop and its body, fitted to its existing
visual footprint; center/right-side walking aisle remains open.

- Two current imported honey jars, small honeywax sample tray, wooden
  nameplate and brass/wood balance with tiny wax block and weights, all
  set on the existing counter top. The beam moves slowly and pans rotate
  against it to remain level. A small hanging lantern and near-only warm
  lamp light the stall. No gameplay pickup, charge, currency, trade,
  progression unlock or fake quest is introduced.
- Three actual rigged locals: Madame Croak (taller frog vendor),
  Wax Auditor Ribbert (young frog), and Skim the Rat (unreliable tax
  collector). Their work/idle/chat stops occupy real native porch floor
  at y=.30 in the house's coordinate frame, on opposite sides of the
  central aisle. Character-specific rigs, actual bone animation and
  silly dialogue are used. Collision layer 0 prevents them blocking
  players; they are not in the global Folk group, roster or network
  snapshot. None changes any existing six original named frog routines.
- The scene uses the same nearby local-player wake logic as other
  regional crews, with 45m activation / 58m deactivation hysteresis.
  Worker physics/animation, moving balance and warm point-light sleep
  when all local heroes leave.

Native diagnostics:
`tests/bog_workshop_survey.gd` records the native boardwalk, bank and
porch collision surface, and exports the actual in-game visual terrain
for the cropped renderer. `tests/bog_workshop_native_views.gd -- <output> --context --populated`
renders the actual workshop and its nearby native basin/boardwalk/grove
builders (scoped, not the whole map). `--legacy --context` removes the
new local scene for matched baseline. Actual Main route/actor gate:
`godot --headless --fixed-fps 60 --script tests/bog_wax_workshop_main_qa.gd`.

No release, device frame-rate claim, or Android missing-terrain fix
claimed in this local improvement.

Final exact assembled Main: both Stiffles and Larry walked the real
bank-to-counter approach and back with no jumping or respawn. Native
raycast hit the new fitted solid counter, while the real center aisle
remained open. All three new local workers visited both routine stops;
70 / 70 / 90 independent sampled skeleton pose changes and actual local
spoken lines were observed. Balance angles ranged −0.115 to +0.107 rad
with the pans remaining level; all three rigs, balance and point light
slept again when the heroes left. All six existing frogs remained
registered; no new local actor entered the global Folk network roster.
Actual Main exit 0. Four native contextual cropped views passed; the
camera crop shows the actual landscape material masks, nearby honey
basins, boardwalks and wetland groves, not a fabricated concept image.
