"""Lógica do trainer: conecta no jogo, liga/desliga opções do catálogo, lê/escreve valores."""
import json
import os
import re
import sys
import threading
import time

from .autoassembler import Script, Contexto, ErroScript
from .processo import Processo, ErroAcesso, achar_pid
from . import personagem, dlc
from .idioma import t, campo

VERSAO_ALVO = "1.3.2"
# cabeçalho PE do re9.exe 1.3.2 (Steam), lido do arquivo no disco em 24/12/2026:
# os 3 números da versão não mudam num hotfix; data de compilação + tamanho da imagem mudam
PE_DATA_132 = 0x6B1A3A48       # TimeDateStamp
PE_TAMANHO_132 = 0x0FB0A000    # SizeOfImage
ENDERECO_VELHO = ("endereço velho — {} de novo", "stale address — {} again")   # quando o ponteiro guardado não serve mais


def caminho_dados(nome):
    base = getattr(sys, "_MEIPASS", os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    return os.path.join(base, "dados", nome)


def caminho_mods(nome):
    """Arquivos grandes (modelo, REFramework) ficam FORA do exe, na pasta "mods" ao lado dele,
    para o trainer abrir rápido."""
    if getattr(sys, "frozen", False):
        base = os.path.dirname(sys.executable)
    else:
        base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "dados")
        return os.path.join(base, nome)
    return os.path.join(base, "mods", nome)


class Trainer:
    def __init__(self):
        self.catalogo = json.load(open(caminho_dados("catalogo.json"), encoding="utf-8-sig"))
        self.scripts_txt = json.load(open(caminho_dados("scripts_132.json"), encoding="utf-8-sig"))
        self.opcoes = {o["id"]: o for o in self.catalogo["opcoes"]}
        self.lock = threading.RLock()
        self.proc = None
        self.ctx = None
        self.scripts = {}          # id do script -> Script
        self.donos = {}            # id do script -> set(ids de opção que o usam)
        self.ligadas = set()
        self.erros = {}            # id opção -> mensagem
        self.versao_jogo = None
        self.pe_ok = False         # cabeçalho PE do re9.exe bate com o 1.3.2 testado?
        self._ultimo_erro = None   # para não repetir o mesmo erro de conexão a cada segundo
        self.log = []
        self._parar = False
        self.mods_ligados = set()
        self._ler_mods()
        threading.Thread(target=self._vigiar, daemon=True).start()

    # ---------------- conexão ----------------
    def _registrar(self, msg):
        self.log.append(time.strftime("%H:%M:%S ") + msg)
        self.log = self.log[-80:]

    def _vigiar(self):
        while not self._parar:
            try:
                with self.lock:
                    if self.proc and not self.proc.vivo():
                        self._registrar(t("Jogo fechado.", "Game closed."))
                        self._resetar()
                    conectar = not self.proc and achar_pid("re9.exe")
                if conectar:
                    # a leitura da memória do jogo demora: fora do lock, para a janela não travar
                    time.sleep(1.5)
                    proc = Processo("re9.exe")
                    try:
                        proc.imagem()
                    except Exception:  # noqa
                        proc.fechar()            # não deixa o handle aberto
                        raise
                    with self.lock:
                        self.proc = proc
                        self.ctx = Contexto(proc)
                        self.versao_jogo = self._versao()
                        self.pe_ok = proc.pe_assinatura() == (PE_DATA_132, PE_TAMANHO_132)
                        self._ultimo_erro = None
                        self._registrar(t(f"Conectado ao RE9 (versão {self.versao_jogo}).", f"Connected to RE9 (version {self.versao_jogo})."))
                        if self.versao_jogo == VERSAO_ALVO and not self.pe_ok:
                            self._registrar(t("AVISO: o re9.exe não é o 1.3.2 testado (data/tamanho do executável "
                                              "diferentes). Opções com endereço fixo ficam bloqueadas.",
                                              "WARNING: this re9.exe is not the tested 1.3.2 (different build date/size). "
                                              "Options that use fixed addresses are blocked."))
            except ErroAcesso as e:
                # erro 5: avisa UMA vez (não enche o log a cada segundo)
                if self._ultimo_erro != "acesso":
                    self._ultimo_erro = "acesso"
                    self._registrar(t(f"Não consegui conectar: {e}.", f"Could not connect: {e}."))
                self._resetar()
            except Exception as e:  # noqa
                msg = str(e)
                if self._ultimo_erro != msg:
                    self._ultimo_erro = msg
                    self._registrar(t(f"Erro ao conectar: {msg}", f"Connection error: {msg}"))
                self._resetar()
            time.sleep(1.0)

    def _versao(self):
        try:
            import ctypes
            from ctypes import wintypes as wt
            k32 = ctypes.WinDLL("kernel32")
            buf = ctypes.create_unicode_buffer(1024)
            n = wt.DWORD(1024)
            k32.QueryFullProcessImageNameW(self.proc.h, 0, buf, ctypes.byref(n))
            ver = ctypes.WinDLL("version")
            tam = ver.GetFileVersionInfoSizeW(buf.value, None)
            dados = ctypes.create_string_buffer(tam)
            ver.GetFileVersionInfoW(buf.value, 0, tam, dados)
            p = ctypes.c_void_p()
            l = wt.UINT()
            ver.VerQueryValueW(dados, "\\", ctypes.byref(p), ctypes.byref(l))
            ffi = ctypes.cast(p, ctypes.POINTER(wt.DWORD * 13)).contents
            ms, ls = ffi[2], ffi[3]
            return f"{ms >> 16}.{ms & 0xFFFF}.{ls >> 16}"
        except Exception:  # noqa
            return "?"

    def _resetar(self):
        if self.proc:
            try:
                self.proc.fechar()
            except Exception:  # noqa
                pass
        self.proc = None
        self.ctx = None
        self.scripts = {}
        self.donos = {}
        self.ligadas = set()

    # ---------------- opções ----------------
    def _script(self, sid):
        if sid not in self.scripts:
            v = self.scripts_txt.get(sid)
            if not v or v["status"] != "ok":
                raise ErroScript(t("esta opção ainda não funciona na versão atual do jogo", "this option does not work on the current game version yet"))
            self.scripts[sid] = Script(sid, v["script"])
        return self.scripts[sid]

    def disponivel(self, oid):
        o = self.opcoes[oid]
        if o.get("tipo") == "mod":
            if not os.path.exists(caminho_mods(o["script"])):
                return False
            return self.tem_pak(o) and (not o.get("dlc") or self.tem_dlc(o))
        return bool(o.get("scripts")) and all(
            self.scripts_txt.get(s, {}).get("status") == "ok" for s in o["scripts"])

    def tem_pak(self, o):
        """Os arquivos da skin (pak_mods do jogo) estão instalados?"""
        if not o.get("pak"):
            return True
        jogo = personagem.pasta_jogo()
        return bool(jogo) and all(os.path.exists(os.path.join(jogo, "pak_mods", p)) for p in o["pak"])

    def tem_dlc(self, o):
        """A roupa DLC está nos .pak do jogo? (só lê o índice dos pacotes; resultado em cache)"""
        try:
            return dlc.tem(personagem.pasta_jogo(), o["dlc"])
        except Exception:  # noqa — pak ilegível: trata como ausente
            return False

    def dlc_liberadas(self):
        return [o["valor"] for o in self.catalogo["opcoes"] if o.get("dlc") and self.tem_dlc(o)]

    def _ler_mods(self):
        """Estado das opções do script lido dos arquivos de flag (podem mudar pelo menu do REFramework)."""
        self.mods_ligados = {o["id"] for o in self.catalogo["opcoes"]
                             if o.get("tipo") == "mod" and personagem.ativo(o)}

    def _alternar_mod(self, o):
        oid = o["id"]
        if personagem.ativo(o):
            r = personagem.desligar(o)
        elif not self.tem_pak(o):
            r = {"ok": False, "msg": t("Falta o arquivo desta skin na pasta pak_mods do jogo.",
                                       "The file for this skin is missing from the game's pak_mods folder.")}
        elif o.get("dlc") and not self.tem_dlc(o):
            r = {"ok": False, "msg": t("Essa roupa é DLC e não está instalada no seu jogo.",
                                       "This costume is DLC and is not installed in your game.")}
        else:
            r = personagem.ligar(o, caminho_mods(o["script"]), caminho_mods("dinput8.dll"),
                                 dlc_ids=self.dlc_liberadas())
        self._ler_mods()
        self._registrar(f"{campo(o, 'nome')}: {r['msg']}")
        return r

    def alternar(self, oid):
        with self.lock:
            if self.opcoes[oid].get("tipo") == "mod":
                return self._alternar_mod(self.opcoes[oid])
            if not self.proc:
                return {"ok": False, "msg": t("Abra o jogo primeiro.", "Open the game first.")}
            o = self.opcoes[oid]
            if oid in self.ligadas:
                falhas = []
                for sid in reversed(o["scripts"]):
                    dono = self.donos.get(sid, set())
                    if not (dono - {oid}) and sid in self.scripts:
                        try:
                            self.scripts[sid].desligar()
                        except Exception as e:  # noqa
                            falhas.append(str(e))
                            continue      # continua "dono": dá para tentar desligar de novo
                    dono.discard(oid)
                if falhas:
                    self._registrar(t(f"{campo(o, 'nome')}: NÃO desligou ({falhas[0]})", f"{campo(o, 'nome')}: did NOT turn off ({falhas[0]})"))
                    return {"ok": False, "msg": falhas[0]}
                self.ligadas.discard(oid)
                self._registrar(f"{campo(o, 'nome')}: " + t("desligado", "off"))
                return {"ok": True, "ligado": False}
            # trava de versão: os cheats de memória só ligam na versão do jogo que foi testada
            if self.versao_jogo != VERSAO_ALVO:
                msg = t(f"Seu jogo está na versão {self.versao_jogo}; os cheats foram feitos para a "
                        f"{VERSAO_ALVO}. Bloqueado para não travar o jogo. Procure a atualização do trainer.",
                        f"Your game is version {self.versao_jogo}; the cheats were made for {VERSAO_ALVO}. "
                        "Blocked so the game does not crash. Look for a trainer update.")
                self._registrar(f"{campo(o, 'nome')}: " + t(f"bloqueado (versão {self.versao_jogo})",
                                                             f"blocked (version {self.versao_jogo})"))
                return {"ok": False, "msg": msg}
            # mesma versão, mas executável diferente (hotfix): endereço fixo re9.exe+X não é confiável
            if not self.pe_ok and any(re.search(r"re9\.exe\s*\+", (self.scripts_txt.get(s) or {}).get("script", ""), re.I)
                                      for s in o["scripts"]):
                msg = t("O re9.exe não é o 1.3.2 testado (data/tamanho do executável diferentes). "
                        "Esta opção usa endereço fixo e foi bloqueada para não travar o jogo.",
                        "This re9.exe is not the tested 1.3.2 (different build date/size). "
                        "This option uses a fixed address and was blocked so the game does not crash.")
                self._registrar(f"{campo(o, 'nome')}: " + t("bloqueado (executável diferente)",
                                                             "blocked (different executable)"))
                return {"ok": False, "msg": msg}
            for sid in o["scripts"]:
                sc = self.scripts.get(sid)
                if sc and getattr(sc, "pendente", False):
                    outras = [campo(self.opcoes[x], "nome") for x in self.donos.get(sid, set()) if x in self.opcoes]
                    msg = (t("uma alteração anterior não foi desfeita", "an earlier change was not undone") +
                           (t(f" (desligue \"{outras[0]}\" primeiro)", f" (turn off \"{outras[0]}\" first)")
                            if outras else "") +
                           t(". Se não resolver, reinicie o jogo.", ". If that does not help, restart the game."))
                    return {"ok": False, "msg": msg}
            feitos, novos_donos = [], []
            # ponteiros que os editores de valor leem: zerados ao ligar (o alloc é reaproveitado e
            # guardaria o endereço de um objeto que o jogo já pode ter liberado)
            zerar = {v["end"].split("+")[0].split("-")[0].strip() for v in o.get("valores", []) if v.get("offs")}
            try:
                for sid in o["scripts"]:
                    sc = self._script(sid)
                    if not sc.ativo:
                        sc.ligar(self.ctx, zerar=zerar)
                        feitos.append(sid)
                    if oid not in self.donos.setdefault(sid, set()):
                        self.donos[sid].add(oid)
                        novos_donos.append(sid)
            except Exception as e:  # noqa — ErroScript, RuntimeError (alocar_perto), struct.error...
                if isinstance(e, RuntimeError):
                    e = ErroScript(str(e))
                elif not isinstance(e, ErroScript):
                    e = ErroScript(t("erro inesperado", "unexpected error") + f" ({type(e).__name__}: {e})")
                for sid in reversed(feitos):
                    try:
                        self.scripts[sid].desligar()
                    except Exception:  # noqa — fica ativo; "pend" abaixo trata
                        pass
                # scripts que ficaram com alteração no jogo e só esta opção usaria
                pend = [sid for sid in o["scripts"] if sid in self.scripts and self.scripts[sid].ativo
                        and not (self.donos.get(sid, set()) - {oid})]
                for sid in novos_donos:
                    if sid not in pend:
                        self.donos.get(sid, set()).discard(oid)
                if pend:
                    for sid in pend:
                        self.donos.setdefault(sid, set()).add(oid)
                    self.ligadas.add(oid)       # continua "ligada": desligar de novo tenta desfazer
                    msg = f"{e}. " + t("Parte da alteração ficou no jogo: clique de novo para desfazer.",
                                       "Part of the change stayed in the game: click again to undo it.")
                    self.erros[oid] = msg
                    self._registrar(f"{campo(o, 'nome')}: {msg}")
                    return {"ok": False, "msg": msg}
                self.erros[oid] = str(e)
                self._registrar(f"{campo(o, 'nome')}: " + t(f"não ligou ({e})", f"did not turn on ({e})"))
                return {"ok": False, "msg": str(e)}
            self.ligadas.add(oid)
            self.erros.pop(oid, None)
            self._registrar(f"{campo(o, 'nome')}: " + t("LIGADO", "ON"))
            return {"ok": True, "ligado": True}

    def desligar_tudo(self):
        """Desliga os cheats de memória. Devolve os nomes das opções que NÃO desligaram."""
        falhas = []
        with self.lock:
            for oid in list(self.ligadas - self.mods_ligados):
                try:
                    r = self.alternar(oid)
                    ok = r.get("ok")
                except Exception:  # noqa
                    ok = False
                if not ok:
                    falhas.append(campo(self.opcoes[oid], "nome"))
        return falhas

    # ---------------- valores ----------------
    def _endereco(self, v):
        sim = {k.lower(): a for k, a in self.ctx.globais.items()}
        expr = v["end"].replace(" ", "")
        m = re.fullmatch(r"(\w+)([+-][0-9A-Fa-f]+)?", expr)
        if not m or m.group(1).lower() not in sim:
            return None
        addr = sim[m.group(1).lower()] + (int(m.group(2), 16) if m.group(2) else 0)
        for off in v.get("offs", []):
            p = self.proc.ponteiro(addr)
            if not p:
                return None
            addr = p + int(off, 16)
        return addr

    def _valor_valido(self, v):
        """(endereço, valor atual) se o endereço está em memória commit com leitura+escrita e o
        valor lido é plausível; (None, motivo) se não carregou; (False, None) se o endereço é velho."""
        a = self._endereco(v)
        if not a:
            return None, None
        from .processo import TIPOS
        if not self.proc.regiao_rw(a, TIPOS[v["tipo"]][1]):
            return False, None
        val = self.proc.ler_tipo(a, v["tipo"])
        if val is None:
            return False, None
        if isinstance(val, float) and val != val:      # NaN
            return False, None
        fx = v.get("faixa")
        if fx and not fx[0] <= val <= fx[1]:
            return False, None
        return a, val

    def ler_valores(self, oid):
        with self.lock:
            o = self.opcoes[oid]
            out = []
            if o.get("tipo") == "mod":
                f = personagem.ler_flag(o["flag"]) if personagem.ativo(o) else None
                try:
                    num = None if f is None else (float(f) if "." in f else int(f))
                except ValueError:
                    num = None
                return [num] * len(o.get("valores", []))
            for v in o.get("valores", []):
                val = None
                if self.proc and oid in self.ligadas:
                    a, lido = self._valor_valido(v)
                    if a:
                        val = round(lido, 3) if isinstance(lido, float) else lido
                out.append(val)
            return out

    def escrever_valor(self, oid, idx, valor):
        with self.lock:
            o = self.opcoes[oid]
            if o.get("tipo") == "mod":
                if not personagem.ativo(o):
                    return {"ok": False, "msg": t("Ligue a opção primeiro.", "Turn the option on first.")}
                try:
                    valor = max(0, min(60, int(round(float(valor)))))
                    personagem.escrever_flag(o["flag"], valor)
                except (ValueError, OverflowError, OSError) as e:
                    return {"ok": False, "msg": t(f"não consegui gravar ({e}).", f"could not save ({e}).")}
                self._registrar(f"{campo(o, 'nome')} = {valor}")
                return {"ok": True}
            if not self.proc or oid not in self.ligadas:
                return {"ok": False, "msg": t("Ligue a opção primeiro.", "Turn the option on first.")}
            vals = self.opcoes[oid]["valores"]
            if not 0 <= idx < len(vals):
                return {"ok": False, "msg": t("valor desconhecido.", "unknown value.")}
            v = vals[idx]
            a, _atual = self._valor_valido(v)
            if a is None:
                return {"ok": False, "msg": t("Ainda não carregou: ", "Not loaded yet: ") + campo(self.opcoes[oid], "desc")}
            if a is False:
                # o ponteiro guardado aponta para memória que não é mais o objeto: NÃO escreve
                msg = t(*ENDERECO_VELHO).format(campo(v, "recarregar") or t("tome um golpe/abra o menu",
                                                                             "take a hit/open the menu"))
                self._registrar(f"{campo(o, 'nome')}: {msg}")
                return {"ok": False, "msg": msg.capitalize() + "."}
            # limita o que se escreve (ex.: vida até a máxima, dinheiro até 9.999.999)
            try:
                num = float(valor)
            except (TypeError, ValueError):
                return {"ok": False, "msg": t("Digite um número.", "Type a number.")}
            if num != num or num in (float("inf"), float("-inf")):
                return {"ok": False, "msg": t("Digite um número.", "Type a number.")}
            lim = v.get("limite")
            if lim:
                num = max(lim[0], min(lim[1], num))
            if "max_de" in v and 0 <= v["max_de"] < len(vals):
                a_max, maximo = self._valor_valido(vals[v["max_de"]])
                if a_max:
                    num = min(num, maximo)
            if v["tipo"] not in ("float", "double"):
                num = int(round(num))
            try:
                ok = self.proc.escrever_tipo(a, v["tipo"], num)
            except (ValueError, OverflowError) as e:   # faixa conferida antes do struct.pack
                return {"ok": False, "msg": t(f"Valor inválido: {e}.", f"Invalid value: {e}.")}
            self._registrar(f"{campo(self.opcoes[oid], 'nome')} — {campo(v, 'nome')} = {num}")
            return {"ok": bool(ok), **({} if ok else {"msg": t("não consegui escrever na memória do jogo.",
                                                               "could not write to the game memory.")})}

    # ---------------- estado p/ a interface ----------------
    def estado(self):
        with self.lock:
            self._ler_mods()
            return {
                "conectado": bool(self.proc),
                "versao": self.versao_jogo,
                "versao_alvo": VERSAO_ALVO,
                "ligadas": sorted(self.ligadas | self.mods_ligados),
                "erros": self.erros,
                "log": self.log[-12:],
            }

    def fechar(self):
        falhas = self.desligar_tudo()
        if not falhas:
            self._parar = True
        return falhas
