@{
    Width  = 44
    Height = 20
    RenderFrame = {
        param($t, $width, $height, $esc)
        $lines = [System.Collections.Generic.List[string]]::new($height)
        $chars = @(" ", ".", ":", "-", "=", "+", "*", "#", "%", "@")
        for ($y = 0; $y -lt $height; $y++) {
            $sb = [System.Text.StringBuilder]::new()
            for ($x = 0; $x -lt $width; $x++) {
                $nx = ($x / $width) * 2.0 - 1.0
                $ny = (($y / $height) * 2.0 - 1.0) * 1.15
                $d = [Math]::Abs($nx) + [Math]::Abs($ny)
                $wave = [Math]::Sin($d * 6.0 - $t * 3.0) * 0.5 + 0.5
                $idx = [Math]::Min($chars.Count - 1, [Math]::Max(0, [int]($wave * ($chars.Count - 1))))
                $ch = $chars[$idx]
                if ($d -gt 1.1) {
                    [void]$sb.Append(" ")
                } elseif ($wave -gt 0.7) {
                    [void]$sb.Append("$esc[96m$ch")
                } elseif ($wave -gt 0.4) {
                    [void]$sb.Append("$esc[36m$ch")
                } else {
                    [void]$sb.Append("$esc[90m$ch")
                }
            }
            $lines.Add($sb.ToString())
        }
        return $lines
    }
}
