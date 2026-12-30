param(
    [string]$CompilerPath = "F:\WindhawkCompiler"
)

$ErrorActionPreference = "Continue"
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Requesting Administrator privileges for Windhawk mod install & HKLM settings..."
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -CompilerPath `"$CompilerPath`"" -Wait
    exit
}

$root = Split-Path -Parent $PSScriptRoot
$whDir = "C:\Program Files\Windhawk"
$cli = Join-Path $whDir "windhawk-cli.exe"
$ini = Join-Path $whDir "windhawk.ini"

if (-not (Test-Path $cli)) {
    Write-Host "Windhawk not found. Installing via winget..."
    winget install --id RamenSoftware.Windhawk -e --accept-package-agreements --accept-source-agreements
}

if (-not (Test-Path $cli)) {
    throw "windhawk-cli.exe not found at $cli. Launch Windhawk once after install and re-run."
}

# 1. Install official mods from mods-list.json
$modsList = Get-Content (Join-Path $root "windhawk-settings\mods-list.json") -Raw | ConvertFrom-Json
foreach ($m in $modsList) {
    $id = $m.id
    if ($id -like "local@*") { continue }
    if ($id -eq "frosted-window-blur") { continue } # superseded by local@frosted-auto-focus
    Write-Host "Installing official mod: $id ..."
    & $cli mod install $id
    if ($m.disabled -eq $true) {
        & $cli mod disable $id
    }
}

# 2. Ensure Windhawk compiler exists for local@frosted-auto-focus
if (-not (Test-Path (Join-Path $CompilerPath "bin\clang++.exe"))) {
    Write-Host "Downloading llvm-mingw compiler to $CompilerPath ..."
    New-Item -ItemType Directory -Path $CompilerPath -Force | Out-Null
    $zip = Join-Path $CompilerPath "llvm-mingw.zip"
    Invoke-WebRequest -Uri "https://github.com/mstorsjo/llvm-mingw/releases/download/20261215/llvm-mingw-20261215-ucrt-x86_64.zip" -OutFile $zip -UseBasicParsing
    Expand-Archive -Path $zip -DestinationPath $CompilerPath -Force
    Remove-Item $zip -Force
    $sub = Get-ChildItem $CompilerPath -Directory | Select-Object -First 1
    if ($sub) {
        Get-ChildItem $sub.FullName -Force | Move-Item -Destination $CompilerPath -Force
        Remove-Item $sub.FullName -Force -Recurse
    }
}

# Download Windhawk headers required by standalone llvm-mingw
$inc = Join-Path $CompilerPath "include"
foreach ($h in @("windhawk_api.h", "windhawk_api_internal.h", "windhawk_utils.h")) {
    $dst = Join-Path $inc $h
    if (-not (Test-Path $dst)) {
        Invoke-WebRequest -Uri "https://raw.githubusercontent.com/ramensoftware/windhawk-mods/main/.vscode/windhawk_headers_1.7.3/$h" -OutFile $dst -UseBasicParsing
    }
}

# Point windhawk.ini to CompilerPath
if (Test-Path $ini) {
    $iniContent = Get-Content $ini -Raw
    if ($iniContent -match 'CompilerPath=.*') {
        $iniContent = $iniContent -replace 'CompilerPath=.*', "CompilerPath=$CompilerPath"
    } else {
        $iniContent += "`r`nCompilerPath=$CompilerPath"
    }
    Set-Content -Path $ini -Value $iniContent -NoNewline
}

# 3. Compile & install custom local@frosted-auto-focus mod
$customMod = Join-Path $root "mods\frosted-auto-focus.wh.cpp"
Write-Host "Compiling & installing local@frosted-auto-focus ..."
& $cli --arch x64 mod install --file $customMod

# 4. Restore exact mod settings into HKLM
Write-Host "Restoring Windhawk mod settings ..."
$settingsObj = Get-Content (Join-Path $root "windhawk-settings\mods-settings.json") -Raw | ConvertFrom-Json
foreach ($prop in $settingsObj.PSObject.Properties) {
    $modName = $prop.Name
    $regPath = "HKLM:\SOFTWARE\Windhawk\Engine\Mods\$modName\Settings"
    if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
    foreach ($sp in $prop.Value.PSObject.Properties) {
        $name = $sp.Name
        $val = $sp.Value
        if ($val -is [int] -or $val -is [long]) {
            Set-ItemProperty -Path $regPath -Name $name -Value $val -Type DWord
        } else {
            Set-ItemProperty -Path $regPath -Name $name -Value ([string]$val) -Type String
        }
    }
}

# 5. Restart Windhawk and Explorer so every setting applies cleanly
Start-Process (Join-Path $whDir "windhawk.exe") -ArgumentList "-restart -tray-only"
Start-Sleep -Seconds 2
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }

Write-Host "Windhawk mods & settings restored successfully!"
