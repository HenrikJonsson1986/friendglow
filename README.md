# FriendGlow

![Illustration](art/preview.jpg)
*An illustration of the idea. In game the highlight is a coloured border on raid frames and nameplates.*

Find your friends at a glance. Put a name on your list, pick a colour, and that player gets a border in your colour on the raid frames and around their nameplate. Made for busy battlegrounds, but it works everywhere.

**Only you need the addon.** Nothing is sent to anyone, and the border is only on your screen.

## How to use
- Right-click a player's portrait, raid frame, or name in chat and choose **Highlight**. Right-click again for **Highlight colour** or **Remove highlight**.
- Or type `/fglow add Fader Tom green`. Spaces and capital letters in names don't matter, and it works on any realm.
- `/fglow remove <name>`, `/fglow list`, `/fglow colors`
- Colours: green, blue, pink, orange, cyan, purple, yellow, red, white, or a hex code like `ff8800`.
- Creatures can be highlighted too (right-click their portrait): every creature with that name gets the border.

## Good to know
- Friendly nameplates are off by default in WoW: Shift+V turns them on.
- In some instances the game hides friendly nameplates from addons. Then the raid frame still shows the border.
- WoW doesn't let addons draw on the characters themselves, so the border is on the frames and nameplates (the picture above is an illustration of the idea).

## Install (Windows)
1. Download the installer: https://github.com/HenrikJonsson1986/friendglow/releases/latest/download/FriendGlow-Installer.zip
2. Right-click the zip, choose "Extract All...", and open the extracted folder.
3. Double-click **Install FriendGlow.bat**. If Windows says "Windows protected your PC", click "More info" and "Run anyway". It finds your game folder and copies the addon in.
4. Restart the game, make sure FriendGlow is ticked under AddOns at character select, and type `/fglow`.

**Updating:** download from the same link and run the installer again. Your settings are kept.

**By hand:** copy the `FriendGlow` folder from inside `files` into `World of Warcraft/_forever_/Interface/AddOns/`.

## Privacy
FriendGlow sends nothing over the network and talks to no websites. Your list is saved in the game's saved settings for your account.

## Credits
The addon code is MIT. The icon was made for FriendGlow.

---

# Developer notes

WoW: Forever addon (Interface 16001): a list of names with a colour each; those players get a border in that colour on Blizzard's raid and party frames and around their nameplate. Right-click menus add Highlight / Highlight colour / Remove highlight. Works alone: nothing is sent to other players. What it does for players: the top of this file. Messages for friends: `FRIENDS_INSTALL.md`.

## Layout
- `FriendGlow/`: the addon. `FriendGlow.lua` (list, border, `/fglow`), `Menu.lua` (right-click entries via `Menu.ModifyMenu`), `Media/icon.tga`.
- `installer/`: the friends' double-click installer (`Install FriendGlow.bat` runs `install.ps1`).
- `art/`: `STYLE.md`, `comfy.py` (paints with ComfyUI on the worker PC), `make_icon.py`, `preview.jpg`. Paintings go to `art/source/` (not in git).
- `build.py`: builds the zips; `.github/workflows/release.yml` publishes a GitHub release for each version tag.

## Test in game
`python -I build.py --install` copies `FriendGlow/` into the Forever AddOns folder. A new file needs a full game restart; a changed one only `/reload`.
Lint from this folder: `& "C:\Program Files (x86)\World of Warcraft\_dev\tools\luacheck\luacheck.exe" --config .luacheckrc FriendGlow`.

## Release a new version
1. `python -I build.py --bump patch --notes "What changed"` (or `minor` / `major`): raises `## Version` in the .toc, adds a CHANGELOG entry and builds `dist/` (`FriendGlow-<version>.zip`, the plain addon zip; `FriendGlow-Installer.zip` for friends; `release-notes.md`, the release text).
2. Commit, then `git tag v<version>` and `git push origin main --tags`. The GitHub Actions workflow checks the tag matches the .toc version and publishes the release. The friends' link then serves the new installer:
   https://github.com/HenrikJonsson1986/friendglow/releases/latest/download/FriendGlow-Installer.zip

## Blizzard's add-on policy
Checked 2026-12-13 against the UI Add-On Development Policy: free, open code, no ads or donation requests, no network traffic, T-rated content, only official APIs (`Menu.ModifyMenu`, nameplate and raid frame textures).

Releases go out on GitHub only (no CurseForge).
