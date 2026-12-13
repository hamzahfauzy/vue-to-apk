@echo off
setlocal
if "%~1"=="" (
  echo Usage: copy-dist.bat path\to\dist
  exit /b 1
)
if not exist "%~1\index.html" (
  echo [ERROR] index.html tidak ditemukan di %~1
  exit /b 1
)
if exist "app\src\main\assets\www" rmdir /s /q "app\src\main\assets\www"
mkdir "app\src\main\assets\www"
xcopy "%~1\*" "app\src\main\assets\www\" /E /I /Y >nul
echo Dist berhasil disalin.
