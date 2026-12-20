#!/usr/bin/env python3
"""Install or remove the game's icon and launcher in this user's Linux app menu."""
import argparse
import os
from pathlib import Path
import shutil
import struct


APP_ID = "io.github.sillycrap.grandadventures"
TITLE = "The Grand Adventures of Stiffles & Larry"
HERE = Path(__file__).resolve().parent


def key_value(value):
    # Apply the general Desktop Entry string escaping after Exec quoting.
    return value.replace("\\", "\\\\").replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")


def exec_path(path):
    if "%" in path or any(ord(ch) < 32 for ch in path):
        raise ValueError("Move the game to a folder without % or control characters before installing.")
    return key_value('"' + "".join("\\" + ch if ch in '\\"$`' else ch for ch in path) + '"')


def run():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--binary", type=Path, default=HERE / "GrandAdventures.x86_64")
    parser.add_argument("--icon", type=Path, default=HERE / "grandadventures.png")
    parser.add_argument("--remove", action="store_true", help="Remove the shortcut and icon only")
    args = parser.parse_args()
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    if not data.is_absolute():
        data = Path.home() / ".local/share"
    desktop = data / "applications" / (APP_ID + ".desktop")
    icon = data / "icons/hicolor/512x512/apps" / (APP_ID + ".png")
    if args.remove:
        desktop.unlink(missing_ok=True)
        icon.unlink(missing_ok=True)
        print("Desktop shortcut and icon removed; the game and saves were kept.")
        return
    try:
        binary = args.binary.expanduser().resolve(strict=True)
        source_icon = args.icon.expanduser().resolve(strict=True)
        if not binary.is_file() or not os.access(binary, os.X_OK):
            parser.error(f"Game is not executable: {binary}")
        with source_icon.open("rb") as stream:
            header = stream.read(24)
        if len(header) != 24 or header[:16] != b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR" or struct.unpack(">II", header[16:24]) != (512, 512):
            parser.error("The app-menu icon must be a 512×512 PNG.")
        entry = (
            "[Desktop Entry]\nType=Application\n"
            f"Name={TITLE}\nExec={exec_path(str(binary))}\n"
            f"Path={key_value(str(binary.parent))}\n"
            f"Icon={APP_ID}\nStartupWMClass={TITLE}\n"
            "Terminal=false\nCategories=Game;AdventureGame;\n"
        )
        desktop.parent.mkdir(parents=True, exist_ok=True)
        icon.parent.mkdir(parents=True, exist_ok=True)
        if source_icon != icon.resolve():
            shutil.copyfile(source_icon, icon)
        desktop.write_text(entry, encoding="utf-8")
    except (OSError, ValueError) as err:
        parser.error(str(err))
    print(f"Installed Linux app-menu shortcut: {desktop}")


if __name__ == "__main__":
    run()
