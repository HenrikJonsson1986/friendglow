# FriendGlow

WoW: Forever addon (Interface 16001): a list of names with a colour each; those players get a soft glow in that colour on Blizzard's raid and party frames and around their nameplate. Right-click menus add Highlight / Highlight colour / Remove highlight. Works alone: nothing is sent to other players. What it does for players: `CURSEFORGE_DESCRIPTION.md`. Messages for friends: `FRIENDS_INSTALL.md`.

![Illustration](art/preview.jpg)
*Illustration of the idea. In game the glow is on raid frames and nameplates.*

## Layout
- `FriendGlow/`: the addon. `FriendGlow.lua` (list, glow, `/fglow`), `Menu.lua` (right-click entries via `Menu.ModifyMenu`), `Media/icon.tga`.
- `installer/`: the friends' double-click installer (`Install FriendGlow.bat` runs `install.ps1`).
- `art/`: `STYLE.md`, `comfy.py` (paints with ComfyUI on the worker PC), `make_icon.py`, `preview.jpg`. Paintings go to `art/source/` (not in git).
- `build.py`: builds the zips; `.github/workflows/release.yml` publishes a GitHub release for each version tag.

## Test in game
`python -I build.py --install` copies `FriendGlow/` into the Forever AddOns folder. A new file needs a full game restart; a changed one only `/reload`.
Lint from this folder: `& "C:\Program Files (x86)\World of Warcraft\_dev\tools\luacheck\luacheck.exe" --config .luacheckrc FriendGlow`.

## Release a new version
1. `python -I build.py --bump patch --notes "What changed"` (or `minor` / `major`): raises `## Version` in the .toc, adds a CHANGELOG entry and builds `dist/` (`FriendGlow-<version>.zip` for CurseForge, `FriendGlow-Installer.zip` for friends, `release-notes.md`).
2. Commit, then `git tag v<version>` and `git push origin main --tags`. The GitHub Actions workflow checks the tag matches the .toc version and publishes the release. The friends' link then serves the new installer:
   https://github.com/HenrikJonsson1986/friendglow/releases/latest/download/FriendGlow-Installer.zip
3. CurseForge (once the project exists): Files, upload `FriendGlow-<version>.zip`, game version WoW: Forever / 1.60.1, paste the release notes.

## First-time publishing on CurseForge (you do this yourself)
1. Log in at authors.curseforge.com and create a project: Game = World of Warcraft, Category = Addons (Unit Frames or PvP).
2. Name: FriendGlow. Summary: "Find your friends at a glance: a coloured glow on their frames and nameplates." Description: paste `CURSEFORGE_DESCRIPTION.md`. License: MIT. Add `art/preview.jpg` as an image.
3. Upload `dist/FriendGlow-<version>.zip` as the first file. Review takes a few days.

## Blizzard's add-on policy
Checked 2026-12-13 against the UI Add-On Development Policy: free, open code, no ads or donation requests, no network traffic, T-rated content, only official APIs (`Menu.ModifyMenu`, nameplate and raid frame textures).
