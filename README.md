# Caelestia SteamOS dots

A self-contained Caelestia/Quickshell desktop layer for SteamOS KDE. It keeps KDE available as a fallback, hides KDE panels only while Caelestia is healthy, and restores them if the shell exits.

## Install

The repository is a stow package inside `linux/caelestia-steamos-dots`:

```sh
stow -d linux -t "$HOME" caelestia-steamos-dots
./install-caelestia.sh
```

`install-caelestia.sh` installs the bundled Quickshell runtime, Caelestia QML plugins, fonts, user watchdog, and supporting libraries. It is user-scoped and does not modify the SteamOS image. Existing Caelestia files are backed up under `~/.local/state/caelestia-backups/`.

After installation, the user watchdog owns startup. It starts the shell, hides KDE panels while the shell is running, and restores Plasma panels when the shell is unavailable. The shell's input mask leaves normal workspace windows draggable and resizable when no drawer is open.

## Runtime requirements

SteamOS KDE with `upower`, NetworkManager's `nmcli`, Qt 6 `qdbus`, and fontconfig. Tailscale is optional; its indicator appears only when Tailscale is installed and authenticated.

## Development checks

Run the shell entry point after changes:

```sh
timeout 15s "$HOME/.local/bin/caelestia-autostart.sh"
```

The timeout is expected. Confirm the output contains `Configuration Loaded` and no QML crash. Check the live process and watchdog with `pgrep -x quickshell` and `systemctl --user is-active caelestia-watchdog.service`.
