"""Opções que rodam DENTRO do jogo por um script do REFramework (troca de personagem, FOV, laser...).

O trainer instala o REFramework (dinput8.dll) e o script requiemx_personagem.lua em
<jogo>\\reframework\\autorun. Cada opção é um arquivo de "flag" em reframework\\data\\requiemx\\<flag>.txt
que o script lê duas vezes por segundo: ligar = escrever o valor da opção; desligar = escrever "0".
Opções com a mesma flag (os personagens) se excluem: ligar uma troca o valor.
O registro fica em <jogo>\\requiemx_mods.json.
"""
import hashlib
import json
import os
import re
import shutil

from .processo import achar_pid
from .idioma import t, atual as idioma_atual

PASTA_RE9 = "RESIDENT EVIL requiem BIOHAZARD requiem"
PADRAO_STEAM = r"C:\Program Files (x86)\Steam"


def _pastas_steam():
    """Onde a Steam está: registro do Windows primeiro, depois o lugar padrão."""
    achadas = []
    try:
        import winreg
        for raiz, chave, valor in ((winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath"),
                                   (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath")):
            try:
                with winreg.OpenKey(raiz, chave) as k:
                    achadas.append(os.path.normpath(winreg.QueryValueEx(k, valor)[0]))
            except OSError:
                pass
    except ImportError:
        pass
    achadas.append(PADRAO_STEAM)
    return list(dict.fromkeys(achadas))


def _pasta_do_processo():
    """Com o jogo aberto, a pasta vem do próprio re9.exe (funciona em qualquer disco)."""
    try:
        import ctypes
        from ctypes import wintypes as wt
        pid = achar_pid("re9.exe")
        if not pid:
            return None
        k32 = ctypes.WinDLL("kernel32")
        h = k32.OpenProcess(0x1000, False, pid)        # PROCESS_QUERY_LIMITED_INFORMATION
        if not h:
            return None
        try:
            buf = ctypes.create_unicode_buffer(1024)
            n = wt.DWORD(1024)
            if k32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(n)):
                return os.path.dirname(buf.value)
        finally:
            k32.CloseHandle(h)
    except Exception:  # noqa
        return None
    return None


_cache_jogo = None


def pasta_jogo():
    global _cache_jogo
    if _cache_jogo and os.path.exists(os.path.join(_cache_jogo, "re9.exe")):
        return _cache_jogo
    candidatos = []
    p = _pasta_do_processo()
    if p:
        candidatos.append(p)
    for steam in _pastas_steam():
        candidatos.append(os.path.join(steam, "steamapps", "common", PASTA_RE9))
        try:
            vdf = open(os.path.join(steam, "steamapps", "libraryfolders.vdf"), encoding="utf-8").read()
            for lib in re.findall(r'"path"\s+"([^"]+)"', vdf):
                candidatos.append(os.path.join(lib.replace("\\\\", "\\"), "steamapps", "common", PASTA_RE9))
        except OSError:
            pass
    for c in candidatos:
        if os.path.exists(os.path.join(c, "re9.exe")):
            _cache_jogo = c
            return c
    return None


def _registro(jogo):
    try:
        return json.load(open(os.path.join(jogo, "requiemx_mods.json"), encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def _salvar(jogo, reg):
    json.dump(reg, open(os.path.join(jogo, "requiemx_mods.json"), "w", encoding="utf-8"), indent=1)


def _sha(p):
    h = hashlib.sha1()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def _destino(jogo, mod_id):
    return os.path.join(jogo, "pak_mods", f"requiemx_{mod_id}.pak")


def _limpar_antigo(jogo, reg):
    """A versão anterior do trainer punha o pacote como re_chunk_000.pak.patch_XXX.pak (o jogo ignora).
    Remove esse arquivo, só se for exatamente o que nós instalamos."""
    mudou = False
    for mod_id, info in list(reg.items()):
        arq = info.get("arquivo", "")
        if arq.startswith("re_chunk_000.pak.patch_"):
            p = os.path.join(jogo, arq)
            if os.path.exists(p) and _sha(p) == info.get("sha"):
                os.remove(p)
            del reg[mod_id]
            mudou = True
    if mudou:
        _salvar(jogo, reg)


def _flag(jogo, mod_id):
    return os.path.join(jogo, "reframework", "data", "requiemx", f"{mod_id}.txt")


def _script_destino(jogo, script_origem):
    return os.path.join(jogo, "reframework", "autorun", os.path.basename(script_origem))


def _remover_pak_antigo(jogo, reg, mod_id):
    """Versões anteriores instalavam um pacote em pak_mods. A troca agora é ao vivo: tira o pacote
    (só com o jogo fechado, porque o jogo trava o arquivo)."""
    p = _destino(jogo, mod_id)
    sha = (reg.get(mod_id) or {}).get("sha")
    if os.path.exists(p) and not achar_pid("re9.exe") and sha and _sha(p) == sha:
        os.remove(p)
        return True
    return False


def pak_antigo_pendente(mod_id):
    jogo = pasta_jogo()
    return bool(jogo) and os.path.exists(_destino(jogo, mod_id))


SCRIPTS_ANTIGOS = ["requiemx_hunk.lua"]
VERSAO_SCRIPT = "1.1.0"
URL_REFRAMEWORK_MSG = ("O REFramework é necessário: instale de nexusmods.com/residentevilrequiem/mods/13 "
                       "(coloque o dinput8.dll na pasta do jogo) e tente de novo.",
                       "REFramework is required: install it from nexusmods.com/residentevilrequiem/mods/13 "
                       "(put dinput8.dll in the game folder), then try again.")                   # igual à que o Lua grava em carregado.txt   # versões anteriores do script (substituídas pelo novo)


def ler_flag(flag):
    jogo = pasta_jogo()
    if not jogo:
        return None
    try:
        return open(_flag(jogo, flag), encoding="utf-8").read().strip()
    except OSError:
        return None


def ativo(o):
    """A opção está ligada? (o conteúdo da flag é o valor dela; nas de número, qualquer valor ≠ 0)."""
    v = ler_flag(o["flag"])
    if v is None:
        v = o.get("padrao")        # nunca mexida: vale o que o script faz de fábrica
    if v is None or v in ("", "0"):
        return False
    return True if o.get("valores") else v == o["valor"]


def tem_reframework(jogo):
    return os.path.exists(os.path.join(jogo, "dinput8.dll"))


def _eh_reframework(dll):
    """A dll existente parece o REFramework? (procura o nome dentro do arquivo)"""
    try:
        with open(dll, "rb") as f:
            dados = f.read()
        return b"REFramework" in dados or b"reframework" in dados
    except OSError:
        return False


def _inicio_do_jogo():
    """Hora (epoch) em que o re9.exe aberto começou, ou None."""
    try:
        import ctypes
        from ctypes import wintypes as wt
        pid = achar_pid("re9.exe")
        if not pid:
            return None
        k32 = ctypes.WinDLL("kernel32")
        h = k32.OpenProcess(0x1000, False, pid)
        if not h:
            return None
        try:
            c, e, k, u = wt.FILETIME(), wt.FILETIME(), wt.FILETIME(), wt.FILETIME()
            if not k32.GetProcessTimes(h, ctypes.byref(c), ctypes.byref(e), ctypes.byref(k), ctypes.byref(u)):
                return None
            ft = (c.dwHighDateTime << 32) | c.dwLowDateTime
            return ft / 1e7 - 11644473600
        finally:
            k32.CloseHandle(h)
    except Exception:  # noqa
        return None


def script_carregou():
    """O script grava requiemx/carregado.txt ao iniciar dentro do jogo: vale só se foi NESTA
    sessão do jogo (gravado depois que o re9.exe abriu) e pela versão atual do script."""
    jogo = pasta_jogo()
    if not jogo:
        return False
    f = _flag(jogo, "carregado")
    ini = _inicio_do_jogo()
    try:
        conteudo = open(f, encoding="utf-8").read().strip()
        return ini is not None and os.path.getmtime(f) >= ini - 2 and conteudo == VERSAO_SCRIPT
    except OSError:
        return False


def escrever_flag(flag, valor):
    """Grava num arquivo temporário e troca de uma vez (o jogo nunca lê a flag pela metade)."""
    jogo = pasta_jogo()
    if not jogo:      # antes dava TypeError em os.path.join(None, ...)
        raise OSError(t("não achei a pasta do RE9 (abra o jogo uma vez com o trainer aberto)",
                        "could not find the RE9 folder (open the game once with the trainer running)"))
    f = _flag(jogo, flag)
    os.makedirs(os.path.dirname(f), exist_ok=True)
    tmp = f + ".tmp"
    with open(tmp, "w", encoding="utf-8") as h:
        h.write(str(valor))
    os.replace(tmp, f)


class ErroInstalacao(Exception):
    pass


def preparar(script_origem, dll_reframework):
    """Garante REFramework + script. Devolve (precisa_reiniciar, mensagem)."""
    try:
        return _preparar(script_origem, dll_reframework)
    except OSError as e:
        raise ErroInstalacao(t(f"não consegui instalar ({e.strerror or e}). "
                               "Feche o jogo e rode o trainer de novo; se continuar, rode como administrador.",
                               f"could not install ({e.strerror or e}). "
                               "Close the game and run the trainer again; if it keeps failing, run it as administrator."))


def _preparar(script_origem, dll_reframework):
    jogo = pasta_jogo()
    if not os.path.exists(script_origem):
        raise ErroInstalacao(t(f"falta o arquivo {os.path.basename(script_origem)} na pasta mods do trainer "
                               "(extraia o zip inteiro).",
                               f"the file {os.path.basename(script_origem)} is missing from the trainer's mods "
                               "folder (extract the whole zip)."))
    reg = _registro(jogo)
    rodando = bool(achar_pid("re9.exe"))
    if not rodando:
        _limpar_antigo(jogo, reg)
    reiniciar = False
    extra = []
    dll = os.path.join(jogo, "dinput8.dll")
    if not tem_reframework(jogo):
        if not os.path.exists(dll_reframework):
            # versão do Nexus: o REFramework é requisito (não vem no zip)
            raise ErroInstalacao(t(*URL_REFRAMEWORK_MSG))
        if rodando:
            return True, t("Feche o jogo para instalar o REFramework (só da primeira vez).",
                            "Close the game to install REFramework (first time only).")
        shutil.copyfile(dll_reframework, dll)
        reg["_reframework"] = {"instalado_por_nos": True, "sha": _sha(dll)}
        extra.append(t("REFramework instalado", "REFramework installed"))
    elif (reg.get("_reframework") or {}).get("sha") != _sha(dll) and not _eh_reframework(dll):
        raise ErroInstalacao(t("já existe um dinput8.dll na pasta do jogo que não é o REFramework "
                               "(outro mod?). Não vou substituir: remova-o ou instale o REFramework à mão.",
                               "there is already a dinput8.dll in the game folder that is not REFramework "
                               "(another mod?). It will not be replaced: remove it or install REFramework by hand."))
    destino = _script_destino(jogo, script_origem)
    novo = open(script_origem, "rb").read()
    atual = open(destino, "rb").read() if os.path.exists(destino) else None
    if atual != novo:
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        with open(destino, "wb") as h:
            h.write(novo)
        if rodando:
            reiniciar = True     # o REFramework só lê scripts novos ao abrir o jogo (ou "Reset scripts")
        extra.append(t("script atualizado", "script updated"))
    for velho in SCRIPTS_ANTIGOS:
        pv = os.path.join(os.path.dirname(destino), velho)
        if os.path.exists(pv):
            os.remove(pv)
            reiniciar = reiniciar or rodando
    # migra a flag antiga do HUNK
    antiga = _flag(jogo, "hunk")
    if os.path.exists(antiga):
        if open(antiga, encoding="utf-8").read(1) == "1" and ler_flag("personagem") is None:
            escrever_flag("personagem", "hunk")
        os.remove(antiga)           # só chega aqui se a migração deu certo
    for mod_id in list(reg):
        if not mod_id.startswith("_") and _remover_pak_antigo(jogo, reg, mod_id):
            extra.append(t("pacote antigo removido", "old package removed"))
    reg["script"] = {"modo": "ao_vivo", "arquivo": os.path.basename(script_origem)}
    _salvar(jogo, reg)
    return reiniciar, ", ".join(extra)


def ligar(o, script_origem, dll_reframework, valor=None, dlc_ids=None):
    jogo = pasta_jogo()
    if not jogo:
        return {"ok": False, "msg": t("Não achei a pasta do RE9. Abra o jogo uma vez com o trainer aberto.",
                                       "Could not find the RE9 folder. Open the game once with the trainer running.")}
    try:
        reiniciar, extra = preparar(script_origem, dll_reframework)
        if not tem_reframework(jogo):
            return {"ok": False, "msg": extra}
        escrever_flag("idioma", idioma_atual())     # menu do script no jogo no mesmo idioma
        if dlc_ids is not None:
            escrever_flag("dlc", ",".join(dlc_ids))  # fichas DLC liberadas: ANTES da flag do personagem
        escrever_flag(o["flag"], o["valor"] if valor is None else valor)
    except ErroInstalacao as e:
        return {"ok": False, "msg": str(e)}
    except OSError as e:
        return {"ok": False, "msg": t(f"não consegui gravar a opção ({e.strerror or e}).",
                                       f"could not save the option ({e.strerror or e}).")}
    if not reiniciar and achar_pid("re9.exe") and not script_carregou():
        reiniciar = True      # REFramework/script ainda não rodou nesta sessão do jogo
    if reiniciar:
        msg = t("LIGADO. Feche e abra o jogo UMA vez para ativar o script novo; depois liga/desliga na hora.",
                "ON. Close and reopen the game ONCE to load the new script; after that it toggles instantly.")
    elif achar_pid("re9.exe"):
        msg = t("LIGADO: vale agora mesmo.", "ON: active right now.")
    else:
        msg = t("LIGADO. Vale assim que você abrir o jogo.", "ON. Takes effect when you open the game.")
    if extra:
        msg += f" ({extra})"
    return {"ok": True, "ligado": True, "msg": msg}


def desligar(o):
    jogo = pasta_jogo()
    if not jogo:
        return {"ok": False, "msg": t("Não achei a pasta do RE9.", "Could not find the RE9 folder.")}
    try:
        escrever_flag(o["flag"], "0")
    except OSError as e:
        return {"ok": False, "msg": t(f"não consegui gravar a opção ({e.strerror or e}).",
                                       f"could not save the option ({e.strerror or e}).")}
    msg = (t("Desligado: voltou ao personagem original.", "Off: back to the original character.")
           if o["flag"] == "personagem" else t("Desligado.", "Off."))
    return {"ok": True, "ligado": False, "msg": msg}