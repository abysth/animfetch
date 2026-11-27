<#
    Installs animfetch for the current user:
      - copies the project to %LOCALAPPDATA%\animfetch
      - adds that folder to the user PATH so `animfetch` works anywhere

    Usage (from the project folder, in PowerShell):
      .\install.ps1            # install / update
      .\install.ps1 -Uninstall # remove it again
#>
param(
    [switch]$Uninstall
)

$dest = Join-Path $env:LOCALAPPDATA "animfetch"

if ($Uninstall) {
    if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($userPath -and $userPath -like "*$dest*") {
        $newPath = ($userPath -split ';' | Where-Object { $_ -and $_ -ne $dest }) -join ';'
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    }
    Write-Host "animfetch uninstalled from $dest"
    exit 0
}

# Copy project files
if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Copy-Item -Path "$PSScriptRoot\animfetch.ps1", "$PSScriptRoot\animfetch.cmd", "$PSScriptRoot\README.md", "$PSScriptRoot\LICENSE" -Destination $dest
Copy-Item -Path "$PSScriptRoot\logos" -Destination $dest -Recurse

# Add to user PATH (permanent, no admin required)
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not $userPath) { $userPath = "" }
if (($userPath -split ';') -notcontains $dest) {
    $newPath = if ($userPath.TrimEnd(';')) { "$($userPath.TrimEnd(';'));$dest" } else { $dest }
    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    Write-Host "Added $dest to your user PATH."
    Write-Host "Open a new terminal for the PATH change to take effect."
} else {
    Write-Host "$dest is already in your PATH - files were updated in place."
}

Write-Host ""
Write-Host "animfetch installed. Run 'animfetch' from a new terminal, or try:"
Write-Host "  & '$dest\animfetch.cmd' -List"
