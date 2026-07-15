# Computer Graphics Lab Setup — College PC Guide

This folder (`college-setup`) contains everything needed to run `graphics.h` (WinBGIm) programs on any Windows PC with MinGW/g++ already installed — no internet required at college.

**Folder contents:**
- `32bit/` — `graphics.h`, `winbgim.h`, `libbgi.a` built for 32-bit compilers
- `64bit/` — `graphics.h`, `libbgi.a` built for 64-bit compilers
- `setup-graphics-auto.ps1` — the only script you need
- `GUIDE.md` (this file)

**Why two architecture folders?** `libbgi.a` is a precompiled binary, so it only links against a compiler of the same bitness (32-bit or 64-bit). Different PCs have different compilers installed — some old MinGW installs are 32-bit, most modern MSYS2/ucrt64 setups are 64-bit. The script detects which one your PC has and picks automatically, so you never have to think about this again.

---

## Step 1 — Get the folder onto the college PC

1. Upload the whole `college-setup` folder to Google Drive from home.
2. At college, log into Google Drive on the lab PC (or use your phone as a hotspot briefly if login is needed).
3. Download the `college-setup` folder to somewhere easy, e.g. `Downloads`.

## Step 2 — Run the setup script

1. Open the `college-setup` folder in File Explorer.
2. Right-click inside the folder → **Open in Terminal** (or open PowerShell and `cd` into the folder).
3. Run:
   ```powershell
   .\setup-graphics-auto.ps1
   ```
4. If you get a script-blocked / execution policy error, run this once first, then re-run the script:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   ```

**What the script does automatically:**
- Checks if `gcc`/`g++` is already installed on that PC
  - **If yes** — skips straight to the graphics.h setup below
  - **If no** — installs MSYS2 + the gcc toolchain automatically via `winget`/`pacman` (needs internet for this part only — use a phone hotspot briefly if the lab PC has none), then sets the compiler's `bin` folder into the permanent PATH so it survives reboots
- Detects wherever `gcc`/`g++` ends up installed (MinGW, MSYS2, whatever it is)
- Runs `gcc -dumpmachine` to detect whether the compiler is 32-bit or 64-bit
- Copies the matching architecture's `graphics.h`/`winbgim.h`/`libbgi.a` into that compiler's `include`/`lib` folders
- **Self-tests the setup** by compiling a real minimal graphics.h program. If it fails to link, the script automatically retries with the other architecture's files — so even if detection guesses wrong, it self-corrects without you doing anything
- Adds a `bgi` shortcut function to your PowerShell profile
- Fixes PowerShell's execution policy if it's blocking the profile from loading (falls back to a per-session bypass if the PC has a locked-down policy that can't be changed permanently — the script tells you the exact command to run each session if so)

## Step 3 — Load the profile in your current terminal

```powershell
. $PROFILE
```

You only need to do this once per terminal session that was already open before running the script. Any terminal opened after this point loads it automatically.

## Step 3 — Restart terminal

Close and reopen PowerShell (or the VS Code terminal) so the new `bgi` function loads.

## Step 4 — Compile and run any program

From now on, in that terminal, just run:
```powershell
bgi program1.c
```
Replace `program1.c` with whatever file you're working on. This one command:
- Compiles it with `g++` (must be `g++`, not `gcc` — graphics.h needs C++ headers internally)
- Links all the required Windows libraries (`-lbgi -lgdi32 -lcomdlg32 -luuid -loleaut32 -lole32`)
- Runs the resulting `.exe` automatically if compilation succeeds

---

## Known Compatibility Notes

**Conflict between `<conio.h>` and `graphics.h`:**
`graphics.h` already declares its own `getch()`. If your program also includes `<conio.h>`, you'll get a "conflicting declaration" error. Fix: remove the `#include <conio.h>` line — `getch()` from `graphics.h` covers the same use case.

**`kbhit` not declared:**
Unlike `getch()`, `graphics.h` does not provide `kbhit()`. If your program uses it (common in animation loops), add this line near the top of your file, after your includes:
```c
extern "C" int kbhit(void);
```
This declares it without needing `<conio.h>` back, avoiding the `getch()` conflict above.

## Troubleshooting

**"gcc not found" and script tries to auto-install but fails:**
This means `winget` isn't available on that PC, or there's no internet connection at that moment. Turn on your phone hotspot, connect the college PC to it, and re-run the script. If `winget` truly isn't available (older Windows build), install MSYS2 manually from https://www.msys2.org/ then re-run the script — it'll detect gcc and skip straight to the graphics.h setup.

**Both 32-bit and 64-bit builds fail to link:**
Rare, but means the installed compiler is some unusual variant. Try installing a fresh MSYS2 UCRT64 toolchain (`pacman -S mingw-w64-ucrt-x86_64-gcc` inside an MSYS2 terminal) and re-run the script.

**`fatal error: sstream: No such file or directory`:**
You're compiling with `gcc` instead of `g++`. The `bgi` function already uses `g++` correctly — this only happens if you try to compile manually with plain `gcc`.

**`bgi` command not recognized after running the script:**
You didn't restart the terminal. Close the terminal window completely and reopen it.

**Execution policy blocks the profile from loading `bgi` every time you open a new terminal:**
Run once (as your own user, not admin):
```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

**Manual compile command (if `bgi` function ever breaks):**
```powershell
g++ program1.c -o program1.exe -lbgi -lgdi32 -lcomdlg32 -luuid -loleaut32 -lole32
.\program1.exe
```
If plain `g++` isn't resolving to the right compiler, call it by full path instead — check `Get-Command gcc` for the correct `bin` folder, then substitute, e.g.:
```powershell
C:\msys64\ucrt64\bin\g++.exe program1.c -o program1.exe -lbgi -lgdi32 -lcomdlg32 -luuid -loleaut32 -lole32
```
