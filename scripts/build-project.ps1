
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectDir,

    [ValidateSet("debug", "release")]
    [string]$Mode = "debug"
)

$ErrorActionPreference = "Stop"

$BuilderRoot = Split-Path -Parent $PSScriptRoot
$ProjectDir = [System.IO.Path]::GetFullPath($ProjectDir)

$AndroidDir = Join-Path $ProjectDir "android"
$ConfigFile = Join-Path $AndroidDir "app.json"
$DistDir = Join-Path $ProjectDir "dist"

$Workspace = Join-Path $env:TEMP (
    "android-builder-" + [guid]::NewGuid().ToString("N")
)

function Write-Step($Message) {
    Write-Host ""
    Write-Host "[$Message]" -ForegroundColor Cyan
}

try {
    Write-Host ""
    Write-Host "========================================"
    Write-Host "       GLOBAL ANDROID APK BUILDER"
    Write-Host "========================================"

    # Validate project
    if (!(Test-Path $ProjectDir)) {
        throw "Folder proyek tidak ditemukan: $ProjectDir"
    }

    if (!(Test-Path $ConfigFile)) {
        throw "android/app.json tidak ditemukan."
    }

    if (!(Test-Path $DistDir)) {
        throw "Folder dist tidak ditemukan. Jalankan npm run build terlebih dahulu."
    }

    if (!(Test-Path (Join-Path $DistDir "index.html"))) {
        throw "dist/index.html tidak ditemukan."
    }

    $Config = Get-Content $ConfigFile -Raw | ConvertFrom-Json

    if ([string]::IsNullOrWhiteSpace($Config.app_name)) {
        throw "app_name wajib diisi."
    }

    if ([string]::IsNullOrWhiteSpace($Config.version)) {
        throw "version wajib diisi."
    }

    # Resolve signing keystore relative to project/android
    if ($Config.signing.enabled -and $Config.signing.keystore) {
        $KeyPath = $Config.signing.keystore

        if (![System.IO.Path]::IsPathRooted($KeyPath)) {
            $KeyPath = Join-Path $AndroidDir $KeyPath
        }

        $Config.signing.keystore = [System.IO.Path]::GetFullPath($KeyPath)
    }

    Write-Step "1/5 - Preparing workspace"

    New-Item -ItemType Directory -Path $Workspace -Force | Out-Null

    # Copy Android application source, excluding previous build output
    & robocopy (Join-Path $BuilderRoot "app") `
        (Join-Path $Workspace "app") `
        /E /XD build .gradle /NFL /NDL /NJH /NJS /NC /NS | Out-Null

    if ($LASTEXITCODE -ge 8) {
        throw "Gagal menyalin Android application source."
    }

    # Copy Gradle wrapper and project files
    foreach ($Item in @(
        "gradle",
        "gradlew.bat",
        "gradle.properties",
        "settings.gradle.kts",
        "build.gradle.kts"
    )) {
        Copy-Item `
            (Join-Path $BuilderRoot $Item) `
            $Workspace `
            -Recurse -Force
    }

    New-Item -ItemType Directory `
        -Path (Join-Path $Workspace "config") `
        -Force | Out-Null

    New-Item -ItemType Directory `
        -Path (Join-Path $Workspace "scripts") `
        -Force | Out-Null

    Copy-Item `
        (Join-Path $PSScriptRoot "prepare.ps1") `
        (Join-Path $Workspace "scripts/prepare.ps1") `
        -Force

    # Write project configuration into temporary workspace
    $ConfigJson = $Config | ConvertTo-Json -Depth 30

    [System.IO.File]::WriteAllText(
        (Join-Path $Workspace "config/app.json"),
        $ConfigJson,
        (New-Object System.Text.UTF8Encoding($false))
    )

    # Detect Android SDK
    $SdkPath = $env:ANDROID_HOME

    if ([string]::IsNullOrWhiteSpace($SdkPath)) {
        $SdkPath = $env:ANDROID_SDK_ROOT
    }

    if ([string]::IsNullOrWhiteSpace($SdkPath)) {
        $LocalProperties = Join-Path $BuilderRoot "local.properties"

        if (Test-Path $LocalProperties) {
            $SdkLine = Get-Content $LocalProperties |
                Where-Object { $_ -match '^sdk\.dir=' } |
                Select-Object -First 1

            if ($SdkLine) {
                $SdkPath = ($SdkLine -replace '^sdk\.dir=', '') -replace '\\:', ':'
            }
        }
    }

    if ([string]::IsNullOrWhiteSpace($SdkPath)) {
        throw "Android SDK tidak ditemukan. Periksa local.properties atau ANDROID_HOME."
    }

    $SdkPath = $SdkPath.Replace('\', '/')

    Set-Content `
        (Join-Path $Workspace "local.properties") `
        "sdk.dir=$SdkPath" `
        -Encoding ASCII

    Write-Step "2/5 - Preparing application"

    & powershell -NoProfile -ExecutionPolicy Bypass `
        -File (Join-Path $Workspace "scripts/prepare.ps1") `
        -ProjectDir $ProjectDir

    if ($LASTEXITCODE -ne 0) {
        throw "Preparation failed."
    }

    Write-Step "3/5 - Building APK ($Mode)"

    Push-Location $Workspace

    try {
        if ($Mode -eq "release") {
            & .\gradlew.bat assembleRelease --no-daemon
        }
        else {
            & .\gradlew.bat assembleDebug --no-daemon
        }

        if ($LASTEXITCODE -ne 0) {
            throw "Gradle build failed."
        }
    }
    finally {
        Pop-Location
    }

    Write-Step "4/5 - Copying APK"

    if ($Mode -eq "release") {
        $ApkSource = Join-Path $Workspace "app/build/outputs/apk/release/app-release.apk"
    }
    else {
        $ApkSource = Join-Path $Workspace "app/build/outputs/apk/debug/app-debug.apk"
    }

    if (!(Test-Path $ApkSource)) {
        throw "APK hasil build tidak ditemukan."
    }

    $OutputDir = Join-Path $ProjectDir "build"

    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

    $SafeName = $Config.app_name -replace '[^a-zA-Z0-9_-]', '-'
    $Version = $Config.version

    $OutputName = "$SafeName-v$Version-$Mode.apk"
    $OutputPath = Join-Path $OutputDir $OutputName

    Copy-Item $ApkSource $OutputPath -Force

    Write-Step "5/5 - Completed"

    Write-Host ""
    Write-Host "========================================"
    Write-Host "BUILD SUCCESSFUL"
    Write-Host "========================================"
    Write-Host "Project : $ProjectDir"
    Write-Host "Mode    : $Mode"
    Write-Host "Output  : $OutputPath"
    Write-Host ""

}
catch {
    Write-Host ""
    Write-Host "BUILD FAILED" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
finally {
    if (Test-Path $Workspace) {
        Remove-Item $Workspace -Recurse -Force -ErrorAction SilentlyContinue
    }
}
