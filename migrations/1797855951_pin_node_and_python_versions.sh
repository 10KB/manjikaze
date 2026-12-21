#!/bin/bash
set -e

# Node.js and Python followed "lts" and "latest" from ~/.config/mise/config.toml, so a new major
# arrived whenever mise moved those aliases, also in projects that pin Node.js in .nvmrc. Yarn,
# SVGO and pipx were installed into one Node.js or Python version, and each newer version came
# without them. Manjikaze's defaults now live in a file of their own, and those tools no longer
# depend on the Node.js or Python version.

if ! command -v mise &> /dev/null; then
    return 0
fi

install_package "python-pipx"

# Manjikaze wrote these two lines into your config.toml, which goes before its own defaults.
# Versions you chose yourself stay.
mise_config="$HOME/.config/mise/config.toml"
if [[ -f $mise_config ]]; then
    sed -i -E '/^(node = "lts"|python = "latest")$/d' "$mise_config"
fi

install_mise_defaults
readarray -t tools < <(mise_default_tools)
if ! managed_mise install "${tools[@]}"; then
    status "Failed to install Node.js, Python and Yarn with mise."
    return 1
fi

if compgen -G "$HOME/.local/share/mise/installs/node/*/bin/svgo" > /dev/null; then
    install_mise_tool svgo
fi
