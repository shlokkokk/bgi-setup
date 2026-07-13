# ============================================================
# Computer Graphics Lab - FULLY AUTOMATIC Setup Script
# Run this from the SAME folder as graphics.h, winbgim.h, libbgi.a
# Works whether or not gcc/MinGW is already installed.
# Requires internet ONLY if gcc is missing and needs installing.
# ============================================================

Write-Host "=== Computer Graphics Auto-Setup Starting ===" -ForegroundColor Cyan

# ------------------------------------------------------------
# STEP 1: Check if gcc already exists
# ------------------------------------------------------------
$gccCmd = Get-Command gcc -ErrorAction SilentlyContinue

if ($gccCmd) {
    Write-Host "gcc already found at: $($gccCmd.Source)" -ForegroundColor Green
} else {
    Write-Host "gcc NOT found. Attempting automatic install..." -ForegroundColor Yellow

    # Check for winget (built into Windows 10/11 with App Installer)
    $wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $wingetCmd) {
        Write-Host "ERROR: winget not available and gcc not installed." -ForegroundColor Red
        Write-Host "Manually install MSYS2 from https://www.msys2.org/ then re-run this script." -ForegroundColor Red
        exit
    }

    Write-Host "Installing MSYS2 via winget (requires internet)..." -ForegroundColor Yellow
    winget install --id MSYS2.MSYS2 -e --accept-package-agreements --accept-source-agreements

    # MSYS2 default install path
    $msys2Root = "C:\msys64"
    if (-not (Test-Path $msys2Root)) {
        Write-Host "ERROR: MSYS2 install not found at $msys2Root after install attempt." -ForegroundColor Red
        exit
    }

    Write-Host "Installing gcc toolchain inside MSYS2 (this may take a few minutes)..." -ForegroundColor Yellow
    $pacman = Join-Path $msys2Root "usr\bin\pacman.exe"
    & $pacman -Sy --noconfirm
    & $pacman -S --noconfirm mingw-w64-ucrt-x86_64-gcc

    $gccPath = Join-Path $msys2Root "ucrt64\bin\gcc.exe"
    if (-not (Test-Path $gccPath)) {
        Write-Host "ERROR: gcc install failed. Check MSYS2 manually." -ForegroundColor Red
        exit
    }

    # Add to PATH permanently (User scope, persists across terminal sessions/reboots)
    $mingwBin = Join-Path $msys2Root "ucrt64\bin"
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$mingwBin*") {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;$mingwBin", "User")
        Write-Host "Added $mingwBin to permanent User PATH." -ForegroundColor Green
    }

    # Refresh PATH for THIS session too, so the rest of the script works without restart
    $env:Path = "$mingwBin;" + $env:Path
    $gccCmd = Get-Command gcc -ErrorAction SilentlyContinue

    if (-not $gccCmd) {
        Write-Host "ERROR: gcc still not resolving after install. Restart terminal and re-run this script." -ForegroundColor Red
        exit
    }

    Write-Host "gcc installed successfully at: $($gccCmd.Source)" -ForegroundColor Green
}

# ------------------------------------------------------------
# STEP 2: Derive include/lib folders relative to gcc's bin folder
# ------------------------------------------------------------
$gccPath = $gccCmd.Source
$binDir = Split-Path $gccPath -Parent
$toolchainRoot = Split-Path $binDir -Parent
$includeDir = Join-Path $toolchainRoot "include"
$libDir = Join-Path $toolchainRoot "lib"

Write-Host "Include folder: $includeDir"
Write-Host "Lib folder:     $libDir"

# ------------------------------------------------------------
# STEP 3: Verify the 3 required files exist next to this script
# ------------------------------------------------------------
$scriptDir = $PSScriptRoot
$requiredFiles = @("graphics.h", "winbgim.h", "libbgi.a")
foreach ($f in $requiredFiles) {
    $src = Join-Path $scriptDir $f
    if (-not (Test-Path $src)) {
        Write-Host "ERROR: $f not found in $scriptDir. Keep this script alongside graphics.h, winbgim.h, libbgi.a" -ForegroundColor Red
        exit
    }
}

# ------------------------------------------------------------
# STEP 4: Copy files into the compiler's include/lib folders (skip if already identical)
# ------------------------------------------------------------
$filesToCopy = @(
    @{ Name = "graphics.h"; Dest = $includeDir },
    @{ Name = "winbgim.h"; Dest = $includeDir },
    @{ Name = "libbgi.a"; Dest = $libDir }
)

foreach ($item in $filesToCopy) {
    $src = Join-Path $scriptDir $item.Name
    $dst = Join-Path $item.Dest $item.Name
    if ((Test-Path $dst) -and ((Get-FileHash $src).Hash -eq (Get-FileHash $dst).Hash)) {
        Write-Host "$($item.Name) already up to date, skipped." -ForegroundColor Yellow
    } else {
        Copy-Item $src $dst -Force
        Write-Host "Copied $($item.Name) -> $($item.Dest)" -ForegroundColor Green
    }
}

# ------------------------------------------------------------
# STEP 5: Set up the 'bgi' PowerShell function in the user's profile
# ------------------------------------------------------------
# Ensure profile directory exists
$profileDir = Split-Path $PROFILE -Parent
if (-not (Test-Path $profileDir)) {
    New-Item -Path $profileDir -ItemType Directory -Force | Out-Null
}
if (-not (Test-Path $PROFILE)) {
    New-Item -Path $PROFILE -ItemType File -Force | Out-Null
}

# Read current profile content
$profileContent = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
if (-not $profileContent) { $profileContent = "" }

$funcBlock = @"

function bgi {
    param([string]`$file)
    if (-not `$file) { Write-Host "Usage: bgi <filename.c>" -ForegroundColor Yellow; return }
    `$exe = [System.IO.Path]::GetFileNameWithoutExtension(`$file) + ".exe"
    g++ `$file -o `$exe -lbgi -lgdi32 -lcomdlg32 -luuid -loleaut32 -lole32
    if (`$LASTEXITCODE -eq 0) {
        Write-Host "Compiled: `$exe" -ForegroundColor Green
        & ".\\`$exe"
    }
}
"@

if ($profileContent -match "function\s+bgi") {
    Write-Host "'bgi' function already exists in profile, skipped." -ForegroundColor Yellow
} else {
    $funcBlock | Out-File -FilePath $PROFILE -Append -Encoding utf8
    Write-Host "Added 'bgi' function to PowerShell profile." -ForegroundColor Green
}

# ------------------------------------------------------------
# STEP 6: Allow scripts to run (profile loading) for this user, if not already allowed
# ------------------------------------------------------------
$policy = Get-ExecutionPolicy -Scope CurrentUser
if ($policy -eq "Restricted" -or $policy -eq "Undefined") {
    Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    Write-Host "Execution policy updated to allow profile scripts." -ForegroundColor Green
} else {
    Write-Host "Execution policy already OK ($policy), skipped." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== Setup Complete ===" -ForegroundColor Cyan
Write-Host "Close and reopen your terminal, then just run:  bgi program1.c" -ForegroundColor Cyan
