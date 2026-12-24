REQUIEM//X — Trainer + Character Swap for Resident Evil Requiem (PC / Steam)
Version 1.0.1 — game version 1.3.2 only
===========================================================================

WHAT IT DOES
- Memory cheats (no Cheat Engine needed): god mode, ammo, money and more.
  They only switch on with game 1.3.2: on other versions they are blocked so they cannot crash the game.
- Live character swap: play as 12 characters from the game (HUNK, Grace, Sherry, RPD Leon and more),
  each with its own bone proportions. It switches instantly, with no game restart.
- Hide the weapons on your back/holster.
- Extra FOV (field of view).
- Laser sight: a red dot exactly where the shot will land, and a beam out of the barrel.
  It only shows while you aim, and the white crosshair is hidden while it is on.

INSTALL
1. Extract the WHOLE zip into a folder of your choice (not inside the game folder).
   Keep the "mods" folder next to REQUIEM_X.exe.
2. Open REQUIEM_X.exe (run it as administrator if Windows asks).
3. Install REFramework first (REQUIRED, not included):
   https://www.nexusmods.com/residentevilrequiem/mods/13  -> put dinput8.dll in the game folder.
4. The first time you switch on a character, laser, FOV or weapon option, the trainer copies its
   script into reframework\autorun. Restart the game (or REFramework > ScriptRunner > Reset scripts)
   once. After that, everything switches on and off live.

REQUIREMENTS
- Resident Evil Requiem, Steam, version 1.3.2.
- REFramework by praydog (REQUIRED): https://www.nexusmods.com/residentevilrequiem/mods/13

UNINSTALL
In the game folder, delete:
  reframework\autorun\requiemx_personagem.lua
  reframework\data\requiemx\        (folder)
  requiemx_mods.json
Never delete the whole reframework folder if you use other mods.

IMPORTANT
- Single-player/offline use only. Do not use it in any online mode.
- Back up your saves (Steam\userdata\<id>\<game id>) before using cheats.
- The character, laser, FOV and weapon options stay on after you close the trainer
  (they live in the REFramework script). Switch them off in the trainer, or in the
  REFramework menu (Insert key) > Script Generated UI > REQUIEM//X.
- The characters use Leon's animations, so their posture is his (slightly hunched).
- DLC outfits are not included (their files are not in the base game).

CREDITS
- REFramework: praydog — https://github.com/praydog/REFramework (MIT license)
- Trainer, character swap, bones, laser, FOV: REQUIEM//X.

CHANGELOG
1.0.1 — REFramework is now a separate requirement (smaller download, no bundled DLL).
1.0.0 — first release.
