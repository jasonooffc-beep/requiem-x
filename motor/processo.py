"""Acesso ao processo do jogo: abrir, ler/escrever, módulo principal, alocar perto do módulo."""
import ctypes
import ctypes.wintypes as wt
import re
import struct
from .idioma import t

k32 = ctypes.WinDLL("kernel32", use_last_error=True)

PROCESS_ACCESS = 0x0438 | 0x0008  # VM_READ|VM_WRITE|VM_OPERATION|QUERY_INFORMATION
MEM_COMMIT, MEM_RESERVE, MEM_RELEASE = 0x1000, 0x2000, 0x8000
PAGE_EXECUTE_READWRITE = 0x40


class MBI(ctypes.Structure):
    _fields_ = [("BaseAddress", ctypes.c_void_p), ("AllocationBase", ctypes.c_void_p),
                ("AllocationProtect", wt.DWORD), ("PartitionId", wt.WORD),
                ("RegionSize", ctypes.c_size_t), ("State", wt.DWORD),
                ("Protect", wt.DWORD), ("Type", wt.DWORD)]


class PROCESSENTRY32W(ctypes.Structure):
    _fields_ = [("dwSize", wt.DWORD), ("cntUsage", wt.DWORD), ("th32ProcessID", wt.DWORD),
                ("th32DefaultHeapID", ctypes.c_void_p), ("th32ModuleID", wt.DWORD),
                ("cntThreads", wt.DWORD), ("th32ParentProcessID", wt.DWORD),
                ("pcPriClassBase", ctypes.c_long), ("dwFlags", wt.DWORD), ("szExeFile", ctypes.c_wchar * 260)]


class MODULEENTRY32W(ctypes.Structure):
    _fields_ = [("dwSize", wt.DWORD), ("th32ModuleID", wt.DWORD), ("th32ProcessID", wt.DWORD),
                ("GlblcntUsage", wt.DWORD), ("ProccntUsage", wt.DWORD), ("modBaseAddr", ctypes.c_void_p),
                ("modBaseSize", wt.DWORD), ("hModule", wt.HMODULE), ("szModule", ctypes.c_wchar * 256),
                ("szExePath", ctypes.c_wchar * 260)]


k32.OpenProcess.restype = wt.HANDLE
k32.CreateToolhelp32Snapshot.restype = wt.HANDLE
k32.VirtualQueryEx.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.POINTER(MBI), ctypes.c_size_t]
k32.VirtualQueryEx.restype = ctypes.c_size_t
k32.VirtualAllocEx.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.c_size_t, wt.DWORD, wt.DWORD]
k32.VirtualAllocEx.restype = ctypes.c_void_p
k32.VirtualFreeEx.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.c_size_t, wt.DWORD]
k32.VirtualProtectEx.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.c_size_t, wt.DWORD, ctypes.POINTER(wt.DWORD)]
k32.ReadProcessMemory.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
k32.WriteProcessMemory.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
k32.FlushInstructionCache.argtypes = [wt.HANDLE, ctypes.c_void_p, ctypes.c_size_t]
k32.GetExitCodeProcess.argtypes = [wt.HANDLE, ctypes.POINTER(wt.DWORD)]


def achar_pid(nome):
    snap = k32.CreateToolhelp32Snapshot(0x2, 0)
    e = PROCESSENTRY32W()
    e.dwSize = ctypes.sizeof(e)
    ok = k32.Process32FirstW(snap, ctypes.byref(e))
    pid = None
    while ok:
        if e.szExeFile.lower() == nome.lower():
            pid = e.th32ProcessID
            break
        ok = k32.Process32NextW(snap, ctypes.byref(e))
    k32.CloseHandle(snap)
    return pid


class ErroAcesso(RuntimeError):
    """OpenProcess deu erro 5 (acesso negado): o jogo roda com mais privilégio que o trainer."""


# proteções de página que permitem ler E escrever
PAGINAS_RW = {0x04, 0x08, 0x40, 0x80}   # READWRITE, WRITECOPY, EXECUTE_READWRITE, EXECUTE_WRITECOPY
PAGE_GUARD, PAGE_NOACCESS = 0x100, 0x01


class Processo:
    def __init__(self, nome="re9.exe"):
        self.nome = nome
        self.pid = achar_pid(nome)
        if not self.pid:
            raise RuntimeError(t("jogo não está aberto", "the game is not running"))
        self.h = k32.OpenProcess(PROCESS_ACCESS, False, self.pid)
        if not self.h:
            err = ctypes.get_last_error()
            if err == 5:
                raise ErroAcesso(t("o jogo está rodando como administrador: abra o trainer como administrador também",
                                   "the game is running as administrator: run the trainer as administrator too"))
            raise RuntimeError(t(f"não consegui abrir o jogo (erro {err})", f"could not open the game (error {err})"))
        snap = k32.CreateToolhelp32Snapshot(0x18, self.pid)
        me = MODULEENTRY32W()
        me.dwSize = ctypes.sizeof(me)
        try:
            if not k32.Module32FirstW(snap, ctypes.byref(me)):
                k32.CloseHandle(self.h)
                self.h = None
                raise RuntimeError("não achei o módulo do jogo")
        finally:
            k32.CloseHandle(snap)
        self.base = me.modBaseAddr
        self.tamanho = me.modBaseSize
        self._img = None

    def fechar(self):
        if self.h:
            k32.CloseHandle(self.h)
            self.h = None

    def vivo(self):
        c = wt.DWORD()
        return bool(k32.GetExitCodeProcess(self.h, ctypes.byref(c))) and c.value == 259

    # ---------- leitura/escrita ----------
    def ler(self, addr, n):
        buf = ctypes.create_string_buffer(n)
        got = ctypes.c_size_t()
        if k32.ReadProcessMemory(self.h, ctypes.c_void_p(addr), buf, n, ctypes.byref(got)) and got.value == n:
            return buf.raw
        return None

    def escrever(self, addr, dados, codigo=False):
        old = wt.DWORD()
        if codigo:
            k32.VirtualProtectEx(self.h, ctypes.c_void_p(addr), len(dados), PAGE_EXECUTE_READWRITE, ctypes.byref(old))
        got = ctypes.c_size_t()
        ok = k32.WriteProcessMemory(self.h, ctypes.c_void_p(addr), dados, len(dados), ctypes.byref(got))
        if codigo:
            tmp = wt.DWORD()
            k32.VirtualProtectEx(self.h, ctypes.c_void_p(addr), len(dados), old.value, ctypes.byref(tmp))
            k32.FlushInstructionCache(self.h, ctypes.c_void_p(addr), len(dados))
            if ok and self._img is not None and self.base <= addr < self.base + self.tamanho:
                o = addr - self.base
                self._img[o:o + len(dados)] = dados
        return bool(ok)

    def ler_tipo(self, addr, tipo):
        fmt, n = TIPOS[tipo]
        d = self.ler(addr, n)
        return struct.unpack("<" + fmt, d)[0] if d else None

    def escrever_tipo(self, addr, tipo, valor):
        return self.escrever(addr, empacotar(tipo, valor))

    def regiao_rw(self, addr, n=8):
        """O endereço está numa região commit, com leitura+escrita, e cabe n bytes nela?"""
        if not addr or addr < 0x10000 or addr >= 0x7FFFFFFFFFFF:
            return False
        mbi = MBI()
        if not k32.VirtualQueryEx(self.h, ctypes.c_void_p(addr), ctypes.byref(mbi), ctypes.sizeof(mbi)):
            return False
        if mbi.State != MEM_COMMIT:
            return False
        prot = mbi.Protect
        if prot & (PAGE_GUARD | PAGE_NOACCESS) or (prot & 0xFF) not in PAGINAS_RW:
            return False
        fim = (mbi.BaseAddress or 0) + mbi.RegionSize
        return addr + n <= fim

    def ponteiro(self, addr):
        return self.ler_tipo(addr, "qword")

    def pe_assinatura(self):
        """(TimeDateStamp, SizeOfImage) do cabeçalho PE do módulo carregado, ou None."""
        cab = self.ler(self.base, 0x400)
        if not cab or cab[:2] != b"MZ":
            return None
        pe = struct.unpack_from("<I", cab, 0x3C)[0]
        if pe + 24 + 60 > len(cab) or cab[pe:pe + 4] != b"PE\0\0":
            return None
        return struct.unpack_from("<I", cab, pe + 8)[0], struct.unpack_from("<I", cab, pe + 24 + 56)[0]

    # ---------- imagem do módulo / busca de padrões ----------
    def imagem(self):
        if self._img is None:
            out = bytearray()
            CH = 1 << 20
            for off in range(0, self.tamanho, CH):
                n = min(CH, self.tamanho - off)
                out += self.ler(self.base + off, n) or b"\0" * n
            self._img = out
        return self._img

    def aob(self, padrao):
        rx = b"".join(b"." if t in ("??", "?", "*") else re.escape(bytes([int(t, 16)]))
                      for t in padrao.split())
        img = self.imagem()
        return [self.base + m.start() for m in re.finditer(rx, img, re.S)]

    # ---------- alocação perto do módulo (para jmp de 5 bytes) ----------
    def alocar_perto(self, perto, tamanho=0x1000):
        perto = perto or self.base
        PASSO = 0x10000
        mbi = MBI()
        for dist in range(PASSO, 0x7FF00000, PASSO):
            for cand in (perto - dist, perto + dist):
                cand &= ~(PASSO - 1)
                if cand <= 0x10000:
                    continue
                if not k32.VirtualQueryEx(self.h, ctypes.c_void_p(cand), ctypes.byref(mbi), ctypes.sizeof(mbi)):
                    continue
                if mbi.State != 0x10000:  # MEM_FREE
                    continue
                p = k32.VirtualAllocEx(self.h, ctypes.c_void_p(cand), tamanho, MEM_COMMIT | MEM_RESERVE,
                                       PAGE_EXECUTE_READWRITE)
                if p:
                    return p
        raise RuntimeError(t("não consegui reservar memória perto do jogo", "could not reserve memory near the game"))

    def liberar(self, addr):
        k32.VirtualFreeEx(self.h, ctypes.c_void_p(addr), 0, MEM_RELEASE)


TIPOS = {
    "byte": ("B", 1), "2bytes": ("H", 2), "4bytes": ("i", 4), "qword": ("Q", 8),
    "float": ("f", 4), "double": ("d", 8),
}
FAIXAS_INT = {"B": (0, 0xFF), "H": (0, 0xFFFF), "i": (-2**31, 2**31 - 1), "Q": (0, 2**64 - 1)}


def empacotar(tipo, valor):
    """Converte e confere a faixa ANTES do struct.pack (ValueError com mensagem clara)."""
    import math
    fmt, _n = TIPOS[tipo]
    if fmt in "fd":
        valor = float(valor)
        if not math.isfinite(valor) or (fmt == "f" and abs(valor) > 3.4e38):
            raise ValueError(f"valor fora da faixa para {tipo}")
    else:
        f = float(valor)
        if not math.isfinite(f) or f != int(f):
            raise ValueError(t("use um número inteiro", "use a whole number"))
        valor = int(f)
        lo, hi = FAIXAS_INT[fmt]
        if not lo <= valor <= hi:
            raise ValueError(t(f"valor fora da faixa ({lo} a {hi})", f"value out of range ({lo} to {hi})"))
    return struct.pack("<" + fmt, valor)
