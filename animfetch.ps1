#Requires -Version 5.1
<#
    animfetch - animated fastfetch-style system info for Windows
    https://github.com/abysth/animfetch
    MIT License
#>
param(
    [string]$Logo = "binary-wave",
    [int]$Fps = 20,
    [ValidateSet("none", "wave", "rainbow", "pulse", "scan", "flicker")]
    [string]$Fx = "none",
    [switch]$Once,
    [switch]$NoColor,
    [switch]$List,
    [switch]$Help
)

$esc = [char]27
$logosDir = Join-Path $PSScriptRoot "logos"

# ------------------------------------------------------------------ help ----
if ($Help) {
    Write-Host "animfetch - animated ASCII fastfetch for Windows"
    Write-Host ""
    Write-Host "Usage:"
    Write-Host "  animfetch [-Logo <name|path>] [-Fx <effect>] [-Fps <int>] [-Once] [-List] [-NoColor]"
    Write-Host ""
    Write-Host "Options:"
    Write-Host "  -Logo <name|path>  Logo name from logos/ (default: binary-wave), or a path to"
    Write-Host "                     any .txt file containing your own ASCII art"
    Write-Host "  -Fx <effect>       Animate a static (.txt) logo:"
    Write-Host "                     none | wave | rainbow | pulse | scan | flicker"
    Write-Host "  -Fps <int>         Animation frame rate (default: 20)"
    Write-Host "  -Once              Render a single frame and exit (fastfetch style)"
    Write-Host "  -NoColor           Disable ANSI colors (also honours the NO_COLOR env var)"
    Write-Host "  -List              List all available logos"
    Write-Host "  -Help              Show this help message"
    Write-Host ""
    Write-Host "While animating, press Q or Esc to quit."
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  animfetch -Logo matrix -Fps 30"
    Write-Host "  animfetch -Logo .\art\my-logo.txt -Fx wave"
    Write-Host "  animfetch -Logo windows -Fx rainbow -Once"
    exit 0
}

# ------------------------------------------------------------------ list ----
if ($List) {
    Write-Host "Available logos in ${logosDir}:"
    Get-ChildItem -Path $logosDir -File | Sort-Object Name | ForEach-Object {
        $type = if ($_.Extension -eq ".ps1") { "animated" } else { "static" }
        Write-Host ("  - {0,-18} ({1})" -f $_.BaseName, $type)
    }
    Write-Host ""
    Write-Host "Effects (-Fx) for static logos: none, wave, rainbow, pulse, scan, flicker"
    exit 0
}

# ------------------------------------------------------------ logo resolve ---
$isAnimated = $false
$logoDef = $null
$staticLines = $null
$logoName = $Logo

$ps1Path = Join-Path $logosDir "$Logo.ps1"
$txtPath = Join-Path $logosDir "$Logo.txt"

if (Test-Path -LiteralPath $ps1Path -PathType Leaf) {
    $isAnimated = $true
    $logoName = $Logo
    $logoDef = & $ps1Path
} elseif (Test-Path -LiteralPath $txtPath -PathType Leaf) {
    $staticLines = @(Get-Content -LiteralPath $txtPath)
    $logoName = $Logo
} elseif (Test-Path -LiteralPath $Logo -PathType Leaf) {
    # Custom ASCII art: allow any .txt / .asc file from anywhere on disk
    $staticLines = @(Get-Content -LiteralPath $Logo)
    $logoName = [System.IO.Path]::GetFileNameWithoutExtension($Logo)
} else {
    Write-Error "Logo '$Logo' not found. Run 'animfetch -List' to see built-in logos, or pass a path to your own .txt file."
    exit 1
}

# --------------------------------------------------------------- colors -----
$UseColor = -not ($NoColor -or $env:NO_COLOR)

$cTitle = if ($UseColor) { "$esc[97;1m" } else { "" }
$cKey   = if ($UseColor) { "$esc[96;1m" } else { "" }
$cVal   = if ($UseColor) { "$esc[37m" }  else { "" }
$cReset = if ($UseColor) { "$esc[0m" }   else { "" }
$eraseLine = if ($UseColor) { "$esc[K" } else { "" }

function Get-HsvRgb([double]$h) {
    $h = $h % 360.0
    if ($h -lt 0) { $h += 360.0 }
    $c = 1.0
    $x = $c * (1.0 - [Math]::Abs((($h / 60.0) % 2.0) - 1.0))
    $r = 0.0; $g = 0.0; $b = 0.0
    switch ([int]($h / 60.0)) {
        0 { $r = $c; $g = $x }
        1 { $r = $x; $g = $c }
        2 { $g = $c; $b = $x }
        3 { $g = $x; $b = $c }
        4 { $r = $x; $b = $c }
        default { $r = $c; $b = $x }
    }
    return "{0};{1};{2}" -f [int]($r * 255), [int]($g * 255), [int]($b * 255)
}

# Precomputed color tables (built once, reused every frame)
$paletteSize = 24
$palette = New-Object string[] $paletteSize
if ($UseColor) {
    for ($i = 0; $i -lt $paletteSize; $i++) {
        $palette[$i] = "$esc[38;2;" + (Get-HsvRgb ($i * (360.0 / $paletteSize))) + "m"
    }
}

$ramp = if ($UseColor) { @("$esc[90m", "$esc[37m", "$esc[97m") } else { @("", "", "") }
$flickerChars = @("0", "1", "#", "$", "%", "*", "+", "!")

# ----------------------------------------------------------- system info -----
try {
    $os = Get-CimInstance Win32_OperatingSystem
    $cs = Get-CimInstance Win32_ComputerSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $gpu = Get-CimInstance Win32_VideoController | Select-Object -First 1
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
} catch {
    Write-Error "Failed to query system information: $_"
    exit 1
}

$userHost = "$env:USERNAME@$env:COMPUTERNAME"
$sep = "-" * $userHost.Length

$uptimeSpan = (Get-Date) - $os.LastBootUpTime
$uptimeStr = if ($uptimeSpan.Days -gt 0) {
    "{0}d {1}h {2}m" -f $uptimeSpan.Days, $uptimeSpan.Hours, $uptimeSpan.Minutes
} else {
    "{0}h {1}m" -f $uptimeSpan.Hours, $uptimeSpan.Minutes
}

$totalMemGB = [Math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
$freeMemGB = [Math]::Round($os.FreePhysicalMemory / 1MB, 1)
$usedMemGB = [Math]::Round($totalMemGB - $freeMemGB, 1)
$memPct = [Math]::Round(($usedMemGB / $totalMemGB) * 100)

$diskTotalGB = [Math]::Round($disk.Size / 1GB, 0)
$diskFreeGB = [Math]::Round($disk.FreeSpace / 1GB, 0)
$diskUsedGB = $diskTotalGB - $diskFreeGB
$diskPct = if ($diskTotalGB -gt 0) { [Math]::Round(($diskUsedGB / $diskTotalGB) * 100) } else { 0 }

$termName = if ($env:WT_SESSION) { "Windows Terminal" }
            elseif ($env:TERM_PROGRAM) { $env:TERM_PROGRAM }
            else { "PowerShell Console" }

$fxLabel = if ($isAnimated) { "built-in animation" } else { $Fx }
$logoLabel = if ($logoName.Length -gt 15) { $logoName.Substring(0, 15) } else { $logoName }

$infoLines = @(
    "$cTitle$userHost$cReset"
    "$cVal$sep$cReset"
    "${cKey}OS:${cReset}       $cVal$($os.Caption) ($($os.OSArchitecture))$cReset"
    "${cKey}Host:${cReset}     $cVal$($cs.Manufacturer) $($cs.Model)$cReset"
    "${cKey}Kernel:${cReset}   $cVal$($os.Version)$cReset"
    "${cKey}Uptime:${cReset}   $cVal$uptimeStr$cReset"
    "${cKey}Shell:${cReset}    $cValPowerShell $($PSVersionTable.PSVersion)$cReset"
    "${cKey}Terminal:${cReset} $cVal$termName$cReset"
    "${cKey}CPU:${cReset}      $cVal$($cpu.Name.Trim())$cReset"
    "${cKey}GPU:${cReset}      $cVal$($gpu.Name.Trim())$cReset"
    "${cKey}Memory:${cReset}   $cVal${usedMemGB} GiB / ${totalMemGB} GiB (${memPct}%)$cReset"
    "${cKey}Disk (C):${cReset} $cVal${diskUsedGB} GiB / ${diskTotalGB} GiB (${diskPct}%)$cReset"
    "${cKey}Logo:${cReset}     $cVal$logoLabel ($fxLabel)$cReset"
    ""
    $(if ($UseColor) {
        "$esc[40m   $esc[41m   $esc[42m   $esc[43m   $esc[44m   $esc[45m   $esc[46m   $esc[47m   $cReset"
     } else { "" })
    $(if ($UseColor) {
        "$esc[100m   $esc[101m   $esc[102m   $esc[103m   $esc[104m   $esc[105m   $esc[106m   $esc[107m   $cReset"
     } else { "" })
)

# ------------------------------------------------------------- dimensions ----
$gap = "   "

if (-not $isAnimated) {
    if ($staticLines.Count -eq 0) {
        Write-Error "Logo file is empty."
        exit 1
    }
    $staticWidth = ($staticLines | Measure-Object -Property Length -Maximum).Maximum
    # 4 columns of margin on each side: effects such as 'wave' shift rows inside
    # this margin, so no character of your art is ever clipped.
    $artWidth = $staticWidth + 8
    $artHeight = $staticLines.Count
    $infoOffset = 1
} else {
    $artWidth = $logoDef.Width
    $artHeight = $logoDef.Height
    $renderFrame = $logoDef.RenderFrame
    $infoOffset = 2
    if ($Fx -ne "none") {
        Write-Warning "-Fx only applies to static (.txt) logos; '$logoName' already has its own animation."
    }
}

# ------------------------------------------------------------- fx renderer ---
# Animates a static ASCII grid. All effects keep a constant line width so the
# info column never shifts between frames.
function Get-FxFrame([double]$t) {
    $w = [int]$artWidth
    $h = [int]$artHeight
    $m = 4   # left/right margin in columns
    $base = New-Object string[] $h
    for ($y = 0; $y -lt $h; $y++) {
        $base[$y] = (" " * $m) + $staticLines[$y].PadRight($w - (2 * $m)) + (" " * $m)
    }

    switch ($Fx) {

        # Rows slide left/right with a vertical phase offset -> waving flag.
        "wave" {
            for ($y = 0; $y -lt $h; $y++) {
                $off = [int][Math]::Round([Math]::Sin($t * 1.6 + $y * 0.45) * 3.0)
                if ($off -gt 0) {
                    $base[$y] = (" " * $off) + $base[$y].Substring(0, $w - $off)
                } elseif ($off -lt 0) {
                    $k = -$off
                    $base[$y] = $base[$y].Substring($k) + (" " * $k)
                }
            }
        }

        # Per-character hue cycling across a 24-colour truecolour palette.
        "rainbow" {
            for ($y = 0; $y -lt $h; $y++) {
                $sb = [System.Text.StringBuilder]::new($w + 8)
                $line = $base[$y]
                $last = -1
                for ($x = 0; $x -lt $w; $x++) {
                    $ch = $line[$x]
                    if ($ch -eq ' ') { [void]$sb.Append(' '); continue }
                    $idx = (($x * 2 + $y * 3 + [int]($t * 8.0)) % $paletteSize + $paletteSize) % $paletteSize
                    if ($idx -ne $last) { [void]$sb.Append($palette[$idx]); $last = $idx }
                    [void]$sb.Append($ch)
                }
                [void]$sb.Append($cReset)
                $base[$y] = $sb.ToString()
            }
        }

        # Radial brightness breathing from the centre of the art.
        "pulse" {
            for ($y = 0; $y -lt $h; $y++) {
                $sb = [System.Text.StringBuilder]::new($w + 8)
                $line = $base[$y]
                $ny = (2.0 * $y / [Math]::Max(1, $h - 1)) - 1.0
                $last = -1
                for ($x = 0; $x -lt $w; $x++) {
                    $ch = $line[$x]
                    if ($ch -eq ' ') { [void]$sb.Append(' '); continue }
                    $nx = (2.0 * $x / [Math]::Max(1, $w - 1)) - 1.0
                    $d = [Math]::Abs($nx) + [Math]::Abs($ny)
                    $v = [Math]::Sin($d * 5.0 - $t * 3.0) * 0.5 + 0.5
                    $i = [int][Math]::Floor($v * 2.999)
                    if ($i -lt 0) { $i = 0 } elseif ($i -gt 2) { $i = 2 }
                    if ($i -ne $last) { [void]$sb.Append($ramp[$i]); $last = $i }
                    [void]$sb.Append($ch)
                }
                [void]$sb.Append($cReset)
                $base[$y] = $sb.ToString()
            }
        }

        # A bright band sweeps down (or across) the art.
        "scan" {
            $band = (($t * 6.0) % ($h + 6.0)) - 3.0
            for ($y = 0; $y -lt $h; $y++) {
                $d = [Math]::Abs($y - $band)
                $color = if ($d -lt 1.5) { $ramp[2] } elseif ($d -lt 4.0) { $ramp[1] } else { $ramp[0] }
                $base[$y] = "$color$($base[$y])$cReset"
            }
        }

        # Characters randomly flicker between bright colours.
        "flicker" {
            for ($y = 0; $y -lt $h; $y++) {
                $sb = [System.Text.StringBuilder]::new($w + 8)
                $line = $base[$y]
                for ($x = 0; $x -lt $w; $x++) {
                    $ch = $line[$x]
                    if ($ch -eq ' ') { [void]$sb.Append(' '); continue }
                    $r = ([int]([Math]::Abs([Math]::Sin($x * 12.9898 + $y * 78.233 + $t * 6.0) * 43758.5453)) % 100)
                    if ($r -lt 9) {
                        $pick = $flickerChars[$r % $flickerChars.Count]
                        [void]$sb.Append($palette[(($x + $y + [int]($t * 8.0)) % $paletteSize + $paletteSize) % $paletteSize])
                        [void]$sb.Append($pick)
                    } else {
                        [void]$sb.Append($ramp[1])
                        [void]$sb.Append($ch)
                    }
                }
                [void]$sb.Append($cReset)
                $base[$y] = $sb.ToString()
            }
        }
    }

    return $base
}

function Get-Frame([double]$t) {
    if ($isAnimated) { return @(& $renderFrame $t $artWidth $artHeight $esc) }
    return Get-FxFrame $t
}

# Precomputed per-row suffixes: keeps the per-frame string building minimal.
$rowSuffix = "$cReset$eraseLine"
$infoCols = New-Object string[] $infoLines.Count
for ($i = 0; $i -lt $infoLines.Count; $i++) { $infoCols[$i] = "$cReset$gap$($infoLines[$i])" }

# Renders the art + info panel as one block of text.
function New-Frame([string[]]$frameLines) {
    $sb = [System.Text.StringBuilder]::new()
    $totalRows = [Math]::Max($frameLines.Count, $infoOffset + $infoLines.Count)
    for ($y = 0; $y -lt $totalRows; $y++) {
        $left = if ($y -lt $frameLines.Count) {
                    if ($isAnimated) { $frameLines[$y] } else { $frameLines[$y].PadRight($artWidth) }
                } else { " " * $artWidth }
        [void]$sb.Append($left)
        $infoIdx = $y - $infoOffset
        if ($infoIdx -ge 0 -and $infoIdx -lt $infoCols.Count) {
            [void]$sb.Append($infoCols[$infoIdx])
        }
        [void]$sb.AppendLine($rowSuffix)
    }
    return $sb.ToString()
}

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$consoleOut = [Console]::Out

function Set-CursorVisible([bool]$visible) {
    # Console properties throw when output is redirected - never fatal.
    try { [Console]::CursorVisible = $visible } catch { }
}

# --------------------------------------------------------------- one-shot -----
if ($Once) {
    Write-Host -NoNewline (New-Frame (Get-Frame 0.0))
    exit 0
}

# ------------------------------------------------------------- animation ------
$sleepMs = [Math]::Max(10, [int](1000 / [Math]::Max(1, $Fps)))
$t = 0.0
$canReadKeys = $true

Set-CursorVisible $false
try {
    $consoleOut.Write("$esc[2J$esc[H")
    $sw = [System.Diagnostics.Stopwatch]::new()
    while ($true) {
        $sw.Restart()
        $frameLines = Get-Frame $t
        # ESC[H moves the cursor home so each frame overwrites the previous one.
        $consoleOut.Write("$esc[H" + (New-Frame $frameLines))
        $consoleOut.Flush()
        $sw.Stop()

        # Q / Esc quits cleanly without killing the host session.
        # If there is no usable console input (redirected output), stop polling.
        if ($canReadKeys) {
            try {
                while ([Console]::KeyAvailable) {
                    $key = [Console]::ReadKey($true)
                    if ($key.Key -eq [ConsoleKey]::Q -or $key.Key -eq [ConsoleKey]::Escape) {
                        return
                    }
                }
            } catch { $canReadKeys = $false }
        }

        $t += 0.12
        $delay = $sleepMs - [int]$sw.ElapsedMilliseconds
        if ($delay -gt 0) { Start-Sleep -Milliseconds $delay }
    }
}
finally {
    Set-CursorVisible $true
    Write-Host "$cReset"
}
