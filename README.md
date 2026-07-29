# claude-caelestia-shell

A Claude-styled theme for [caelestia-shell](https://github.com/caelestia-dots/shell) —
Anthropic's warm coral palette across the whole desktop, plus a Claude Code tab
in the dashboard that talks to your local `claude` CLI.

![The Claude Code tab in the caelestia dashboard](docs/dashboard.png)

## What it changes

**Colour scheme** — a `claude` scheme (dark + light) built on the Anthropic
palette: coral `#D97757` as primary, kraft `#D4A27F` as secondary, manilla
`#EBDBBC` as tertiary, over warm neutrals `#1F1E1D` → `#3A3A37`. Terminal
colours are deliberately warm rather than the usual neon ANSI set.

Because caelestia fans its palette out through one routine, applying the scheme
themes the shell, Hyprland borders, GTK and Qt apps, the terminal, btop, htop,
nvtop, fuzzel, Spicetify, Discord and Papirus icons in one go.

**Claude Code tab** — a dashboard tab modelled on the CLI: monospace
throughout, `> text` for your turns and a coral `⏺` for Claude's, a bordered
prompt box, a `cwd:` line, and a status row (`⏵⏵ ready` / `Thinking… (12s)`).

It shells out to your existing `claude` CLI, so there is no API key to manage —
it uses whatever you are already logged in as. Session context is kept with a
generated UUID (`--session-id` on the first turn, `--resume` after that).

**Marks** — the Claude spark and the Claude Code mark, used as the bar logo,
the dashboard tab icon, in the tab header and splash, and in the wallpaper.

**Animated mascot** — the mark drawn live instead of loaded as an image, so it
can move: it waves at you from the Claude Code splash, does curls with a
dumbbell while Claude is thinking, hops when the answer lands, dozes off if you
leave the tab open, and waves back from the bar logo when you point at it.
[More below](#animated-mascot).

**Desktop pets** — the Claude Code creature as a shimeji, wandering along the
bottom of your screen. It runs on the same rig as the animated mascot rather
than baked frames, so it waddles, dangles and dozes off with the same live
timelines described [below](#animated-mascot).

![Shimeji poses: idle, two walk frames, look up, sleep, lay down, dangle, eat](docs/shimeji.png)

**Typing animation** — the mascot hunched over a laptop, replacing the bongocat
under the media player. It plays while music does, and caelestia scales its
speed by the tracked BPM, so it types along to the beat.

![The mascot side on at a laptop, one paw dropping onto the keys and lifting again](mediagif/claude-typing.gif)

**Login screen** — an SDDM theme in the same palette, with the mascot waiting
above the clock. [More below](#login-screen).

![The SDDM greeter: mascot above a large clock, over a blurred coral spark](docs/sddm.png)

## Requirements

- [caelestia-shell](https://github.com/caelestia-dots/shell) (or a fork, e.g.
  [dim-ghub/caelestia-shell](https://github.com/dim-ghub/caelestia-shell))
- `caelestia-cli`
- [Claude Code](https://claude.com/claude-code) on your `PATH` — only needed
  for the tab, the theme works without it
- ImageMagick, if you want to regenerate the wallpaper

## Install

```sh
git clone https://github.com/Ivel10Go/claude-caelestia-shell
cd claude-caelestia-shell
./install.sh          # or: ./install.sh light
```

The shell's QML ships in `/etc/xdg/quickshell/caelestia`, which is root-owned.
Quickshell prefers `~/.config/quickshell/caelestia` when it exists, so the
installer copies the tree there once and patches the copy. Nothing needs root,
and the packaged files stay untouched as a fallback.

**The trade-off:** once that user copy exists it shadows the packaged one, so
upgrading caelestia-shell will no longer change what you actually run. To pick
up upstream changes, delete `~/.config/quickshell/caelestia` and re-run
`./install.sh`.

## Layout

| Path | |
|---|---|
| `assets/` | the spark and Claude Code marks (SVG) |
| `shell/modules/` | patched QML, mirroring the shell's own tree |
| `scheme/claude/main/` | `dark.txt` / `light.txt` colour definitions |
| `scheme/apply.py` | applies a scheme desktop-wide |
| `shimeji/claude/` | desktop-pet sprites |
| `shimeji/generate.py` | regenerates the sprites |
| `mediagif/` | the typing animation and its generator |
| `shell/modules/mascot/` | the animated mascot component |
| `mascot/preview.qml` | runs every mascot animation side by side |
| `mascot/capture.py` | redraws `docs/mascot.png` from the real component |
| `shell/modules/shimeji/ShimejiSprite.qml` | drives the desktop pets from the mascot rig |
| `wallpaper/generate.py` | regenerates the marks and wallpaper |
| `sddm/claude/` | the SDDM login theme |
| `sddm/install.sh` | installs it (the only part needing root) |
| `config/shell.json.example` | a `~/.config/caelestia/shell.json` to crib from |

Six QML files ship. `ClaudeTab.qml` and `mascot/ClaudeMascot.qml` are new;
`Content.qml` registers the tab, `Tabs.qml` gains an optional image icon so the
tab can use the spark instead of a material glyph, `OsIcon.qml` swaps the
distro logo in the bar for the Claude Code mark — as the mascot, so it can react
to the pointer — and `shimeji/ShimejiSprite.qml` renders the mascot instead of
a flipbook when the configured sprite path is ours, falling back to the
original `Image` for any other set.

## Switching schemes

```sh
./scheme/apply.py dark
./scheme/apply.py light
```

caelestia only discovers schemes inside its Python package directory, which is
root-owned and wiped on every `caelestia-cli` update. `apply.py` sidesteps that
by writing the colours into caelestia's state and calling the same
`apply_colours` routine the CLI uses.

The consequence is that `claude` will not show up in `caelestia scheme list`,
and picking another scheme from the GUI replaces it — re-run `apply.py` to get
it back.

## Animated mascot

The shimeji sprites and the typing GIF are baked frames — caelestia's own
players flip through them at a fixed rate, and there is nothing to hook an
animation onto. `shell/modules/mascot/ClaudeMascot.qml` takes the other route:
it draws the mark from its own geometry, as live rectangles, so every part of it
is a property something can animate.

```qml
ClaudeMascot {
    mascotSize: 44
    animation: busy ? "curl" : "idle"

    onFinished: mood = "idle"   // one-shots report back
}
```

| | |
|---|---|
| `idle` | breathing, with a blink on its own irregular clock |
| `think` | glances left and right, taps a foot, spark pulsing overhead |
| `curl` | picks up a dumbbell, presses it overhead, holds, lowers it, rests |
| `wave` | a hello, three swings of the nubs, back to neutral |
| `celebrate` | crouch, jump, landing squash and a springy settle |
| `sleep` | eyes shut, long slow breathing, a `z` drifting off |
| `walk` | a bouncy waddle, alternating leg pairs |
| `lookUp` | glances skyward, still breathing |
| `dangle` | hangs loosely by the scruff, swinging |
| `layDown` | flattened out, resting but not asleep |

![Each animation sampled across five moments: idle, think, curl, wave, celebrate, sleep](docs/mascot.png)

Each one is a timeline over the rig — `bodyDy`, `squash`, `tilt`, `eyeOpen`,
`armAngle`, `legLen` and the rest — rather than a flipbook. What sells the
motion is the timing rather than the poses: the beats are deliberately uneven,
easing is asymmetric (the dumbbell goes up faster than it comes down, on
`OutBack` rather than `OutQuad`), and the holds are as authored as the moves.
The curl hangs at the top of the press and the mascot sits still for a beat
before the next rep, which is what keeps a loop from reading as one.

At rest the rig draws exactly the rectangles in `assets/claude-code.svg`, so
`playing: false` gives back the plain mark — which is how the bar logo can be
the mascot without the bar ever twitching on its own. It waves when the pointer
is over it and hops when you click through to the launcher.

Where it shows up:

- **bar logo** — still on its own, waves on hover, hops on click
- **Claude Code splash** — waves once, then breathes; falls asleep after 45s
- **status row** — does curls while `Thinking…`, hops when the reply lands
- **desktop pets** — walks, dangles, lays down and sleeps; see below

To see all of them without installing anything:

```sh
qml mascot/preview.qml
```

## Desktop pets

Enable them in `~/.config/caelestia/shell.json`:

```json
"shimeji": {
    "enabled": true,
    "path": "root:/assets/shimeji/claude/",
    "count": 3,
    "autoHide": true
}
```

`autoHide` keeps them out of the way unless the workspace is empty or only has
floating windows — set it to `false` if you want them around all the time.

`shell/modules/shimeji/ShimejiSprite.qml` checks the configured `shimeji.path`:
when it points at `assets/shimeji/claude/` — the default above — it swaps
caelestia's flipbook `Image` for a live `ClaudeMascot` and drives it from the
same `currentAnim` state the physics loop already tracks, since that state
machine's names (`idle`, `walk`, `dangle`, `layDown`, `sleep`, `lookUp`) are
exactly the rig's own animation names. Point `shimeji.path` at any other sprite
set — Pusheen, something custom — and it falls back to the original `Image`
untouched, so the general-purpose mechanism still works for anyone who wants it.

`shimeji/claude/*.png` and `shimeji/generate.py` are what the pets looked like
before this: sixteen baked frames, generated rather than hand-drawn, redrawing
the mark's own geometry per pose. They stay in the repo as the reference the
rig's `walk`/`dangle`/`layDown`/`lookUp` timelines were built to match, and as
a fallback for anyone who points a config at them directly.

## Typing animation

The media widget plays whatever `paths.mediaGif` points at, so this needs no
patched QML:

```json
"paths": {
    "mediaGif": "root:/assets/claude-typing.gif"
}
```

`general.mediaGifSpeedAdjustment` (default `300`) divides the tracked BPM to get
the playback speed — lower it to make the mascot type faster.

The staging follows the mascot in Claude Code itself: side on rather than face
on, a darker band down its back, one visible eye with a step bitten out of the
front edge, and the laptop as a plain slab with the lid stepping away at 45°.
One paw does the work, dropping onto the keys and lifting again over four frames
while the body bobs. The delays are even on purpose — caelestia stretches them
to the beat, and uneven ones would fight it.

`mediagif/generate.py` draws it: the art is axis-aligned rectangles on an 8px
grid, so it goes straight into an indexed bitmap and out as a GIF from python3
alone — no SVG, no ImageMagick, and per-frame delays come for free if you ever
want them.

## Login screen

```sh
sudo ./sddm/install.sh
```

This is the one part of the repo that needs root — SDDM reads themes from
`/usr/share/sddm/themes` and its config from `/etc/sddm.conf.d`, and its greeter
runs as its own user before yours exists. The script installs the theme
alongside whatever you already have and drops a `20-claude.conf` that selects
it, so nothing existing is overwritten and reverting means deleting one file.

The theme derives from `matugen-minimal` (MIT), keeping its layout, blur and
cross-fade between the clock and the password prompt. What changes is
`Colors.qml` — the same values as `scheme/claude/main/dark.txt` — a centred
wallpaper, and the mascot.

`ClaudeMascot.qml` drops in unmodified because it only imports `QtQuick`: no
Quickshell, no caelestia services, nothing that exists only once you are logged
in. It idles above the clock, waves when you start typing, and flops onto its
side for a couple of seconds on a wrong password.

It sits outside both the clock and the auth module rather than inside either,
since those two cross-fade against each other and it has to stay up through the
switch — it just rides up slightly to make room.

To see it without logging out:

```sh
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/claude
```

## Notes

- The tab passes your prompt as its own argv entry rather than through a shell,
  so there is no command-injection surface.
- Responses arrive in one piece; there is no token streaming, so long answers
  sit on `Thinking…` for a while.
- Rendering covers fenced code blocks, inline code and bold. Everything else is
  shown literally.

## Licence

GPL-3.0-only, matching caelestia-shell — the patched QML files are derivative
works of it. The Claude and Claude Code marks are trademarks of Anthropic and
are included here for use with Anthropic's own tooling; they are not covered by
this licence.
