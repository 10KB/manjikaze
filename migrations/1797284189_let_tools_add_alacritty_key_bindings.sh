#!/bin/bash
set -e

# Tools such as Claude Code's /terminal-setup append a [[keyboard.bindings]] table to the Alacritty config.
# Next to the inline `bindings = [...]` that Manjikaze used to install, that is a duplicate key and Alacritty
# refuses the whole config.

ALACRITTY_CONFIG="$HOME/.config/alacritty/alacritty.toml"
INLINE_BINDING='{ key = "F11", action = "ToggleFullscreen" }'

if [ ! -f "$ALACRITTY_CONFIG" ] || ! grep -qxF "$INLINE_BINDING" "$ALACRITTY_CONFIG"; then
    status "Alacritty has no inline Manjikaze key bindings, skipping."
    return 0
fi

status "Rewriting the Alacritty key bindings so other tools can add theirs..."
sed -i '/^\[keyboard\]$/{N;N;N;s/^\[keyboard\]\nbindings = \[\n{ key = "F11", action = "ToggleFullscreen" }\n\]$/[[keyboard.bindings]]\nkey = "F11"\naction = "ToggleFullscreen"/}' "$ALACRITTY_CONFIG"

if grep -qxF "$INLINE_BINDING" "$ALACRITTY_CONFIG"; then
    status "The Alacritty key bindings were changed by hand, leaving $ALACRITTY_CONFIG as it is."
fi
