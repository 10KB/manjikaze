#!/bin/bash
# Letting curl write outside home directories under AppArmor 5, and taking that back.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

export MANJIKAZE_DIR="$ROOT" APPARMOR_DIR="$TEST_TMP/apparmor.d"
LOCAL_CURL="$APPARMOR_DIR/local/curl"
RELOADS="$TEST_TMP/reloads"

stub() {
    printf '#!/bin/bash\n%s\n' "$2" > "$TEST_TMP/bin/$1"
    chmod +x "$TEST_TMP/bin/$1"
}

# sudo runs the command, so the files land in $APPARMOR_DIR.
stub sudo '"$@"'
stub aa-enabled 'exit 0'
stub apparmor_parser 'echo "$*" >> "$TEST_TMP/reloads"'

source "$ROOT/lib/common.sh"
source "$ROOT/lib/apparmor.sh"

reloads() {
    cat "$RELOADS" 2> /dev/null || true
}

# AppArmor 4: a local directory, but no curl profile yet.
mkdir -p "$APPARMOR_DIR/local"
run allow_curl_writes
[[ $exit_code -eq 0 ]] || fail "allows curl writes before AppArmor 5" "$(errors)"
[[ $(cat "$LOCAL_CURL") == "file rw /**," ]] || fail "writes the rule to local/curl" "$(cat "$LOCAL_CURL")"
[[ -z $(reloads) ]] || fail "loads no curl profile that AppArmor 4 doesn't have" "$(reloads)"
pass "AppArmor 4 gets the rule in local/curl, for the curl profile an update brings"

# AppArmor 5, after someone put the rule in by hand next to a rule of their own.
rm -rf "$APPARMOR_DIR"
mkdir -p "$APPARMOR_DIR/local"
touch "$APPARMOR_DIR/curl"
printf '/srv/** r,\nfile rw /**,\n' > "$LOCAL_CURL"
run allow_curl_writes
[[ $(cat "$LOCAL_CURL") == $'/srv/** r,\nfile rw /**,' ]] || fail "keeps local/curl as it is" "$(cat "$LOCAL_CURL")"
pass "A rule that is there already isn't added again"

echo '/srv/** r,' > "$LOCAL_CURL"
run allow_curl_writes
run allow_curl_writes
[[ $(cat "$LOCAL_CURL") == $'/srv/** r,\nfile rw /**,' ]] || fail "adds the rule once, after the local rule" "$(cat "$LOCAL_CURL")"
[[ $(reloads) == "-r $APPARMOR_DIR/curl" ]] || fail "reloads the curl profile once" "$(reloads)"
pass "AppArmor 5 reloads the curl profile with the rule, and keeps the local rules"

run restrict_curl_writes
[[ $(cat "$LOCAL_CURL") == '/srv/** r,' ]] || fail "removes only the rule" "$(cat "$LOCAL_CURL")"
[[ $(reloads | wc -l) -eq 2 ]] || fail "reloads the curl profile without the rule" "$(reloads)"

echo 'file rw /**,' > "$LOCAL_CURL"
run restrict_curl_writes
[[ ! -e $LOCAL_CURL ]] || fail "removes a local/curl that held only the rule" "$(cat "$LOCAL_CURL")"
pass "Restricting curl again removes the rule and keeps the local rules"
