@{
    Width  = 44
    Height = 20
    RenderFrame = {
        param($t, $width, $height, $esc)
        $lines = [System.Collections.Generic.List[string]]::new($height)
        for ($y = 0; $y -lt $height; $y++) {
            $sb = [System.Text.StringBuilder]::new()
            for ($x = 0; $x -lt $width; $x++) {
                $speed = 1.5 + (($x * 37) % 10) * 0.25
                $offset = ($x * 13) % $height
                $head = ($t * $speed * 3.0 + $offset) % ($height + 6)
                $diff = $head - $y

                if ($diff -ge 0 -and $diff -lt 7) {
                    $ch = if ((($x + $y + [int]($t * 8)) % 2) -eq 0) { "1" } else { "0" }
                    if ($diff -lt 1.2) {
                        [void]$sb.Append("$esc[97m$ch")
                    } elseif ($diff -lt 3.5) {
                        [void]$sb.Append("$esc[92m$ch")
                    } else {
                        [void]$sb.Append("$esc[32m$ch")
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
