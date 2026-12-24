"""Trainer RE9 Requiem — janela (pywebview) + motor próprio, sem Cheat Engine."""
import ctypes
import os
import sys
import threading
import winsound

import webview

from motor.trainer import Trainer, caminho_dados
from motor.atalhos import Atalhos

NOME = "REQUIEM//X"


def recurso(*p):
    base = getattr(sys, "_MEIPASS", os.path.dirname(os.path.abspath(__file__)))
    return os.path.join(base, *p)


class Api:
    def __init__(self, t):
        # atributos com "_" não são expostos ao JavaScript (o pywebview percorreria o motor inteiro,
        # inclusive a cópia da memória do jogo, e a janela ficava vazia)
        self._t = t
        self._janela = None

    def catalogo(self):
        cat = dict(self._t.catalogo)
        cat["opcoes"] = [dict(o, disponivel=self._t.disponivel(o["id"])) for o in cat["opcoes"]]
        cat["nome"] = NOME
        return cat

    def estado(self):
        return self._t.estado()

    def alternar(self, oid):
        r = self._t.alternar(oid)
        som(r)
        return r

    def valores(self, oid):
        return self._t.ler_valores(oid)

    def escrever(self, oid, idx, valor):
        return self._t.escrever_valor(oid, int(idx), valor)

    def minimizar(self):
        self._janela.minimize()

    def fechar(self):
        falhas = self._t.fechar()
        if falhas:
            # não fecha escondendo o problema: avisa e deixa tentar de novo
            r = ctypes.windll.user32.MessageBoxW(
                None, "Não consegui desligar: " + ", ".join(falhas) +
                ".\n\nTentar de novo = Repetir. Fechar mesmo assim = Cancelar "
                "(nesse caso, reinicie o jogo para tirar o efeito).", NOME, 0x35)
            if r == 4:                      # Repetir
                return self.fechar()
        self._t._parar = True
        self._janela.destroy()


def som(r):
    return  # bipes desligados a pedido do usuário (23/12/2026)

    def tocar():
        try:
            if not r.get("ok"):
                winsound.Beep(220, 160)
            elif r.get("ligado"):
                winsound.Beep(880, 70); winsound.Beep(1320, 90)
            else:
                winsound.Beep(660, 70); winsound.Beep(440, 90)
        except Exception:  # noqa
            pass
    threading.Thread(target=tocar, daemon=True).start()


def main():
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(1)
    except Exception:  # noqa
        pass
    t = Trainer()
    api = Api(t)
    teclas = {o["id"]: o["tecla"] for o in t.catalogo["opcoes"] if o.get("tecla")}

    def via_tecla(oid):
        r = t.alternar(oid)
        som(r)
        if api._janela:
            api._janela.evaluate_js(f"window.aoAtalho && aoAtalho({oid!r})")
    Atalhos(teclas, via_tecla)

    api._janela = webview.create_window(
        NOME, recurso("ui", "index.html"), js_api=api, width=1060, height=720,
        min_size=(900, 620), frameless=True, easy_drag=False, background_color="#050807")
    api._janela.events.closed += lambda: (t.desligar_tudo(), setattr(t, "_parar", True))
    webview.start(debug="--debug" in sys.argv)


if __name__ == "__main__":
    main()
