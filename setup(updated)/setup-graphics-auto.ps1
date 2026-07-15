# ============================================================
# Computer Graphics Lab - FULLY AUTOMATIC Setup Script (v2)
# Run this from the SAME folder as 32bit\ and 64bit\ subfolders
# Detects compiler architecture, installs gcc if missing, picks
# the correct WinBGIm build, self-tests the link, and falls back
# to the other architecture automatically if needed.
# ============================================================

$ErrorActionPreference = "Stop"
Write-Host "=== Computer Graphics Auto-Setup Starting ===" -ForegroundColor Cyan

# ------------------------------------------------------------
# STEP 1: Check if gcc already exists, install if missing
# ------------------------------------------------------------
$gccCmd = Get-Command gcc -ErrorAction SilentlyContinue

if ($gccCmd) {
    Write-Host "gcc already found at: $($gccCmd.Source)" -ForegroundColor Green
} else {
    Write-Host "gcc NOT found. Attempting automatic install..." -ForegroundColor Yellow

    $wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $wingetCmd) {
        Write-Host "ERROR: winget not available and gcc not installed." -ForegroundColor Red
        Write-Host "Manually install MSYS2 from https://www.msys2.org/ then re-run this script." -ForegroundColor Red
        exit
    }

    Write-Host "Installing MSYS2 via winget (requires internet)..." -ForegroundColor Yellow
    winget install --id MSYS2.MSYS2 -e --accept-package-agreements --accept-source-agreements

    $msys2Root = "C:\msys64"
    if (-not (Test-Path $msys2Root)) {
        Write-Host "ERROR: MSYS2 install not found at $msys2Root after install attempt." -ForegroundColor Red
        exit
    }

    Write-Host "Installing gcc toolchain inside MSYS2..." -ForegroundColor Yellow
    $pacman = Join-Path $msys2Root "usr\bin\pacman.exe"
    & $pacman -Sy --noconfirm
    & $pacman -S --noconfirm mingw-w64-ucrt-x86_64-gcc

    $gccPath = Join-Path $msys2Root "ucrt64\bin\gcc.exe"
    if (-not (Test-Path $gccPath)) {
        Write-Host "ERROR: gcc install failed. Check MSYS2 manually." -ForegroundColor Red
        exit
    }

    $mingwBin = Join-Path $msys2Root "ucrt64\bin"
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$mingwBin*") {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;$mingwBin", "User")
        Write-Host "Added $mingwBin to permanent User PATH." -ForegroundColor Green
    }

    $env:Path = "$mingwBin;" + $env:Path
    $gccCmd = Get-Command gcc -ErrorAction SilentlyContinue

    if (-not $gccCmd) {
        Write-Host "ERROR: gcc still not resolving after install. Restart terminal and re-run this script." -ForegroundColor Red
        exit
    }

    Write-Host "gcc installed successfully at: $($gccCmd.Source)" -ForegroundColor Green
}

$gccPath = $gccCmd.Source
$binDir = Split-Path $gccPath -Parent
$toolchainRoot = Split-Path $binDir -Parent
$includeDir = Join-Path $toolchainRoot "include"
$libDir = Join-Path $toolchainRoot "lib"
$gppPath = Join-Path $binDir "g++.exe"

Write-Host "Include folder: $includeDir"
Write-Host "Lib folder:     $libDir"

# ------------------------------------------------------------
# STEP 2: Detect compiler architecture (32-bit vs 64-bit)
# ------------------------------------------------------------
$machine = & $gccPath -dumpmachine
Write-Host "Compiler target: $machine"

if ($machine -like "x86_64*") {
    $primaryArch = "64bit"
    $fallbackArch = "32bit"
} else {
    $primaryArch = "32bit"
    $fallbackArch = "64bit"
}
Write-Host "Detected architecture: $primaryArch (will try this first)" -ForegroundColor Cyan

# ------------------------------------------------------------
# STEP 3: Verify both architecture folders exist next to this script
# ------------------------------------------------------------
$scriptDir = $PSScriptRoot
foreach ($arch in @("32bit", "64bit")) {
    $archDir = Join-Path $scriptDir $arch
    if (-not (Test-Path (Join-Path $archDir "graphics.h"))) {
        Write-Host "ERROR: Missing $arch\graphics.h next to this script. Keep the 32bit\ and 64bit\ folders alongside setup-graphics-auto.ps1" -ForegroundColor Red
        exit
    }
}

# ------------------------------------------------------------
# STEP 4: Function to install a given architecture's files and test-compile
# ------------------------------------------------------------
function Install-BgiFiles {
    param([string]$arch)

    $archDir = Join-Path $scriptDir $arch
    Write-Host "`nInstalling $arch WinBGIm files..." -ForegroundColor Yellow

    Copy-Item (Join-Path $archDir "graphics.h") $includeDir -Force
    $winbgimSrc = Join-Path $archDir "winbgim.h"
    if (Test-Path $winbgimSrc) {
        Copy-Item $winbgimSrc $includeDir -Force
    }
    Copy-Item (Join-Path $archDir "libbgi.a") $libDir -Force
    Write-Host "Copied $arch files into toolchain." -ForegroundColor Green

    # Self-test: compile a minimal real graphics.h program
    $testDir = Join-Path $env:TEMP "bgi-selftest"
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null
    $testFile = Join-Path $testDir "selftest.c"
    $testExe = Join-Path $testDir "selftest.exe"

    @'
#include <graphics.h>
int main() {
    int gd = DETECT, gm;
    char driver[] = "";
    initgraph(&gd, &gm, driver);
    closegraph();
    return 0;
}
'@ | Out-File -FilePath $testFile -Encoding ASCII

    $output = & $gppPath $testFile -o $testExe -lbgi -lgdi32 -lcomdlg32 -luuid -loleaut32 -lole32 2>&1
    $success = ($LASTEXITCODE -eq 0) -and (Test-Path $testExe)

    Remove-Item $testDir -Recurse -Force -ErrorAction SilentlyContinue
    return $success
}

# ------------------------------------------------------------
# STEP 5: Try primary architecture, fall back automatically if it fails
# ------------------------------------------------------------
$worked = Install-BgiFiles -arch $primaryArch

if ($worked) {
    Write-Host "$primaryArch build linked successfully." -ForegroundColor Green
} else {
    Write-Host "$primaryArch build failed to link. Falling back to $fallbackArch..." -ForegroundColor Yellow
    $worked = Install-BgiFiles -arch $fallbackArch
    if ($worked) {
        Write-Host "$fallbackArch build linked successfully." -ForegroundColor Green
    } else {
        Write-Host "ERROR: Neither 32-bit nor 64-bit WinBGIm build links with this compiler." -ForegroundColor Red
        Write-Host "This compiler/toolchain may be incompatible. Try installing MSYS2 UCRT64 fresh." -ForegroundColor Red
        exit
    }
}

# ------------------------------------------------------------
# STEP 6: Set up the 'bgi' PowerShell function in the user's profile
# ------------------------------------------------------------
if (-not (Test-Path $PROFILE)) {
    New-Item -Path $PROFILE -ItemType File -Force | Out-Null
}

$funcBlock = @'

function bgi {
    param([string]$file)
    if (-not $file) { Write-Host "Usage: bgi <filename.c>" -ForegroundColor Yellow; return }
    $exe = [System.IO.Path]::GetFileNameWithoutExtension($file) + ".exe"
    g++ $file -o $exe -lbgi -lgdi32 -lcomdlg32 -luuid -loleaut32 -lole32
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Compiled: $exe" -ForegroundColor Green
        .\$exe
    }
}
'@

$profileContent = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
if ($profileContent -notmatch "function bgi") {
    Add-Content -Path $PROFILE -Value $funcBlock
    Write-Host "Added 'bgi' function to PowerShell profile." -ForegroundColor Green
} else {
    Write-Host "'bgi' function already exists in profile, skipped." -ForegroundColor Yellow
}

# ------------------------------------------------------------
# STEP 7: Allow scripts to run (profile loading), best effort
# ------------------------------------------------------------
try {
    $policy = Get-ExecutionPolicy -Scope CurrentUser
    if ($policy -eq "Restricted" -or $policy -eq "Undefined") {
        Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force -ErrorAction Stop
        Write-Host "Execution policy updated to allow profile scripts." -ForegroundColor Green
    } else {
        Write-Host "Execution policy already OK ($policy), skipped." -ForegroundColor Yellow
    }
} catch {
    Write-Host "Could not set CurrentUser execution policy (system-managed). Using Process-scope bypass instead." -ForegroundColor Yellow
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
    Write-Host "Run this at the start of every new terminal session on this PC:" -ForegroundColor Yellow
    Write-Host "  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass" -ForegroundColor Cyan
}

Write-Host ""
Write-Host "=== Setup Complete ===" -ForegroundColor Cyan
Write-Host "Architecture used: $(if ($worked -and $primaryArch) { $primaryArch } else { $fallbackArch })" -ForegroundColor Cyan
Write-Host "Load the profile now with:  . `$PROFILE" -ForegroundColor Cyan
Write-Host "Then just run:  bgi program1.c" -ForegroundColor Cyan
