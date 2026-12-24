"""Lógica do trainer: conecta no jogo, liga/desliga opções do catálogo, lê/escreve valores."""
import json
import os
import re
import sys
import threading
import time

from .autoassembler import Script, Contexto, ErroScript
from .processo import Processo, achar_pid
from . import personagem

VERSAO_ALVO = "1.3.2"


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
                        self._registrar("Jogo fechado.")
                        self._resetar()
                    conectar = not self.proc and achar_pid("re9.exe")
                if conectar:
                    # a leitura da memória do jogo demora: fora do lock, para a janela não travar
                    time.sleep(1.5)
                    proc = Processo("re9.exe")
                    proc.imagem()
                    with self.lock:
                        self.proc = proc
                        self.ctx = Contexto(proc)
                        self.versao_jogo = self._versao()
                        self._registrar(f"Conectado ao RE9 (versão {self.versao_jogo}).")
            except Exception as e:  # noqa
                self._registrar(f"Erro ao conectar: {e}")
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
                raise ErroScript("esta opção ainda não funciona na versão atual do jogo")
            self.scripts[sid] = Script(sid, v["script"])
        return self.scripts[sid]

    def disponivel(self, oid):
        o = self.opcoes[oid]
        if o.get("tipo") == "mod":
            return os.path.exists(caminho_mods(o["script"]))
        return bool(o.get("scripts")) and all(
            self.scripts_txt.get(s, {}).get("status") == "ok" for s in o["scripts"])

    def _ler_mods(self):
        """Estado das opções do script lido dos arquivos de flag (podem mudar pelo menu do REFramework)."""
        self.mods_ligados = {o["id"] for o in self.catalogo["opcoes"]
                             if o.get("tipo") == "mod" and personagem.ativo(o)}

    def _alternar_mod(self, o):
        oid = o["id"]
        if personagem.ativo(o):
            r = personagem.desligar(o)
        else:
            r = personagem.ligar(o, caminho_mods(o["script"]), caminho_mods("dinput8.dll"))
        self._ler_mods()
        self._registrar(f"{o['nome']}: {r['msg']}")
        return r

    def alternar(self, oid):
        with self.lock:
            if self.opcoes[oid].get("tipo") == "mod":
                return self._alternar_mod(self.opcoes[oid])
            if not self.proc:
                return {"ok": False, "msg": "Abra o jogo primeiro."}
            o = self.opcoes[oid]
            if oid in self.ligadas:
                falhas = []
                for sid in reversed(o["scripts"]):
                    dono = self.donos.get(sid, set())
                    if not (dono - {oid}) and sid in self.scripts:
                        try:
                            self.scripts[sid].desligar()
                        except ErroScript as e:
                            falhas.append(str(e))
                            continue      # continua "dono": dá para tentar desligar de novo
                    dono.discard(oid)
                if falhas:
                    self._registrar(f"{o['nome']}: NÃO desligou ({falhas[0]})")
                    return {"ok": False, "msg": falhas[0]}
                self.ligadas.discard(oid)
                self._registrar(f"{o['nome']}: desligado")
                return {"ok": True, "ligado": False}
            # trava de versão: os cheats de memória só ligam na versão do jogo que foi testada
            if self.versao_jogo != VERSAO_ALVO:
                msg = (f"Seu jogo está na versão {self.versao_jogo}; os cheats foram feitos para a "
                       f"{VERSAO_ALVO}. Bloqueado para não travar o jogo. Procure a atualização do trainer.")
                self._registrar(f"{o['nome']}: bloqueado (versão {self.versao_jogo})")
                return {"ok": False, "msg": msg}
            for sid in o["scripts"]:
                sc = self.scripts.get(sid)
                if sc and getattr(sc, "pendente", False):
                    outras = [self.opcoes[x]["nome"] for x in self.donos.get(sid, set()) if x in self.opcoes]
                    msg = ("uma alteração anterior não foi desfeita" +
                           (f" (desligue \"{outras[0]}\" primeiro)" if outras else "") +
                           ". Se não resolver, reinicie o jogo.")
                    return {"ok": False, "msg": msg}
            feitos, novos_donos = [], []
            try:
                for sid in o["scripts"]:
                    sc = self._script(sid)
                    if not sc.ativo:
                        sc.ligar(self.ctx)
                        feitos.append(sid)
                    if oid not in self.donos.setdefault(sid, set()):
                        self.donos[sid].add(oid)
                        novos_donos.append(sid)
            except ErroScript as e:
                for sid in reversed(feitos):
                    try:
                        self.scripts[sid].desligar()
                    except ErroScript:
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
                    msg = f"{e}. Parte da alteração ficou no jogo: clique de novo para desfazer."
                    self.erros[oid] = msg
                    self._registrar(f"{o['nome']}: {msg}")
                    return {"ok": False, "msg": msg}
                self.erros[oid] = str(e)
                self._registrar(f"{o['nome']}: não ligou ({e})")
                return {"ok": False, "msg": str(e)}
            self.ligadas.add(oid)
            self.erros.pop(oid, None)
            self._registrar(f"{o['nome']}: LIGADO")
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
                    falhas.append(self.opcoes[oid]["nome"])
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

    def ler_valores(self, oid):
        with self.lock:
            o = self.opcoes[oid]
            out = []
            if o.get("tipo") == "mod":
                f = personagem.ler_flag(o["flag"]) if personagem.ativo(o) else None
                return [None if f is None else (float(f) if "." in f else int(f))] * len(o.get("valores", []))
            for v in o.get("valores", []):
                val = None
                if self.proc and oid in self.ligadas:
                    a = self._endereco(v)
                    if a:
                        val = self.proc.ler_tipo(a, v["tipo"])
                        if isinstance(val, float):
                            val = round(val, 3)
                out.append(val)
            return out

    def escrever_valor(self, oid, idx, valor):
        with self.lock:
            o = self.opcoes[oid]
            if o.get("tipo") == "mod":
                if not personagem.ativo(o):
                    return {"ok": False, "msg": "Ligue a opção primeiro."}
                valor = max(0, min(60, int(round(float(valor)))))
                personagem.escrever_flag(o["flag"], valor)
                self._registrar(f"{o['nome']} = {valor}")
                return {"ok": True}
            if not self.proc or oid not in self.ligadas:
                return {"ok": False, "msg": "Ligue a opção primeiro."}
            v = self.opcoes[oid]["valores"][idx]
            a = self._endereco(v)
            if not a:
                return {"ok": False, "msg": "Ainda não carregou: " + self.opcoes[oid]["desc"]}
            ok = self.proc.escrever_tipo(a, v["tipo"], valor)
            self._registrar(f"{self.opcoes[oid]['nome']} — {v['nome']} = {valor}")
            return {"ok": ok}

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
