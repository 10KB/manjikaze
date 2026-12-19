#!/bin/bash
set -e

# The top bar and quick settings are now built from Manjikaze's defaults and the extensions in bar.d,
# so updates reach them and packages can add modules and buttons. A rebuild runs at login and
# whenever an extension changes.

if [[ ! -f $HOME/.config/waybar/config.jsonc && ! -f $HOME/.config/swaync/config.json ]]; then
    status "The Hyprland desktop is not configured, skipping."
    return 0
fi

source "$MANJIKAZE_DIR/app/installations/optional/hyprland.sh"

status "Building the top bar and quick settings from the bar.d extensions..."
hyprland_build_bar
hyprland_deploy_units

if [[ $XDG_CURRENT_DESKTOP == *Hyprland* ]]; then
    systemctl --user start manjikaze-hypr-bar.path || true
fi
