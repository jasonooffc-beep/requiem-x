"""Idioma do trainer (pt / en / es / ja / zh). A escolha fica em %APPDATA%\\REQUIEM_X\\config.json.

Padrão na primeira vez: português se o Windows estiver em português, inglês nos outros casos.
Mensagens do motor usam t("texto em português", "text in English"); es/ja/zh vêm de dados/idiomas.json,
pela frase em inglês ("{}" = parte variável). Quem gera o arquivo é ferramentas/idiomas.py.
"""
import ctypes
import json
import os
import re
import sys

IDIOMAS = ("pt", "en", "es", "ja", "zh")
DO_WINDOWS = {0x16: "pt", 0x0A: "es", 0x11: "ja", 0x04: "zh"}      # idioma principal do Windows
_atual = None
_textos = None      # {"es": ({frase: tradução}, [(regex, tradução)])}


def _arquivo():
    base = os.environ.get("APPDATA") or os.path.expanduser("~")
    return os.path.join(base, "REQUIEM_X", "config.json")


def _ler_config():
    try:
        with open(_arquivo(), encoding="utf-8") as h:
            d = json.load(h)
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError):
        return {}


def _padrao_windows():
    try:
        lang = ctypes.windll.kernel32.GetUserDefaultUILanguage()
        return DO_WINDOWS.get(lang & 0x3FF, "en")
    except Exception:  # noqa
        return "en"


def atual():
    global _atual
    if _atual is None:
        v = _ler_config().get("idioma")
        _atual = v if v in IDIOMAS else _padrao_windows()
    return _atual


def definir(lang):
    global _atual
    if lang not in IDIOMAS:
        return atual()
    _atual = lang
    d = _ler_config()
    d["idioma"] = lang
    try:
        f = _arquivo()
        os.makedirs(os.path.dirname(f), exist_ok=True)
        tmp = f + ".tmp"
        with open(tmp, "w", encoding="utf-8") as h:
            json.dump(d, h, ensure_ascii=False, indent=1)
        os.replace(tmp, f)
    except OSError:
        pass          # sem gravar, vale só nesta sessão
    return lang


def _carregar():
    global _textos
    if _textos is None:
        base = getattr(sys, "_MEIPASS", os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
        try:
            with open(os.path.join(base, "dados", "idiomas.json"), encoding="utf-8") as h:
                d = json.load(h)
        except (OSError, ValueError):
            d = {}          # sem o arquivo: cai no inglês
        _textos = {l: (m, [(re.compile("(.*?)".join(re.escape(p) for p in k.split("{}")), re.S), v)
                           for k, v in sorted(m.items(), key=lambda x: -len(x[0])) if "{}" in k]) for l, m in d.items()}
    return _textos


def traduzir(en):
    """Frase em inglês -> idioma atual (es/ja/zh). Sem tradução, devolve o inglês."""
    fixas, moldes = _carregar().get(atual(), ({}, []))
    if en in fixas:
        return fixas[en]
    for rx, v in moldes:
        m = rx.fullmatch(en)
        if m:
            partes = v.split("{}")
            return "".join(a + b for a, b in zip(partes, list(m.groups()) + [""]))
    return en


def t(pt, en):
    a = atual()
    return pt if a == "pt" else en if a == "en" else traduzir(en)


def campo(d, chave):
    """Campo do catálogo no idioma atual: d[chave] é português e d[chave + '_en'] é inglês (base das outras)."""
    if atual() != "pt":
        v = d.get(chave + "_en")
        if v:
            return v if atual() == "en" else traduzir(v)
    return d.get(chave)
