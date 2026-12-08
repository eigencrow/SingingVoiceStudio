@echo off
rem Build everything from scratch with scripts\build_all.ps1.
rem   build.bat [-SkipDectalk] [-SkipCompile] [-Clean] [-NoZip] [-Strict] [-Msys DIR] [-MSBuild PATH]
setlocal
cd /d "%~dp0"
set "MSYS=C:\msys64"
rem English messages from MSYS2 tools.
set LANG=C
set LC_ALL=C

rem ---- Begin Arguments --------------------------------------------------------------
set "PSARGS="
set "MSBUILD="
:parse
if "%~1"=="" goto parsed
if /i "%~1"=="-SkipDectalk" set "PSARGS=%PSARGS% -SkipDectalk" & goto next
if /i "%~1"=="-SkipCompile" set "PSARGS=%PSARGS% -SkipCompile" & goto next
if /i "%~1"=="-Clean"       set "PSARGS=%PSARGS% -Clean"       & goto next
if /i "%~1"=="-NoZip"       set "PSARGS=%PSARGS% -NoZip"       & goto next
if /i "%~1"=="-Strict"      set "PSARGS=%PSARGS% -Strict"      & goto next
if /i "%~1"=="-Msys"        goto msys
if /i "%~1"=="-MSBuild"     goto msbuild
if "%~1"=="-?"     goto usage
if /i "%~1"=="-h"     goto usage
if /i "%~1"=="--help" goto usage
echo Unknown argument: "%~1"
goto usehint

:msys
if "%~2"=="" (
    echo Please enter a directory when setting the Msys root via -Msys.
    exit /b 1
)
set "MSYS=%~2"
shift
:next
shift
goto parse

:msbuild
if "%~2"=="" (
    echo -MSBuild needs a path to a valid executable.
    echo Something like "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\MSBuild\Current\Bin\MSBuild.exe"
    exit /b 1
)
set "MSBUILD=%~2"
shift
goto next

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
exit /b 1

rem ---- End Arguments --------------------------------------------------------------

:parsed
if "%MSYS:~-1%"=="\" set "MSYS=%MSYS:~0,-1%"
if defined MSBUILD if "%MSBUILD:~-1%"=="\" set "MSBUILD=%MSBUILD:~0,-1%"

if not exist "%MSYS%\usr\bin\bash.exe" (
    echo MSYS2 not found in %MSYS%.
    exit /b 1
)

rem Remove earlier build output.
for %%d in ("build" "build-tests" "dist" "voices\dectalk" "third_party\dectalk\src\dapi\build") do (
    if exist %%d rmdir /s /q %%d
    if exist %%d (
        echo Could not remove %%~d.
        exit /b 1
    )
)

rem Install missing MSYS2 packages; Python 3 is for Eloquence's build.
set "LOG=%TEMP%\svs-pacman.log"
"%MSYS%\usr\bin\bash.exe" -lc "pacman -S --needed --noconfirm mingw-w64-x86_64-gcc mingw-w64-x86_64-cmake mingw-w64-x86_64-ninja mingw-w64-x86_64-python git" >"%LOG%" 2>&1
if errorlevel 1 (
    type "%LOG%"
    echo Package install failed.
    exit /b 1
)

if defined MSBUILD (
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build_all.ps1 -Msys "%MSYS%"%PSARGS% -MSBuild "%MSBUILD%"
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build_all.ps1 -Msys "%MSYS%"%PSARGS%
)
if errorlevel 1 (
    echo Build failed.
    exit /b 1
)
echo Done: dist\SingingVoiceStudio
