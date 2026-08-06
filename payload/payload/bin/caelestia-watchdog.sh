#!/bin/sh
set -u

# Supervises the Caelestia shell and owns the KDE fallback.
#
# Contract: KDE panel visible when quickshell is absent, gone when it is healthy.
#
# This manages plasmashell, not panels. The previous version drove
# `panelById(id).visible = false`, which is a silent no-op on Plasma 6 -- that
# property does not exist, so the panel stayed mapped and kept reserving 44px
# forever. Stopping the plasmashell user unit unmaps the panel and KWin drops the
# strut with it (verified: MaximizeArea 44,0 1236x740 with plasmashell up,
# 0,0 1280x740 with it stopped). It also needs no mutation of
# plasma-org.kde.plasma.desktop-appletsrc, so the panel backups are never touched
# -- they are left on disk untouched as a safety net.

STATE_DIR="$HOME/.local/state/caelestia"
STATE_FILE="$STATE_DIR/watchdog-state"
SHELL_LOG=/tmp/caelestia-watchdog-shell.log
PLASMA_UNIT=plasma-plasmashell.service

# Grace period before falling back to the KDE panel. At login KWin is up well
# before quickshell finishes loading, so without this the panel is shown and then
# yanked away a second later -- an awkward overlap of both shells. It also stops
# the panel flickering in during the shell's own restarts.
FALLBACK_GRACE=15

mkdir -p "$STATE_DIR"
state=$(cat "$STATE_FILE" 2>/dev/null || printf '%s' unknown)
last_attempt=0
absent_since=0

set_state() {
    state=$1
    printf '%s\n' "$1" >"$STATE_FILE"
}

while :; do
    # Desktop mode only. In Game Mode the compositor is gamescope, not KWin:
    # quickshell is legitimately absent there, and without this gate the loop
    # would start plasmashell and respawn the shell every 30s while gaming.
    if ! pgrep -x kwin_wayland >/dev/null 2>&1; then
        sleep 20
        continue
    fi

    # Compare against REALITY, not against the remembered state. Keying the action
    # off a persisted state was wrong across a reboot: the file still said "shell"
    # from the previous session, so the shell==running branch saw no transition and
    # never stopped the plasmashell that KDE had just started -- both shells on
    # screen at once. pgrep is cheap; systemctl is only invoked on a real mismatch,
    # so this still does not spawn anything per tick in the steady state.
    plasma_up=false
    pgrep -x plasmashell >/dev/null 2>&1 && plasma_up=true

    if pgrep -x quickshell >/dev/null 2>&1; then
        absent_since=0
        if [ "$plasma_up" = true ]; then
            systemctl --user stop "$PLASMA_UNIT" >/dev/null 2>&1
        fi
        [ "$state" != shell ] && set_state shell
    else
        now=$(date +%s)
        [ "$absent_since" -eq 0 ] && absent_since=$now
        # Only surface the KDE panel once the shell has had FALLBACK_GRACE to appear.
        if [ "$plasma_up" != true ] && [ "$((now - absent_since))" -ge "$FALLBACK_GRACE" ]; then
            systemctl --user start "$PLASMA_UNIT" >/dev/null 2>&1
            set_state fallback
        fi
        if [ "$((now - last_attempt))" -ge 30 ]; then
            nohup "$HOME/.local/bin/caelestia-autostart.sh" >>"$SHELL_LOG" 2>&1 </dev/null &
            last_attempt=$now
        fi
    fi

    sleep 5
done
