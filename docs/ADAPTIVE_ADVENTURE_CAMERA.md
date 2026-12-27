# Adaptive wide adventure lens

The existing per-player camera selector (Shoulder, Adventure, Low, Normal,
High) remains the same Settings slider and preserves original framing,
movement, rotation and input. Adventure already pulls its camera from 3.0 m
near walking to 5.6 m at speed, while the shoulder preset is 1.6 m. Its
previous narrow walking lens was 38 degrees vertically.

The new native Camera3D lens widens in the **planned** near view: close
Adventure is about 72.1 degrees vertical (~104.6 horizontal at 16:9), and
the nearest Shoulder is 78 degrees vertical. Low views taper down naturally.
Normal/High fully-out views return to their exact original 62 degrees, and
the Adventure full-speed far view remains its original 64 degrees (existing
charge/glide and speed lines preserved). Changes in adaptive compensation
are bounded to 42 degrees/second, avoiding sharp optical snaps. This is a
wide-angle perspective stretch, not nonlinear barrel-distortion postprocessing;
no new render pass, viewport, screen sampling or HUD distortion. Wider cone
does expose more scene geometry, so rendered device performance still needs
real gameplay checks.

Only scheduled distance and selected preset drive the optical curve.
The physical spring-arm's obstruction-shortened reach cannot influence
the FOV. Existing collision sweeps, movement/reverse recenter, cart physical
ride tracking, ferry panorama and Bubble World overrides remain intact.
Cart/ferry lens priority blends toward their original optical shot. Separate
authored cinematic cameras are untouched.

## Actual native Godot 4.8 scoped tests
- adaptive_adventure_camera_qa 21/21 (actual PetCamera instances in two
  independent SubViewports, true Settings slider callback, native Camera3D
  frustum/rays, actual obstruction, speed dolly, bubble and authentic ferry
  fixed mid-flight optical handoff). Actual old vs new horizontal ray angle
  at 16:9: 62.94 vs 104.60 degrees. Peak per-frame FOV transition .700
  degrees at 60 Hz preset change, .553 speed pullback; no collision pumping.
- Existing camera_directional_input_qa 12/12. Actual player reverse walking,
  lateral move, controller look, touch actions, independent seats, wall
  shortening and recovery.
- Existing minecart_camera_qa falls 12/12 over 257.94 m and descent 11/11
  over 893.98 m. Real jump-aboard, motion and dismount. Both zero rail
  contact gaps, zero sampled camera collider overlaps (64 and 175 samples),
  maximum actual high-speed FOV change .249 degrees/frame; manual look
  continues to work.
- Total 56/56 native checks. No hardware FPS measurement, full-world
  obstacle census, or full ferry ride is claimed.

Only PetCamera source changed; test and this note are new.
