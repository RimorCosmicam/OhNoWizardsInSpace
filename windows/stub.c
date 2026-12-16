// The single-file launcher. The game and the Visual C++ runtime it needs ride at the end of this exe,
// LZMS-compressed (Windows' own Compression API). First run unpacks them once into
// %LOCALAPPDATA%\OhNoWizardsInSpace\runtime\<build>, later runs start straight away.
// Built /MT: it needs nothing beyond what every Windows 8+ install has.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <compressapi.h>
#include <stdio.h>
#include <wchar.h>

#pragma pack(push, 1)
typedef struct { char magic[8]; unsigned long long indexOffset; } Trailer;
#pragma pack(pop)

static const wchar_t *TITLE = L"Oh No! Wizards in Space";

static void fail(const wchar_t *what, DWORD err) {
    wchar_t msg[1024];
    swprintf(msg, 1024, L"The game could not start.\n\n%s (error %lu)", what, err);
    MessageBoxW(NULL, msg, TITLE, MB_OK | MB_ICONERROR);
    ExitProcess(1);
}

static BOOL readAt(HANDLE f, unsigned long long off, void *buf, DWORD n) {
    LARGE_INTEGER li; li.QuadPart = (LONGLONG)off;
    if (!SetFilePointerEx(f, li, NULL, FILE_BEGIN)) return FALSE;
    DWORD got = 0;
    while (n > 0) {
        if (!ReadFile(f, buf, n, &got, NULL) || got == 0) return FALSE;
        buf = (char *)buf + got; n -= got;
    }
    return TRUE;
}

static void mkdirs(wchar_t *path) {
    for (wchar_t *p = path + 3; *p; p++) if (*p == L'\\') { *p = 0; CreateDirectoryW(path, NULL); *p = L'\\'; }
    CreateDirectoryW(path, NULL);
}

/// Old builds' folders: best effort, so updates don't pile up.
static void sweep(const wchar_t *root, const wchar_t *keep) {
    wchar_t pat[MAX_PATH * 2]; swprintf(pat, MAX_PATH * 2, L"%s\\*", root);
    WIN32_FIND_DATAW d; HANDLE h = FindFirstFileW(pat, &d);
    if (h == INVALID_HANDLE_VALUE) return;
    do {
        if (!(d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) || d.cFileName[0] == L'.' || !wcscmp(d.cFileName, keep)) continue;
        wchar_t dir[MAX_PATH * 2], fp[MAX_PATH * 2], fpat[MAX_PATH * 2];
        swprintf(dir, MAX_PATH * 2, L"%s\\%s", root, d.cFileName);
        swprintf(fpat, MAX_PATH * 2, L"%s\\*", dir);
        WIN32_FIND_DATAW e; HANDLE g = FindFirstFileW(fpat, &e);
        if (g != INVALID_HANDLE_VALUE) {
            do { if (!(e.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) { swprintf(fp, MAX_PATH * 2, L"%s\\%s", dir, e.cFileName); DeleteFileW(fp); } } while (FindNextFileW(g, &e));
            FindClose(g);
        }
        RemoveDirectoryW(dir);
    } while (FindNextFileW(h, &d));
    FindClose(h);
}

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE prev, PWSTR cmdLine, int show) {
    (void)inst; (void)prev; (void)cmdLine; (void)show;
    wchar_t self[MAX_PATH * 2];
    if (!GetModuleFileNameW(NULL, self, MAX_PATH * 2)) fail(L"Can't find myself", GetLastError());
    HANDLE f = CreateFileW(self, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
    if (f == INVALID_HANDLE_VALUE) fail(L"Can't read the game file", GetLastError());
    LARGE_INTEGER size; GetFileSizeEx(f, &size);
    Trailer t;
    if (!readAt(f, (unsigned long long)size.QuadPart - sizeof t, &t, sizeof t) || memcmp(t.magic, "WIZPACK1", 8))
        fail(L"The game file is damaged (no payload)", 0);

    // index: u64 build id, u32 count, then per file: u16 name chars, name (UTF-16), u64 offset, u64 packed, u64 size
    DWORD idxLen = (DWORD)((unsigned long long)size.QuadPart - sizeof t - t.indexOffset);
    unsigned char *idx = HeapAlloc(GetProcessHeap(), 0, idxLen);
    if (!idx || !readAt(f, t.indexOffset, idx, idxLen)) fail(L"The game file is damaged (index)", GetLastError());
    unsigned long long build; memcpy(&build, idx, 8);
    DWORD count; memcpy(&count, idx + 8, 4);

    wchar_t root[MAX_PATH * 2], dir[MAX_PATH * 2], tag[32], marker[MAX_PATH * 2];
    if (!GetEnvironmentVariableW(L"LOCALAPPDATA", root, MAX_PATH)) GetTempPathW(MAX_PATH, root);
    wcscat_s(root, MAX_PATH * 2, L"\\OhNoWizardsInSpace\\runtime");
    swprintf(tag, 32, L"%016llx", build);
    swprintf(dir, MAX_PATH * 2, L"%s\\%s", root, tag);
    swprintf(marker, MAX_PATH * 2, L"%s\\.complete", dir);

    if (GetFileAttributesW(marker) == INVALID_FILE_ATTRIBUTES) {
        mkdirs(dir);
        DECOMPRESSOR_HANDLE dc;
        if (!CreateDecompressor(COMPRESS_ALGORITHM_LZMS, NULL, &dc)) fail(L"Can't start the decompressor", GetLastError());
        unsigned char *p = idx + 12;
        for (DWORD i = 0; i < count; i++) {
            unsigned short nlen; memcpy(&nlen, p, 2); p += 2;
            wchar_t name[MAX_PATH]; memcpy(name, p, nlen * 2); name[nlen] = 0; p += nlen * 2;
            unsigned long long off, packed, raw;
            memcpy(&off, p, 8); memcpy(&packed, p + 8, 8); memcpy(&raw, p + 16, 8); p += 24;
            void *in = HeapAlloc(GetProcessHeap(), 0, (SIZE_T)packed), *out = HeapAlloc(GetProcessHeap(), 0, (SIZE_T)raw);
            if (!in || !out) fail(L"Out of memory", 0);
            if (!readAt(f, off, in, (DWORD)packed)) fail(L"The game file is damaged (data)", GetLastError());
            SIZE_T got = 0;
            if (!Decompress(dc, in, (SIZE_T)packed, out, (SIZE_T)raw, &got) || got != raw) fail(L"The game file is damaged (unpack)", GetLastError());
            wchar_t dst[MAX_PATH * 2], tmp[MAX_PATH * 2];
            swprintf(dst, MAX_PATH * 2, L"%s\\%s", dir, name);
            swprintf(tmp, MAX_PATH * 2, L"%s.part", dst);
            HANDLE o = CreateFileW(tmp, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
            if (o == INVALID_HANDLE_VALUE) fail(L"Can't write to the game folder", GetLastError());
            DWORD w = 0;
            if (!WriteFile(o, out, (DWORD)raw, &w, NULL) || w != raw) { CloseHandle(o); fail(L"Can't write to the game folder", GetLastError()); }
            CloseHandle(o);
            if (!MoveFileExW(tmp, dst, MOVEFILE_REPLACE_EXISTING)) fail(L"Can't write to the game folder", GetLastError());
            HeapFree(GetProcessHeap(), 0, in); HeapFree(GetProcessHeap(), 0, out);
        }
        CloseDecompressor(dc);
        HANDLE m = CreateFileW(marker, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_HIDDEN, NULL);
        if (m != INVALID_HANDLE_VALUE) CloseHandle(m);
        sweep(root, tag);
    }
    CloseHandle(f);

    // pass our arguments through
    wchar_t exe[MAX_PATH * 2];
    swprintf(exe, MAX_PATH * 2, L"%s\\Wizards in Space.exe", dir);
    const wchar_t *args = GetCommandLineW();
    if (*args == L'"') { args++; while (*args && *args != L'"') args++; if (*args) args++; }
    else { while (*args && *args != L' ' && *args != L'\t') args++; }
    size_t clen = wcslen(exe) + wcslen(args) + 8;
    wchar_t *cl = HeapAlloc(GetProcessHeap(), 0, clen * sizeof(wchar_t));
    swprintf(cl, clen, L"\"%s\"%s", exe, args);

    STARTUPINFOW si; ZeroMemory(&si, sizeof si); si.cb = sizeof si;
    si.dwFlags = STARTF_USESTDHANDLES;
    si.hStdInput = GetStdHandle(STD_INPUT_HANDLE);
    si.hStdOutput = GetStdHandle(STD_OUTPUT_HANDLE);
    si.hStdError = GetStdHandle(STD_ERROR_HANDLE);
    PROCESS_INFORMATION pi;
    if (!CreateProcessW(exe, cl, NULL, NULL, TRUE, 0, NULL, NULL, &si, &pi)) {
        // a half-written folder (killed mid-unpack): start over next time
        DeleteFileW(marker);
        fail(L"Can't start the game", GetLastError());
    }
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD code = 0; GetExitCodeProcess(pi.hProcess, &code);
    return (int)code;
}
