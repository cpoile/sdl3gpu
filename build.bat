@echo off
setlocal enableextensions

rem ===== Project location =====
cd /d "%USERPROFILE%\git\odin\sdl3gpu" || (
  echo [ERROR] Could not cd to %USERPROFILE%\git\odin\hello-sdl3
  exit /b 1
)

rem ===== Ensure build dir exists =====
if not exist build mkdir build

rem ===== Approximate rpath on Windows: add your local lib dir to PATH =====
set "LIBS_DIR_NAME=%USERPROFILE%\.local\lib"
set "PATH=%LIBS_DIR_NAME%;%PATH%"

rem ===== Build =====
c:\Users\Chris\git\odin\Odin\odin.exe build src ^
  -collection:bindings=bindings ^
  -debug ^
  -show-timings ^
  -out:build\prog.exe
if errorlevel 1 exit /b %errorlevel%

rem ===== If no args, exit cleanly =====
if "%~1"=="" exit /b 0

rem ===== If first arg is "run", execute the program =====
if /i "%~1"=="run" (
  build\prog.exe
  exit /b %errorlevel%
)

exit /b 0
