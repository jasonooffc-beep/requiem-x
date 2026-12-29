"""Interpretador do subconjunto do Auto Assembler do Cheat Engine usado pelas tabelas do RE9.

Comandos: aobscanmodule, alloc, label, registersymbol, unregistersymbol, dealloc, luaCall (ignorado).
Código: rótulos 'nome:' / 'expr+01:', instruções x86-64 (sintaxe CE: números em hex, #decimal,
(float)x), db / dw / dd / dq, nop N.
"""
import re
import struct

import keystone
from .idioma import t

KS = keystone.Ks(keystone.KS_ARCH_X86, keystone.KS_MODE_64)

REGS = set("""rax rbx rcx rdx rsi rdi rbp rsp r8 r9 r10 r11 r12 r13 r14 r15
eax ebx ecx edx esi edi ebp esp r8d r9d r10d r11d r12d r13d r14d r15d
ax bx cx dx si di bp sp r8w r9w r10w r11w r12w r13w r14w r15w
al bl cl dl sil dil bpl spl ah bh ch dh r8b r9b r10b r11b r12b r13b r14b r15b rip""".split())
REGS |= {f"xmm{i}" for i in range(16)} | {f"ymm{i}" for i in range(16)}
PALAVRAS = {"byte", "word", "dword", "qword", "ptr", "xmmword", "ymmword", "tbyte", "short", "far", "near"}


class ErroScript(Exception):
    pass


def _limpar(txt):
    txt = re.sub(r"\{\$[^}]*\}", "", txt)          # diretivas {$...}
    txt = re.sub(r"(?s)\{.*?\}", "", txt)          # comentários { }
    txt = re.sub(r"//[^\n]*", "", txt)
    return txt


def separar(txt):
    """Devolve (linhas_enable, linhas_disable)."""
    txt = _limpar(txt)
    m = re.search(r"\[ENABLE\](.*?)\[DISABLE\](.*)", txt, re.S | re.I)
    if not m:
        raise ErroScript("script sem [ENABLE]/[DISABLE]")
    f = lambda s: [l.strip() for l in s.splitlines() if l.strip()]
    return f(m.group(1)), f(m.group(2))


def _bate_padrao(padrao, dados):
    """Os bytes lidos AO VIVO batem com o padrão AOB (?? = qualquer)?"""
    toks = padrao.split()
    if dados is None or len(dados) < len(toks):
        return False
    return all(t in ("??", "?", "*") or int(t, 16) == dados[i] for i, t in enumerate(toks))


def _dbs_disable(linhas):
    """Bytes de cada 'db' do [DISABLE] (os originais que o autor da tabela anotou)."""
    out = []
    for l in linhas:
        m = re.match(r"(?:[\w.+\-$ ]+:\s*)?db\s+(.*)$", l, re.I)
        if not m:
            continue
        toks = [t for t in re.split(r"[\s,]+", m.group(1)) if t]
        if toks and all(re.fullmatch(r"[0-9A-Fa-f]{1,2}", t) for t in toks):
            out.append(bytes(int(t, 16) for t in toks))
    return out


def _float_hex(m):
    tipo, num = m.group(1).lower(), m.group(2)
    if tipo == "float":
        return "0x%X" % struct.unpack("<I", struct.pack("<f", float(num)))[0]
    return "0x%X" % struct.unpack("<Q", struct.pack("<d", float(num)))[0]


class Contexto:
    """Símbolos globais (registersymbol) compartilhados entre scripts."""

    def __init__(self, proc):
        self.proc = proc
        self.globais = {}


class Script:
    def __init__(self, nome, texto):
        self.pendente = False    # restauração que falhou: bloqueia reuso até desfazer
        self.nome = nome
        self.texto = texto
        self.en, self.dis = separar(texto)
        self.ativo = False
        self.originais = []      # (addr, bytes) para restaurar
        self.allocs = {}         # nome -> addr (reaproveitados ao religar)
        self.registrados = []
        self._pend = set()
        self._cur = 0

    # ---------------- resolução de expressões ----------------
    def _num(self, tok, sim):
        tok = tok.strip()
        low = tok.lower()
        if low in sim:
            return sim[low]
        if low in getattr(self, "_pend", ()):
            return self._cur + 0x1000
        if low == self.ctx.proc.nome.lower() or low == "re9.exe":
            return self.ctx.proc.base
        if tok.startswith("#"):
            return int(tok[1:])
        if low.startswith("0x"):
            return int(low, 16)
        if low.startswith("$"):
            return int(low[1:], 16)
        if re.fullmatch(r"[0-9a-f]+", low):
            return int(low, 16)
        raise ErroScript(f"símbolo desconhecido: {tok}")

    def _expr(self, e, sim):
        e = e.replace(" ", "")
        total, sinal, cur = 0, 1, ""
        for ch in e + "+":
            if ch in "+-" and cur:
                total += sinal * self._num(cur, sim)
                sinal, cur = (1 if ch == "+" else -1), ""
            elif ch in "+-":
                sinal = 1 if ch == "+" else -1
            else:
                cur += ch
        return total

    # ---------------- tradução de instrução CE -> keystone ----------------
    def _traduzir(self, linha, sim):
        """Devolve (texto_asm, alvo_rip_ou_None). Símbolos em [ ] viram [rip+X]."""
        linha = re.sub(r"\((float|double)\)\s*([-+]?[0-9.]+)", _float_hex, linha, flags=re.I)
        linha = re.sub(r"#(-?\d+)", lambda m: ("-0x%X" % -int(m.group(1))) if int(m.group(1)) < 0 else "0x%X" % int(m.group(1)), linha)
        partes = linha.split(None, 1)
        mnem = partes[0].lower()
        ops = partes[1] if len(partes) > 1 else ""
        rip = None

        def sub_mem(m):
            nonlocal rip
            dentro = m.group(1)
            toks = re.findall(r"[A-Za-z_][\w.]*", dentro)
            tem_sim = any(t.lower() in sim or t.lower() in self._pend or t.lower() == "re9.exe" for t in toks if t.lower() not in REGS)
            tem_reg = any(t.lower() in REGS for t in toks)
            if tem_sim and not tem_reg:
                rip = self._expr(dentro, sim)
                return "[rip + RIPDISP]"
            return "[" + self._hexs(dentro, sim) + "]"

        ops = re.sub(r"\[([^\]]*)\]", sub_mem, ops)
        # operandos fora de [ ]: símbolos -> endereço absoluto, números -> hex
        fora = re.split(r"(\[[^\]]*\])", ops)
        fora = [p if p.startswith("[") else self._hexs(p, sim, absoluto=True) for p in fora]
        ops = "".join(fora)
        # SSE/AVX escalares: tamanho do operando de memória
        if "[" in ops and "ptr" not in ops.lower():
            if mnem.endswith("ss") or mnem in ("cvtss2sd", "vcvtss2sd", "comiss", "ucomiss", "vcomiss", "vucomiss"):
                ops = re.sub(r"\[", "dword ptr [", ops, count=1)
            elif mnem.endswith("sd") and mnem not in ("movsd",) or mnem in ("comisd", "ucomisd"):
                ops = re.sub(r"\[", "qword ptr [", ops, count=1)
        # tamanho implícito: memória + imediato sem 'ptr' -> dword (padrão do CE)
        if "[" in ops and "ptr" not in ops.lower() and "," in ops:
            a, b = [x.strip() for x in ops.split(",", 1)]
            if a.startswith("[") and re.fullmatch(r"-?(0x[0-9a-fA-F]+|\d+)", b):
                ops = "dword ptr " + ops
            elif b.startswith("[") and re.fullmatch(r"-?(0x[0-9a-fA-F]+|\d+)", a):
                pass
        return (mnem + " " + ops).strip(), rip

    def _hexs(self, s, sim, absoluto=False):
        def tok(m):
            t = m.group(0)
            low = t.lower()
            if low in REGS or low in PALAVRAS:
                return t
            if low.startswith("0x"):
                return t
            if low in sim or low in self._pend or low == "re9.exe":
                return "0x%X" % self._num(t, sim)
            if re.fullmatch(r"[0-9a-f]+", low):
                return "0x" + t
            raise ErroScript(f"símbolo desconhecido: {t}")
        s = re.sub(r"[A-Za-z_0-9][\w.]*", tok, s)
        # expressões como 0x...+0x... fora de [ ] (ex.: jmp re9.exe+1234) -> calcula
        if absoluto:
            s = re.sub(r"0x[0-9A-Fa-f]+(?:\s*[+-]\s*0x[0-9A-Fa-f]+)+",
                       lambda m: "0x%X" % eval(m.group(0)), s)
        return s

    def _montar(self, linha, addr, sim):
        asm, rip = self._traduzir(linha, sim)
        if rip is None:
            try:
                enc, _ = KS.asm(asm, addr)
            except keystone.KsError as e:
                raise ErroScript(f"não montou '{linha}' -> '{asm}': {e}")
            return bytes(enc or b"")
        # duas passadas: tamanho com deslocamento qualquer, depois o real
        try:
            enc, _ = KS.asm(asm.replace("RIPDISP", "0x10000000"), addr)
            n = len(enc)
            disp = rip - (addr + n)
            if not -2**31 <= disp < 2**31:
                raise ErroScript(f"'{linha}': alvo longe demais para rip")
            enc, _ = KS.asm(asm.replace("RIPDISP", str(disp)), addr)
        except keystone.KsError as e:
            raise ErroScript(f"não montou '{linha}' -> '{asm}': {e}")
        return bytes(enc)

    # ---------------- itens de código ----------------
    def _item_bytes(self, linha, addr, sim):
        low = linha.lower()
        m = re.match(r"(db|dw|dd|dq)\s+(.*)", linha, re.I)
        if m:
            kind, resto = m.group(1).lower(), m.group(2)
            resto = re.sub(r"\((float|double)\)\s*([-+]?[0-9.]+)", _float_hex, resto, flags=re.I)
            vals = [v for v in re.split(r"[\s,]+", resto) if v]
            fmt = {"db": "B", "dw": "H", "dd": "I", "dq": "Q"}[kind]
            out = b""
            for v in vals:
                x = self._num(v, sim)
                out += struct.pack("<" + fmt, x & {"B": 0xFF, "H": 0xFFFF, "I": 0xFFFFFFFF, "Q": 2**64 - 1}[fmt])
            return out
        m = re.match(r"nop\s+([0-9A-Fa-f]+)$", low)
        if m:
            return b"\x90" * int(m.group(1), 16)
        return self._montar(linha, addr, sim)

    # ---------------- ligar ----------------
    def ligar(self, ctx, zerar=()):
        """zerar: símbolos (alloc) a zerar antes de pôr o desvio — ex.: ponteiro guardado de uma
        ligação anterior, que apontaria para um objeto que o jogo já liberou."""
        if self.ativo:
            return
        self.ctx = ctx
        proc = ctx.proc
        sim = {k.lower(): v for k, v in ctx.globais.items()}
        rotulos, registrar, codigo = set(), [], []
        allocs_novos = []
        for l in self.en:
            m = re.match(r"(\w+)\((.*)\)\s*$", l)
            cmd = m.group(1).lower() if m else ""
            if cmd == "aobscanmodule":
                nome, _mod, pat = [x.strip() for x in m.group(2).split(",", 2)]
                hits = proc.aob(pat)
                if len(hits) != 1:
                    raise ErroScript(t(f"padrão {nome} achado {len(hits)} vezes (esperado 1)",
                                       f"pattern {nome} found {len(hits)} times (expected 1)")
                                     + (t(" — esta versão do jogo mudou", " — this game version changed")
                                        if not hits else ""))
                # a busca usa a cópia tirada ao conectar: confere de novo AO VIVO no endereço
                if not _bate_padrao(pat, proc.ler(hits[0], len(pat.split()))):
                    raise ErroScript(t(f"o código em {nome} não é mais o esperado (já alterado por outro "
                                       "programa ou outra versão do jogo). Nada foi escrito.",
                                       f"the code at {nome} is not what was expected (already changed by another "
                                       "program or a different game version). Nothing was written."))
                sim[nome.lower()] = hits[0]
            elif cmd == "alloc":
                a = [x.strip() for x in m.group(2).split(",")]
                nome = a[0].lower()
                tam = max(self._num(a[1], sim) if len(a) > 1 else 0x1000, 0x1000)
                perto = self._expr(a[2], sim) if len(a) > 2 else proc.base
                if nome not in self.allocs:
                    self.allocs[nome] = proc.alocar_perto(perto, tam)
                    allocs_novos.append(nome)
                sim[nome] = self.allocs[nome]
            elif cmd == "label":
                for x in m.group(2).split(","):
                    rotulos.add(x.strip().lower())
            elif cmd == "registersymbol":
                registrar += [x.strip() for x in m.group(2).split(",")]
            elif cmd in ("luacall", "dealloc", "unregistersymbol"):
                pass
            else:
                codigo.append(l)

        # blocos
        blocos, atual = [], None
        for l in codigo:
            m = re.match(r"^([\w.+\-$ ]+):\s*(.*)$", l)
            if m and not re.match(r"^(db|dw|dd|dq)\b", l, re.I):
                atual = [m.group(1).strip(), []]
                blocos.append(atual)
                if m.group(2):
                    atual[1].append(m.group(2))
                continue
            if atual is None:
                raise ErroScript(f"instrução fora de bloco: {l}")
            atual[1].append(l)

        # rótulos "continuação": declarados com label() ou não declarados, que não são alloc/aob/expressão
        locais = set()
        for nome, _ in blocos:
            n = nome.lower()
            if re.fullmatch(r"\w+", n) and (n in rotulos or n not in sim):
                locais.add(n)
        self._pend = set(locais | (rotulos - set(sim)))
        for r in self._pend:
            sim.pop(r, None)

        tamanhos = {}
        saida = []
        for _volta in range(8):
            mudou = False
            saida = []
            cur = None
            for bi, (nome, itens) in enumerate(blocos):
                n = nome.lower()
                if n in locais:
                    if cur is None:
                        raise ErroScript(f"rótulo {nome} sem posição")
                    if sim.get(n) != cur:
                        sim[n] = cur
                        mudou = True
                else:
                    cur = self._expr(nome, sim)
                for i, it in enumerate(itens):
                    self._cur = cur
                    b = self._item_bytes(it, cur, sim)
                    chave = (bi, i)
                    if len(b) > tamanhos.get(chave, 0):
                        tamanhos[chave] = len(b)
                        mudou = True
                    n_res = tamanhos[chave]
                    saida.append((cur, b + b"\x90" * (n_res - len(b))))
                    cur += n_res
            faltando = [r for r in self._pend if r not in sim]
            if faltando:
                raise ErroScript(f"rótulos sem posição: {faltando}")
            if not mudou:
                break
        else:
            raise ErroScript("layout não estabilizou")
        self._pend = set()

        # grava: primeiro cavernas (fora do módulo), depois patches no módulo
        mod_ini, mod_fim = proc.base, proc.base + proc.tamanho
        no_modulo = [(a, b) for a, b in saida if mod_ini <= a < mod_fim]
        fora = [(a, b) for a, b in saida if not (mod_ini <= a < mod_fim)]
        self.originais = []
        for a, b in no_modulo:
            orig = proc.ler(a, len(b))
            if orig is None:
                raise ErroScript(f"não consegui ler {hex(a)}")
            self.originais.append((a, orig))
        # confere os bytes AO VIVO de cada trecho a alterar com o 'db' original do [DISABLE]
        # (o endereço anotado no [DISABLE] às vezes está errado na tabela; compara pelo conteúdo)
        dbs = _dbs_disable(self.dis)
        if dbs:
            grupos = []
            for a, orig in self.originais:
                if grupos and grupos[-1][0] + len(grupos[-1][1]) == a:
                    grupos[-1][1] += orig
                else:
                    grupos.append([a, bytearray(orig)])
            for a, orig in grupos:
                if not any(bytes(orig) == d or bytes(orig).startswith(d) for d in dbs):
                    raise ErroScript(t(f"os bytes em re9.exe+{a - proc.base:X} não batem com o original "
                                       "da tabela (código já alterado ou versão diferente). Nada foi escrito.",
                                       f"the bytes at re9.exe+{a - proc.base:X} do not match the original "
                                       "(code already changed or different version). Nothing was written."))
        for nome in zerar:
            a = self.allocs.get(nome.lower())
            if a and not proc.escrever(a, b"\0" * 8):
                raise ErroScript(f"não consegui limpar {nome}")
        for a, b in fora:
            if b and not proc.escrever(a, b, codigo=True):
                raise ErroScript(f"falha ao escrever em {hex(a)}")
        for a, b in no_modulo:
            if b and not proc.escrever(a, b, codigo=True):
                if not self._restaurar():
                    # sobrou alteração no jogo: fica "ativo" para poder desfazer depois
                    self.registrados = []
                    self.ativo = True
                    self.pendente = True     # parcialmente aplicado: ninguém pode reaproveitar
                    raise ErroScript(f"falha ao escrever em {hex(a)} e parte ficou no jogo")
                raise ErroScript(f"falha ao escrever em {hex(a)}")
        registrar = [r for r in registrar if not r.upper().startswith("INJECT")]
        for r in registrar:
            ctx.globais[r] = sim[r.lower()]
        self.registrados = registrar
        self.layout = saida
        self.ativo = True

    def _restaurar(self):
        """Devolve os bytes originais. Os que não voltarem ficam guardados para tentar de novo."""
        falhou = [(a, orig) for a, orig in reversed(self.originais)
                  if not self.ctx.proc.escrever(a, orig, codigo=True)]
        self.originais = list(reversed(falhou))
        return not falhou

    def desligar(self):
        if not self.ativo:
            return
        if not self._restaurar():
            self.pendente = True
            raise ErroScript(t("não consegui desfazer a alteração no jogo (tente de novo ou reinicie o jogo)",
                                "could not undo the change in the game (try again or restart the game)"))
        self.pendente = False
        for r in self.registrados:
            self.ctx.globais.pop(r, None)
        self.ativo = False
