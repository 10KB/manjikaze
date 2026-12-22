#!/bin/bash
# On Hyprland, windows that keep pulling focus back don't trap you (configs/hypr/manjikaze/focus.lua).
set -euo pipefail

source "$(dirname "$0")/lib.sh"

LUA=$(command -v lua5.4 || command -v lua || true)
[[ -n $LUA ]] || fail "Lua runs the focus tests" "lua not found; install Lua 5.4."

# A stand-in for Hyprland's Lua API with a clock the scenarios move by hand. Every scenario loads
# the module afresh, as a configuration reload does.
cat > "$TEST_TMP/harness.lua" << 'EOF'
local now = 1000
os.time = function()
  return now
end

local handlers, timers, windows, workspaces = {}, {}, {}, {}
local active
dispatched = {}

hl = {
  on = function(event, fn)
    handlers[event] = fn
  end,
  timer = function(fn, opts)
    local timer = { fn = fn, type = opts.type, enabled = true }
    function timer:set_enabled(enabled)
      self.enabled = enabled
    end
    table.insert(timers, timer)
    return timer
  end,
  dispatch = function(action)
    table.insert(dispatched, action)
  end,
  dsp = {
    window = {
      set_prop = function(o)
        return table.concat({ "set_prop", o.window, o.prop, o.value }, " ")
      end,
      move = function(o)
        return table.concat({ "move", o.window, "workspace", o.workspace.id, "follow", tostring(o.follow) }, " ")
      end,
    },
  },
  get_active_window = function()
    return active
  end,
  get_workspace = function(id)
    return workspaces[id]
  end,
  get_window = function(selector)
    return windows[selector:gsub("^address:", "")]
  end,
}

function window(address, pid, class, workspace)
  workspaces[workspace] = workspaces[workspace] or { id = workspace }
  windows[address] = { address = address, pid = pid, class = class, workspace = workspaces[workspace] }
  return windows[address]
end

-- Focus reasons from Hyprland: 1 follows the mouse, 128 is a window asking for focus.
function focus(w, reason)
  active = w
  handlers["window.active"](w, reason or 1)
end

function urgent(w)
  handlers["window.urgent"](w)
end

function close(w)
  handlers["window.close"](w)
end

function open(w)
  handlers["window.open_early"](w)
end

function advance(seconds)
  now = now + seconds
end

-- Lets every armed timer run out once.
function run_timers()
  for _, timer in ipairs(timers) do
    if timer.enabled then
      if timer.type == "oneshot" then
        timer.enabled = false
      end
      timer.fn()
    end
  end
end

function expect(actions)
  local got = table.concat(dispatched, "\n")
  local want = table.concat(actions, "\n")
  if got ~= want then
    io.stderr:write("expected:\n" .. want .. "\ngot:\n" .. got .. "\n")
    os.exit(1)
  end
  dispatched = {}
end

dofile(arg[1])
dofile(arg[2])
EOF

# Usage: scenario <description>, with the Lua scenario on stdin.
scenario() {
    cat > "$TEST_TMP/scenario.lua"
    run "$LUA" "$TEST_TMP/harness.lua" "$ROOT/configs/hypr/manjikaze/focus.lua" "$TEST_TMP/scenario.lua"
    [[ $exit_code -eq 0 ]] || fail "$1" "$(cat "$TEST_TMP/out" "$TEST_TMP/err")"
    pass "$1"
}

scenario "an app asking for focus while you work elsewhere gets it" << 'EOF'
local editor = window("0x1", 10, "code", 1)
local browser = window("0x2", 20, "firefox", 1)
focus(editor)
advance(5)
urgent(browser)
expect({})
EOF

scenario "a dialog pulling focus back right after you moved away only gets marked urgent" << 'EOF'
local dialog = window("0x1", 10, "SmartGit", 1)
local main = window("0x2", 10, "SmartGit", 1)
focus(dialog)
focus(main, 1)
urgent(dialog)
expect({ "set_prop address:0x1 focus_on_activate 0" })
EOF

scenario "focus taken by another app's request is not you moving away" << 'EOF'
local dialog = window("0x1", 10, "SmartGit", 1)
local browser = window("0x2", 20, "firefox", 1)
focus(dialog)
focus(browser, 128)
urgent(dialog)
expect({})
EOF

scenario "an app may ask for focus again once you have been away for a moment" << 'EOF'
local dialog = window("0x1", 10, "SmartGit", 1)
local terminal = window("0x2", 20, "herdr", 1)
focus(dialog)
focus(terminal, 1)
run_timers()
urgent(dialog)
expect({})
EOF

scenario "an app that pulled focus back stays urgent-only while it keeps asking, then gets focus again" << 'EOF'
local dialog = window("0x1", 10, "SmartGit", 1)
local terminal = window("0x2", 20, "herdr", 1)
focus(dialog)
focus(terminal, 1)
urgent(dialog)
run_timers()
advance(5)
urgent(dialog)
advance(9)
urgent(dialog)
expect({
  "set_prop address:0x1 focus_on_activate 0",
  "set_prop address:0x1 focus_on_activate 0",
  "set_prop address:0x1 focus_on_activate 0",
})
advance(11)
urgent(dialog)
expect({ "set_prop address:0x1 focus_on_activate unset" })
EOF

scenario "a test browser opening its next window while you work elsewhere opens it in the background" << 'EOF'
local first = window("0x1", 30, "Chromium-browser", 1)
local editor = window("0x2", 10, "code", 2)
focus(editor)
close(first)
advance(1)
local second = window("0x3", 30, "Chromium-browser", 2)
open(second)
expect({ "set_prop address:0x3 no_focus 1" })
run_timers()
expect({ "set_prop address:0x3 no_focus unset", "move address:0x3 workspace 1 follow false" })
urgent(second)
expect({ "set_prop address:0x3 focus_on_activate 0" })
EOF

scenario "a new window of the app you work in takes focus as usual" << 'EOF'
local first = window("0x1", 30, "Chromium-browser", 1)
local watching = window("0x2", 30, "Chromium-browser", 1)
focus(watching)
close(first)
open(window("0x3", 30, "Chromium-browser", 1))
expect({})
EOF

scenario "a window opening long after the app closed one takes focus as usual" << 'EOF'
local first = window("0x1", 30, "Chromium-browser", 1)
focus(window("0x2", 10, "code", 2))
close(first)
advance(10)
open(window("0x3", 30, "Chromium-browser", 2))
expect({})
EOF

scenario "an app you quit and start again opens normally" << 'EOF'
local old = window("0x1", 30, "code", 1)
focus(window("0x2", 10, "herdr", 2))
close(old)
advance(2)
open(window("0x3", 31, "code", 2))
expect({})
EOF
