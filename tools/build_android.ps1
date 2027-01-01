<#
.SYNOPSIS
Reproducible build script for Jewel Cascade (Debug & Signed Release APKs).
Credentials are read from environment variables or prompted interactively;
no private keys or passwords are stored in source control.
#>
param(
    [string]$GodotExe = "$env:LOCALAPPDATA\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe",
    [string]$AndroidSdk = "$env:LOCALAPPDATA\Android\Sdk",
    [string]$JavaHome = "C:\Program Files\Android\openjdk\jdk-21.0.8",
    [string]$ReleaseKeystore = "$env:USERPROFILE\.android\jewel_cascade_release.jks",
    [string]$ReleaseAlias = "jewelcascade",
    [string]$ReleasePass = $env:JEWEL_CASCADE_KEY_PASS,
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"
$ProjectDir = Split-Path -Parent $PSScriptRoot
$BuildsDir = Join-Path $ProjectDir "builds"
New-Item -ItemType Directory -Force -Path $BuildsDir | Out-Null

$env:JAVA_HOME = $JavaHome
$env:ANDROID_HOME = $AndroidSdk
$env:ANDROID_SDK_ROOT = $AndroidSdk
$env:PATH = "$JavaHome\bin;$AndroidSdk\platform-tools;$AndroidSdk\build-tools\36.1.0;$env:PATH"

if (-not $SkipTests) {
    Write-Host "=== Running Automated Test Suites ===" -ForegroundColor Cyan
    & $GodotExe --headless --path $ProjectDir --script res://tests/run_tests.gd
    if ($LASTEXITCODE -ne 0) { throw "Core unit tests failed!" }
    & $GodotExe --headless --path $ProjectDir --script res://tests/ui_smoke_test.gd
    if ($LASTEXITCODE -ne 0) { throw "UI smoke tests failed!" }
}

Write-Host "=== Exporting Android Debug APK (arm64-v8a + x86_64) ===" -ForegroundColor Cyan
$DebugApk = Join-Path $BuildsDir "JewelCascade-debug.apk"
& $GodotExe --headless --path $ProjectDir --export-debug "Android Debug" $DebugApk
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $DebugApk)) { throw "Debug APK export failed!" }

Write-Host "=== Exporting Android Release APK (arm64-v8a) ===" -ForegroundColor Cyan
if (-not (Test-Path $ReleaseKeystore)) {
    throw "Release keystore not found at $ReleaseKeystore. Create it with keytool first."
}
if (-not $ReleasePass) {
    $sec = Read-Host "Enter release keystore password" -AsSecureString
    $ReleasePass = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    )
}

$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $ReleaseKeystore
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $ReleaseAlias
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $ReleasePass

$ReleaseApk = Join-Path $BuildsDir "JewelCascade-release.apk"
& $GodotExe --headless --path $ProjectDir --export-release "Android Release" $ReleaseApk
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $ReleaseApk)) { throw "Release APK export failed!" }

Write-Host "=== Verifying Release APK Signature & Offline Permissions ===" -ForegroundColor Cyan
$apksigner = Join-Path $AndroidSdk "build-tools\36.1.0\apksigner.bat"
$aapt2 = Join-Path $AndroidSdk "build-tools\36.1.0\aapt2.exe"

& $apksigner verify --verbose --print-certs $ReleaseApk
if ($LASTEXITCODE -ne 0) { throw "Release APK signature verification failed!" }

Write-Host "--- Requested Permissions (Release APK) ---"
& $aapt2 dump permissions $ReleaseApk

Write-Host "`nBuild succeeded!" -ForegroundColor Green
Get-Item $DebugApk, $ReleaseApk | Select-Object FullName, @{N='SizeMB';E={[math]::Round($_.Length/1MB, 2)}}
