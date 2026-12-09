@echo off
rem Build everything with scripts\build_all.ps1.
rem   build.bat [-SkipDectalk] [-SkipCompile] [-Clean] [-NoZip] [-Strict] [-Msys DIR] [-MSBuild PATH]
setlocal
cd /d "%~dp0"
set "MSYS=C:\msys64"
rem English messages from MSYS2 tools.
set "LANG=C"
set "LC_ALL=C"

rem ---- Begin Arguments --------------------------------------------------------------
set "PSARGS="
set "MSBUILD="
set "CLEAN="

:parse
if "%~1"=="" goto parsed
if /i "%~1"=="-SkipDectalk" set "PSARGS=%PSARGS% -SkipDectalk" & goto next
if /i "%~1"=="-SkipCompile" set "PSARGS=%PSARGS% -SkipCompile" & goto next
if /i "%~1"=="-Clean"       set "PSARGS=%PSARGS% -Clean" & set "CLEAN=1" & goto next
if /i "%~1"=="-NoZip"       set "PSARGS=%PSARGS% -NoZip" & goto next
if /i "%~1"=="-Strict"      set "PSARGS=%PSARGS% -Strict" & goto next
if /i "%~1"=="-Msys"        goto msys
if /i "%~1"=="-MSBuild"     goto msbuild
if "%~1"=="-?"              goto usage
if /i "%~1"=="-h"           goto usage
if /i "%~1"=="--help"       goto usage
echo Unknown argument: "%~1"
goto usehint

:next
shift
goto parse

:msys
if "%~2"=="" goto msys_missing
set "VAL=%~2"
if "%VAL:~0,1%"=="-" goto msys_missing
set "MSYS=%VAL%"
shift
goto next

:msys_missing
echo Please enter a directory when setting the Msys root via -Msys.
exit /b 1

:msbuild
if "%~2"=="" goto msbuild_missing
set "VAL=%~2"
if "%VAL:~0,1%"=="-" goto msbuild_missing
set "MSBUILD=%VAL%"
if "%MSBUILD:~-1%"=="\" set "MSBUILD=%MSBUILD:~0,-1%"
shift
goto next

:msbuild_missing
echo -MSBuild needs a path to a valid executable.
echo Something like "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\MSBuild\Current\Bin\MSBuild.exe"
exit /b 1

:usehint
echo Usage: build.bat [-SkipDectalk] [-SkipCompile] [-Clean] [-NoZip] [-Strict] [-Msys DIR] [-MSBuild PATH]
exit /b 1

:usage
echo Usage: build.bat [-SkipDectalk] [-SkipCompile] [-Clean] [-NoZip] [-Strict] [-Msys DIR] [-MSBuild PATH]
echo.
echo Options:
echo   -SkipDectalk       use a precompiled DECTalk dictionary.
echo   -SkipCompile       Use existing built executables.
echo   -Clean             Rebuild everything.
echo   -NoZip             Don't pack up a version for distribution.
echo   -Strict            Fail a build on missing voice data.
echo   -Msys DIR          Set location of msys64.
echo   -MSBuild PATH      Set location of MSBuild.exe.
exit /b 0

rem ---- End Arguments --------------------------------------------------------------

:parsed
if "%MSYS:~-1%"=="\" set "MSYS=%MSYS:~0,-1%"
if "%MSYS:~-1%"==":" goto msys_root

if not exist "%MSYS%\usr\bin\bash.exe" goto msys_notfound

if not defined CLEAN goto cleaned
for %%d in ("build" "build-tests" "dist" "voices\dectalk" "third_party\dectalk\src\dapi\build") do (
    if exist %%d rmdir /s /q %%d
    if exist %%d (
        echo Could not remove %%~d.
        exit /b 1
    )
)
:cleaned

rem Install missing MSYS2 packages; Python 3 is for Eloquence's build.
rem Skipped when everything's already installed.
set "PKGS=mingw-w64-x86_64-gcc mingw-w64-x86_64-cmake mingw-w64-x86_64-ninja mingw-w64-x86_64-python git"
"%MSYS%\usr\bin\bash.exe" -lc "pacman -Q %PKGS%" >nul 2>&1
if not errorlevel 1 goto pkgsok
set "LOG=%TEMP%\svs-pacman.log"
"%MSYS%\usr\bin\bash.exe" -lc "pacman -S --needed --noconfirm %PKGS%" >"%LOG%" 2>&1
if errorlevel 1 goto pkgfail
:pkgsok

if defined MSBUILD goto withmsbuild
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build_all.ps1 -Msys "%MSYS%"%PSARGS%
goto psdone
:withmsbuild
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build_all.ps1 -Msys "%MSYS%"%PSARGS% -MSBuild "%MSBUILD%"
:psdone
set "SVS_BUILD_RC=%ERRORLEVEL%"
if not "%SVS_BUILD_RC%"=="0" goto buildfail
echo Done: dist\SingingVoiceStudio
exit /b 0

:msys_root
echo -Msys must be a folder such as C:\msys64, not a drive root.
exit /b 1

:msys_notfound
echo MSYS2 not found in "%MSYS%".
exit /b 1

:pkgfail
type "%LOG%"
echo Package install failed.
exit /b 1

:buildfail
echo Build failed with exit code %SVS_BUILD_RC%.
exit /b %SVS_BUILD_RC%
