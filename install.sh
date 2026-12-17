#!/usr/bin/env bash
# Re-apply the Wayland clipboard setup after a reinstall or on a second machine.
# Idempotent: every step is skipped when it is already in place.
set -euo pipefail

here="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
bin="${HOME}/.local/bin"
mkdir -p "$bin"

# 1. Scripts on PATH, linked to this folder so there is one copy to maintain.
for f in xclip xsel wayland-display; do
  ln -sfn "$here/$f" "$bin/$f"
done

# 2. tmux: pass the compositor variables into new panes and allow OSC 52 copy.
conf="${HOME}/.tmux.conf"
touch "$conf"
if ! grep -q 'WAYLAND_DISPLAY' "$conf"; then
  cat >>"$conf" <<'EOF'

# Wayland clipboard access (wayland-clipboard)
set -g update-environment "DISPLAY WAYLAND_DISPLAY XDG_SESSION_TYPE XDG_RUNTIME_DIR XAUTHORITY SSH_AUTH_SOCK SSH_CONNECTION KRB5CCNAME WINDOWID"
set -ga terminal-features "foot:clipboard"
EOF
fi

# 3. Login shells started outside the compositor still find a live Wayland socket.
profile="${HOME}/.profile"
touch "$profile"
if ! grep -q 'wayland-display' "$profile"; then
  cat >>"$profile" <<'EOF'

# The tmux server runs under systemd and has no compositor environment, so
# programs started in tmux need a live Wayland socket for clipboard access.
if [ -z "${WAYLAND_DISPLAY:-}" ] || ! wayland-display --check "$WAYLAND_DISPLAY" 2>/dev/null; then
    _wl="$(wayland-display 2>/dev/null)" && export WAYLAND_DISPLAY="$_wl"
    unset _wl
fi
EOF
fi

# 4. sway: put screenshots on the clipboard as image/png.
sway_conf="${HOME}/.config/sway/config"
if [ -f "$sway_conf" ] && ! grep -q 'wl-copy --type image/png' "$sway_conf"; then
  sed -i \
    -e 's|wl-copy < "$f"|wl-copy --type image/png < "$f"|' \
    -e 's#grim -g "$(slurp)" - | wl-copy$#grim -g "$(slurp)" - | wl-copy --type image/png#' \
    "$sway_conf"
fi

# 5. Apply to what is running now.
if command -v tmux >/dev/null 2>&1 && tmux has-session 2>/dev/null; then
  tmux source-file "$conf"
  wl="$("$bin/wayland-display" 2>/dev/null || true)"
  if [ -n "$wl" ]; then
    tmux set-environment -g WAYLAND_DISPLAY "$wl"
    tmux set-environment -g XDG_SESSION_TYPE wayland
  fi
fi

sock="$(ls "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/sway-ipc.*.sock 2>/dev/null | head -n 1 || true)"
if [ -n "$sock" ] && command -v swaymsg >/dev/null 2>&1; then
  SWAYSOCK="$sock" swaymsg reload >/dev/null
fi

echo "wayland-clipboard: applied"
