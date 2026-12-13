@echo off
setlocal
set "ROOT=%~dp0"
set "GRADLE_VERSION=8.9"
set "GRADLE_HOME_LOCAL=%ROOT%.tools\gradle-%GRADLE_VERSION%"
set "GRADLE_EXE=%GRADLE_HOME_LOCAL%\bin\gradle.bat"
set "GRADLE_ZIP=%ROOT%.tools\gradle-%GRADLE_VERSION%-bin.zip"

if not exist "%ROOT%app\src\main\assets\www\index.html" (
  echo [ERROR] File dist belum disalin. Jalankan make-apk.bat path\ke\dist
  exit /b 1
)

where java >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Java tidak ditemukan. Install JDK 17 dan atur JAVA_HOME/PATH.
  exit /b 1
)

if not exist "%GRADLE_EXE%" (
  echo [INFO] Gradle %GRADLE_VERSION% belum tersedia. Mengunduh Gradle...
  if not exist "%ROOT%.tools" mkdir "%ROOT%.tools"
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; Invoke-WebRequest -Uri 'https://services.gradle.org/distributions/gradle-%GRADLE_VERSION%-bin.zip' -OutFile '%GRADLE_ZIP%'"
  if errorlevel 1 (
    echo [ERROR] Gagal mengunduh Gradle. Periksa koneksi internet.
    exit /b 1
  )
  echo [INFO] Mengekstrak Gradle...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath '%GRADLE_ZIP%' -DestinationPath '%ROOT%.tools' -Force"
  if errorlevel 1 (
    echo [ERROR] Gagal mengekstrak Gradle.
    exit /b 1
  )
)

 echo [INFO] Menjalankan build APK...
call "%GRADLE_EXE%" --no-daemon assembleDebug
if errorlevel 1 exit /b 1

echo.
echo [SUCCESS] APK berhasil dibuat:
echo %ROOT%app\build\outputs\apk\debug\app-debug.apk
endlocal
