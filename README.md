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
  8 built-in effects (`wave`, `slide`, `pulse`, `scan`, `flicker`, `blink`,
  `rainbow`, `none`)
- **Turn a static logo into an animation in one command**: `-Make` bakes an
  effect into a `.ps1` logo you can keep, share or tune further
- **5 colour themes, no weird colours**: `clean` (neutral white/grey, default),
  `mono`, `classic`, `ocean`, `forest` - or `-NoColor` for plain text
- **Procedural logos**: `.ps1` logos render a new frame every tick - full creative control
- **fastfetch-style**: `-Once` prints a single frame and exits, perfect for scripts
- **100 % customizable**: FPS, speed, effects, themes, character ramp, palette
  bars, logo from any path on disk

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
animfetch -Theme clean -Fx pulse -Speed 2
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
animfetch -Logo cat -Fx pulse -Speed 2     # ...faster, breathing from the centre
animfetch -Theme clean -Fx scan            # neutral white/grey, band sweeping down
animfetch -Once                            # single frame, then exit (fastfetch style)
animfetch -List                            # show every logo, effect and theme
animfetch -NoColor                         # plain text (also honours NO_COLOR)
animfetch -Help
```

Press **Q** or **Esc** to quit the animation.

### Options

| Option           | Description                                                              |
| ---------------- | ------------------------------------------------------------------------ |
| `-Logo <name\|path>` | Logo from `logos/` (`name`) or a path to your own `.txt` ASCII art file |
| `-Fx <effect>`   | Animation applied to a static logo (see table below)                     |
| `-Theme <name>`  | Colour scheme: `clean`, `mono`, `classic`, `ocean`, `forest`             |
| `-Speed <n>`     | Animation speed multiplier, `0.1` - `10` (default `1`)                   |
| `-Chars <text>`  | Character ramp used by `pulse` (default `" .:-=+*#%@"`)                  |
| `-Palette`       | Add the colour-bar rows to any theme (the fastfetch classic look)        |
| `-Fps <int>`     | Target frame rate (default `20`; actual rate depends on your CPU / terminal) |
| `-Once`          | Render one frame and exit                                                |
| `-NoColor`       | Disable ANSI colours                                                      |
| `-List`          | List all logos, effects and themes                                        |
| `-Make`          | Generate an animated `.ps1` logo from a static `.txt` one               |
| `-Name <new>`    | Name for the generated logo (defaults to `<logo>-<fx>`)                  |
| `-Force`         | Overwrite an existing generated logo                                      |
| `-Help`          | Show help                                                                |

### Effects

Effects apply to static `.txt` logos - live with `-Fx`, or baked permanently into
a generated `.ps1` logo with `-Make`.

| Effect    | What it does                                                      |
| --------- | ----------------------------------------------------------------- |
| `wave`    | Rows slide left/right with a phase offset - a waving flag effect  |
| `slide`   | The whole art glides smoothly left and right                      |
| `pulse`   | Brightness breathes radially from the centre of the art           |
| `scan`    | A bright band sweeps down over the art                            |
| `flicker` | Characters randomly jump to other glyphs and bright colours       |
| `blink`   | The whole art fades dim <-> bright                                |
| `rainbow` | Per-character hue cycling through a truecolor palette             |
| `none`    | Static output                                                     |

Logos defined as `.ps1` (see below) carry their own animation and ignore `-Fx`.

### Themes

Colour scheme of the info panel, the effects and any logo generated with `-Make`.
The default `clean` theme is deliberately **plain white/grey with no colour
bars** - nothing flashy.

| Theme     | Look                                       | Colour bars |
| --------- | ------------------------------------------ | ----------- |
| `clean`   | Neutral white/grey - **default**           | no          |
| `mono`    | Grey only                                  | no          |
| `classic` | Cyan keys                                  | yes         |
| `ocean`   | Blue keys                                  | yes         |
| `forest`  | Green keys                                 | yes         |

Add `-Palette` to get the colour bars on any theme, or `-NoColor` to drop all
colours (`NO_COLOR` is honoured too).

## Included logos

| Logo          | Type      | Description                                  |
| ------------- | --------- | -------------------------------------------- |
| `binary-wave` | animated  | Wave interference field made of 0/1         |
| `matrix`      | animated  | Green digital rain of bits                   |
| `pulse`       | animated  | Expanding diamond-shaped brightness pulse    |
| `windows`     | static    | Classic Windows logo ASCII art               |
| `animfetch`   | static    | `animfetch` banner - great with `-Fx`         |
| `cat`         | static    | A tiny cat, obviously                         |
| `skull`       | static    | Block skull - try `-Fx flicker`               |
| `rocket`      | static    | A rocket with fins and a flame               |
| `penguin`     | static    | A penguin                                     |
| `coffee`      | static    | Steaming cup of coffee                        |
| `invader`     | static    | Space invader                                 |
| `ghost`       | static    | Pac-Man ghost                                 |
| `heart`       | static    | Block heart - try `-Fx pulse`                 |
| `star`        | static    | Five-pointed star                             |
| `smile`       | static    | Smiley face                                   |
| `tree`        | static    | Fir tree                                      |

```powershell
.\animfetch.cmd -List
```

Anything you drop into `logos/` shows up here too.

## Make it yours

### 0. One command: static logo -> animation

`-Make` takes any static `.txt` logo, bakes an effect into it and writes a new
animated `.ps1` logo next to it:

```powershell
animfetch -Make -Logo cat -Fx wave            # -> logos/cat-wave.ps1
animfetch -Logo cat-wave                       # run your new animation
animfetch -Make -Logo skull -Fx scan -Name skull-scan -Theme ocean -Speed 1.5
animfetch -Make -Logo heart -Fx pulse -Force   # overwrite an existing one
```

The generated file is a plain, readable PowerShell script (the frame function
is baked in with your effect, speed, theme and character ramp) - so you can open
it afterwards and keep editing it by hand. Nothing is hidden, nothing is
downloaded.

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
`RenderFrame` scriptblock that receives `($t, $width, $height, $esc, $theme)`
and returns one string per row (ANSI colours are built from `$esc`, which is the
ESC character; `$theme` carries the `Name`/`Title`/`Value`/`Bright` SGR codes of
the active `-Theme`):

```powershell
@{
    Width  = 40
    Height = 12
    RenderFrame = {
        param($t, $width, $height, $esc, $theme)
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
