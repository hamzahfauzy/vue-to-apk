
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectDir
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$ProjectDir = [System.IO.Path]::GetFullPath($ProjectDir)

$ProjectAndroid = Join-Path $ProjectDir "android"
$ConfigFile = Join-Path $Root "config/app.json"
$DistDir = Join-Path $ProjectDir "dist"

$AndroidAssets = Join-Path $Root "app/src/main/assets"
$WebDir = Join-Path $AndroidAssets "www"

$DrawableDir = Join-Path $Root "app/src/main/res/drawable"
$DrawableNodpi = Join-Path $Root "app/src/main/res/drawable-nodpi"
$ValuesDir = Join-Path $Root "app/src/main/res/values"

Write-Host "Preparing Android application..." -ForegroundColor Cyan

# =========================================================
# VALIDATE PROJECT
# =========================================================

if (!(Test-Path $ConfigFile)) {
    throw "Konfigurasi sementara config/app.json tidak ditemukan."
}

if (!(Test-Path $DistDir)) {
    throw "Folder dist tidak ditemukan. Jalankan npm run build terlebih dahulu."
}

if (!(Test-Path (Join-Path $DistDir "index.html"))) {
    throw "dist/index.html tidak ditemukan."
}

$config = Get-Content $ConfigFile -Raw | ConvertFrom-Json

if ([string]::IsNullOrWhiteSpace($config.app_name)) {
    throw "app_name wajib diisi."
}

if ([string]::IsNullOrWhiteSpace($config.package_name)) {
    throw "package_name wajib diisi."
}

if ([string]::IsNullOrWhiteSpace($config.version)) {
    throw "version wajib diisi."
}

if ($config.version_code -lt 1) {
    throw "version_code minimal 1."
}

$packagePattern = '^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)+$'

if ($config.package_name -notmatch $packagePattern) {
    throw "package_name tidak valid."
}

# =========================================================
# CREATE ANDROID RESOURCE DIRECTORIES
# =========================================================

foreach ($dir in @(
    $WebDir,
    $DrawableDir,
    $DrawableNodpi,
    $ValuesDir
)) {
    New-Item -ItemType Directory -Path $dir -Force |
        Out-Null
}

# =========================================================
# COPY VUE DIST
# =========================================================

Write-Host "Copying Vue dist..." -ForegroundColor Yellow

if (Test-Path $WebDir) {
    Remove-Item $WebDir -Recurse -Force
}

New-Item -ItemType Directory -Path $WebDir -Force |
    Out-Null

Get-ChildItem $DistDir -Force |
    Copy-Item -Destination $WebDir -Recurse -Force

# =========================================================
# COPY APP CONFIGURATION
# =========================================================

Write-Host "Generating app configuration..." -ForegroundColor Yellow

$configJson = $config | ConvertTo-Json -Depth 30

[System.IO.File]::WriteAllText(
    (Join-Path $AndroidAssets "app-config.json"),
    $configJson,
    (New-Object System.Text.UTF8Encoding($false))
)

# =========================================================
# COPY APP ICON
# =========================================================

Write-Host "Preparing app icon..." -ForegroundColor Yellow

$iconTarget = Join-Path $DrawableNodpi "ic_launcher.png"

if ($config.app_icon) {

    $iconSource = Join-Path $ProjectAndroid $config.app_icon

    if (!(Test-Path $iconSource)) {
        throw "Icon tidak ditemukan: $iconSource"
    }

    Copy-Item $iconSource $iconTarget -Force

} else {

    Remove-Item $iconTarget -Force -ErrorAction SilentlyContinue
}

# =========================================================
# COPY SPLASH LOGO
# =========================================================

Write-Host "Preparing splash logo..." -ForegroundColor Yellow

$splashTarget = Join-Path $DrawableNodpi "splash_logo.png"

if ($config.splash_logo) {

    $splashSource = Join-Path $ProjectAndroid $config.splash_logo

    if (!(Test-Path $splashSource)) {
        throw "Splash logo tidak ditemukan: $splashSource"
    }

    Copy-Item $splashSource $splashTarget -Force

} else {

    Remove-Item $splashTarget -Force -ErrorAction SilentlyContinue
}

# =========================================================
# GENERATE COLORS.XML
# =========================================================

Write-Host "Generating colors.xml..." -ForegroundColor Yellow

$background = $config.splash_background

if ($background -notmatch '^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$') {
    throw "Format splash_background harus HEX."
}

$statusBar = $config.status_bar_color
$navigationBar = $config.navigation_bar_color

$colors = @"
<resources>
    <color name="splash_background">$background</color>
    <color name="status_bar_color">$statusBar</color>
    <color name="navigation_bar_color">$navigationBar</color>
</resources>
"@

Set-Content `
    (Join-Path $ValuesDir "colors.xml") `
    $colors `
    -Encoding UTF8

# =========================================================
# GENERATE SPLASH BACKGROUND
# =========================================================

Write-Host "Generating splash background..." -ForegroundColor Yellow

if (Test-Path $splashTarget) {

    $splashDrawable = @'
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/splash_background" />
    <item>
        <bitmap
            android:src="@drawable/splash_logo"
            android:gravity="center"
            android:filter="true" />
    </item>
</layer-list>
'@

} else {

    $splashDrawable = @'
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/splash_background" />
</layer-list>
'@

}

Set-Content `
    (Join-Path $DrawableDir "splash_background.xml") `
    $splashDrawable `
    -Encoding UTF8

# =========================================================
# GENERATE STYLES.XML
# =========================================================

Write-Host "Generating styles.xml..." -ForegroundColor Yellow

$lightIcons = if ($config.status_bar_dark_icons) {
    "true"
} else {
    "false"
}

$styles = @"
<resources>

    <!-- Theme setelah splash screen -->
    <style name="AppTheme" parent="@android:style/Theme.Material.Light.NoActionBar">
        <item name="android:fontFamily">sans</item>
        <item name="android:windowLightStatusBar">$lightIcons</item>
        <item name="android:statusBarColor">@color/status_bar_color</item>
        <item name="android:navigationBarColor">@color/navigation_bar_color</item>
        <item name="android:windowBackground">@android:color/white</item>
    </style>

    <!-- Theme splash screen -->
    <style name="AppTheme.Splash" parent="Theme.SplashScreen">
        <item name="windowSplashScreenBackground">@color/splash_background</item>
        <item name="windowSplashScreenAnimatedIcon">@drawable/splash_logo</item>
        <item name="postSplashScreenTheme">@style/AppTheme</item>
    </style>

</resources>
"@

Set-Content `
    (Join-Path $ValuesDir "styles.xml") `
    $styles `
    -Encoding UTF8

# =========================================================
# FINISHED
# =========================================================

Write-Host ""
Write-Host "========================================"
Write-Host "PREPARATION COMPLETED"
Write-Host "========================================"
Write-Host "Application : $($config.app_name)"
Write-Host "Package     : $($config.package_name)"
Write-Host "Version     : $($config.version)"
Write-Host ""

