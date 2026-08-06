#!/bin/bash
set -eu

# Homebrew's lib dir must stay OUT of LD_LIBRARY_PATH. Children inherit it, and
# brew's glib/gio look for the system bus under the brew prefix, so nmcli and
# upower fail with "Could not connect: No such file or directory". It also made
# quickshell itself load brew's glib/fontconfig/libstdc++. The only brew library
# actually needed is libaubio, linked here instead.
BREW_LIB=/home/linuxbrew/.linuxbrew/lib
mkdir -p "$HOME/.local/lib"
[ -e "$HOME/.local/lib/libaubio.so.5" ] || [ ! -e "$BREW_LIB/libaubio.so.5" ] || \
    ln -sfn "$BREW_LIB/libaubio.so.5" "$HOME/.local/lib/libaubio.so.5"

export PATH="$HOME/.local/opt/quickshell-0.3/bin:$HOME/.local/bin:/opt/tailscale:/usr/bin:/bin:/home/linuxbrew/.linuxbrew/bin"
export LD_LIBRARY_PATH="$HOME/.local/opt/quickshell-0.3/lib:$HOME/.local/lib"
export QML2_IMPORT_PATH="$HOME/.local/opt/quickshell-0.3/lib/qt6/qml:$HOME/.local/lib/qt6/qml"
export CAELESTIA_LIB_DIR="$HOME/.local/lib/caelestia"
export DISPLAY="${DISPLAY:-:0}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
export XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-wayland}"
# Qt resolves the icon theme through its KDE platform theme; without this every
# themed icon (app icons, image-missing) fails to load and renders as the
# magenta/black "missing texture" checkerboard.
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-KDE}"
export QS_NO_RELOAD_POPUP=1
export QSG_RENDER_LOOP="${QSG_RENDER_LOOP:-threaded}"

exec stdbuf -oL -eL "$HOME/.local/opt/quickshell-0.3/bin/quickshell" -n -p "$HOME/.config/quickshell/caelestia/lite.qml"
