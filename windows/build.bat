@echo off
setlocal
cd /d "%~dp0"

if /i not "%~1"=="win7" goto :build

echo ==^> Building ShibaDog-Win7-x64.exe ^(Win7 SP1 x64: static CRT, no UCRT dependency^)...
where cl >nul 2>nul
if not errorlevel 1 goto :win7_msvc
where g++ >nul 2>nul
if not errorlevel 1 goto :win7_mingw
echo [ERROR] Neither MSVC ^(cl.exe^) nor MinGW ^(g++.exe^) found in PATH.
echo Please run from "x64 Native Tools Command Prompt for VS" or install Visual Studio Build Tools.
exit /b 1

:win7_msvc
rc /nologo /fo resource.res resource.rc
if errorlevel 1 exit /b 1
rem resource.rc already embeds app.manifest (RT_MANIFEST id 1); handing it to the linker again fails with CVT1100.
cl /nologo /std:c++17 /O2 /MT /EHsc /utf-8 /DUNICODE /D_UNICODE /D_WIN32_WINNT=0x0601 /DWINVER=0x0601 /DSHIBADOG_TARGET_WIN7 ^
   /W3 src\main.cpp resource.res /Fe:ShibaDog-Win7-x64.exe ^
   /link /SUBSYSTEM:WINDOWS,6.01 ^
   user32.lib gdi32.lib gdiplus.lib shell32.lib advapi32.lib wtsapi32.lib ole32.lib
if errorlevel 1 exit /b 1
del /q main.obj resource.res 2>nul
echo ==> Built successfully with MSVC ^(static CRT^): %~dp0ShibaDog-Win7-x64.exe
exit /b 0

:win7_mingw
rem -mcrtdll=msvcrt needs GCC 14+ (GCC 13 rejects it) and only links the system msvcrt.dll when the
rem toolchain itself is msvcrt-flavoured; the import check below is what decides either way.
windres resource.rc -O coff -o resource.o
if errorlevel 1 exit /b 1
g++ -std=c++17 -O2 -mwindows -municode -mcrtdll=msvcrt -static -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0601 -DWINVER=0x0601 -DSHIBADOG_TARGET_WIN7 ^
    src\main.cpp resource.o -o ShibaDog-Win7-x64.exe ^
    -luser32 -lgdi32 -lgdiplus -lshell32 -ladvapi32 -lwtsapi32 -lole32
if errorlevel 1 (
    echo [ERROR] MinGW build failed. The Win7 build needs GCC 14+ ^(-mcrtdll=msvcrt^); MSVC with /MT is preferred.
    exit /b 1
)
del /q resource.o 2>nul
where objdump >nul 2>nul
if errorlevel 1 (
    echo [ERROR] objdump.exe not found: cannot verify the Win7 import table.
    exit /b 1
)
objdump -p ShibaDog-Win7-x64.exe | findstr /i "ucrtbase api-ms-win-crt ChangeWindowMessageFilterEx"
if not errorlevel 1 (
    echo [ERROR] ShibaDog-Win7-x64.exe still depends on the UCRT or on ChangeWindowMessageFilterEx.
    echo          Use MSVC ^(/MT^) or an msvcrt-flavoured MinGW-w64 toolchain.
    del /q ShibaDog-Win7-x64.exe
    exit /b 1
)
echo ==> Built successfully with MinGW ^(msvcrt^): %~dp0ShibaDog-Win7-x64.exe
exit /b 0

:build
echo ==> Building ShibaDog.exe (Windows native C++17 / Win32 + GDI+ + Raw Input)...

where cl >nul 2>nul
if %ERRORLEVEL%==0 (
    rc /nologo /fo resource.res resource.rc
    if %ERRORLEVEL% neq 0 exit /b %ERRORLEVEL%
    cl /nologo /std:c++17 /O2 /MT /EHsc /utf-8 /DUNICODE /D_UNICODE /D_WIN32_WINNT=0x0601 /DWINVER=0x0601 ^
       /W3 src\main.cpp resource.res /Fe:ShibaDog.exe ^
       /link /SUBSYSTEM:WINDOWS,6.01 /MANIFEST:EMBED /MANIFESTINPUT:app.manifest ^
       user32.lib gdi32.lib gdiplus.lib shell32.lib advapi32.lib wtsapi32.lib ole32.lib
    if %ERRORLEVEL% neq 0 exit /b %ERRORLEVEL%
    del /q main.obj resource.res 2>nul
    echo ==> Built successfully with MSVC: %~dp0ShibaDog.exe
    exit /b 0
)

where g++ >nul 2>nul
if %ERRORLEVEL%==0 (
    windres resource.rc -O coff -o resource.o
    if %ERRORLEVEL% neq 0 exit /b %ERRORLEVEL%
    g++ -std=c++17 -O2 -mwindows -municode -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0601 -DWINVER=0x0601 -static ^
        src\main.cpp resource.o -o ShibaDog.exe ^
        -luser32 -lgdi32 -lgdiplus -lshell32 -ladvapi32 -lwtsapi32 -lole32
    if %ERRORLEVEL% neq 0 exit /b %ERRORLEVEL%
    del /q resource.o 2>nul
    echo ==> Built successfully with MinGW: %~dp0ShibaDog.exe
    exit /b 0
)

echo [ERROR] Neither MSVC (cl.exe) nor MinGW (g++.exe) found in PATH.
echo Please run from "x64 Native Tools Command Prompt for VS" or install Visual Studio Build Tools.
exit /b 1
