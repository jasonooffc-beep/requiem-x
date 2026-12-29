# -*- mode: python ; coding: utf-8 -*-
from PyInstaller.utils.hooks import collect_dynamic_libs

binaries = []
binaries += collect_dynamic_libs('keystone')


a = Analysis(
    ['app.py'],
    pathex=[],
    binaries=binaries,
    datas=[('ui', 'ui'), ('dados/catalogo.json', 'dados'), ('dados/scripts_132.json', 'dados'), ('dados/idiomas.json', 'dados')],
    hiddenimports=['xxhash'],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='REQUIEM_X',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    upx_exclude=[],
    runtime_tmpdir=None,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    icon='dados/icone.ico',
)
