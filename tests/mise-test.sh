#!/bin/bash
# Manjikaze's defaults for mise: the versions of Node.js, Python and Yarn.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

MANJIKAZE_DIR="$ROOT"
source "$ROOT/lib/common.sh"

# mise is installed, pipx isn't.
cat > "$TEST_TMP/bin/pacman" << 'EOF'
#!/bin/bash
[[ "$*" == "-Qi mise" ]]
EOF
cat > "$TEST_TMP/bin/mise" << 'EOF'
#!/bin/bash
echo "mise $*${MISE_MINIMUM_RELEASE_AGE:+ (age $MISE_MINIMUM_RELEASE_AGE)}" >> "$TEST_TMP/mise.calls"
EOF
chmod +x "$TEST_TMP/bin/pacman" "$TEST_TMP/bin/mise"

printf 'plugins=(git)\n' > "$HOME/.zshrc"
source "$ROOT/app/installations/essential/mise.sh"
run install
[[ $exit_code -eq 0 ]] || fail "installing mise succeeds" "$(errors)"
cmp -s "$ROOT/configs/mise.toml" "$HOME/.config/mise/conf.d/manjikaze.toml" ||
    fail "Manjikaze's defaults go into a file of their own" "$(ls -R "$HOME/.config/mise" 2>&1)"
[[ ! -e $HOME/.config/mise/config.toml ]] ||
    fail "your own config.toml gets no versions that would go before Manjikaze's" "$(cat "$HOME/.config/mise/config.toml")"
grep -qx "mise install node python yarn (age 24h)" "$TEST_TMP/mise.calls" ||
    fail "mise installs the Node.js, Python and Yarn of the defaults" "$(cat "$TEST_TMP/mise.calls")"
! grep -q "^mise exec" "$TEST_TMP/mise.calls" ||
    fail "nothing is installed into one Node.js or Python version" "$(cat "$TEST_TMP/mise.calls")"
grep -q "pacman -S python-pipx" "$TEST_TMP/sudo.calls" ||
    fail "pipx comes with the system's Python" "$(cat "$TEST_TMP/sudo.calls")"
pass "a new installation gets Manjikaze's versions from a file of their own"
