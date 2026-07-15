<div align="center">

# bgi-setup

**Bring `graphics.h` back to life on modern Windows.**

Write and run Computer Graphics lab programs in whatever you already use — VS Code, Code::Blocks, Dev-C++, CLion, Sublime, vim, or a plain terminal — instead of booting up Turbo C.

One script. Zero manual linker flags. No legacy toolchains.

</div>

---

## The Problem

Computer Graphics coursework is still commonly taught using `graphics.h`, which isn't part of standard C — it's a relic of Borland's Turbo C-era Graphics Interface (BGI). Turbo C itself barely survives on modern Windows without DOSBox, broken resolutions, and a compiler from the 90s.

The fix is obvious in theory: move to a real, current setup. In practice, that means installing **WinBGIm** — a MinGW-compatible reimplementation of BGI — and every editor, IDE, and terminal on the planet hits the exact same wall getting there: the right header files and a precompiled library have to land in the exact right folders of whatever compiler is doing the actual work. The editor never mattered. The compiler always did.

Get any piece of this wrong and you're staring at one of these:

```
fatal error: graphics.h: No such file or directory
fatal error: sstream: No such file or directory
undefined reference to `initgraph'
```

The usual culprits: a 32-bit library linked against a 64-bit compiler, files copied into the wrong toolchain's include/lib folders when multiple compilers exist on one machine, or compiling with `gcc` instead of `g++` (WinBGIm's header pulls in C++ internals, so it needs a C++ compiler even for straight C code).

This repo removes all of that friction.

## What It Does

Running the setup script performs the following, in order:

1. **Detects your compiler.** Checks whether `gcc`/`g++` already exists on the system.
2. **Installs if missing.** If no compiler is found, installs MSYS2 and the MinGW-w64 toolchain automatically, then adds it to your permanent system PATH.
3. **Locates the correct include/lib folders.** Derives these paths directly from wherever the compiler actually lives, rather than assuming a fixed install location.
4. **Detects compiler architecture.** Runs `gcc -dumpmachine` to determine whether the toolchain is 32-bit or 64-bit, since a precompiled library only links against a matching architecture.
5. **Places the matching WinBGIm build.** Copies the correct architecture's `graphics.h`, `winbgim.h`, and `libbgi.a` into the compiler's `include` and `lib` folders.
6. **Self-tests the link.** Compiles a minimal real graphics.h program to confirm everything actually links. If it fails, automatically retries with the other architecture's files before giving up — so a wrong detection never leaves you stuck.
7. **Registers a shortcut function.** Adds a `bgi` function to your PowerShell profile that compiles and runs any graphics.h program in a single command.
8. **Fixes execution policy.** Adjusts PowerShell's script execution policy if it would otherwise block the profile from loading, falling back to a per-session bypass on locked-down systems.

## Quick Start

```powershell
git clone https://github.com/<your-username>/bgi-setup
cd bgi-setup
.\setup-graphics-auto.ps1
```

If PowerShell blocks the script from running:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\setup-graphics-auto.ps1
```

Restart your terminal. From then on:

```powershell
bgi yourfile.c
```

compiles and runs it, fully linked, in one step — whether you're running it from a plain PowerShell window or the integrated terminal in VS Code.

## Requirements

| Requirement | Notes |
|---|---|
| Windows 10 or 11 | Uses PowerShell and Win32 graphics libraries; not portable to other operating systems |
| `winget` | Preinstalled on modern Windows builds; only needed if a compiler isn't already present |
| Internet access | Only required the first time, if a compiler needs to be installed. Fully offline afterward |
| Local install permissions | Needed only for the auto-install branch. If restricted, install MSYS2 manually first and the script will detect it |

## Repository Contents

| File | Description |
|---|---|
| `setup-graphics-auto.ps1` | The only script you need — detects the compiler, installs one if missing, picks the right architecture, self-tests, and configures everything |
| `32bit/` | `graphics.h`, `winbgim.h`, `libbgi.a` built for 32-bit compilers |
| `64bit/` | `graphics.h`, `libbgi.a` built for 64-bit compilers |

## Frequently Asked Questions

**Why does it need `g++` instead of `gcc`?**
WinBGIm's `graphics.h` includes C++ standard library headers (`<sstream>`) internally, so it requires a C++ compiler regardless of whether your source file is plain C.

**Will this work with any compiler already on my machine?**
Yes, as long as it's MinGW-based. The script derives the include/lib paths from wherever `gcc` actually resolves to, rather than hardcoding a location, so it adapts to MinGW, MSYS2, or similar setups without modification.

**Does this require VS Code specifically?**
No, the setup itself only touches your compiler and PowerShell profile, so `bgi yourfile.c` works in any terminal. VS Code is the intended everyday workflow this repo is built around, though — open a `.c` file, open the integrated terminal, run `bgi yourfile.c`, and the graphics window pops up immediately, without ever touching Turbo C.

**Why does my program fail to compile with a `getch` conflict, or say `kbhit` isn't declared?**
`graphics.h` already provides its own `getch()`. Remove any `#include <conio.h>` from your file to avoid a conflicting declaration. If your code also uses `kbhit()`, which `graphics.h` does not provide, declare it manually instead of re-adding `<conio.h>`:
```c
extern "C" int kbhit(void);
```

**Does this replace the original BGI driver files?**
Yes. WinBGIm is a full reimplementation that doesn't depend on Borland's original `.BGI` driver files at all — it's built entirely against Windows GDI.

## Credits

`graphics.h`, `winbgim.h`, and `libbgi.a` are part of **WinBGIm**, a MinGW-compatible reimplementation of the Borland Graphics Interface, originally written and maintained by Michael Main at the University of Colorado. They are bundled here for setup convenience; all credit for the library itself belongs to the original author and contributors.

## License

The setup scripts in this repository (`setup-graphics.ps1`, `setup-graphics-auto.ps1`) are free to use, modify, and distribute. The bundled WinBGIm files retain their original licensing terms.
