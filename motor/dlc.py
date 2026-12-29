"""Descobre se um arquivo do jogo (ex.: a malha de uma roupa DLC) está nos .pak instalados.

Lê só o índice de cada pak (KPKA v4): cabeçalho de 16 bytes, tabela de 48 bytes por arquivo e,
se cifrada (flag 8), a chave de 128 bytes logo depois da tabela (mesmo esquema do REE.Unpacker).
Nada é extraído: só compara os hashes dos caminhos.
"""
import glob
import os
import struct

from .pak import hash_caminho

_MOD = int.from_bytes(bytes([
    0x7D, 0x0B, 0xF8, 0xC1, 0x7C, 0x23, 0xFD, 0x3B, 0xD4, 0x75, 0x16, 0xD2, 0x33, 0x21, 0xD8, 0x10,
    0x71, 0xF9, 0x7C, 0xD1, 0x34, 0x93, 0xBA, 0x77, 0x26, 0xFC, 0xAB, 0x2C, 0xEE, 0xDA, 0xD9, 0x1C,
    0x89, 0xE7, 0x29, 0x7B, 0xDD, 0x8A, 0xAE, 0x50, 0x39, 0xB6, 0x01, 0x6D, 0x21, 0x89, 0x5D, 0xA5,
    0xA1, 0x3E, 0xA2, 0xC0, 0x8C, 0x93, 0x13, 0x36, 0x65, 0xEB, 0xE8, 0xDF, 0x06, 0x17, 0x67, 0x96,
    0x06, 0x2B, 0xAC, 0x23, 0xED, 0x8C, 0xB7, 0x8B, 0x90, 0xAD, 0xEA, 0x71, 0xC4, 0x40, 0x44, 0x9D,
    0x1C, 0x7B, 0xBA, 0xC4, 0xB6, 0x2D, 0xD6, 0xD2, 0x4B, 0x62, 0xD6, 0x26, 0xFC, 0x74, 0x20, 0x07,
    0xEC, 0xE3, 0x59, 0x9A, 0xE6, 0xAF, 0xB9, 0xA8, 0x35, 0x8B, 0xE0, 0xE8, 0xD3, 0xCD, 0x45, 0x65,
    0xB0, 0x91, 0xC4, 0x95, 0x1B, 0xF3, 0x23, 0x1E, 0xC6, 0x71, 0xCF, 0x3E, 0x35, 0x2D, 0x6B, 0xE3]), "little")
_TAM = 48
_cache = {}          # caminho do pak -> (mtime, tamanho, set de hashes)


def _decifrar(tabela, chave_cifrada):
    k = pow(int.from_bytes(chave_cifrada, "little"), 0x10001, _MOD).to_bytes(129, "little")
    # (i + k[i%32]*k[i%29]) & 0xFF repete a cada mmc(256, 32, 29) = 7424 bytes
    per = bytes((i + k[i % 32] * k[i % 29]) & 0xFF for i in range(7424))
    n = len(tabela)
    fluxo = (per * (n // len(per) + 1))[:n]
    return (int.from_bytes(tabela, "little") ^ int.from_bytes(fluxo, "little")).to_bytes(n, "little")


def _hashes(arquivo):
    st = os.stat(arquivo)
    c = _cache.get(arquivo)
    if c and c[0] == st.st_mtime and c[1] == st.st_size:
        return c[2]
    with open(arquivo, "rb") as h:
        cab = h.read(16)
        if len(cab) < 16 or cab[:4] != b"KPKA" or cab[4] != 4:
            hs = set()
        else:
            flags, total = struct.unpack_from("<hi", cab, 6)
            tabela = h.read(total * _TAM)
            if flags & 8:
                tabela = _decifrar(tabela, h.read(128))
            hs = {struct.unpack_from("<Q", tabela, i)[0] for i in range(0, len(tabela) - _TAM + 1, _TAM)}
    _cache[arquivo] = (st.st_mtime, st.st_size, hs)
    return hs


def paks(jogo):
    """Todos os .pak do jogo (raiz e subpastas, como dlc\\), menos os mods do usuário (pak_mods)."""
    out = []
    for f in glob.glob(os.path.join(jogo, "**", "*.pak"), recursive=True):
        rel = os.path.relpath(f, jogo).lower()
        if not rel.startswith("pak_mods"):
            out.append(f)
    return sorted(out)


def _chave(caminho):
    return hash_caminho(caminho)          # (upper << 32) | lower, como na tabela do pak


def tem(jogo, caminhos):
    """True se TODOS os caminhos estão em algum pak instalado."""
    if not jogo or not os.path.isdir(jogo):
        return False
    faltam = {_chave(c) for c in caminhos}
    for f in paks(jogo):
        try:
            faltam -= _hashes(f)
        except OSError:
            continue
        if not faltam:
            return True
    return False
