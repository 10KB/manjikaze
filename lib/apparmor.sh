#!/bin/bash
# AppArmor 5 confines curl: it may write only in home directories and /tmp. Rootless Docker can't
# give a container a profile of its own, so curl in a container runs under this one, and a
# devcontainer build that downloads to /usr/local fails. A rule in the profile's local file lets
# curl write anywhere. The profile still keeps curl out of SSH and GnuPG keys and AWS credentials.

APPARMOR_DIR="${APPARMOR_DIR:-/etc/apparmor.d}"
CURL_WRITE_RULE="file rw /**,"

curl_writes_allowed() {
    grep -qxF "$CURL_WRITE_RULE" "$APPARMOR_DIR/local/curl" 2> /dev/null
}

# AppArmor 4 has no curl profile. It reads the local file once an update brings the profile.
reload_curl_profile() {
    if [[ -f "$APPARMOR_DIR/curl" ]] && aa-enabled -q 2> /dev/null; then
        sudo apparmor_parser -r "$APPARMOR_DIR/curl"
    fi
}

allow_curl_writes() {
    if curl_writes_allowed; then
        status "curl may write outside home directories already."
        return 0
    fi

    status "Letting curl write outside home directories under AppArmor..."
    sudo mkdir -p "$APPARMOR_DIR/local"
    echo "$CURL_WRITE_RULE" | sudo tee -a "$APPARMOR_DIR/local/curl" > /dev/null
    reload_curl_profile
}

# Other rules in the local file stay.
restrict_curl_writes() {
    if ! curl_writes_allowed; then
        return 0
    fi

    local rules
    rules=$(grep -vxF "$CURL_WRITE_RULE" "$APPARMOR_DIR/local/curl" || true)
    if [[ -z $rules ]]; then
        sudo rm "$APPARMOR_DIR/local/curl"
    else
        printf '%s\n' "$rules" | sudo tee "$APPARMOR_DIR/local/curl" > /dev/null
    fi
    reload_curl_profile
    status "curl may write only in home directories and /tmp again."
}
