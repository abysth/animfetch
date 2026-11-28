#Requires -Version 5.1
<#
    animfetch - animated ASCII fastfetch for Windows
    https://github.com/abysth/animfetch
    MIT License

    Modes:
      animfetch                      show system info with the default logo
      animfetch -List                list logos, effects and themes
      animfetch -Make -Logo <art>    turn a static .txt logo into an animated .ps1
#>
param(
    [string]$Logo = "binary-wave",
    [int]$Fps = 20,

    # effect applied to a static logo (or baked in by -Make)
    [ValidateSet("none", "wave", "slide", "pulse", "scan", "flicker", "blink", "rainbow")]
    [string]$Fx = "none",

    # colour scheme for the info panel, the effects and the generated logos
    [ValidateSet("clean", "mono", "classic", "ocean", "forest")]
    [string]$Theme = "clean",

    # animation speed multiplier (0.1 - 10)
    [ValidateRange(0.1, 10.0)]
    [double]$Speed = 1.0,

    # character ramp used by the 'pulse' effect
    [string]$Chars = " .:-=+*#%@",

    # -Make: generate an animated logo from a static one
    [switch]$Make,
    [string]$Name,
    [switch]$Force,

    [switch]$Palette,   # force the colour-bar rows (classic look)
    [switch]$Once,
    [switch]$NoColor,
    [switch]$List,
    [switch]$Help
)

$esc = [char]27
$logosDir = Join-Path $PSScriptRoot "logos"

$effectsList = @("none", "wave", "slide", "pulse", "scan", "flicker", "blink", "rainbow")

# Theme = SGR codes. clean/mono are the neutral (no "weird colour") schemes.
$themeDefs = @{
    clean   = @{ Title = "97;1"; Key = "97;1"; Value = "37"; Dim = "90"; Mid = "37"; Bright = "97"; Accent = "97"; Bar = $false }
    mono    = @{ Title = "37";   Key = "37";   Value = "90"; Dim = "90"; Mid = "37"; Bright = "97"; Accent = "37"; Bar = $false }
    classic = @{ Title = "97;1"; Key = "96;1"; Value = "37"; Dim = "90"; Mid = "36"; Bright = "96"; Accent = "96"; Bar = $true  }
    ocean   = @{ Title = "97;1"; Key = "94;1"; Value = "37"; Dim = "90"; Mid = "36"; Bright = "96"; Accent = "96"; Bar = $true  }
    forest  = @{ Title = "97;1"; Key = "92;1"; Value = "37"; Dim = "90"; Mid = "32"; Bright = "92"; Accent = "92"; Bar = $true  }
}

# -------------------------------------------------------------------- help ----
if ($Help) {
    Write-Host "animfetch - animated ASCII fastfetch for Windows"
    Write-Host ""
    Write-Host "Usage:"
    Write-Host "  animfetch [-Logo <name|path>] [-Fx <effect>] [-Theme <name>] [-Fps <n>] [-Speed <n>]"
    Write-Host "  animfetch -List"
    Write-Host "  animfetch -Make -Logo <name|path> -Fx <effect> [-Name <new>] [-Theme <t>] [-Speed <n>] [-Force]"
    Write-Host ""
    Write-Host "Logo"
    Write-Host "  -Logo <name|path>   a logo from logos/ (default: binary-wave), or a path to"
    Write-Host "                      any .txt file with your own ASCII art"
    Write-Host ""
    Write-Host "Effects (-Fx)   apply to static .txt logos, or bake them in with -Make"
    foreach ($e in $effectsList) {
        $d = switch ($e) {
            "none"     { "no animation" }
            "wave"     { "rows slide left/right, phase-shifted -> waving flag" }
            "slide"    { "the whole art glides left and right" }
            "pulse"    { "brightness breathes from the centre of the art" }
            "scan"     { "a bright band sweeps down over the art" }
            "flicker"  { "characters flicker to other glyphs and colours" }
            "blink"    { "the whole art fades dim <-> bright" }
            "rainbow"  { "per-character colour cycling (truecolor)" }
        }
        Write-Host ("  {0,-10} {1}" -f $e, $d)
    }
    Write-Host ""
    Write-Host "Themes (-Theme)"
    Write-Host "  clean      neutral white/grey, no colour bars (default)"
    Write-Host "  mono       grey only"
    Write-Host "  classic    cyan keys + colour bars"
    Write-Host "  ocean      blue keys + colour bars"
    Write-Host "  forest     green keys + colour bars"
    Write-Host "  -Palette   add the colour bars to any theme"
    Write-Host ""
    Write-Host "Other options"
    Write-Host "  -Fps <int>       target frame rate (default 20)"
    Write-Host "  -Speed <n>       animation speed, 0.1 - 10 (default 1)"
    Write-Host "  -Chars <text>    character ramp used by the pulse effect"
    Write-Host "  -Once            render a single frame and exit"
    Write-Host "  -NoColor         disable colours (NO_COLOR is honoured too)"
    Write-Host "  -List            list logos, effects, themes"
    Write-Host "  -Help            this help"
    Write-Host "  Q / Esc          quit the animation"
    Write-Host ""
    Write-Host "Examples"
    Write-Host "  animfetch -Theme clean -Logo heart -Fx pulse"
    Write-Host "  animfetch -Logo .\art\my-logo.txt -Fx wave -Speed 2"
    Write-Host "  animfetch -Make -Logo heart -Fx wave -Name heart-wave"
    Write-Host "  animfetch -Logo heart-wave"
    exit 0
}

# -------------------------------------------------------------------- list ----
if ($List) {
    $files = @(Get-ChildItem -Path $logosDir -File -ErrorAction SilentlyContinue)
    $pad = 12
    foreach ($f in $files) { if ($f.BaseName.Length -gt $pad) { $pad = $f.BaseName.Length } }
    Write-Host "Logos ($logosDir):"
    $fmt = "  {0,-$pad}  {1}"
    $files | Sort-Object Name | ForEach-Object {
        $type = if ($_.Extension -eq ".ps1") { "animated" } else { "static" }
        Write-Host ($fmt -f $_.BaseName, $type)
    }
    Write-Host ""
    Write-Host ("Effects:  " + ($effectsList -join ", "))
    Write-Host ("Themes:   clean, mono, classic, ocean, forest   (+ -Palette for the colour bars)")
    Write-Host ""
    Write-Host "Animate a static logo:"
    Write-Host "  animfetch -Make -Logo <static-logo> -Fx wave -Name <new-name>"
    exit 0
}

# ------------------------------------------------------------------ colors ----
$UseColor = -not ($NoColor -or $env:NO_COLOR)
function C([string]$code) {
    if ($UseColor) { return "$esc[" + $code + "m" }
    return ""
}

$T = $themeDefs[$Theme]
$showBar = ([bool]$T.Bar) -or $Palette

$cTitle = C $T.Title
$cKey   = C $T.Key
$cVal   = C $T.Value
$cReset = C "0"
$eraseLine = if ($UseColor) { "$esc[K" } else { "" }
$ramp = @( (C $T.Dim), (C $T.Mid), (C $T.Bright) )

$themeColors = @{
    Name   = $Theme
    Title  = $cTitle
    Key    = $cKey
    Value  = $cVal
    Dim    = $ramp[0]
    Mid    = $ramp[1]
    Bright = $ramp[2]
    Accent = (C $T.Accent)
}

# ---------------------------------------------------------- animation core ---
# One body, used twice:
#   * live:  animfetch -Fx <effect> on a static logo
#   * -Make: baked into a generated logos/<name>.ps1
# It receives $t, $width, $height, $esc, $lines, $effect, $ramp, $chars and
# returns one string per row, always exactly $width columns wide (so the info
# panel never shifts) with a 4-column margin where the art slides around.
$fxBody = @'
$w = [int]$width
$rows = $lines
$n = $rows.Count
if ($n -eq 0) { return @() }

$m = 4
$inner = $w - (2 * $m)
if ($inner -lt 1) { $m = 0; $inner = $w }

$base = New-Object string[] $n
for ($y = 0; $y -lt $n; $y++) {
    $base[$y] = (" " * $m) + $rows[$y].PadRight($inner) + (" " * $m)
}
$reset = "$esc[0m"

# truecolor palette (24 hues) - only built when an effect needs it
$pal = $null
if ($effect -eq "rainbow" -or $effect -eq "flicker") {
    $pal = New-Object string[] 24
    for ($i = 0; $i -lt 24; $i++) {
        $hd = $i * 15.0
        $cv = 1.0
        $hx = $cv * (1.0 - [Math]::Abs((($hd / 60.0) % 2.0) - 1.0))
        $rr = 0.0; $gg = 0.0; $bb = 0.0
        switch ([int]($hd / 60.0)) {
            0 { $rr = $cv; $gg = $hx }
            1 { $rr = $hx; $gg = $cv }
            2 { $gg = $cv; $bb = $hx }
            3 { $gg = $hx; $bb = $cv }
            4 { $rr = $hx; $bb = $cv }
            default { $rr = $cv; $bb = $hx }
        }
        $pal[$i] = "$esc[38;2;" + [int]($rr * 255) + ";" + [int]($gg * 255) + ";" + [int]($bb * 255) + "m"
    }
}

switch ($effect) {

    # rows slide with a phase offset -> the art waves like a flag
    "wave" {
        for ($y = 0; $y -lt $n; $y++) {
            $off = [int][Math]::Round([Math]::Sin($t * 1.6 + $y * 0.45) * 3.0)
            if ($off -gt 0) {
                $base[$y] = (" " * $off) + $base[$y].Substring(0, $w - $off)
            } elseif ($off -lt 0) {
                $k = -$off
                $base[$y] = $base[$y].Substring($k) + (" " * $k)
            }
        }
    }

    # the whole art glides sideways as one block
    "slide" {
        $off = [int][Math]::Round([Math]::Sin($t * 1.2) * 3.0)
        if ($off -gt 0) {
            for ($y = 0; $y -lt $n; $y++) { $base[$y] = (" " * $off) + $base[$y].Substring(0, $w - $off) }
        } elseif ($off -lt 0) {
            $k = -$off
            for ($y = 0; $y -lt $n; $y++) { $base[$y] = $base[$y].Substring($k) + (" " * $k) }
        }
    }

    # brightness breathes radially out of the centre
    "pulse" {
        $rampChars = $chars
        if (-not $rampChars) { $rampChars = " .:-=+*#%@" }
        for ($y = 0; $y -lt $n; $y++) {
            $line = $base[$y]
            $ny = if ($n -gt 1) { (2.0 * $y / ($n - 1)) - 1.0 } else { 0.0 }
            $sb = [System.Text.StringBuilder]::new($w + 8)
            $last = -1
            for ($x = 0; $x -lt $w; $x++) {
                $ch = $line[$x]
                if ($ch -eq ' ') { [void]$sb.Append(' '); continue }
                $nx = if ($w -gt 1) { (2.0 * $x / ($w - 1)) - 1.0 } else { 0.0 }
                $d = [Math]::Abs($nx) + [Math]::Abs($ny)
                $v = [Math]::Sin($d * 5.0 - $t * 3.0) * 0.5 + 0.5
                $i = [int][Math]::Floor($v * 2.999)
                if ($i -lt 0) { $i = 0 } elseif ($i -gt 2) { $i = 2 }
                if ($i -ne $last) { [void]$sb.Append($ramp[$i]); $last = $i }
                [void]$sb.Append($ch)
            }
            [void]$sb.Append($reset)
            $base[$y] = $sb.ToString()
        }
    }

    # a bright band sweeps down over the art
    "scan" {
        $band = (($t * 6.0) % ($n + 6.0)) - 3.0
        for ($y = 0; $y -lt $n; $y++) {
            $d = [Math]::Abs($y - $band)
            $c = if ($d -lt 1.5) { $ramp[2] } elseif ($d -lt 4.0) { $ramp[1] } else { $ramp[0] }
            $base[$y] = "$c$($base[$y])$reset"
        }
    }

    # single characters randomly jump to another glyph and a bright colour
    "flicker" {
        $glyphs = "01#$%&*+"
        for ($y = 0; $y -lt $n; $y++) {
            $line = $base[$y]
            $sb = [System.Text.StringBuilder]::new($w + 8)
            for ($x = 0; $x -lt $w; $x++) {
                $ch = $line[$x]
                if ($ch -eq ' ') { [void]$sb.Append(' '); continue }
                $r = ([int]([Math]::Abs([Math]::Sin($x * 12.9898 + $y * 78.233 + $t * 6.0) * 43758.5453)) % 100)
                if ($r -lt 9) {
                    $pick = $glyphs[($r + $x) % $glyphs.Length]
                    [void]$sb.Append($pal[(($x + $y + [int]($t * 8.0)) % 24 + 24) % 24])
                    [void]$sb.Append($pick)
                } else {
                    [void]$sb.Append($ramp[1])
                    [void]$sb.Append($ch)
                }
            }
            [void]$sb.Append($reset)
            $base[$y] = $sb.ToString()
        }
    }

    # the whole art fades between the three theme colours
    "blink" {
        $v = [Math]::Sin($t * 4.0) * 0.5 + 0.5
        $i = [int][Math]::Floor($v * 2.999)
        if ($i -lt 0) { $i = 0 } elseif ($i -gt 2) { $i = 2 }
        $c = $ramp[$i]
        for ($y = 0; $y -lt $n; $y++) { $base[$y] = "$c$($base[$y])$reset" }
    }

    # hue cycling (explicit choice - not part of the neutral themes)
    "rainbow" {
        for ($y = 0; $y -lt $n; $y++) {
            $line = $base[$y]
            $sb = [System.Text.StringBuilder]::new($w + 8)
            $last = -1
            for ($x = 0; $x -lt $w; $x++) {
                $ch = $line[$x]
                if ($ch -eq ' ') { [void]$sb.Append(' '); continue }
                $idx = (($x * 2 + $y * 3 + [int]($t * 8.0)) % 24 + 24) % 24
                if ($idx -ne $last) { [void]$sb.Append($pal[$idx]); $last = $idx }
                [void]$sb.Append($ch)
            }
            [void]$sb.Append($reset)
            $base[$y] = $sb.ToString()
        }
    }
}

return $base
'@

$fxScript = [scriptblock]::Create(
    "param(`$t, `$width, `$height, `$esc, `$lines, `$effect, `$ramp, `$chars)`r`n" + $fxBody
)

# ------------------------------------------------------------ logo resolve ----
$isAnimated = $false
$logoDef = $null
$staticLines = $null
$logoName = $Logo
$sourceIsStatic = $false

$ps1Path = Join-Path $logosDir "$Logo.ps1"
$txtPath = Join-Path $logosDir "$Logo.txt"

if (Test-Path -LiteralPath $ps1Path -PathType Leaf) {
    $isAnimated = $true
    $logoDef = & $ps1Path
} elseif (Test-Path -LiteralPath $txtPath -PathType Leaf) {
    $staticLines = @(Get-Content -LiteralPath $txtPath)
    $sourceIsStatic = $true
} elseif (Test-Path -LiteralPath $Logo -PathType Leaf) {
    # your own ASCII file, anywhere on disk
    $staticLines = @(Get-Content -LiteralPath $Logo)
    $logoName = [System.IO.Path]::GetFileNameWithoutExtension($Logo)
    $sourceIsStatic = $true
} else {
    Write-Error "Logo '$Logo' not found. Run 'animfetch -List' to see the built-in logos, or pass a path to your own .txt file."
    exit 1
}

# ------------------------------------------------------------------ -Make -----
if ($Make) {
    if (-not $sourceIsStatic) {
        Write-Error "-Make needs a static .txt logo (got an animated one). Pick a .txt file or a static logo name."
        exit 1
    }
    if ($Fx -eq "none") {
        Write-Error "-Make needs an effect: -Fx " + ($effectsList[1..($effectsList.Count - 1)] -join " | ")
        exit 1
    }

    $outName = if ($Name) { $Name } else { "$logoName-$Fx" }
    if ($outName -notmatch '^[A-Za-z0-9._-]+$') {
        Write-Error "Invalid -Name '$outName'. Use letters, digits, dot, dash or underscore."
        exit 1
    }
    $outPath = Join-Path $logosDir "$outName.ps1"
    if ((Test-Path -LiteralPath $outPath) -and -not $Force) {
        Write-Error "'$outName.ps1' already exists. Use -Force to overwrite, or pick another -Name."
        exit 1
    }

    if ($staticLines.Count -eq 0) {
        Write-Error "The source logo is empty."
        exit 1
    }
    foreach ($l in $staticLines) { if ($l.Contains([char]27)) {
        Write-Error "The source file contains ANSI colour codes. animfetch works with plain-text ASCII art."
        exit 1
    } }

    $w = ($staticLines | Measure-Object -Property Length -Maximum).Maximum + 8   # 4-col margin each side
    $h = $staticLines.Count
    $speedLit = $Speed.ToString([System.Globalization.CultureInfo]::InvariantCulture)

    $src = New-Object System.Collections.Generic.List[string]
    $src.Add("# animfetch animated logo - generated, fully editable")
    $src.Add("#   source:   $logoName")
    $src.Add("#   effect:    $Fx")
    $src.Add("#   speed:     $speedLit")
    $src.Add("#   theme:     $Theme")
    $src.Add("#   characters:$Chars")
    $src.Add("#")
    $src.Add("# Regenerate:  animfetch -Make -Logo $logoName -Fx $Fx -Speed $speedLit -Theme $Theme -Name $outName -Force")
    $src.Add("# Or just edit this file: it is plain PowerShell.")
    $src.Add("@{")
    $src.Add("    Name    = '$outName'")
    $src.Add("    Source  = '$logoName'")
    $src.Add("    Effect  = '$Fx'")
    $src.Add("    Speed   = $speedLit")
    $src.Add("    Theme   = '$Theme'")
    $src.Add("    Width   = $w")
    $src.Add("    Height  = $h")
    $src.Add("    RenderFrame = {")
    $src.Add("        param(`$t, `$width, `$height, `$esc, `$theme)")
    $src.Add("        `$t = `$t * $speedLit")
    $src.Add("        `$effect = '$Fx'")
    $src.Add('        $ramp = @("$esc[' + $T.Dim + 'm", "$esc[' + $T.Mid + 'm", "$esc[' + $T.Bright + 'm")')
    $src.Add("        `$chars = '" + ($Chars -replace "'", "''") + "'")
    $src.Add("        `$lines = @(")
    foreach ($l in $staticLines) {
        $src.Add("            '" + ($l -replace "'", "''") + "'")
    }
    $src.Add("        )")
    $src.Add("")
    $src.Add(($fxBody -replace "`r`n", "`n"))
    $src.Add("    }")
    $src.Add("}")

    Set-Content -LiteralPath $outPath -Value ($src -join "`r`n") -Encoding UTF8

    # sanity check: the generated file must parse and render
    $err = $null; $tok = $null
    [System.Management.Automation.Language.Parser]::ParseFile($outPath, [ref]$tok, [ref]$err) | Out-Null
    if ($err) {
        Remove-Item -LiteralPath $outPath -Force -ErrorAction SilentlyContinue
        Write-Error "Generated file failed to parse: $($err[0].Message)"
        exit 1
    }

    Write-Host "Created logos/$outName.ps1  (source: $logoName, effect: $Fx, speed: $speedLit, theme: $Theme)"
    Write-Host ""
    Write-Host "  animfetch -Logo $outName"
    Write-Host "  animfetch -Logo $outName -Once"
    exit 0
}

# ----------------------------------------------------------- system info ------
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
$paletteNote = if ($showBar) { "  (+ palette bars)" } else { "" }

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
    "${cKey}Theme:${cReset}    $cVal$Theme$($paletteNote)$cReset"
    ""
)

if ($showBar) {
    if ($UseColor) {
        $infoLines += "$esc[40m   $esc[41m   $esc[42m   $esc[43m   $esc[44m   $esc[45m   $esc[46m   $esc[47m   $cReset"
        $infoLines += "$esc[100m   $esc[101m   $esc[102m   $esc[103m   $esc[104m   $esc[105m   $esc[106m   $esc[107m   $cReset"
    }
}

# ------------------------------------------------------------- dimensions -----
$gap = "   "

if (-not $isAnimated) {
    if ($staticLines.Count -eq 0) {
        Write-Error "Logo file is empty."
        exit 1
    }
    $staticWidth = ($staticLines | Measure-Object -Property Length -Maximum).Maximum
    $artWidth = $staticWidth + 8     # 4 columns of margin for the effects
    $artHeight = $staticLines.Count
    $infoOffset = 1
} else {
    $artWidth = $logoDef.Width
    $artHeight = $logoDef.Height
    $renderFrame = $logoDef.RenderFrame
    $infoOffset = 2
    if ($Fx -ne "none") {
        Write-Warning "-Fx only applies to static (.txt) logos; '$logoName' already animates itself."
    }
}

function Get-Frame([double]$time) {
    if ($isAnimated) {
        # 5th argument: ready-to-use theme colours; logos may ignore it
        return @(& $renderFrame $time $artWidth $artHeight $esc $themeColors)
    }
    return @( & $fxScript $time $artWidth $artHeight $esc $staticLines $Fx $ramp $Chars )
}

# precomputed right column + row suffix (keeps each frame cheap)
$rowSuffix = "$cReset$eraseLine"
$infoCols = New-Object string[] $infoLines.Count
for ($i = 0; $i -lt $infoLines.Count; $i++) { $infoCols[$i] = "$cReset$gap$($infoLines[$i])" }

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
    try { [Console]::CursorVisible = $visible } catch { }   # redirected output has no console
}

# ------------------------------------------------------------------ one shot --
if ($Once) {
    Write-Host -NoNewline (New-Frame (Get-Frame 0.0))
    exit 0
}

# ---------------------------------------------------------------- animation ---
$sleepMs = [Math]::Max(10, [int](1000 / [Math]::Max(1, $Fps)))
$step = 0.12 * $Speed
$t = 0.0
$canReadKeys = $true

Set-CursorVisible $false
try {
    $consoleOut.Write("$esc[2J$esc[H")
    $sw = [System.Diagnostics.Stopwatch]::new()
    while ($true) {
        $sw.Restart()
        $frameLines = Get-Frame $t
        # ESC[H = home cursor, so every frame overwrites the previous one
        $consoleOut.Write("$esc[H" + (New-Frame $frameLines))
        $consoleOut.Flush()
        $sw.Stop()

        # Q / Esc quits without killing the host session
        if ($canReadKeys) {
            try {
                while ([Console]::KeyAvailable) {
                    $key = [Console]::ReadKey($true)
                    if ($key.Key -eq [ConsoleKey]::Q -or $key.Key -eq [ConsoleKey]::Escape) { return }
                }
            } catch { $canReadKeys = $false }
        }

        $t += $step
        $delay = $sleepMs - [int]$sw.ElapsedMilliseconds
        if ($delay -gt 0) { Start-Sleep -Milliseconds $delay }
    }
}
finally {
    Set-CursorVisible $true
    Write-Host "$cReset"
}
