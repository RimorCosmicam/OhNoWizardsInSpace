// pack.exe stub.exe out.exe file...   Appends LZMS-compressed files and an index to the launcher stub.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <compressapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

static unsigned char *slurp(const wchar_t *p, size_t *n) {
    FILE *f = _wfopen(p, L"rb"); if (!f) { fwprintf(stderr, L"can't open %s\n", p); exit(1); }
    _fseeki64(f, 0, SEEK_END); *n = (size_t)_ftelli64(f); _fseeki64(f, 0, SEEK_SET);
    unsigned char *b = malloc(*n ? *n : 1); fread(b, 1, *n, f); fclose(f); return b;
}

int wmain(int argc, wchar_t **argv) {
    if (argc < 4) { fwprintf(stderr, L"usage: pack stub.exe out.exe files...\n"); return 1; }
    size_t sn; unsigned char *stub = slurp(argv[1], &sn);
    FILE *o = _wfopen(argv[2], L"wb"); if (!o) return 1;
    fwrite(stub, 1, sn, o);
    unsigned long long off = sn, build = 1469598103934665603ULL;
    int n = argc - 3;
    unsigned char *index = malloc(12 + (size_t)n * (2 + 520 + 24)); size_t ip = 12;
    COMPRESSOR_HANDLE c;
    if (!CreateCompressor(COMPRESS_ALGORITHM_LZMS, NULL, &c)) { fwprintf(stderr, L"no compressor\n"); return 1; }
    for (int i = 0; i < n; i++) {
        const wchar_t *path = argv[3 + i];
        size_t rn; unsigned char *raw = slurp(path, &rn);
        for (size_t k = 0; k < rn; k++) { build ^= raw[k]; build *= 1099511628211ULL; }
        SIZE_T need = 0;
        Compress(c, raw, rn, NULL, 0, &need);
        unsigned char *pk = malloc(need); SIZE_T pn = 0;
        if (!Compress(c, raw, rn, pk, need, &pn)) { fwprintf(stderr, L"compress failed %lu\n", GetLastError()); return 1; }
        fwrite(pk, 1, pn, o);
        const wchar_t *base = wcsrchr(path, L'\\'); base = base ? base + 1 : path;
        unsigned short nl = (unsigned short)wcslen(base);
        memcpy(index + ip, &nl, 2); ip += 2; memcpy(index + ip, base, nl * 2); ip += nl * 2;
        unsigned long long po = off, pl = pn, rl = rn;
        memcpy(index + ip, &po, 8); memcpy(index + ip + 8, &pl, 8); memcpy(index + ip + 16, &rl, 8); ip += 24;
        off += pn;
        wprintf(L"%s: %llu -> %llu\n", base, rl, pl);
        free(raw); free(pk);
    }
    memcpy(index, &build, 8); unsigned int cnt = (unsigned int)n; memcpy(index + 8, &cnt, 4);
    fwrite(index, 1, ip, o);
    struct { char m[8]; unsigned long long io; } t; memcpy(t.m, "WIZPACK1", 8); t.io = off;
    fwrite(&t, 1, 16, o);
    fclose(o);
    wprintf(L"build %016llx, %d files\n", build, n);
    return 0;
}
