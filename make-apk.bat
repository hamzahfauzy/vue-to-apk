
@echo off
setlocal

if "%~1"=="" (
    echo.
    echo Usage:
    echo   make-apk "PROJECT_PATH" [debug^|release]
    echo.
    exit /b 1
)

set "PROJECT_DIR=%~1"
set "MODE=%~2"

if "%MODE%"=="" set "MODE=debug"

if /I not "%MODE%"=="debug" if /I not "%MODE%"=="release" (
    echo ERROR: Mode harus debug atau release.
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass ^
    -File "%~dp0scripts\build-project.ps1" ^
    -ProjectDir "%PROJECT_DIR%" ^
    -Mode "%MODE%"

exit /b %ERRORLEVEL%
