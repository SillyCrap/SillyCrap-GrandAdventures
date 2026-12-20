# In-game release updates

Open **Pause → Game → Check for updates**. Desktop installs can download the latest stable release, see live download/verification status and choose **Save and Restart**. Checking or staging alone never replaces or restarts the game. Your existing save location is not changed. A successful update leaves a `.previous` executable beside the same shortcut target.

## Steam Deck / Linux and Windows

- The game reads published Releases, not source commits or Actions artifacts. Drafts, prereleases, older versions, ZIPs and packages for other systems are not installed. A tag without a matching download reports that explicitly and keeps the current install.
- This repository is private. One-time setup: install the official [GitHub CLI](https://cli.github.com/) and use `gh auth login` with an account that already has repository read access. The game does not copy, request, print, or store its token. For Deck Gaming Mode, the updater finds `$HOME/.local/bin/gh` before checking PATH; do the one-time sign-in in Desktop Mode under the same Deck user. On a kid's device, only use an account/credential you intend to grant repo read access. Otherwise use the browser/manual download or manage updates from your own PC; don't install a broad personal token on a shared device.
- A public repository can also use the game's anonymous HTTPS fallback; this does not let unsigned-in clients read our private Releases. **Open GitHub Releases** is the manual fallback. In the browser use only the release's matching raw asset.
- Deck: keep the standalone `GrandAdventures.x86_64` in a writable Linux home folder, mark it executable at first install, and have the non-Steam shortcut point to that actual file. Symlink install targets and filesystems without safe hard-link backups require a manual update. The new executable keeps the original shortcut path.
- Windows: use the standalone `GrandAdventures.exe`. If Windows locks it or its folder is read-only, the updater won't replace it. Close the game and replace it in the browser/download flow. The updater does not ask for administrator access.

## Android

- Google Play beta/store AAB export preset must include `custom_features="play_store"`. **Check Google Play** opens the listing; Play controls download progress, install and signing. No private APK is offered on this build. Beta access and any available update are managed in Play.
- Do not set the feature on sideload APK presets. These report a release if it is accessible and hand off to the signed-in GitHub browser, then Android's APK installer. No in-game private token, silent APK install, or in-game restart. Do not sideload the GitHub APK over a Play install.

## Release checklist

1. Stamp the project's runtime version from the version tag. Publish stable release only after the platform assets are attached.
2. Upload raw self-contained (embedded PCK) Linux x86-64 and Windows x86-64 assets named exactly `GrandAdventures.x86_64` and `GrandAdventures.exe`. The client compares byte count and GitHub's SHA-256 release asset digest before accepting the standalone executable, then checks again before the explicit restart. The digest is for integrity, not independent publisher signing.
3. Attach `GrandAdventures.apk` only for the sideload channel, when appropriate. Do not substitute an AAB on GitHub for the Android installable APK. Publish the Play-signed app update using the separate beta flow.
4. Validate a prior supported desktop release against the actual authenticated GitHub assets, then test a restart from Steam Gaming Mode and from Windows before claiming a full rollout.

References: [GitHub releases API](https://docs.github.com/en/rest/releases/releases), [GitHub CLI release download](https://cli.github.com/manual/gh_release_download).
