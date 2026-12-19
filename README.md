# wayland-clipboard

Make the X11 clipboard tools `xclip` and `xsel` work on a Wayland desktop, and
make screenshots land on the clipboard as `image/png`.

The problem: programs started from a terminal multiplexer or from a service
manager often inherit an environment without `WAYLAND_DISPLAY`. They call
`xclip`, `xclip` fails, and the clipboard looks broken. These shims find a live
Wayland socket themselves and map the X11 command-line onto `wl-clipboard`.

## Files

| File | Purpose |
| --- | --- |
| `wayland-display` | Prints the name of a Wayland socket in `XDG_RUNTIME_DIR` that accepts connections. `--check NAME` exits 0 when that socket is live. |
| `xclip` | `xclip` replacement. Maps `-selection`, `-t`, `-i`, `-o` onto `wl-copy` / `wl-paste`. |
| `xsel` | `xsel` replacement. Maps `-b`, `-p`, `-i`, `-o`, `-c`, `-a` onto `wl-copy` / `wl-paste`. |
| `install.sh` | Idempotent setup: links the scripts into `~/.local/bin`, configures tmux and `~/.profile`, patches the sway screenshot binding, reloads. |
| `profile-clipboard-display.sh` | Installed as `/etc/profile.d/clipboard-display.sh`: fills in `WAYLAND_DISPLAY`/`DISPLAY` for root and `em` when a terminal was started outside the graphical session, never for SSH sessions. |

## Requirements

- `wl-clipboard` (`wl-copy`, `wl-paste`)
- `python3` (used by `wayland-display`)
- `tmux`, if you use it
- The real `xclip` package, if you want the X11 half of the screenshot binding
  below. A Wayland session may still have `Xwayland` running; the sway binding
  writes to both the Wayland and the X11 clipboard.

## Install

```sh
./install.sh
```

It is safe to run again: every step is skipped when it is already in place.

What it changes:

1. Symlinks `xclip`, `xsel` and `wayland-display` into `~/.local/bin`, pointing
   back at this folder, so there is one copy to maintain.
2. Appends to `~/.tmux.conf`: pass `WAYLAND_DISPLAY` and friends into new panes
   (`update-environment`) and allow OSC 52 clipboard copy for `foot`.
3. Appends to `~/.profile`: if `WAYLAND_DISPLAY` is unset or dead, set it from
   `wayland-display`. This covers shells started outside the compositor.
4. Patches `~/.config/sway/config` so `Print` and `Shift+Print` call
   `wl-copy --type image/png`. Without the explicit MIME type the screenshot
   goes onto the clipboard as text and cannot be pasted as an image.
5. Reloads tmux and sway, so the change applies without a logout.

After installing, restart any long-running terminal program that was started
before the install. It captured its environment at start-up and will not see
the new `WAYLAND_DISPLAY`.

## Usage

```sh
echo hello | xclip -selection clipboard      # copy to the clipboard
xclip -selection clipboard -o                # paste
printf 'a.png' | xclip -selection clipboard -t image/png   # copy an image
xsel -b -o                                   # same, xsel syntax
wayland-display                              # e.g. wayland-1
```

## Tested on

Debian 13 (trixie), sway 1.10.1, foot 1.21.0, tmux 3.5a, wl-clipboard 2.2.1,
with Xwayland present. Round-trip of a 518,701-byte PNG through both
`wl-paste --type image/png` and `xclip -selection clipboard -t image/png -o`
returned the same byte count.

Pasting a screenshot image into a terminal program with `Ctrl+V` is
UNVERIFIED. The clipboard carries the image with the right MIME type; whether a
given program accepts an image paste is up to that program.

## Uninstall

```sh
rm ~/.local/bin/xclip ~/.local/bin/xsel ~/.local/bin/wayland-display
```

Then remove the two blocks `install.sh` added to `~/.tmux.conf` and
`~/.profile`, and revert the `--type image/png` edits in the sway config.
