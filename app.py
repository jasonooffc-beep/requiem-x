"""Trainer RE9 Requiem — janela (pywebview) + motor próprio, sem Cheat Engine."""
import ctypes
import os
import sys
import threading
import winsound

import webview

from motor.trainer import Trainer, caminho_dados
from motor.atalhos import Atalhos
from motor import idioma, personagem
from motor.idioma import t, campo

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
        """Catálogo já no idioma atual (nome/desc/aviso/valores trocados pelos campos *_en)."""
        cat = dict(self._t.catalogo)
        cat["categorias"] = [dict(c, nome=campo(c, "nome")) for c in cat["categorias"]]
        ops = []
        for o in cat["opcoes"]:
            disp = self._t.disponivel(o["id"])
            d = dict(o, disponivel=disp, nome=campo(o, "nome"), desc=campo(o, "desc"),
                     falta_dlc=bool(o.get("dlc")) and not disp,
                     falta_pak=not self._t.tem_pak(o), grupo=campo(o, "grupo") if o.get("grupo") else "")
            if o.get("aviso"):
                d["aviso"] = campo(o, "aviso")
            if o.get("valores"):
                d["valores"] = [dict(v, nome=campo(v, "nome")) for v in o["valores"]]
            ops.append(d)
        cat["opcoes"] = ops
        cat["nome"] = NOME
        cat["idioma"] = idioma.atual()
        return cat

    def definir_idioma(self, lang):
        lang = idioma.definir(lang)
        try:            # o menu do script dentro do jogo segue o mesmo idioma
            if personagem.pasta_jogo():
                personagem.escrever_flag("idioma", lang)
        except OSError:
            pass
        return lang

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
                None, t("Não consegui desligar: ", "Could not turn off: ") + ", ".join(falhas) +
                t(".\n\nTentar de novo = Repetir. Fechar mesmo assim = Cancelar "
                  "(nesse caso, reinicie o jogo para tirar o efeito).",
                  ".\n\nTry again = Retry. Close anyway = Cancel "
                  "(in that case, restart the game to remove the effect)."), NOME, 0x35)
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
    try:        # deixa o menu do script no jogo no idioma do trainer (só se o script já foi instalado)
        jogo = personagem.pasta_jogo()
        if jogo and os.path.isdir(os.path.join(jogo, "reframework", "data", "requiemx")):
            personagem.escrever_flag("idioma", idioma.atual())
            personagem.escrever_flag("dlc", ",".join(t.dlc_liberadas()))
    except OSError:
        pass
    teclas = {o["id"]: o["tecla"] for o in t.catalogo["opcoes"] if o.get("tecla")}

    def via_tecla(oid):
        r = t.alternar(oid)
        som(r)
        if api._janela:
            api._janela.evaluate_js(f"window.aoAtalho && aoAtalho({oid!r})")
    Atalhos(teclas, via_tecla, t._registrar)

    api._janela = webview.create_window(
        NOME, recurso("ui", "index.html"), js_api=api, width=1060, height=720,
        min_size=(900, 620), frameless=True, easy_drag=False, background_color="#050807")
    api._janela.events.closed += lambda: (t.desligar_tudo(), setattr(t, "_parar", True))
    webview.start(debug="--debug" in sys.argv)


if __name__ == "__main__":
    main()
