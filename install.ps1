<#
    Installs animfetch for the current user.

    From a clone of the repo (uses the local files):
        .\install.ps1
        .\install.ps1 -Uninstall

    From anywhere, without cloning (downloads from GitHub):
        iex (irm https://raw.githubusercontent.com/abysth/animfetch/main/install.ps1)
        & ([scriptblock]::Create((irm https://raw.githubusercontent.com/abysth/animfetch/main/install.ps1))) -Uninstall

    What it does:
      - copies animfetch to %LOCALAPPDATA%\animfetch
      - adds that folder to the user PATH so `animfetch` works in any terminal
#>
param(
    [switch]$Uninstall
)

$dest = Join-Path $env:LOCALAPPDATA "animfetch"
$repoZip = "https://github.com/abysth/animfetch/archive/refs/heads/main.zip"
# WindowsApps is in the default user PATH, so a launcher there works even in
# terminals that were opened before the install (stale PATH).
$shimDir = Join-Path $env:LOCALAPPDATA "Microsoft\WindowsApps"
$shim = Join-Path $shimDir "animfetch.cmd"

if ($Uninstall) {
    if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
    if (Test-Path $shim) { Remove-Item -Force $shim -ErrorAction SilentlyContinue }
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($userPath -and ($userPath -split ';') -contains $dest) {
        $newPath = (($userPath -split ';') | Where-Object { $_ -and $_ -ne $dest }) -join ';'
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
        Write-Host "Removed $dest from your user PATH."
    }
    Write-Host "animfetch uninstalled."
    exit 0
}

# ---------------------------------------------------------------- source -----
$source = $null
$staging = $null

$localDir = $PSScriptRoot
if ($localDir -and (Test-Path (Join-Path $localDir "animfetch.ps1"))) {
    $source = $localDir
} else {
    # Not run from a checkout (e.g. `iex (irm ...)`): fetch the repo instead.
    Write-Host "Downloading animfetch from GitHub..."
    $staging = Join-Path $env:TEMP ("animfetch-src-" + [guid]::NewGuid().ToString("N"))
    $zip = Join-Path $env:TEMP ("animfetch-" + [guid]::NewGuid().ToString("N") + ".zip")
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $repoZip -OutFile $zip
        Expand-Archive -Path $zip -DestinationPath $staging -Force
        $root = Get-ChildItem -Path $staging -Directory | Select-Object -First 1
        if (-not $root -or -not (Test-Path (Join-Path $root.FullName "animfetch.ps1"))) {
            throw "Downloaded archive does not look like the animfetch repository."
        }
        $source = $root.FullName
    } catch {
        Write-Error "Download failed: $_"
        if (Test-Path $staging) { Remove-Item -Recurse -Force $staging -ErrorAction SilentlyContinue }
        if (Test-Path $zip) { Remove-Item -Force $zip -ErrorAction SilentlyContinue }
        exit 1
    }
    Remove-Item -Force $zip -ErrorAction SilentlyContinue
}

# ----------------------------------------------------------------- copy ------
if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Copy-Item -Path (Join-Path $source "animfetch.ps1"), (Join-Path $source "animfetch.cmd"), (Join-Path $source "README.md"), (Join-Path $source "LICENSE") -Destination $dest -ErrorAction SilentlyContinue
Copy-Item -Path (Join-Path $source "logos") -Destination $dest -Recurse -Force

if (-not (Test-Path (Join-Path $dest "animfetch.ps1"))) {
    Write-Error "Install failed: animfetch.ps1 missing in $dest"
    exit 1
}

if ($staging) { Remove-Item -Recurse -Force $staging -ErrorAction SilentlyContinue }

# ------------------------------------------------------------------ PATH -----
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not $userPath) { $userPath = "" }
if (($userPath -split ';') -notcontains $dest) {
    $newPath = if ($userPath.TrimEnd(';')) { "$($userPath.TrimEnd(';'));$dest" } else { $dest }
    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    Write-Host "Added $dest to your user PATH."
} else {
    Write-Host "$dest is already in your PATH - files were updated in place."
}

# ------------------------------------------------- instant-availability shim -
# Lets `animfetch` resolve in terminals opened before this install.
if (Test-Path $shimDir) {
    $shimBody = @"
@echo off
rem animfetch launcher - created by install.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\animfetch\animfetch.ps1" %*
exit /b %errorlevel%
"@
    try {
        [IO.File]::WriteAllText($shim, $shimBody.Replace("`r`n", "`n") + "`n")
        Write-Host "Created launcher: $shim"
    } catch {
        Write-Host "Note: could not create launcher in WindowsApps ($($_.Exception.Message))."
        Write-Host "      animfetch will still work from any NEW terminal."
    }
}

Write-Host ""
Write-Host "animfetch installed. Just type:  animfetch"
Write-Host "  animfetch -List            list logos"
Write-Host "  animfetch -Fx wave         animate a static logo"
Write-Host "  animfetch -Help            all options"
