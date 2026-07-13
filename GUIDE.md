# Computer Graphics Lab Setup — College PC Guide

This folder (`college-setup`) contains everything needed to run `graphics.h` (WinBGIm) programs on any Windows PC with MinGW/g++ already installed — no internet required at college.

**Folder contents:**
- `graphics.h`
- `winbgim.h`
- `libbgi.a`
- `setup-graphics.ps1` (basic — assumes gcc/MinGW is already installed)
- `setup-graphics-auto.ps1` (recommended — checks for gcc first, auto-installs MSYS2 + gcc if missing, then does everything the basic script does)
- `GUIDE.md` (this file)

**Which script to run:** Use `setup-graphics-auto.ps1`. It's a strict superset of the basic script — safe to run whether or not gcc is already on the PC. Only use `setup-graphics.ps1` if you already know gcc is installed and just want the graphics.h setup without any install checks.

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
- Copies `graphics.h`, `winbgim.h`, `libbgi.a` into that compiler's `include`/`lib` folders (skips re-copying if files are already identical)
- Adds a `bgi` shortcut function to your PowerShell profile
- Fixes PowerShell's execution policy if it's blocking the profile from loading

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

## Troubleshooting

**"gcc not found" and script tries to auto-install but fails:**
This means `winget` isn't available on that PC, or there's no internet connection at that moment. Turn on your phone hotspot, connect the college PC to it, and re-run the script. If `winget` truly isn't available (older Windows build), install MSYS2 manually from https://www.msys2.org/ then re-run the script — it'll detect gcc and skip straight to the graphics.h setup.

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
