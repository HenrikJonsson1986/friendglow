# FriendGlow art

FriendGlow's art comes from the same workshop as Stjartgruppen's: follow
`_dev/projects/Stjartgruppen/art-bible/STYLE.md` (gold on dark iron, spiky rims, painterly, ivy as a garnish).

- **Icon** (`FriendGlow/Media/icon.tga`, the AddOns list): a gold-rimmed medallion with a dark
  iron disc and two hooded figures glowing green and pink. Painted with `python -I comfy.py source/icon.png icon --seed 1234`,
  converted with `python -I make_icon.py` (rembg, 128x128 32-bit bottom-up TGA).
- **Preview** (`preview.jpg`, top of the README): an illustration of the idea, painted without the style
  reference (with it, the model paints the ring into the scene): `python -I comfy.py source/preview.png preview --seed 1234`.
  It shows glowing characters; say near it that in game the highlight is a border on raid frames and nameplates.
- The highlight in game is an even border drawn from plain strips (a solid line and a fainter band), tinted per name; no stretched texture. The colours are `COLORS` in `FriendGlow.lua`.
- The style reference is Stjartgruppen's `art-bible/source/wheel-ring.png` (a sibling project, not in this repo).
