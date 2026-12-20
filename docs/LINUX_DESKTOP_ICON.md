# Linux and Steam Deck desktop icon

The Linux game already contains its window icon. The optional desktop ZIP also
holds a shortcut installer for the desktop application menu.

1. On Steam Deck, enter Desktop Mode. Extract the ZIP to a folder you intend
   to keep; the shortcut points to the game there.
2. Open a terminal in that folder and run:
   ```sh
   chmod +x ./GrandAdventures.x86_64
   python3 ./install_linux_launcher.py
   ```
3. Look for **The Grand Adventures of Stiffles & Larry** in the Games section of
   the application menu. If you move the game, run the installer again from its
   new location. To remove the shortcut and icon without deleting saves or the
   game, run `python3 ./install_linux_launcher.py --remove`.

The helper only changes this user's desktop menu and icon. Steam's non-Steam
library entry and its artwork are separate: add the game in Steam if desired and
choose the supplied `grandadventures.png` as its custom icon. Running either the
raw executable or the helper does not register a Steam entry automatically.
