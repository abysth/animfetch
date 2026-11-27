@{
    Width  = 44
    Height = 20
    RenderFrame = {
        param($t, $width, $height, $esc)
        $lines = [System.Collections.Generic.List[string]]::new($height)
        for ($y = 0; $y -lt $height; $y++) {
            $sb = [System.Text.StringBuilder]::new()
            for ($x = 0; $x -lt $width; $x++) {
                $nx = ($x / $width) * 2.0 - 1.0
                $ny = ($y / $height) * 2.0 - 1.0

                $v1 = [Math]::Sin($nx * 3.0 + $t) * [Math]::Cos($ny * 2.5 - $t * 0.7)
                $v2 = [Math]::Sin(($nx + $ny) * 2.2 - $t * 1.1)
                $dist = [Math]::Sqrt($nx * $nx + $ny * $ny)
                $intensity = ($v1 + $v2) * 0.5 + (0.65 - $dist)

                if ($intensity -gt 0.15) {
                    $bit = ([int]([Math]::Abs([Math]::Sin($x * 12.9898 + $y * 78.233 + $t * 4.0) * 43758.5453))) % 2
                    if ($intensity -gt 0.65) {
                        [void]$sb.Append("$esc[97m$bit")
                    } elseif ($intensity -gt 0.40) {
                        [void]$sb.Append("$esc[37m$bit")
                    } else {
                        [void]$sb.Append("$esc[90m$bit")
                    }
                } else {
                    [void]$sb.Append(" ")
                }
            }
            $lines.Add($sb.ToString())
        }
        return $lines
    }
}
