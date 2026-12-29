"""Teclas de atalho globais (funcionam com o jogo em foco) via RegisterHotKey."""
import ctypes
import ctypes.wintypes as wt
import threading

user32 = ctypes.WinDLL("user32", use_last_error=True)
MOD = {"ctrl": 0x2, "alt": 0x1, "shift": 0x4}
VK = {f"f{i}": 0x6F + i for i in range(1, 13)}
VK.update({f"num{i}": 0x60 + i for i in range(10)})
WM_HOTKEY = 0x0312


def interpretar(texto):
    mods, vk = 0x4000, None  # MOD_NOREPEAT
    for p in texto.lower().replace(" ", "").split("+"):
        if p in MOD:
            mods |= MOD[p]
        elif p in VK:
            vk = VK[p]
    return mods, vk


class Atalhos:
    def __init__(self, mapa, callback, registrar=None):
        """mapa: {id: 'Ctrl+F1'}; callback(id); registrar(msg) escreve no console do trainer."""
        self.mapa = mapa
        self.cb = callback
        self.registrar = registrar
        self.falhas = []
        threading.Thread(target=self._laco, daemon=True).start()

    def _laco(self):
        ids = {}
        for n, (oid, tecla) in enumerate(self.mapa.items(), start=1):
            mods, vk = interpretar(tecla)
            if vk and user32.RegisterHotKey(None, n, mods, vk):
                ids[n] = oid
            else:
                self.falhas.append(tecla)
        if self.falhas and self.registrar:
            try:
                from .idioma import t
                self.registrar(t("Atalhos que não puderam ser registrados (outro programa já usa?): ",
                                 "Hotkeys that could not be registered (used by another program?): ")
                               + ", ".join(self.falhas))
            except Exception:  # noqa
                pass
        msg = wt.MSG()
        while user32.GetMessageW(ctypes.byref(msg), None, 0, 0) > 0:
            if msg.message == WM_HOTKEY and msg.wParam in ids:
                try:
                    self.cb(ids[msg.wParam])
                except Exception:  # noqa
                    pass
