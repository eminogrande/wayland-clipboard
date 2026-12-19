# Clipboard access for command line tools (wl-copy/wl-paste, xclip, xsel).
#
# The desktop session belongs to user em: Wayland socket wayland-1 under
# /run/user/1000 and Xwayland on :0. Terminal programs started outside the
# graphical session (su -, sudo -i, tmux panes) lose these variables, so
# kimi-code and other CLI tools cannot reach the clipboard.
#
# Only fill in what is missing, only for root and em, and never for SSH
# sessions, where the clipboard belongs to the remote side.

case "$(id -un)" in
    root | em) ;;
    *) return 0 ;;
esac

# SSH sessions keep the remote environment.
[ -n "${SSH_CONNECTION:-}" ] && return 0
[ -n "${SSH_CLIENT:-}" ] && return 0

if [ -z "${XDG_RUNTIME_DIR:-}" ] && [ -d /run/user/1000 ]; then
    XDG_RUNTIME_DIR=/run/user/1000
    export XDG_RUNTIME_DIR
fi

if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -S "${XDG_RUNTIME_DIR:-/run/user/1000}/wayland-1" ]; then
    WAYLAND_DISPLAY=wayland-1
    export WAYLAND_DISPLAY
fi

# Xwayland only accepts connections from em, so root gets no DISPLAY.
if [ "$(id -un)" = em ] && [ -z "${DISPLAY:-}" ] && [ -S /tmp/.X11-unix/X0 ]; then
    DISPLAY=:0
    export DISPLAY
fi
