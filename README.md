# Windows 11 Aesthetic Setup (`win11-aesthetic-setup`)

One-command reproducible setup for a clean, frosted, wallpaper-synced **Windows 11** desktop powered by **Windhawk** and **`dharmx/walls`**.

## What's Included

### 1. Wallpapers & Slideshow (15-Minute Rotation)
- Clones **[`dharmx/walls`](https://github.com/dharmx/walls)** (removes `.git` to save disk space).
- Builds **`<WallpaperRoot>\All`** using **NTFS hardlinks** (0 extra disk space, skips `.github`/`docs`/`scripts` assets).
- Sets **Desktop Slideshow** to **15 minutes**, **Shuffle ON**, **Fill**.
- Sets **Lock Screen Slideshow** to the same folder (turns off Windows Spotlight & lock screen tips/ads).
- Enables **Dark Mode**, **Transparency Effects**, and **Automatic Accent Color** from the active wallpaper (`AutoColorization=1`, `ColorPrevalence=1`).

### 2. Custom Windhawk Mod: `Frosted Auto Focus Blur` (`mods/frosted-auto-focus.wh.cpp`)
A modified version of `Frosted Window Blur` that automatically:
- Keeps the **active/top window 100% sharp & opaque** (blur off)
- Applies **Blur Level 4 (`windowOpacity: 55%`)** to **all inactive background windows**
- Updates instantly when switching, opening, minimizing, restoring, or `Alt + Tab`-ing apps
- Leaves the **taskbar & desktop untouched**
- Stays statically linked (`-static-libstdc++ -static-libgcc`) so it loads cleanly inside Windhawk without external `libc++.dll`/`libunwind.dll` dependencies.

### 3. Exact Exported Windhawk Configuration (`windhawk-settings/`)
- **`windows-11-taskbar-styler`**: `Luminosity_variant_Dock` theme with:
  - Translucent frosted glass override (`TintLuminosityOpacity="0.25"`, `BlurAmount="25"`, `TintSaturation="1.2"`, `NoiseOpacity="0.0"`)
  - Symmetrical centered pill (`DockMargin=515` → `890px` wide on 1920×1080)
- **`translucent-windows`**:
  - Global apps: `acrylicblur` at `6D232323` (~43%)
  - `explorer.exe`: `acrylicblur` at `001E1E1E` (0% pure frosted glass)
  - `SystemSettings.exe`: `acrylicblur` at `53232323` (~33%)
  - `Notepad.exe`: excluded (`none`)
- **`dynamic-island-for-windows`**: Clock, Calendar, Notifications, DND, Volume, Brightness, Bluetooth, Battery, Media, Weather, Transfers, File Tray, Hardware Monitor.
- Full list of installed mods in [`windhawk-settings/mods-list.json`](windhawk-settings/mods-list.json) and all exported settings in [`windhawk-settings/mods-settings.json`](windhawk-settings/mods-settings.json).

---

## Quick Setup (Fresh Windows 11 Install)

1. Install **Git** (if missing): `winget install Git.Git`
2. Clone this repo:
   ```powershell
   git clone https://github.com/Superb-Nightwolf/win11-aesthetic-setup.git
   cd win11-aesthetic-setup
   ```
3. Run the setup script:
   ```powershell
   .\setup.ps1 -WallpaperRoot "D:\Wallpapers" -CompilerPath "F:\WindhawkCompiler"
   ```
   *(Pass `-SkipWallpaperDownload` if you already downloaded `dharmx/walls`.)*

---

## Repository Structure

```text
win11-aesthetic-setup/
├── setup.ps1                        # One-command full setup
├── scripts/
│   ├── setup-wallpapers.ps1         # Clones walls, hardlinks All/, configures slideshow & accent color
│   └── restore-windhawk.ps1         # Installs Windhawk mods, compiler, custom mod & restores settings
├── mods/
│   └── frosted-auto-focus.wh.cpp    # Custom auto-focus blur Windhawk mod source
├── windhawk-settings/
│   ├── mods-list.json               # Full list of installed Windhawk mods
│   └── mods-settings.json           # Exact exported Windhawk mod settings
└── config/
    └── windows-settings.json        # Snapshot of Windows slideshow, lock screen & accent settings
```

## Useful Shortcuts
- **`Ctrl + Shift` + Scroll** over a window: manually adjust blur level (`Frosted Auto Focus Blur`)
- **`Win + A`**: Quick Settings (Wi-Fi, Bluetooth, Volume, Brightness)
- **`Win + N`**: Notifications & Calendar
- **`Win + B` → `Enter`**: Hidden system tray icons

## Credits
- Wallpapers: [`dharmx/walls`](https://github.com/dharmx/walls)
- Windhawk: [`ramensoftware/windhawk`](https://github.com/ramensoftware/windhawk)
- Base blur mod: `Frosted Window Blur` by `JeremyWayne93` (MIT)
- Compiler toolchain: [`mstorsjo/llvm-mingw`](https://github.com/mstorsjo/llvm-mingw)
