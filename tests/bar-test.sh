#!/bin/bash
# manjikaze-hypr-bar: the top bar and quick settings built from the defaults and the bar.d extensions.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

BAR="$ROOT/bin/hypr/manjikaze-hypr-bar"

# Waybar and swaync are "running": their reloads are recorded in $TEST_TMP/<command>.calls.
for command in pkill swaync-client notify-send; do
    printf '#!/bin/bash\necho "$*" >> "$TEST_TMP/%s.calls"\n' "$command" > "$TEST_TMP/bin/$command"
done
printf '#!/bin/bash\nexit 0\n' > "$TEST_TMP/bin/pgrep"
chmod +x "$TEST_TMP/bin/"*

# Every scenario starts with a home and package directory of its own, inside $TEST_TMP.
scenario=0
fresh() {
    scenario=$((scenario + 1))
    export HOME="$TEST_TMP/home-$scenario"
    export XDG_DATA_DIRS="$TEST_TMP/share-$scenario"
    USER_DIR="$HOME/.config/manjikaze/bar.d"
    PACKAGE_DIR="$XDG_DATA_DIRS/manjikaze/bar.d"
    WAYBAR="$HOME/.config/waybar/config.jsonc"
    WAYBAR_STYLE="$HOME/.config/waybar/style.css"
    SWAYNC="$HOME/.config/swaync/config.json"
    mkdir -p "$USER_DIR" "$PACKAGE_DIR"
    rm -f "$TEST_TMP"/pkill.calls "$TEST_TMP"/swaync-client.calls "$TEST_TMP"/notify-send.calls
}

json() {
    sed -E '/^[[:space:]]*\/\//d' "$1" | jq -S "${2:-.}"
}

bar() {
    json "$WAYBAR" "$1"
}

quick_settings() {
    jq -c '[.["widget-config"]["buttons-grid"].actions[].label]' "$SWAYNC"
}

fresh
run "$BAR" build
[[ $exit_code -eq 0 ]] || fail "the build succeeds without extensions" "$(errors)"
[[ $(json "$WAYBAR") == "$(json "$ROOT/configs/waybar/config.jsonc")" ]] || fail "the bar is Manjikaze's default"
[[ $(jq -S . "$SWAYNC") == "$(jq -S . "$ROOT/configs/swaync/config.json")" ]] || fail "quick settings are Manjikaze's default"
grep -qF "$(head -n 1 "$ROOT/configs/waybar/style.css")" "$WAYBAR_STYLE" || fail "the style holds Manjikaze's style"
pass "without extensions the bar and quick settings are Manjikaze's defaults"

fresh
cat > "$USER_DIR/headset.json" << 'EOF'
{
  "description": "Headset mode",
  "waybar": {
    "config": {"custom/headset": {"exec": "headset waybar", "return-type": "json"}, "clock": {"format": "{:%H:%M}"}},
    "place": {"custom/headset": "group/system before pulseaudio"},
    "remove": ["battery"]
  },
  "swaync": {
    "quick-settings": [
      {"label": "Headset", "type": "toggle", "command": "headset toggle", "update-command": "headset status"},
      {"label": "Mixer", "command": "pavucontrol"}
    ]
  }
}
EOF
echo '#custom-headset { color: red; }' > "$USER_DIR/headset.waybar.css"
run "$BAR" build
[[ $exit_code -eq 0 && -z $(errors) ]] || fail "the build applies the extension without warnings" "$(errors)"
modules=$(bar '.["group/system"].modules | join(" ")')
[[ $modules == '"custom/keyboard custom/stay-awake network bluetooth custom/headset pulseaudio custom/notifications"' ]] ||
    fail "the module sits before pulseaudio and battery is gone" "$modules"
[[ $(bar '.["custom/headset"].exec') == '"headset waybar"' ]] || fail "the module has its configuration"
[[ $(bar '.clock | [.format, ."on-click"] | join(" ")') == '"{:%H:%M} manjikaze-hypr-calendar"' ]] ||
    fail "a change to a default module keeps its other settings" "$(bar .clock)"
[[ $(tail -n 1 "$WAYBAR_STYLE") == '#custom-headset { color: red; }' ]] || fail "the extension's style follows Manjikaze's"
pass "an extension adds a module next to another, changes and removes defaults, and adds its style"

[[ $(quick_settings) == '["󰖩  Wi-Fi","󰂯  Bluetooth","󰍬  Mic","󰅶  Stay awake","Headset","Mixer","󰦝  VPN","󰒓  Settings","  Lock","󰐥  Power"]' ]] ||
    fail "the toggle follows the last toggle and the button follows the toggle" "$(quick_settings)"
[[ $(jq '.["widget-config"]["buttons-grid"]["buttons-per-row"]' "$SWAYNC") == 4 ]] || fail "ten buttons keep four per row"
pass "an extension's toggle follows the last toggle, its other buttons follow that"

jq '.swaync["quick-settings"] |= .[:1]' "$USER_DIR/headset.json" > "$TEST_TMP/headset.json"
mv "$TEST_TMP/headset.json" "$USER_DIR/headset.json"
run "$BAR" build
[[ $(jq '.["widget-config"]["buttons-grid"]["buttons-per-row"]' "$SWAYNC") == 3 ]] ||
    fail "nine buttons go three per row" "$(jq '.["widget-config"]["buttons-grid"]' "$SWAYNC")"
pass "the quick settings use one button less per row when the last row would hold a single button"

fresh
cat > "$PACKAGE_DIR/approvals.json" << 'EOF'
{"waybar": {"config": {"custom/approvals": {"exec": "approvals waybar"}}, "place": {"custom/approvals": "modules-right after privacy"}}}
EOF
cat > "$PACKAGE_DIR/zz-tool.json" << 'EOF'
{"waybar": {"config": {"custom/tool": {"exec": "tool"}}, "place": {"custom/tool": "modules-left"}}}
EOF
echo '{"waybar": {"config": {"custom/approvals": {"interval": 5}}}}' > "$USER_DIR/10-mine.json"
echo '{}' > "$USER_DIR/zz-tool.json"
run "$BAR" build
[[ $(bar '.["modules-right"] | join(" ")') == '"custom/recording privacy custom/approvals tray group/system"' ]] ||
    fail "the package's module is placed" "$(bar '.["modules-right"]')"
[[ $(bar '.["custom/approvals"] | [.exec, .interval] | join(" ")') == '"approvals waybar 5"' ]] ||
    fail "your extension changes the package's module, though its name sorts first" "$(bar '.["custom/approvals"]')"
[[ $(bar '.["modules-left"] | index("custom/tool")') == null ]] || fail "your empty extension turns off the package's one with that name"
run "$BAR" list
[[ $(output | cut -d' ' -f1 | paste -sd' ') == "approvals 10-mine zz-tool" ]] || fail "list shows the order they apply" "$(output)"
pass "package extensions apply first, so yours change them or turn them off by name"

fresh
cat > "$USER_DIR/mistakes.json" << 'EOF'
{
  "quick-settings": [],
  "waybar": {"config": {"custom/kept": {"exec": "kept"}}, "place": {"custom/kept": "modules-left after nothing", "custom/lost": "group/none"}},
  "swaync": {"quick-settings": [{"label": "Quoted", "command": "echo \"hi\""}]}
}
EOF
run "$BAR" build
[[ $exit_code -eq 0 ]] || fail "warnings don't stop the build" "$(errors)"
for warning in 'unknown key quick-settings' 'nothing is not in modules-left, so it went at the end' \
    'the bar has no group/none' 'quick setting "Quoted" left out'; do
    errors | grep -qF "$warning" || fail "the build warns: $warning" "$(errors)"
done
[[ $(bar '.["modules-left"] | last') == '"custom/kept"' ]] || fail "a module with a missing neighbour goes at the end"
if quick_settings | grep -q Quoted; then
    fail "a button swaync can't run is left out"
fi
pass "mistakes in an extension are reported with the file, and the rest still applies"

run "$BAR" build --notify
grep -qF 'group/none' "$TEST_TMP/notify-send.calls" || fail "--notify shows the warnings as a notification"
pass "--notify shows problems as a notification"

cp "$WAYBAR" "$TEST_TMP/before"
echo '{"waybar": ' > "$USER_DIR/broken.json"
run "$BAR" build
[[ $exit_code -eq 1 ]] || fail "an invalid extension fails the build"
errors | grep -qF "$USER_DIR/broken.json is not valid JSON" || fail "the build names the invalid file" "$(errors)"
cmp -s "$WAYBAR" "$TEST_TMP/before" || fail "the bar keeps its configuration"
pass "an invalid extension leaves the bar as it is"

fresh
run "$BAR" build
rm -f "$TEST_TMP/pkill.calls" "$TEST_TMP/swaync-client.calls"
run "$BAR" build
[[ ! -f $TEST_TMP/pkill.calls && ! -f $TEST_TMP/swaync-client.calls ]] || fail "nothing reloads without changes"
echo '{"swaync": {"config": {"timeout": 3}}}' > "$USER_DIR/timeout.json"
run "$BAR" build
[[ ! -f $TEST_TMP/pkill.calls ]] || fail "Waybar doesn't reload for a change to quick settings"
grep -qx -- '--reload-config --skip-wait' "$TEST_TMP/swaync-client.calls" || fail "swaync reloads its configuration"
pass "Waybar and swaync reload only when their files changed"

fresh
mkdir -p "$(dirname "$WAYBAR")"
cp "$ROOT/configs/waybar/config.jsonc" "$WAYBAR"
run "$BAR" build
[[ $exit_code -eq 0 ]] && head -n 1 "$WAYBAR" | grep -q '^// Generated' ||
    fail "a copy of Manjikaze's default is replaced without asking" "$(errors)"
echo '{"waybar": {"place": {"clock": "modules-left"}}}' > "$USER_DIR/clock.json"
run "$BAR" build
[[ $(bar '.["modules-left"] | last') == '"clock"' ]] || fail "a file the last build wrote is replaced without asking"
sed -i 's/"height": 30/"height": 40/' "$WAYBAR"
cp "$WAYBAR" "$TEST_TMP/edited"
mv "$USER_DIR/clock.json" "$TEST_TMP/clock.json"
run "$BAR" build
[[ $exit_code -eq 2 ]] || fail "the build exits with 2 when it keeps a file changed by hand"
cmp -s "$WAYBAR" "$TEST_TMP/edited" || fail "the file changed by hand is kept"
errors | grep -qF 'manjikaze-hypr-bar import' || fail "the build explains what to do" "$(errors)"
run "$BAR" build --replace
[[ $exit_code -eq 0 && $(bar .height) == 30 ]] || fail "--replace replaces it" "$(errors)"
cmp -s "$(ls "$WAYBAR".bak-*)" "$TEST_TMP/edited" || fail "--replace keeps a backup"
pass "a file changed by hand is kept until --replace, which keeps a backup"

fresh
mkdir -p "$(dirname "$WAYBAR")" "$(dirname "$SWAYNC")"
json "$ROOT/configs/waybar/config.jsonc" '
    .["group/system"].modules |= (.[:4] + ["custom/headset"] + .[4:])
    | .["custom/headset"] = {"exec": "headset waybar"}
    | .["modules-right"] -= ["privacy"]
    | .clock.format = "{:%H:%M}"' > "$WAYBAR"
jq '.["widget-config"]["buttons-grid"] |= (.["buttons-per-row"] = 3
    | .actions |= (.[:4] + [{"label": "Headset", "type": "toggle", "command": "headset toggle"}] + .[4:]))
    | .timeout = 3' "$ROOT/configs/swaync/config.json" > "$SWAYNC"
cp "$ROOT/configs/waybar/style.css" "$WAYBAR_STYLE"
echo '#custom-headset { color: red; }' >> "$WAYBAR_STYLE"
json "$WAYBAR" > "$TEST_TMP/bar-by-hand"
jq -S . "$SWAYNC" > "$TEST_TMP/swaync-by-hand"
run "$BAR" import
[[ $exit_code -eq 0 && -f $USER_DIR/imported.json ]] || fail "import writes an extension" "$(errors)"
[[ $(jq -c '.waybar.place' "$USER_DIR/imported.json") == '{"custom/headset":"group/system after bluetooth"}' ]] ||
    fail "an added module is placed next to its neighbour" "$(cat "$USER_DIR/imported.json")"
[[ $(jq -c '.swaync | [.["quick-settings"][].label, .config]' "$USER_DIR/imported.json") == '["Headset",{"timeout":3}]' ]] ||
    fail "an added button is a quick setting, and the row width the build picks is left out" "$(cat "$USER_DIR/imported.json")"
run "$BAR" build --replace
[[ $(json "$WAYBAR") == "$(cat "$TEST_TMP/bar-by-hand")" ]] || fail "the build gives the bar made by hand"
[[ $(jq -S . "$SWAYNC") == "$(cat "$TEST_TMP/swaync-by-hand")" ]] || fail "the build gives the quick settings made by hand"
grep -qF '#custom-headset { color: red; }' "$WAYBAR_STYLE" || fail "the style made by hand is kept in imported.waybar.css"
pass "import turns changes made by hand into an extension that builds the same configuration"

run "$BAR" import
[[ $exit_code -eq 1 ]] && errors | grep -qF 'already exists' || fail "import doesn't overwrite an earlier import"
pass "import leaves an earlier import alone"
