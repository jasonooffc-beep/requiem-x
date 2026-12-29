# REQUIEM//X — trainer + live character swap for Resident Evil Requiem (PC)

Source code of **REQUIEM//X**, published on Nexus Mods:
https://www.nexusmods.com/residentevilrequiem/mods/3524

It is a small Python app (pywebview UI) that:

- applies memory cheats (ammo, money, god mode...) to `re9.exe` **version 1.3.2 only**, by finding byte
  patterns in the running game and writing small code patches (`motor/processo.py`,
  `motor/autoassembler.py`, `motor/trainer.py`; patches in `dados/scripts_132.json`). Nothing is
  injected as a DLL and nothing is downloaded;
- installs one REFramework Lua script (`dados/requiemx_personagem.lua`) into
  `<game>\reframework\autorun\` for the live character swap, laser sight, FOV and hidden weapons.
  The trainer only writes small flag files in `<game>\reframework\data\requiemx\` to switch them on/off.

No game files are included: the character swap only uses models already installed with the game.

REFramework (praydog, MIT) is a separate requirement and is **not** included.

## Why antivirus tools may flag it

The exe is a PyInstaller one-file bundle (self-extracting Python) and the app opens another process
(`OpenProcess` / `ReadProcessMemory` / `WriteProcessMemory` / `VirtualAllocEx`) — standard for any game
trainer, and a common source of heuristic false positives. All of it is in this repository.

## Build

Windows 10/11, Python 3.12 64-bit:

```
build.bat
```

That installs `requirements.txt` (pywebview, keystone-engine, xxhash, PyInstaller), runs
`pyinstaller REQUIEM_X.spec` and lays out `dist\REQUIEM_X\` the same way as the Nexus zip:

```
REQUIEM_X\REQUIEM_X.exe
REQUIEM_X\README.txt
REQUIEM_X\mods\requiemx_personagem.lua
```

Run from source instead: `py -3.12 app.py`.

## Layout

| Path | What |
|---|---|
| `app.py` | window (pywebview) and the JS API |
| `motor/processo.py` | open process, read/write memory, AOB scan, allocate near module |
| `motor/autoassembler.py` | small Cheat-Engine-style Auto Assembler interpreter (keystone) |
| `motor/trainer.py` | option catalogue, switch on/off, version lock (1.3.2) |
| `motor/personagem.py` | installs/removes the REFramework script and flag files |
| `motor/idioma.py` | interface language (en, pt, es, ja, zh; texts in `dados/idiomas.json`) |
| `motor/dlc.py` | checks whether an owned DLC outfit is installed (reads the .pak index only) |
| `motor/atalhos.py` | global hotkeys (RegisterHotKey) |
| `motor/pak.py` | RE Engine .pak writer (not used by the release) |
| `ui/index.html` | interface |
| `dados/catalogo.json` | options shown in the UI |
| `dados/scripts_132.json` | code patches for game 1.3.2 |
| `dados/requiemx_personagem.lua` | REFramework script (identical to the one in the release zip) |

Single-player / offline use only.
