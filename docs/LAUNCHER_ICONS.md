# Installed game artwork

The same original in-game Stiffles and Larry portraits appear against a teal
mountain mark, without text at icon sizes.

- **Windows:** the preset uses a six-size ICO for the portable executable's file
  icon, and the embedded ICO provides the running window/taskbar icon.
- **Android:** the APK and the separate Play AAB inherit a legacy icon plus
  adaptive foreground, background, and monochrome layers. The launcher chooses
  its own mask. For the Play Console's listing image, use the separate full-square
  `assets/branding/play_store_icon.png`.
- **Linux / Steam Deck:** the game uses the common window icon. The optional
  desktop ZIP contains the same 512 px artwork and a per-user application-menu
  shortcut helper. See [Linux desktop icon](LINUX_DESKTOP_ICON.md). Steam's
  non-Steam library artwork can be set separately; the binary does not register
  itself with Steam.

To regenerate, render the two stock game assets with
`tools/branding/render_portraits.gd` in a Godot window (set
`GRAND_ICON_PORTRAITS` to an existing output directory). Then run
`python3 tools/branding/compose_icons.py --portraits <directory> --out assets/branding`
with Pillow and NumPy. The native render and composition do not replace either
character's in-game model.

Primary references: [Godot Windows icon export](https://docs.godotengine.org/en/4.8/tutorials/export/changing_application_icon_for_windows.html),
[Godot Android launcher icons](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html#providing-launcher-icons),
and [freedesktop desktop entry format](https://specifications.freedesktop.org/desktop-entry/latest/).
