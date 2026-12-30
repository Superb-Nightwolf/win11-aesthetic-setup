param(
    [string]$WallpaperRoot = "D:\Wallpapers",
    [int]$IntervalMinutes = 15,
    [switch]$SkipDownload
)

$ErrorActionPreference = "Stop"
$intervalMs = $IntervalMinutes * 60 * 1000
$repoDir = Join-Path $WallpaperRoot "dharmx-walls"
$allDir = Join-Path $WallpaperRoot "All"

if (-not (Test-Path $WallpaperRoot)) {
    New-Item -ItemType Directory -Path $WallpaperRoot -Force | Out-Null
}

if (-not $SkipDownload) {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        throw "Git is not installed. Install Git first (winget install Git.Git)."
    }
    if (-not (Test-Path $repoDir)) {
        Write-Host "Cloning dharmx/walls into $repoDir ..."
        git clone --depth 1 --single-branch https://github.com/dharmx/walls.git $repoDir
        if (Test-Path (Join-Path $repoDir ".git")) {
            Remove-Item -Recurse -Force (Join-Path $repoDir ".git")
        }
    } else {
        Write-Host "Wallpaper repo already exists at $repoDir (skipping clone)."
    }
}

Write-Host "Creating zero-space NTFS hardlinks in $allDir ..."
if (Test-Path $allDir) { Remove-Item -Recurse -Force $allDir }
New-Item -ItemType Directory -Path $allDir -Force | Out-Null

$imgs = Get-ChildItem -Path $repoDir -Recurse -File | Where-Object {
    $_.Extension -match '^\.(jpg|jpeg|png|webp|bmp)$' -and
    $_.FullName -notmatch '\\(\.github|docs|scripts)\\'
}

$count = 0
foreach ($f in $imgs) {
    $cat = $f.Directory.Name
    $targetPath = Join-Path $allDir ("${cat}__$($f.Name)")
    if (-not (Test-Path $targetPath)) {
        New-Item -ItemType HardLink -Path $targetPath -Target $f.FullName | Out-Null
        $count++
    }
}
Write-Host "Hardlinked $count wallpaper images into $allDir (0 extra disk space)."

# Configure Windows Desktop Slideshow via IDesktopWallpaper COM
$code = @'
using System;
using System.Runtime.InteropServices;

public class DesktopSlideshowSetup {
    [ComImport]
    [Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B")]
    [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IDesktopWallpaper {
        void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID, [MarshalAs(UnmanagedType.LPWStr)] string wallpaper);
        [return: MarshalAs(UnmanagedType.LPWStr)] string GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitorID);
        [return: MarshalAs(UnmanagedType.LPWStr)] string GetMonitorDevicePathAt(uint monitorIndex);
        [return: MarshalAs(UnmanagedType.U4)] uint GetMonitorDevicePathCount();
        [return: MarshalAs(UnmanagedType.Struct)] Rect GetMonitorRECT([MarshalAs(UnmanagedType.LPWStr)] string monitorID);
        void SetBackgroundColor([MarshalAs(UnmanagedType.U4)] uint color);
        [return: MarshalAs(UnmanagedType.U4)] uint GetBackgroundColor();
        void SetPosition([MarshalAs(UnmanagedType.I4)] int position);
        [return: MarshalAs(UnmanagedType.I4)] int GetPosition();
        void SetSlideshow(IntPtr items);
        IntPtr GetSlideshow();
        void SetSlideshowOptions(int options, uint slideshowTick);
        void GetSlideshowOptions(out int options, out uint slideshowTick);
        void AdvanceSlideshow([MarshalAs(UnmanagedType.LPWStr)] string monitorID, int direction);
        int GetStatus();
        void Enable([MarshalAs(UnmanagedType.Bool)] bool enable);
    }
    [StructLayout(LayoutKind.Sequential)] struct Rect { public int Left, Top, Right, Bottom; }
    [ComImport] [Guid("C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD")] class DesktopWallpaperClass { }
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern IntPtr ILCreateFromPathW(string pszPath);
    [DllImport("shell32.dll")] static extern void ILFree(IntPtr pidl);
    [DllImport("shell32.dll")] static extern int SHCreateShellItemArrayFromIDLists(uint cidl, IntPtr[] rgpidl, out IntPtr ppsiItemArray);

    public static void Apply(string folderPath, uint intervalMs, bool shuffle) {
        IntPtr pidl = ILCreateFromPathW(folderPath);
        if (pidl == IntPtr.Zero) throw new Exception("ILCreateFromPathW failed: " + folderPath);
        IntPtr arr = IntPtr.Zero;
        try {
            int hr = SHCreateShellItemArrayFromIDLists(1, new IntPtr[] { pidl }, out arr);
            if (hr != 0) throw new Exception("SHCreateShellItemArrayFromIDLists failed: 0x" + hr.ToString("X"));
            var dw = (IDesktopWallpaper)new DesktopWallpaperClass();
            dw.Enable(true);
            dw.SetSlideshow(arr);
            dw.SetSlideshowOptions(shuffle ? 1 : 0, intervalMs);
            dw.SetPosition(4); // DWPOS_FILL
            dw.AdvanceSlideshow(null, 0);
        } finally {
            if (arr != IntPtr.Zero) Marshal.Release(arr);
            ILFree(pidl);
        }
    }
}
'@
Add-Type -TypeDefinition $code -Language CSharp
[DesktopSlideshowSetup]::Apply($allDir, [uint32]$intervalMs, $true)

$ssReg = "HKCU:\Control Panel\Personalization\Desktop Slideshow"
if (-not (Test-Path $ssReg)) { New-Item -Path $ssReg -Force | Out-Null }
Set-ItemProperty -Path $ssReg -Name "Interval" -Value $intervalMs -Type DWord
Set-ItemProperty -Path $ssReg -Name "Shuffle" -Value 1 -Type DWord

# Lock Screen slideshow + disable Spotlight/ads/tips
$cdm = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
if (Test-Path $cdm) {
    Set-ItemProperty -Path $cdm -Name "RotatingLockScreenEnabled" -Value 0 -Type DWord
    Set-ItemProperty -Path $cdm -Name "RotatingLockScreenOverlayEnabled" -Value 0 -Type DWord
    Set-ItemProperty -Path $cdm -Name "SubscribedContent-338387Enabled" -Value 0 -Type DWord
}

$ls = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Lock Screen"
if (-not (Test-Path $ls)) { New-Item -Path $ls -Force | Out-Null }
Set-ItemProperty -Path $ls -Name "SlideshowEnabled" -Value 1 -Type DWord
Set-ItemProperty -Path $ls -Name "SlideshowSourceDirectoriesSet" -Value 1 -Type DWord
Set-ItemProperty -Path $ls -Name "SlideshowDirectoryPath1" -Value $allDir -Type String
Set-ItemProperty -Path $ls -Name "SlideshowDuration" -Value $intervalMs -Type DWord
Set-ItemProperty -Path $ls -Name "SlideshowAutoLock" -Value 0 -Type DWord
Set-ItemProperty -Path $ls -Name "SlideshowIncludeCameraRoll" -Value 0 -Type DWord

# Dark mode, transparency, and automatic wallpaper accent color on taskbar
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "AutoColorization" -Value 1 -Type DWord
$pers = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
Set-ItemProperty -Path $pers -Name "EnableTransparency" -Value 1 -Type DWord
Set-ItemProperty -Path $pers -Name "ColorPrevalence" -Value 1 -Type DWord
Set-ItemProperty -Path $pers -Name "AppsUseLightTheme" -Value 0 -Type DWord
Set-ItemProperty -Path $pers -Name "SystemUsesLightTheme" -Value 0 -Type DWord

Write-Host "Wallpapers, Lock Screen slideshow ($IntervalMinutes min), and auto accent color configured."
