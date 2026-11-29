// Windows-side self-tests. Built with mingw and run on a real Windows box (the dev host only
// cross-compiles). `--render` (the 38-frame pose golden) arrives with 03-02.
//
//   ShibaDogSelfTest.exe --migrate-selftest
#include <windows.h>
#include <cstdio>
#include <cstring>
#include <string>
#include "../../windows/src/SkinLibrary.hpp"

static int g_failures = 0;

static void check(bool ok, const char* what) {
    std::printf("%s %s\n", ok ? "PASS" : "FAIL", what);
    if (!ok) ++g_failures;
}

static std::wstring makeTempDir(const wchar_t* tag) {
    wchar_t tmp[MAX_PATH] = {}, file[MAX_PATH] = {};
    GetTempPathW(MAX_PATH, tmp);
    if (!GetTempFileNameW(tmp, tag, 0, file)) return std::wstring();
    DeleteFileW(file);
    CreateDirectoryW(file, nullptr);
    return file;
}

static bool writeBytes(const std::wstring& path, const char* data, DWORD n) {
    HANDLE h = CreateFileW(path.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h == INVALID_HANDLE_VALUE) return false;
    DWORD written = 0;
    BOOL ok = WriteFile(h, data, n, &written, nullptr);
    CloseHandle(h);
    return ok && written == n;
}

static std::string readBytes(const std::wstring& path) {
    HANDLE h = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h == INVALID_HANDLE_VALUE) return std::string();
    char buf[64] = {};
    DWORD got = 0;
    ReadFile(h, buf, sizeof(buf), &got, nullptr);
    CloseHandle(h);
    return std::string(buf, got);
}

static int countFiles(const std::wstring& dir) {
    WIN32_FIND_DATAW fd;
    HANDLE h = FindFirstFileW((dir + L"\\*").c_str(), &fd);
    if (h == INVALID_HANDLE_VALUE) return 0;
    int n = 0;
    do {
        if (!(fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) ++n;
    } while (FindNextFileW(h, &fd));
    FindClose(h);
    return n;
}

// Five assertions from 03-01 Task 3: copied, source kept, no overwrite, idempotent, no sentinel
// when the legacy folder is missing.
static void migrateSelfTest() {
    const std::wstring srcRoot = makeTempDir(L"t3s");
    const std::wstring dstRoot = makeTempDir(L"t3d");
    const std::wstring srcSkins = srcRoot + L"\\skins";
    const std::wstring srcKb = srcRoot + L"\\keyboards";
    const std::wstring dstSkins = dstRoot + L"\\skins";
    const std::wstring dstKb = dstRoot + L"\\keyboards";
    if (srcRoot.empty() || dstRoot.empty()) { check(false, "temp dirs created"); return; }
    CreateDirectoryW(srcSkins.c_str(), nullptr);
    CreateDirectoryW(srcKb.c_str(), nullptr);

    const std::wstring srcSkin = srcSkins + L"\\0123456789abcdef.kurocat";
    const std::wstring dstSkin = dstSkins + L"\\0123456789abcdef.kurocat";
    const std::wstring srcKbFile = srcKb + L"\\0123456789abcdef.kurokb";
    writeBytes(srcSkin, "SRC-SKIN", 8);
    writeBytes(srcKbFile, "SRC-KBRD", 8);
    // Same name already in the target, different bytes: the migration must keep this one.
    CreateDirectoryW(dstSkins.c_str(), nullptr);
    CreateDirectoryW(dstKb.c_str(), nullptr);
    writeBytes(dstSkin, "DST-ORIG", 8);

    std::wstring err;
    const bool first = migrateSkinDirs(srcSkins, dstSkins, dstKb, &err);
    check(first, "first migrateSkinDirs call succeeds");
    check(readBytes(dstSkin) == "DST-ORIG", "existing target file is not overwritten");
    check(readBytes(srcSkin) == "SRC-SKIN", "source skin is left in place");
    check(readBytes(dstKb + L"\\0123456789abcdef.kurokb") == "SRC-KBRD", "keyboard skin is copied");
    check(GetFileAttributesW((dstSkins + L"\\.kurocat-migrated").c_str()) != INVALID_FILE_ATTRIBUTES,
          "sentinel exists after a successful run");

    const int filesAfterFirst = countFiles(dstSkins);
    const bool second = migrateSkinDirs(srcSkins, dstSkins, dstKb, &err);
    check(second && countFiles(dstSkins) == filesAfterFirst, "second call is a no-op");

    // Missing legacy folder: success, and no sentinel so a later KuroCat install still migrates.
    const std::wstring otherDst = makeTempDir(L"t3m");
    err.clear();
    const bool missing = migrateSkinDirs(srcRoot + L"\\nope", otherDst + L"\\skins", otherDst + L"\\keyboards", &err);
    check(missing && GetFileAttributesW((otherDst + L"\\skins\\.kurocat-migrated").c_str()) == INVALID_FILE_ATTRIBUTES,
          "missing source folder writes no sentinel");

    std::printf("temp dirs left in %ls\n", dstRoot.c_str());
}

int main(int argc, char** argv) {
    if (argc >= 2 && std::strcmp(argv[1], "--migrate-selftest") == 0) {
        migrateSelfTest();
    } else {
        std::printf("usage: ShibaDogSelfTest.exe --migrate-selftest\n");
        return 2;
    }
    std::printf("%s (%d failure(s))\n", g_failures == 0 ? "ALL PASS" : "FAILED", g_failures);
    return g_failures == 0 ? 0 : 1;
}
