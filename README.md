# animfetch

[![CI](https://github.com/abysth/animfetch/actions/workflows/ci.yml/badge.svg)](https://github.com/abysth/animfetch/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-Windows%2010%20%2F%2011-0078d6)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%2B-012456)

> **fastfetch, but your ASCII art is alive.**

`animfetch` is a tiny, dependency-free system info tool for Windows that shows your
customizable ASCII logo **animated** next to your hardware specs - like fastfetch /
neofetch, but with a logo that moves.

- **100 % free & open source** (MIT)
- **Zero dependencies**: pure PowerShell, runs on stock Windows 10/11
- **Your ASCII, animated**: any `.txt` ASCII art can be brought to life with
  built-in effects (`wave`, `rainbow`, `pulse`, `scan`, `flicker`)
- **Procedural logos**: `.ps1` logos render a new frame every tick - full creative control
- **fastfetch-style**: `-Once` prints a single frame and exits, perfect for scripts
- **Customizable**: FPS, effects, colors, logo from any path on disk

---

## Quick start

**Option A - one-liner install (no clone):**

```powershell
iex (irm https://raw.githubusercontent.com/abysth/animfetch/main/install.ps1)
```

This copies animfetch to `%LOCALAPPDATA%\animfetch` and adds it to your user PATH.
Open a **new** terminal afterwards and just type:

```powershell
animfetch
animfetch -Logo matrix
animfetch -Logo cat -Fx wave
```

Uninstall with:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/abysth/animfetch/main/install.ps1))) -Uninstall
```

**Option B - clone it:**

```powershell
git clone https://github.com/abysth/animfetch.git
cd animfetch
.\animfetch.cmd                       # run directly
.\install.ps1                         # ...or install it globally (adds to PATH)
```

> Don't want git? Download the ZIP, extract it, right-click **Extract here**, then run `install.ps1`.

> **Already installed?** `animfetch` runs from any folder in PowerShell **and** cmd,
> even in terminals you had open before installing (a launcher is dropped into
> `WindowsApps`, which is always in PATH).
> To update, just run `.\install.ps1` again (or the one-liner above).

## Usage

```powershell
animfetch                                  # default logo
animfetch -Logo matrix                     # pick a logo
animfetch -Logo .\art\my-logo.txt          # ...or your own ASCII file from anywhere
animfetch -Logo cat -Fx wave               # animate a static ASCII file
animfetch -Logo windows -Fx rainbow -Fps 30
animfetch -Once                           # single frame, then exit (fastfetch style)
animfetch -List                           # show every available logo
animfetch -NoColor                        # plain text (also honours NO_COLOR)
animfetch -Help
```

Press **Q** or **Esc** to quit the animation.

### Options

| Option           | Description                                                              |
| ---------------- | ------------------------------------------------------------------------ |
| `-Logo <name\|path>` | Logo from `logos/` (`name`) or a path to your own `.txt` ASCII art file |
| `-Fx <effect>`   | Animate a static logo: `none`, `wave`, `rainbow`, `pulse`, `scan`, `flicker` |
| `-Fps <int>`     | Target frame rate (default `20`; actual rate depends on your CPU / terminal) |
| `-Once`          | Render one frame and exit                                                |
| `-NoColor`       | Disable ANSI colors                                                      |
| `-List`          | List all logos                                                           |
| `-Help`          | Show help                                                                |

### Effects (for `.txt` logos)

| Effect    | What it does                                                      |
| --------- | ----------------------------------------------------------------- |
| `wave`    | Rows slide left/right with a phase offset - a waving flag effect  |
| `rainbow` | Per-character hue cycling through a truecolor palette             |
| `pulse`   | Brightness breathes radially from the centre of the art           |
| `scan`    | A bright band sweeps down over the art                            |
| `flicker` | Characters randomly jump to other glyphs and bright colors        |
| `none`    | Static output                                                      |

Logos defined as `.ps1` (see below) carry their own animation and ignore `-Fx`.

## Included logos

| Logo          | Type      | Description                                  |
| ------------- | --------- | -------------------------------------------- |
| `binary-wave` | animated  | Wave interference field made of 0/1         |
| `matrix`      | animated  | Green digital rain of bits                   |
| `pulse`       | animated  | Expanding diamond-shaped brightness pulse    |
| `windows`     | static    | Classic Windows logo ASCII art               |
| `animfetch`   | static    | `animfetch` banner - great with `-Fx`         |
| `cat`         | static    | A tiny cat, obviously                         |

```powershell
.\animfetch.cmd -List
```

## Make it yours

### 1. Static ASCII (`.txt`)

Create `logos/my-logo.txt`, drop in any ASCII art and run it:

```powershell
animfetch -Logo my-logo -Fx wave
```

You can also keep your art anywhere and pass a path directly:

```powershell
animfetch -Logo "D:\art\skull.txt" -Fx flicker
```

### 2. Animated ASCII (`.ps1`)

Create `logos/my-anim.ps1` returning a hashtable with `Width`, `Height` and a
`RenderFrame` scriptblock that receives `($t, $width, $height, $esc)` and returns
one string per row (ANSI colors are built from `$esc`, which is the ESC character):

```powershell
@{
    Width  = 40
    Height = 12
    RenderFrame = {
        param($t, $width, $height, $esc)
        $lines = [System.Collections.Generic.List[string]]::new($height)
        for ($y = 0; $y -lt $height; $y++) {
            $sb = [System.Text.StringBuilder]::new()
            for ($x = 0; $x -lt $width; $x++) {
                # $t is time - anything you build from it will move
                $v = [Math]::Sin($x * 0.4 + $t) * [Math]::Cos($y * 0.5 - $t)
                $color = if ($v -gt 0.5) { "$esc[97m" } elseif ($v -gt 0) { "$esc[36m" } else { "$esc[90m" }
                [void]$sb.Append("$color" + $(if ($v -gt 0.3) { "#" } else { "." }))
            }
            $lines.Add($sb.ToString())
        }
        return $lines
    }
}
```

Run `animfetch -Logo my-anim` - your logo now moves.

**Tips**

- Keep every row the same visible width so the info column stays aligned.
- Prefer 16/256/truecolor ANSI codes (`$esc[38;2;r;g;bm`); Windows Terminal renders them natively.
- Test a single frame while developing with `-Once`.

## How it works

1. System info (CPU, GPU, memory, disk, uptime, ...) is queried **once** at startup.
2. Each frame re-renders only the logo, then paints the rows in place
   (`ESC[H` = home cursor, `ESC[K` = clear line) - no scrolling, no flicker.
3. Sleep time is adjusted by the real frame cost, so `-Fps` acts as a target ceiling.

## Project layout

```
animfetch/
├── animfetch.cmd        # double-click / PATH entry point
├── animfetch.ps1        # main script (CLI, system info, renderer, effects)
├── install.ps1          # per-user installer (adds to PATH)
├── logos/               # *.txt (static) and *.ps1 (procedural animated) logos
├── .github/workflows/   # CI - verifies every logo and effect renders
├── LICENSE              # MIT
└── README.md
```

## Contributing

Contributions are welcome - especially new logos!

1. Fork the repo and create a branch.
2. Add your logo to `logos/` (`.txt` static or `.ps1` animated) and, if it is
   animated, a short description for the table above.
3. Make sure `.\animfetch.cmd -Once -Logo <yours>` renders correctly.
4. Open a pull request.

Bug reports and feature requests go in [Issues](https://github.com/abysth/animfetch/issues).

## License

[MIT](LICENSE) - free to use, modify and redistribute.
