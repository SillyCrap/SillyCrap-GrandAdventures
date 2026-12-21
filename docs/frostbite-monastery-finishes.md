# Frostbite Monastery: stone and roof finishes

- The existing hall, tower and cliff-shelf buildings retain their meshes,
  layout and collisions. Rock Face scan color and normal replace painted
  cobble walls. Local cutoff stone is used on quoins, foundations and
  stair caps. Roofs retain their existing sloping tile coordinates and
  snow blend, with warm ochre on the hall, tiered tower and bell canopy.
- The court uses the same stone coverage and reactive powder/snow atlas.
  Mineral color, fine grit and cobble normal maps give worn faces and
  seams distinct finishes. The original cobble UV still drives snow
  lodging in the joints; the scans do not stamp extra geometry or
  painted snow onto the approach.
- The texture resources were already in the game. Only the monastery
  court adds new texture bindings to the regional powder shader; other
  regional pavers retain their original settings. No new texture imports.

## Checks

- `tests/frostbite_finish_views.gd`: render the live builders on a cropped
  sample of the real upper mountain at the same terrain mesh spacing.
- `tests/frostbite_stony_tread_qa.gd`: check that the live hall and tracked
  court bind their material maps, walk both directions without jumping,
  and check five-seat grass wake and culling. Physical devices are not
  covered by this check.
