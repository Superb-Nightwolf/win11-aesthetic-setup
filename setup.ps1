param(
    [string]$WallpaperRoot = "D:\Wallpapers",
    [string]$CompilerPath = "F:\WindhawkCompiler",
    [int]$IntervalMinutes = 15,
    [switch]$SkipWallpaperDownload
)

$ErrorActionPreference = "Stop"

Write-Host "=== Step 1/2: Wallpapers, Slideshow, Lock Screen & Accent Color ==="
& (Join-Path $PSScriptRoot "scripts\setup-wallpapers.ps1") -WallpaperRoot $WallpaperRoot -IntervalMinutes $IntervalMinutes -SkipDownload:$SkipWallpaperDownload

Write-Host "=== Step 2/2: Windhawk Mods, Custom Auto-Focus Blur & Settings ==="
& (Join-Path $PSScriptRoot "scripts\restore-windhawk.ps1") -CompilerPath $CompilerPath

Write-Host "=== ALL DONE ==="
Write-Host "Tip: Open Settings -> Personalization -> Lock screen -> Slideshow -> Browse and pick $WallpaperRoot\All once if Windows asks."
