#!/bin/bash
set -e

# AppArmor 5 lets curl write only in home directories and /tmp, which broke devcontainer builds in
# rootless Docker.

source "$MANJIKAZE_DIR/lib/apparmor.sh"
allow_curl_writes
