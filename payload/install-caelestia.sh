#!/bin/sh
set -eu

# Rebuild the Caelestia desktop layer from a bundle exported with --export.
# The bundle is intentionally user-scoped; it does not modify the SteamOS image.

SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
HOME_DIR=${HOME:?HOME is required}
CONFIG_DIR="$HOME_DIR/.config"
DATA_DIR="$HOME_DIR/.local/share"
BIN_DIR="$HOME_DIR/.local/bin"
OPT_DIR="$HOME_DIR/.local/opt"
LIB_DIR="$HOME_DIR/.local/lib"
FONT_DIR="$DATA_DIR/fonts"
STAMP=$(date +%Y%m%d-%H%M%S)

die() { printf '%s\n' "bootstrap: $*" >&2; exit 1; }
need_file() { [ -f "$1" ] || die "bundle payload missing: $1"; }

export_bundle() {
    out=${1:-"$SELF_DIR/caelestia-desktop-bundle"}
    mkdir -p "$out/payload/config" "$out/payload/bin" "$out/payload/opt" "$out/payload/fonts"
    cp -a "$CONFIG_DIR/quickshell/caelestia" "$out/payload/config/"
    for f in "$CONFIG_DIR/kdeglobals" "$CONFIG_DIR/kwinrc"; do
        [ -f "$f" ] && cp -a "$f" "$out/payload/config/"
    done
    cp -a "$BIN_DIR/caelestia-autostart.sh" "$out/payload/bin/"
    [ -f "$BIN_DIR/caelestia-keyd" ] && cp -a "$BIN_DIR/caelestia-keyd" "$out/payload/bin/"
    [ -f "$BIN_DIR/caelestia-watchdog.sh" ] && cp -a "$BIN_DIR/caelestia-watchdog.sh" "$out/payload/bin/"
    [ -f "$HOME_DIR/.config/systemd/user/caelestia-watchdog.service" ] && cp -a "$HOME_DIR/.config/systemd/user/caelestia-watchdog.service" "$out/payload/"
    cp -a "$OPT_DIR/quickshell-0.3" "$out/payload/opt/"
    # The Caelestia C++ QML plugins and their private libs live in ~/.local/lib and were
    # never exported -- a clean install had no plugins and the shell could not start at all.
    mkdir -p "$out/payload/lib/qt6/qml"
    cp -a "$LIB_DIR/qt6/qml/Caelestia" "$out/payload/lib/qt6/qml/"
    [ -d "$LIB_DIR/qt6/qml/M3Shapes" ] && cp -a "$LIB_DIR/qt6/qml/M3Shapes" "$out/payload/lib/qt6/qml/"
    [ -d "$LIB_DIR/caelestia" ] && cp -a "$LIB_DIR/caelestia" "$out/payload/lib/"
    # Real files, not symlinks into the Homebrew prefix. Both have had their RPATH/RUNPATH
    # repointed at /usr/lib so nothing here depends on Homebrew existing.
    for f in libaubio.so.5 libcava.so.1.0.0 libcava.so.1 libcava.so; do
        [ -e "$LIB_DIR/$f" ] && cp -a "$LIB_DIR/$f" "$out/payload/lib/"
    done
    for f in "$FONT_DIR/Inter-4.1" "$FONT_DIR/MaterialIconsRound-Regular.otf"; do
        [ -e "$f" ] && cp -a "$f" "$out/payload/fonts/"
    done
    cp -a "$0" "$out/install-caelestia.sh"
    cat > "$out/runtime-packages.txt" <<'EOF'
# SteamOS base/runtime requirements (normally already present)
upower
networkmanager (nmcli)
qt6-declarative / qdbus6
fontconfig (fc-cache)

# Bundled in this export
quickshell 0.3
Inter 4.1
Material Icons Round

# Optional external integration
tailscale
EOF
    chmod 755 "$out/install-caelestia.sh"
    printf '%s\n' "Exported bundle: $out"
}

install_bundle() {
    root=${1:-"$SELF_DIR/caelestia-desktop-bundle"}
    payload="$root/payload"
    need_file "$payload/bin/caelestia-autostart.sh"
    need_file "$payload/opt/quickshell-0.3/bin/quickshell"

    backup="$HOME_DIR/.local/state/caelestia-backups/$STAMP"
    mkdir -p "$backup" "$CONFIG_DIR/autostart" "$BIN_DIR" "$OPT_DIR" "$LIB_DIR" "$FONT_DIR"
    for f in "$CONFIG_DIR/quickshell/caelestia" "$CONFIG_DIR/autostart/caelestia-lite.desktop" \
             "$CONFIG_DIR/autostart/disable-kde-panels.desktop" "$BIN_DIR/caelestia-autostart.sh"; do
        [ -e "$f" ] && cp -a "$f" "$backup/"
    done

    mkdir -p "$CONFIG_DIR/quickshell"
    cp -a "$payload/config/caelestia" "$CONFIG_DIR/quickshell/"
    for f in kdeglobals kwinrc; do
        [ -f "$payload/config/$f" ] && cp -a "$payload/config/$f" "$CONFIG_DIR/"
    done
    # No autostart .desktop entries: the systemd user unit is the sole owner of
    # shell startup. Shipping both raced two watchdog loops against each other.
    cp -a "$payload/bin/caelestia-autostart.sh" "$BIN_DIR/"
    [ -f "$payload/bin/caelestia-keyd" ] && cp -a "$payload/bin/caelestia-keyd" "$BIN_DIR/"
    [ -f "$payload/bin/caelestia-watchdog.sh" ] && cp -a "$payload/bin/caelestia-watchdog.sh" "$BIN_DIR/"
    if [ -f "$payload/caelestia-watchdog.service" ]; then
        mkdir -p "$HOME_DIR/.config/systemd/user"
        cp -a "$payload/caelestia-watchdog.service" "$HOME_DIR/.config/systemd/user/"
        systemctl --user daemon-reload >/dev/null 2>&1 || true
        systemctl --user enable --now caelestia-watchdog.service >/dev/null 2>&1 || true
    fi
    cp -a "$payload/opt/quickshell-0.3" "$OPT_DIR/"
    # C++ QML plugins + their private libs. Without these the shell does not start.
    if [ -d "$payload/lib" ]; then
        mkdir -p "$LIB_DIR/qt6/qml"
        [ -d "$payload/lib/qt6/qml" ] && cp -a "$payload/lib/qt6/qml/." "$LIB_DIR/qt6/qml/"
        [ -d "$payload/lib/caelestia" ] && cp -a "$payload/lib/caelestia" "$LIB_DIR/"
        for f in "$payload/lib"/*.so*; do
            [ -e "$f" ] && cp -a "$f" "$LIB_DIR/"
        done
    fi
    cp -a "$payload/fonts/." "$FONT_DIR/"
    chmod 755 "$BIN_DIR/caelestia-autostart.sh" "$BIN_DIR/caelestia-keyd" "$BIN_DIR/caelestia-watchdog.sh" 2>/dev/null || true

    command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true
    command -v upower >/dev/null 2>&1 || printf '%s\n' 'warning: upower is missing; battery UI will not work'
    command -v nmcli >/dev/null 2>&1 || printf '%s\n' 'warning: nmcli is missing; network UI will not work'
    systemctl --user list-unit-files plasma-plasmashell.service >/dev/null 2>&1 || printf '%s\n' 'warning: plasma-plasmashell.service not found; KDE fallback will not work'
    [ -x /opt/tailscale/tailscale ] || printf '%s\n' 'warning: Tailscale is not installed/authenticated; VPN indicator will stay absent'
    if command -v brew >/dev/null 2>&1; then
        brew list fontconfig >/dev/null 2>&1 || brew install fontconfig >/dev/null
    else
        printf '%s\n' 'info: Homebrew not found; skipped optional fontconfig install'
    fi

    pkill -TERM -f "$OPT_DIR/quickshell-0.3/bin/quickshell" 2>/dev/null || true
    setsid -f "$BIN_DIR/caelestia-autostart.sh" >/tmp/caelestia-bootstrap.log 2>&1
    printf '%s\n' "Installed Caelestia. Backup: $backup"
}

case "${1:-install}" in
    --export) export_bundle "${2:-}" ;;
    --install|install) install_bundle "${2:-}" ;;
    *) die "usage: $0 [--export DIR | --install DIR]" ;;
esac
