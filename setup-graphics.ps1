# ============================================================
# Computer Graphics Lab - One-Click Setup Script
# Run this from the SAME folder as graphics.h, winbgim.h, libbgi.a
# if not wokring: Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

Write-Host "=== Computer Graphics Setup Starting ===" -ForegroundColor Cyan

# 1. Locate gcc/g++ on this machine
$gccCmd = Get-Command gcc -ErrorAction SilentlyContinue
if (-not $gccCmd) {
    Write-Host "ERROR: gcc not found on this PC. Install MinGW or MSYS2 first." -ForegroundColor Red
    exit
}

$gccPath = $gccCmd.Source
Write-Host "Found gcc at: $gccPath" -ForegroundColor Green

# 2. Derive include/lib folders relative to gcc's bin folder
$binDir = Split-Path $gccPath -Parent          # ...\bin
$toolchainRoot = Split-Path $binDir -Parent    # ...\ (e.g. C:\MinGW or C:\msys64\ucrt64)
$includeDir = Join-Path $toolchainRoot "include"
$libDir = Join-Path $toolchainRoot "lib"

Write-Host "Include folder: $includeDir"
Write-Host "Lib folder:     $libDir"

# 3. Verify the 3 required files exist next to this script
$scriptDir = $PSScriptRoot
$requiredFiles = @("graphics.h", "winbgim.h", "libbgi.a")
foreach ($f in $requiredFiles) {
    $src = Join-Path $scriptDir $f
    if (-not (Test-Path $src)) {
        Write-Host "ERROR: $f not found in $scriptDir. Keep this script alongside graphics.h, winbgim.h, libbgi.a" -ForegroundColor Red
        exit
    }
}

# 4. Copy files into the compiler's include/lib folders
Copy-Item (Join-Path $scriptDir "graphics.h") $includeDir -Force
Copy-Item (Join-Path $scriptDir "winbgim.h") $includeDir -Force
Copy-Item (Join-Path $scriptDir "libbgi.a") $libDir -Force
Write-Host "Copied graphics.h, winbgim.h, libbgi.a into toolchain." -ForegroundColor Green

# 5. Set up the 'bgi' PowerShell function in the user's profile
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

# 6. Allow scripts to run (profile loading) for this user, if not already allowed
$policy = Get-ExecutionPolicy -Scope CurrentUser
if ($policy -eq "Restricted" -or $policy -eq "Undefined") {
    Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    Write-Host "Execution policy updated to allow profile scripts." -ForegroundColor Green
}

Write-Host ""
Write-Host "=== Setup Complete ===" -ForegroundColor Cyan
Write-Host "Close and reopen your terminal, then just run:  bgi program1.c" -ForegroundColor Cyan
