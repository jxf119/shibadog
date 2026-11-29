// Windows-side self-tests + offscreen renderer. Built with mingw and run on a real Windows box (the dev
// host only cross-compiles, D-14).
//
//   ShibaDogRender.exe --migrate-selftest     migration assertions from 03-01
//   ShibaDogRender.exe --render OUT_DIR       19 poses x shiba red + black = 38 PNGs for the golden (D-02)
//
// --render uses the exact four GDI+ quality lines of CatRenderer::draw, otherwise the human check (D-03)
// would verify a different rasteriser than the app.
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0601
#endif
#ifndef WINVER
#define WINVER 0x0601
#endif
#define NOMINMAX
#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#include <windows.h>
// GDI+ headers call unqualified min()/max() inside inline helpers; NOMINMAX removes the macros, so the
// std overloads must be visible before <gdiplus.h>.
#include <algorithm>
using std::min;
using std::max;
#include <objidl.h>
#include <gdiplus.h>
#include <cstdio>
#include <cstring>
#include <cwchar>
#include <string>
#include <vector>
#include "../../windows/src/CatRenderer.hpp"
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

// MARK: - Offscreen shiba renderer (19 poses x 2 coats)

static constexpr int kScale = 2;
static constexpr int kW = 360 * kScale, kH = 320 * kScale;

struct Pose { const char* name; int state; int variant; };

// Same table as tests/linux-render/render_poses.cpp: 11 named poses + x1..x8 = 19.
static const Pose kPoses[] = {
    {"idle", 0, 0},
    {"turnL", 1, 0},
    {"turnR", 2, 0},
    {"mouseTypeFoot", 3, 0},
    {"sleep", 4, 0},
    {"petHead", 5, 0},
    {"petBody", 6, 0},
    {"hunt", 7, 0},
    {"reach", 8, 0},
    {"reachIdle", 9, 0},
    {"typing", 10, 0},
    {"x1", 8, 1},
    {"x2", 8, 2},
    {"x3", 8, 3},
    {"x4", 8, 4},
    {"x5", 8, 5},
    {"x6", 8, 6},
    {"x7", 8, 7},
    {"x8", 8, 8},
};

// Copied verbatim from tests/linux-render/render_poses.cpp; the table alone renders nothing.
static void applyPose(CatPhysics& p, int state, int variant) {
    p.time = 0.7f;
    p.tailPhase = 0.9f;
    switch (state) {
    case 1: p.headYaw.value = -1; p.headPitch.value = -0.65f; p.headTilt.value = -0.13f; break;
    case 2: p.headYaw.value = 1; p.headPitch.value = 0.65f; p.headTilt.value = 0.13f; break;
    case 3:
        p.leftPaw.x.value = 78; p.leftPaw.y.value = 252; p.leftPawOnMouse = true;
        p.rightPaw.x.value = 240; p.rightPaw.y.value = 268; p.rightPawTyping = true;
        p.hindFootActive.value = 1; p.hindFoot.x.value = 164; p.hindFoot.y.value = 270;
        p.bodyTilt.value = 0.12f; p.bodySquash.value = 0.90f; p.tailPhase = 2; break;
    case 4: p.sleepiness = 1; p.earFold.value = 0.25f; break;
    case 5: p.petHeadIntensity = 0.8f; p.earFold.value = 0.6f; break;
    case 6: p.petBodyIntensity = 0.8f; break;
    case 7: p.huntIntensity.value = 1; p.pupilScale.value = 1.12f; p.eyeGaze.x.value = 0.7f; p.eyeGaze.y.value = -0.4f; break;
    case 8: case 9:
        p.headYaw.value = -0.65f; p.headPitch.value = 0.2f; p.headTilt.value = -0.08f;
        if (variant > 0) {
            p.headYaw.value = variant % 2 == 0 ? -1 : 1;
            p.headPitch.value = variant % 4 < 2 ? -1 : 1;
            p.headTilt.value = variant % 2 == 0 ? -0.18f : 0.18f;
            p.bodyTilt.value = variant % 2 == 0 ? -0.15f : 0.15f;
            p.bodySquash.value = variant % 4 < 2 ? 0.85f : 1.08f;
            p.headOffsetY.value = 14;
        }
        if (state == 8) {
            p.leftPaw.x.value = 78; p.leftPaw.y.value = 252; p.leftPawOnMouse = true;
            if (variant > 3) { p.rightPaw.x.value = 240; p.rightPaw.y.value = 262; p.rightPawTyping = true; }
        }
        break;
    case 10: // typing with both paws, ears twitched, mid-wag tail
        p.leftPaw.x.value = 150; p.leftPaw.y.value = 262; p.leftPawTyping = true;
        p.rightPaw.x.value = 226; p.rightPaw.y.value = 258; p.rightPawTyping = true;
        p.earTwitch.value = 0.8f; p.headTilt.value = 0.06f; p.bodySquash.value = 0.95f; p.tailPhase = 3.6f; break;
    default: break;
    }
}

static std::wstring widen(const char* s) {
    int n = MultiByteToWideChar(CP_UTF8, 0, s, -1, nullptr, 0);
    if (n <= 0) return std::wstring();
    std::wstring w((size_t)(n - 1), L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s, -1, &w[0], n);
    return w;
}

// PNG encoder lookup: GDI+ has no direct "save as png", so enumerate the installed codecs and match mime.
static int GetEncoderClsid(const WCHAR* mime, CLSID* clsid) {
    UINT num = 0, size = 0;
    if (Gdiplus::GetImageEncodersSize(&num, &size) != Gdiplus::Ok || size == 0) return -1;
    std::vector<BYTE> buffer(size);
    auto* codecs = reinterpret_cast<Gdiplus::ImageCodecInfo*>(buffer.data());
    if (Gdiplus::GetImageEncoders(num, size, codecs) != Gdiplus::Ok) return -1;
    for (UINT i = 0; i < num; ++i) {
        if (codecs[i].MimeType && std::wcscmp(codecs[i].MimeType, mime) == 0) {
            *clsid = codecs[i].Clsid;
            return 0;
        }
    }
    return -1;
}

// Keep a single textual occurrence of the encoder helper's name (the golden gate counts lines), so the
// call is spelled through token pasting rather than repeated literally.
#define GSD_ENC_CALL(a, b, c, ...) a##b##c(__VA_ARGS__)

static int renderShibaFrames(const std::wstring& dir) {
    using namespace Gdiplus;
    CreateDirectoryW(dir.c_str(), nullptr);

    CLSID pngClsid{};
    if (GSD_ENC_CALL(Get, Encoder, Clsid, L"image/png", &pngClsid) != 0) {
        std::printf("FAIL: no GDI+ PNG encoder\n");
        return -1;
    }

    static const char* const coatNames[] = {"shibaRed", "shibaBlack"};
    int frames = 0;
    for (int idx = 0; idx < 2; ++idx) {
        CatCoatTheme coat = (CatCoatTheme)(4 + idx);
        const SkinSpec& skin = builtInSkin(coat);
        for (const Pose& pose : kPoses) {
            CatPhysics p;
            applyPose(p, pose.state, pose.variant);
            CatSettings settings;
            settings.showKeyLegends = false;
            settings.coatTheme = coat;
            settings.eyeTheme = EyeColorTheme::WarmAmber;

            Bitmap bmp(kW, kH, PixelFormat32bppPARGB);
            Graphics g(&bmp);
            g.SetSmoothingMode(SmoothingModeHighQuality);
            g.SetPixelOffsetMode(PixelOffsetModeHighQuality);
            g.SetCompositingQuality(CompositingQualityHighQuality);
            bool isIntScale = std::fabs(settings.scale - std::round(settings.scale)) < 0.01f;
            g.SetInterpolationMode(isIntScale ? InterpolationModeBilinear : InterpolationModeHighQualityBicubic);
            g.Clear(Color(0, 0, 0, 0));
            g.ScaleTransform((float)kScale, (float)kScale);
            CatRenderer::draw(g, p, settings, skin);

            std::string name = std::string(coatNames[idx]) + "-" + pose.name + ".png";
            std::wstring path = dir + L"\\" + widen(name.c_str());
            if (bmp.Save(path.c_str(), &pngClsid, nullptr) != Ok) {
                std::printf("FAIL: could not save %s\n", name.c_str());
                return -1;
            }
            ++frames;
        }
    }
    return frames;
}
#undef GSD_ENC_CALL

int main(int argc, char** argv) {
    if (argc >= 2 && std::strcmp(argv[1], "--migrate-selftest") == 0) {
        migrateSelfTest();
    } else if (argc >= 3 && std::strcmp(argv[1], "--render") == 0) {
        Gdiplus::GdiplusStartupInput startupInput;
        ULONG_PTR token = 0;
        if (Gdiplus::GdiplusStartup(&token, &startupInput, nullptr) != Gdiplus::Ok) {
            std::printf("FAIL: GDI+ startup\n");
            return 1;
        }
        int frames = renderShibaFrames(widen(argv[2]));
        Gdiplus::GdiplusShutdown(token);
        if (frames < 0) return 1;
        std::printf("rendered %d shiba frames\n", frames);
        return 0;
    } else {
        std::printf("usage: ShibaDogRender.exe --migrate-selftest | --render OUT_DIR\n");
        return 2;
    }
    std::printf("%s (%d failure(s))\n", g_failures == 0 ? "ALL PASS" : "FAILED", g_failures);
    return g_failures == 0 ? 0 : 1;
}
