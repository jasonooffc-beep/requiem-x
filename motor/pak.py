"""Gera um .pak do RE Engine (versão 4.0, sem compressão) a partir de uma pasta com 'natives/...'.
Mesmo formato do REE.Packer (Ekey): cabeçalho KPKA, tabela de 48 bytes por arquivo ordenada pelo hash."""
import os
import struct

import xxhash


def _rotl(x, r):
    return ((x << r) | (x >> (32 - r))) & 0xFFFFFFFF


def murmur3_32(data, seed=0xFFFFFFFF):
    c1, c2 = 0xCC9E2D51, 0x1B873593
    h = seed
    n = len(data)
    for i in range(0, n - n % 4, 4):
        k = struct.unpack_from("<I", data, i)[0]
        k = (k * c1) & 0xFFFFFFFF
        k = _rotl(k, 15)
        k = (k * c2) & 0xFFFFFFFF
        h ^= k
        h = _rotl(h, 13)
        h = (h * 5 + 0xE6546B64) & 0xFFFFFFFF
    resto = data[n - n % 4:]
    if resto:
        k = int.from_bytes(resto, "little")
        k = (k * c1) & 0xFFFFFFFF
        k = _rotl(k, 15)
        k = (k * c2) & 0xFFFFFFFF
        h ^= k
    h ^= n
    h ^= h >> 16
    h = (h * 0x85EBCA6B) & 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 0xC2B2AE35) & 0xFFFFFFFF
    h ^= h >> 16
    return h


def hash_caminho(caminho):
    low = murmur3_32(caminho.lower().encode("utf-16-le"))
    up = murmur3_32(caminho.upper().encode("utf-16-le"))
    return (up << 32) | low


def hash_dados(b):
    h64 = xxhash.xxh64_intdigest(b, seed=0xFFFFFFFF)
    h32 = xxhash.xxh32_intdigest(struct.pack("<Q", h64), seed=0xFFFFFFFF)
    return ((h64 << 32) | h32) & 0xFFFFFFFFFFFFFFFF


def criar_pak(pasta, destino):
    arquivos = []
    for raiz, _, nomes in os.walk(pasta):
        for n in nomes:
            p = os.path.join(raiz, n)
            rel = os.path.relpath(p, pasta).replace("\\", "/")
            arquivos.append((rel, p))
    total = len(arquivos)
    entradas = []
    with open(destino + ".tmp", "wb") as f:
        f.write(struct.pack("<IBBhII", 0x414B504B, 4, 0, 0, total, 0xDEC0ADDE))
        f.write(b"\0" * (48 * total))
        for rel, p in arquivos:
            dados = open(p, "rb").read()
            entradas.append((hash_caminho(rel), f.tell(), len(dados), len(dados), 0, hash_dados(dados)))
            f.write(dados)
        f.seek(16)
        for e in sorted(entradas):
            f.write(struct.pack("<QqqqqQ", *e))
    os.replace(destino + ".tmp", destino)
    return total
