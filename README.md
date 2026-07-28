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
the dashboard tab icon, in the tab header and splash, as a spinner while
Claude is thinking, and in the wallpaper.

**Desktop pets** — the Claude Code creature as a shimeji, redrawn in each pose
caelestia's shimeji player asks for, so it wanders along the bottom of your
screen.

![Shimeji poses: idle, two walk frames, look up, sleep, lay down, dangle, eat](docs/shimeji.png)

**Typing animation** — the mascot at a laptop, replacing the bongocat under the
media player. It plays while music does, and caelestia scales its speed by the
tracked BPM, so it types along to the beat.

![Four typing frames: both paws up, left down, both up, right down](docs/typing.png)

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
| `wallpaper/generate.py` | regenerates the marks and wallpaper |
| `config/shell.json.example` | a `~/.config/caelestia/shell.json` to crib from |

Four QML files are touched. `ClaudeTab.qml` is new; `Content.qml` registers the
tab, `Tabs.qml` gains an optional image icon so the tab can use the spark
instead of a material glyph, and `OsIcon.qml` swaps the distro logo in the bar
for the Claude Code mark.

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

The sprites are generated, not hand-drawn: `shimeji/generate.py` redraws the
mark's own geometry per pose, so tweaking a leg lift or an eye shape is an edit
to a table rather than to sixteen images.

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
