@echo off
rem Builds REQUIEM_X.exe exactly like the release on Nexus Mods.
rem Needs Python 3.12 (64-bit) on Windows.
py -3.12 -m pip install -r requirements.txt || exit /b 1
py -3.12 -m PyInstaller --noconfirm --clean REQUIEM_X.spec || exit /b 1
if not exist dist\REQUIEM_X mkdir dist\REQUIEM_X
if not exist dist\REQUIEM_X\mods mkdir dist\REQUIEM_X\mods
move /y dist\REQUIEM_X.exe dist\REQUIEM_X\REQUIEM_X.exe >nul
copy /y dados\requiemx_personagem.lua dist\REQUIEM_X\mods\ >nul
copy /y LEIA-ME_README.txt dist\REQUIEM_X\README.txt >nul
echo.
echo Done: dist\REQUIEM_X  (zip this folder to get the same layout as the Nexus release)
